-- A share contains only geometry, planning settings and observed resources at spawn indexes.
-- Never serialize a saved route, a pickup, or user-entered text.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local lib = H.Storage.deflate
local floor, concat = math.floor, table.concat
local modes = {"Exact", "Conservative", "Balanced", "Aggressive", "Custom"}
local legacy, current, blockSize = "FFFR1:", "FFFR2:", 1024
local professions = {[0] = "herbs", "mining", "both"}
local codes = {herbs = 0, mining = 1, both = 2}
local uncached = {}
local maxPoints, maxSites = 2048, 4096
local maxRaw = 18 + 6 * (2 * maxPoints + maxSites)
R.shareLimit = 72000

local function Fixed(value)
  return floor(value * 1000000 + 0.5)
end

-- All fields are unsigned 24-bit integers. V2 uses spare bits for professions:
-- above the planning mode, the spawn x coordinate and the discovery index.
local function Number(n)
  assert(n >= 0 and n < 16777216 and n == floor(n))
  return string.char(floor(n / 65536), floor(n / 256) % 256, n % 256)
end

local function Geometry(out, points, recorded, profession)
  for i, point in ipairs(points) do
    local flag = recorded and i > 1 and point.gap and 1 or 0
    if profession then
      local kind = point.profession or "herbs"
      assert(profession == "both" or profession == kind)
      flag = codes[kind]
    end
    out[#out + 1] = Number(Fixed(point.x) + flag * 1048576)
    out[#out + 1] = Number(Fixed(point.y))
  end
end

local function CheckResource(known, id, profession)
  assert(id > 0 and id <= 9999999)
  if known[profession][id] then return end
  local kind = addonTable.Resources.Kind(id, profession)
  if kind == nil then
    C_Item.RequestLoadItemDataByID(id)
    error(uncached)
  end
  assert(kind)
  known[profession][id] = true
end

local function Discoveries(route, spawns, out, profession)
  local selected, problem = R.SourceSet(route)
  if problem then return nil, problem end
  local herbs, err = R.ResolveRule(route.map, selected, route.herbs, route.rule, route)
  if err then return nil, err end
  local lookup = R.SpawnLookup(route.map, spawns)
  local seen, count = {}, 0
  local known = {herbs = {}, mining = {}}
  local _, readError = R.EachHerb(route.map, selected, function(entry, point, log)
    if herbs and not herbs[entry.id] or R.IsExcluded(route, point) then return end
    local origin = H.Origin(entry, log)
    local index = lookup(point, origin)
    if not index then return end
    CheckResource(known, entry.id, origin)
    if origin == "mining" then index = index + 4096 end
    local key = entry.id * 8192.0 + index
    if seen[key] then return end
    seen[key] = true
    count = count + 1
    assert(count <= maxSites)
    out[#out + 1] = Number(index)
    out[#out + 1] = Number(entry.id)
  end, profession)
  if readError then return nil, readError end
  return count
end

local function Export(route)
  local points, spawns = route.points, route.spawns
  local n = spawns and #spawns or 0
  assert(#points >= 2 and #points <= maxPoints and n <= maxPoints)
  local mode = 0
  if not route.recorded then
    assert(n >= 2)
    for i, name in ipairs(modes) do if name == (route.mode or "Exact") then mode = i end end
    assert(mode > 0)
  end
  local profession = route.profession or "herbs"
  local prefix = profession == "herbs" and legacy or current
  local out = {Number(route.map), Number(mode + codes[profession] * 8), Number(route.radius or 0),
    Number(#points), Number(n), ""}
  Geometry(out, points, route.recorded)
  local count, err = 0
  if spawns then
    Geometry(out, spawns, false, profession)
    count, err = Discoveries(route, spawns, out, profession)
    if err then return nil, err end
  end
  out[6] = Number(count)
  local raw = concat(out)
  -- LibDeflate has no output limit. Compress small independent pages so we
  -- can stop after the first oversized page. The checksum covers page order.
  local blocks = {prefix .. ("%.0f"):format(lib:Adler32(raw))}
  for i = 1, #raw, blockSize do
    blocks[#blocks + 1] = lib:EncodeForPrint(lib:CompressZlib(raw:sub(i, i + blockSize - 1)))
  end
  return concat(blocks, ":"), count
end

function R.ExportRoute(route)
  local ok, text, count = pcall(Export, route)
  if ok then return text, count end
  if text == uncached then return nil, "Waiting for item information. Try exporting again shortly." end
  return nil, "Check the resources and keep within 2,048 points and 4,096 site reports."
end

local function Inflate(text)
  assert(type(text) == "string" and #text <= R.shareLimit)
  local prefix = text:sub(1, #legacy)
  assert(prefix == legacy or prefix == current)
  local start = assert(text:find(":", #prefix + 1, true))
  local checksum, blocks = text:sub(#prefix + 1, start - 1), {}
  while start <= #text do
    local stop = text:find(":", start + 1, true) or #text + 1
    assert(stop > start + 1 and stop - start <= 1441 and #blocks * blockSize < maxRaw)
    local encoded = text:sub(start + 1, stop - 1)
    local compressed = assert(lib:DecodeForPrint(encoded))
    assert(lib:EncodeForPrint(compressed) == encoded)
    local page, left = lib:DecompressZlib(compressed)
    assert(page and left == 0 and #page <= blockSize and (#page == blockSize or stop > #text))
    blocks[#blocks + 1], start = page, stop
  end
  local raw = concat(blocks)
  assert(#raw <= maxRaw and ("%.0f"):format(lib:Adler32(raw)) == checksum)
  return raw, prefix == current
end

local function BySite(a, b)
  if a.site ~= b.site then return a.site < b.site end
  return a.profession < b.profession
end

local function Decode(text)
  local raw, extended = Inflate(text)
  local pos = 1
  local function Read(limit)
    local a, b, c = raw:byte(pos, pos + 2)
    pos = pos + 3
    local n = a * 65536 + b * 256 + c
    assert(n <= limit)
    return n
  end
  local map, mode, radius = Read(65535), Read(extended and 16 + #modes or #modes), Read(500)
  local profession = professions[floor(mode / 8)]
  assert(not extended or profession ~= "herbs")
  mode = mode % 8
  assert(mode <= #modes)
  local n, stops, count = Read(maxPoints), Read(maxPoints), Read(maxSites)
  assert(#raw == 18 + 6 * (n + stops + count) and n >= 2)
  assert(map > 0 and C_Map.GetMapInfo(map))
  local recorded = mode == 0
  if recorded then assert(stops == 0 and count == 0 and radius == 0)
  else assert(stops >= 2 and (mode == 1 or radius > 0)) end
  local function Points(size, trail, spawns)
    local points, connected = {}, false
    for i = 1, size do
      local x, y = Read(spawns and extended and 3097152 or 2048576), Read(1000000)
      local flag, kind = floor(x / 1048576)
      x = x % 1048576
      assert(x <= 1000000)
      if spawns then
        kind = professions[flag]
        assert(profession == "both" or profession == kind)
      elseif flag > 0 then
        assert(trail and i > 1)
      end
      local p = {map = map, x = x / 1000000, y = y / 1000000, profession = kind,
        gap = trail and flag == 1 or nil}
      local last = points[i - 1]
      if last and not p.gap and (last.x ~= p.x or last.y ~= p.y) then connected = true end
      points[i] = p
    end
    assert(connected)
    return points
  end
  local draft = {map = map, name = R.ZoneName(map) .. " (imported)", recorded = recorded,
    points = Points(n, recorded), closed = not recorded and n > 2, world = true, mini = true,
    visibility = "manual", enabled = false, color = {1, 0.78, 0.18}, opacity = 0.9, thickness = 2,
    minVisits = 1, allSources = true, profession = profession}
  if not recorded then
    draft.mode, draft.radius, draft.spawns = modes[mode], radius, Points(stops, false, true)
  end
  local rows, seen, herbs = {}, {}, {}
  local known = {herbs = {}, mining = {}}
  for i = 1, count do
    local code, id = Read(extended and 4096 + stops or stops), Read(9999999)
    local key = id * 8192.0 + code
    local index, origin = code % 4096, professions[floor(code / 4096)]
    assert(index > 0 and index <= stops and not seen[key])
    local p = draft.spawns[index]
    assert(p.profession == "both" or p.profession == origin)
    CheckResource(known, id, origin)
    seen[key], herbs[id] = true, true
    -- A report links an observed material to a site. It is not a measured visit or yield.
    rows[i] = {id = id, x = p.x, y = p.y, site = index, profession = origin}
  end
  if count > 0 then
    draft.herbs = herbs
    table.sort(rows, BySite)
  end
  return draft, rows
end

function R.DecodeRoute(text)
  local ok, draft, rows = pcall(Decode, text)
  if ok then return draft, rows end
  if draft == uncached then return nil, "Waiting for item information. Try Preview map again shortly." end
  return nil, "Invalid or unsupported route. Paste the complete export from a compatible game version."
end

local function Match(a, b)
  for i, point in ipairs(a) do
    local other = b[i]
    if Fixed(point.x) ~= Fixed(other.x) or Fixed(point.y) ~= Fixed(other.y)
        or (point.gap or false) ~= (other.gap or false) then return false end
  end
  return true
end

-- Compare the path, not its local name, appearance or compression settings.
function R.FindSharedRoute(draft)
  for _, route in ipairs(R.items) do
    if route.map == draft.map and (route.recorded or false) == draft.recorded
        and H.Storage.Count(route, "points") == #draft.points and Match(route.points, draft.points) then
      return route
    end
  end
end

function R.ImportRoute(draft, rows, merge)
  local duplicate = R.FindSharedRoute(draft)
  local added, err
  if merge and #rows > 0 then added, err = R.MergeKnowledge(draft.map, rows) end
  if err then return nil, err end
  if duplicate then
    if added then R.Changed(); return duplicate, "Added new resource discoveries. Route already saved." end
    return nil, duplicate.trashed and "This route is in Trash. Restore it instead." or "Route already saved. No new sites added."
  end
  local saved, problem = R.Save(draft)
  if not saved then return nil, problem end
  return draft, added and "Saved inactive. Added new resource discoveries." or "Saved inactive. No new sites added."
end
