-- A share contains only geometry, planning settings and herb IDs at spawn indexes.
-- Never serialize a saved route, a pickup, or user-entered text.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local lib = H.Storage.deflate
local floor, concat = math.floor, table.concat
local modes = {"Exact", "Conservative", "Balanced", "Aggressive", "Custom"}
local prefix, blockSize = "FFFR1:", 1024
local maxPoints, maxSites = 2048, 4096
local maxRaw = 18 + 6 * (2 * maxPoints + maxSites)
R.shareLimit = 72000

local function Fixed(value)
  return floor(value * 1000000 + 0.5)
end

-- All fields are unsigned 24-bit integers. One extra bit marks trail breaks.
local function Number(n)
  assert(n >= 0 and n < 16777216 and n == floor(n))
  return string.char(floor(n / 65536), floor(n / 256) % 256, n % 256)
end

local function Geometry(out, points, recorded)
  for i, point in ipairs(points) do
    local gap = recorded and i > 1 and point.gap
    out[#out + 1] = Number(Fixed(point.x) + (gap and 1048576 or 0))
    out[#out + 1] = Number(Fixed(point.y))
  end
end

local function Discoveries(route, spawns, out)
  local selected = R.SourceSet(route)
  local herbs = R.ResolveRule(route.map, selected, route.herbs, route.rule, route)
  local lookup = R.SpawnLookup(route.map, spawns)
  local seen, count = {}, 0
  R.EachHerb(route.map, selected, function(entry, point)
    if herbs and not herbs[entry.id] or R.IsExcluded(route, point) then return end
    local index = lookup(point)
    if not index then return end
    local key = entry.id * 4096.0 + index
    if seen[key] then return end
    seen[key] = true
    count = count + 1
    assert(count <= maxSites)
    out[#out + 1] = Number(index)
    out[#out + 1] = Number(entry.id)
  end)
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
  local out = {Number(route.map), Number(mode), Number(route.radius or 0), Number(#points), Number(n), ""}
  Geometry(out, points, route.recorded)
  if spawns then Geometry(out, spawns) end
  local count = spawns and Discoveries(route, spawns, out) or 0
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
  return nil, "Cannot export. Check the route or reduce it to 2,048 points and 4,096 herb sites."
end

local function Inflate(text)
  assert(type(text) == "string" and #text <= R.shareLimit and text:sub(1, #prefix) == prefix)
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
  return raw
end

local function Decode(text)
  local raw, pos = Inflate(text), 1
  local function Read(limit)
    local a, b, c = raw:byte(pos, pos + 2)
    pos = pos + 3
    local n = a * 65536 + b * 256 + c
    assert(n <= limit)
    return n
  end
  local map, mode, radius = Read(65535), Read(#modes), Read(500)
  local n, stops, count = Read(maxPoints), Read(maxPoints), Read(maxSites)
  assert(#raw == 18 + 6 * (n + stops + count) and n >= 2)
  assert(map > 0 and C_Map.GetMapInfo(map))
  local recorded = mode == 0
  if recorded then assert(stops == 0 and count == 0 and radius == 0)
  else assert(stops >= 2 and (mode == 1 or radius > 0)) end
  local function Points(size, trail)
    local points, connected = {}, false
    for i = 1, size do
      local x, y = Read(2048576), Read(1000000)
      local gap = x >= 1048576
      if gap then
        assert(trail and i > 1)
        x = x - 1048576
      end
      assert(x <= 1000000)
      local p = {map = map, x = x / 1000000, y = y / 1000000, gap = gap or nil}
      local last = points[i - 1]
      if last and not gap and (last.x ~= p.x or last.y ~= p.y) then connected = true end
      points[i] = p
    end
    assert(connected)
    return points
  end
  local draft = {map = map, name = R.ZoneName(map) .. " (imported)", recorded = recorded,
    points = Points(n, recorded), closed = not recorded and n > 2, world = true, mini = true,
    visibility = "manual", enabled = false, color = {1, 0.78, 0.18}, opacity = 0.9, thickness = 2,
    minVisits = 1, allSources = true}
  if not recorded then
    draft.mode, draft.radius, draft.spawns = modes[mode], radius, Points(stops)
  end
  local rows, seen, herbs = {}, {}, {}
  for i = 1, count do
    local index, id = Read(stops), Read(9999999)
    local key = id * 4096.0 + index
    assert(index > 0 and id > 0 and not seen[key])
    if not herbs[id] then assert(H.IsHerb(id)); herbs[id] = true end
    seen[key] = true
    local p = draft.spawns[index]
    -- An imported location is one reported discovery, not the sender's yield.
    rows[i] = {id = id, x = p.x, y = p.y, count = 1, visits = 1}
  end
  if count > 0 then draft.herbs = herbs end
  return draft, rows
end

function R.DecodeRoute(text)
  local ok, draft, rows = pcall(Decode, text)
  if ok then return draft, rows end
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
  local added = merge and #rows > 0 and R.MergeKnowledge(draft.map, rows)
  if duplicate then
    if added then R.Changed(); return duplicate, "Added new herb sites to your discoveries. Route already saved." end
    return nil, duplicate.trashed and "This route is in Trash. Restore it instead." or "Route already saved. No new sites added."
  end
  R.Save(draft)
  return draft, added and "Saved inactive. Added new herb sites to your discoveries." or "Saved inactive. No new sites added."
end
