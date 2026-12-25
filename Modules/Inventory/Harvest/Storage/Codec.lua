-- Pack versioned Harvest records into printable, checksummed LibDeflate blocks.
local _, addonTable = ...
local H = addonTable.Harvest
local S = H.Storage
local floor, byte, char, concat = math.floor, string.byte, string.char, table.concat
local version = 1
local kinds = {route = 1, points = 2, spawns = 3, pickups = 4, observations = 5, sites = 6, quotes = 7, catalog = 8, trailSites = 9}
local fast, deep = {level = 1}, {level = 6}
local bytes = {}
for i = 0, 255 do bytes[i] = char(i) end

-- Zero ends a list of fields. Tags 16..127 are small counts and 128..255
-- refer to the first 128 strings (including field names) in this archive.
local FALSE, TRUE, POSITIVE, NEGATIVE, DECIMAL = 1, 2, 3, 4, 5
local STRING, REF, MAP, ARRAY, FIXED = 6, 7, 8, 9, 10
local small, ref = 16, 128
local limit = 9007199254740992.0 -- 2^53
local pointFields = {x = true, y = true, t = true, stop = true, ended = true, gap = true, map = true}

local function Encode(kind, rows)
  local strings, serial = {}, 0
  local chunks, out = {}, {char(version, kind)}
  local function UInt(n)
    assert(n >= 0 and n < limit, "Integer out of range")
    while n >= 128 do
      out[#out + 1] = bytes[128 + n % 128]
      n = floor(n / 128)
    end
    out[#out + 1] = bytes[n]
  end
  local function Delta(n)
    UInt(n < 0 and -2.0 * n - 1 or 2.0 * n)
  end
  local function Literal(tag, text)
    out[#out + 1] = bytes[tag]
    UInt(#text)
    out[#out + 1] = text
  end
  local function Number(n)
    if n >= 0 and n < ref - small and n == floor(n) then
      out[#out + 1] = bytes[small + n]
    elseif n > -limit and n < limit and n == floor(n) then
      out[#out + 1] = bytes[n < 0 and NEGATIVE or POSITIVE]
      UInt(n < 0 and 0.0 - n or n)
    else
      -- Use fixed point only when it preserves the exact value, including
      -- nested pickup locations. Other doubles need 17 significant digits.
      local fixed = floor(n * 1000000.0 + 0.5)
      if fixed > -limit / 2 and fixed < limit / 2 and fixed / 1000000 == n then
        out[#out + 1] = bytes[FIXED]
        Delta(fixed)
      else
        assert(n > -math.huge and n < math.huge, "Invalid number")
        Literal(DECIMAL, ("%.17g"):format(n))
      end
    end
  end

  local Value
  local function Fields(row, prefix, skip)
    for k, v in pairs(row) do
      if not (skip and skip[k]) and not (type(k) == "number" and k >= 1 and k <= prefix and k == floor(k)) then
        assert(type(k) ~= "table", "Invalid field key")
        Value(k)
        Value(v)
      end
    end
  end
  function Value(v)
    local t = type(v)
    if t == "string" then
      local id = strings[v]
      if not id then
        serial = serial + 1
        strings[v] = serial
        Literal(STRING, v)
      elseif id <= 128 then
        out[#out + 1] = bytes[ref + id - 1]
      else
        out[#out + 1] = bytes[REF]
        UInt(id)
      end
    elseif t == "number" then
      Number(v)
    elseif t == "boolean" then
      out[#out + 1] = bytes[v and TRUE or FALSE]
    elseif t == "table" then
      local n = 0
      if v[1] ~= nil then
        out[#out + 1] = bytes[ARRAY]
        repeat
          n = n + 1
          Value(v[n])
        until v[n + 1] == nil
        out[#out + 1] = bytes[0]
      else
        out[#out + 1] = bytes[MAP]
      end
      Fields(v, n)
      out[#out + 1] = bytes[0]
    else
      error("Unsupported archive value")
    end
  end

  -- Round absolute coordinates to millionths and times to milliseconds
  -- before taking differences. Restart every 64 points so errors never add up.
  local x, y, t, map
  local function Point(p, i)
    if (i - 1) % 64 == 0 then x, y, t, map = 0, 0, 0, nil end
    if type(p.x) ~= "number" or type(p.y) ~= "number" or p.t ~= nil and type(p.t) ~= "number"
        or p.stop ~= nil and type(p.stop) ~= "number" or p.ended ~= nil and type(p.ended) ~= "number"
        or p.gap ~= nil and type(p.gap) ~= "boolean" then
      out[#out + 1] = bytes[128]
      Value(p)
      return
    end
    local flags = (p.gap and 1 or p.gap == false and 2 or 0) + (p.t and 4 or 0)
      + (p.stop and 8 or 0) + (p.ended and 16 or 0) + (p.map ~= map and 32 or 0)
    local marker = #out + 1
    out[marker] = bytes[flags]
    local nx, ny = floor(p.x * 1000000.0 + 0.5), floor(p.y * 1000000.0 + 0.5)
    Delta(nx - x)
    Delta(ny - y)
    x, y = nx, ny
    if p.t then
      local nt = floor(p.t * 1000.0 + 0.5) + 0.0
      Delta(nt - t)
      t = nt
    end
    if p.stop then Delta(floor(p.stop * 1000.0 + 0.5) - t) end
    if p.ended then Delta(floor(p.ended * 1000.0 + 0.5) - t) end
    if p.map ~= map then
      map = p.map
      if map == nil then out[#out + 1] = bytes[0] else Value(map) end
    end
    local before = #out
    Fields(p, 0, pointFields)
    if #out > before then
      out[marker] = bytes[flags + 64]
      out[#out + 1] = bytes[0]
    end
  end

  local count = #rows
  UInt(count)
  for k in pairs(rows) do
    assert(type(k) == "number" and k >= 1 and k <= count and k == floor(k), "Expected an array of records")
  end
  for i = 1, count do
    local row = rows[i]
    assert(type(row) == "table", "Invalid archive row")
    if kind <= 3 then Point(row, i) else Value(row) end
    if #out >= 4096 then
      chunks[#chunks + 1] = concat(out)
      out = {}
    end
  end
  if #chunks == 0 then return concat(out) end
  chunks[#chunks + 1] = concat(out)
  return concat(chunks)
end

local function Decode(kind, raw)
  assert(byte(raw, 1) == version and byte(raw, 2) == kind, "Wrong archive version or type")
  local pos, strings = 3, {}
  local function Byte()
    local b = byte(raw, pos)
    pos = pos + 1
    return b
  end
  local function UInt()
    -- Use doubles even on Lua hosts with 32-bit integer arithmetic.
    local n, scale = 0.0, 1.0
    repeat
      local b = Byte()
      n = n + b % 128 * scale
      if b < 128 then
        assert(n < limit, "Integer out of range")
        return n
      end
      scale = scale * 128
    until scale >= limit
    error("Invalid archive integer")
  end
  local function Delta()
    local n = UInt()
    if n % 2 == 0 then return n / 2 end
    return -(n + 1) / 2
  end
  local function Text()
    local len = UInt()
    assert(len <= #raw - pos + 1, "Truncated archive string")
    pos = pos + len
    return raw:sub(pos - len, pos - 1)
  end
  local Value
  local function Fields(row)
    local tag = Byte()
    while tag ~= 0 do
      local key = Value(tag)
      assert(type(key) ~= "table" and row[key] == nil, "Invalid archive field")
      row[key] = Value(Byte())
      tag = Byte()
    end
    return row
  end
  function Value(tag)
    if tag >= ref then return assert(strings[tag - ref + 1], "Unknown archive string") end
    if tag >= small then return tag - small end
    if tag == TRUE or tag == FALSE then return tag == TRUE end
    if tag == POSITIVE then return UInt() end
    if tag == NEGATIVE then return -UInt() end
    if tag == FIXED then return Delta() / 1000000 end
    if tag == DECIMAL then return assert(tonumber(Text()), "Invalid archive number") end
    if tag == STRING then
      local s = Text()
      strings[#strings + 1] = s
      return s
    end
    if tag == REF then return assert(strings[UInt()], "Unknown archive string") end
    if tag == MAP then return Fields({}) end
    if tag == ARRAY then
      local row, nextTag = {}, Byte()
      while nextTag ~= 0 do
        row[#row + 1] = Value(nextTag)
        nextTag = Byte()
      end
      return Fields(row)
    end
    error("Invalid archive tag")
  end

  local x, y, t, map
  local function Point(i)
    if (i - 1) % 64 == 0 then x, y, t, map = 0, 0, 0, nil end
    local flags = Byte()
    if flags == 128 then return Value(Byte()) end
    assert(flags < 128 and flags % 4 ~= 3, "Invalid point flags")
    x, y = x + Delta(), y + Delta()
    local p = {x = x / 1000000, y = y / 1000000}
    if flags % 4 ~= 0 then p.gap = flags % 4 == 1 end
    if flags % 8 >= 4 then t = t + Delta(); p.t = t / 1000 end
    if flags % 16 >= 8 then p.stop = (t + Delta()) / 1000 end
    if flags % 32 >= 16 then p.ended = (t + Delta()) / 1000 end
    if flags % 64 >= 32 then
      local tag = Byte()
      if tag == 0 then map = nil else map = Value(tag) end
    end
    p.map = map
    if flags >= 64 then Fields(p) end
    return p
  end
  local rows, count = {}, UInt()
  assert(count <= #raw - pos + 1, "Invalid archive count")
  for i = 1, count do
    if kind <= 3 then rows[i] = Point(i) else rows[i] = Value(Byte()) end
    assert(type(rows[i]) == "table", "Invalid archive row")
  end
  assert(pos == #raw + 1, "Trailing archive data")
  return rows
end

local function Pack(key, rows, older)
  local kind = assert(kinds[key], "Unknown archive type")
  local raw = Encode(kind, rows)
  local compressed = S.deflate:CompressZlib(raw, older and deep or fast)
  return S.deflate:EncodeForPrint(compressed), #raw
end

local function Unpack(key, data)
  local kind = assert(kinds[key], "Unknown archive type")
  local lib = S.deflate
  local compressed = lib:DecodeForPrint(data)
  assert(compressed and #data == floor((#compressed * 4 + 2) / 3), "Invalid printable archive")
  -- LibDeflate ignores unused bits in the last printable character.
  local tail = #compressed % 3
  if tail > 0 then
    assert(data:sub(-tail - 1) == lib:EncodeForPrint(compressed:sub(-tail)), "Invalid archive padding")
  end
  local raw, left = lib:DecompressZlib(compressed) -- verifies the Adler-32 checksum
  assert(raw and left == 0, "Damaged archive")
  return Decode(kind, raw)
end

function S.Pack(key, rows, older)
  local ok, data, raw = pcall(Pack, key, rows, older)
  if ok then return data, raw end
  return nil, data
end

function S.Unpack(key, data)
  local perf = addonTable.Perf
  local started = perf and perf:Start()
  local ok, rows = pcall(Unpack, key, data)
  if perf then perf:Finish("Harvest.archive.decode", started) end
  if ok then return rows end
  return nil, rows
end
