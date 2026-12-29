local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local W, HEIGHT = 384, 256
R.gridWidth, R.gridHeight = W, HEIGHT
local floor, min, max = math.floor, math.min, math.max
local failure = "No clear path. Erase part of the blocked area."

-- Each old cell covers a 4 by 4 square. Preserve its full area, including map edges.
local function Expand(cells)
  local result = {}
  for key in pairs(cells) do
    local first = floor((key - 1) / 96) * 4 * W + ((key - 1) % 96) * 4 + 1
    for row = first, first + 3 * W, W do
      for i = row, row + 3 do result[i] = true end
    end
  end
  return result
end

function R.UpgradeBlockGrid(db)
  if db.blockWidth then return end
  if db.zoneBlocks then
    for map, cells in pairs(db.zoneBlocks) do db.zoneBlocks[map] = Expand(cells) end
  end
  for _, route in ipairs(db.items) do
    if route.blocked then route.blocked = Expand(route.blocked) end
  end
  db.blockWidth = W
end

function R.ZoneBlocks(map)
  return R.db.zoneBlocks and R.db.zoneBlocks[map]
end

-- Check the full span in each row, including both cells at a corner.
-- Leave room for rounding when saved coordinates are packed.
local function Clear(zone, own, a, b)
  if a.y > b.y then a, b = b, a end
  local x, y = a.x * W, a.y * HEIGHT
  local dx, dy = (b.x - a.x) * W, (b.y - a.y) * HEIGHT
  local pad = W * 0.000001
  for row = max(0, floor(y - pad)), min(HEIGHT - 1, floor(y + dy + pad)) do
    local u = dy == 0 and x or x + dx * max(0, (row - pad - y) / dy)
    local v = dy == 0 and x + dx or x + dx * min(1, (row + 1 + pad - y) / dy)
    for col = max(0, floor(min(u,v) - pad)), min(W - 1, floor(max(u,v) + pad)) do
      local key = row * W + col + 1
      if zone and zone[key] or own and own[key] then return false end
    end
  end
  return true
end

local function Cell(p)
  return min(HEIGHT - 1, floor(p.y * HEIGHT)) * W + min(W - 1, floor(p.x * W)) + 1
end

function R.BlockedSite(route, site)
  local zone, own = R.ZoneBlocks(route.map), route.blocked
  if not zone and not own then return false end
  local key = Cell(site)
  return not not (zone and zone[key] or own and own[key])
end

-- Search blocked legs with A*. Manhattan distance matches the four-way grid.
local function Detour(zone, own, a, b, out, map)
  if Clear(zone, own, a, b) then return true end
  local start, goal = Cell(a), Cell(b)
  local gx, gy = (goal - 1) % W, floor((goal - 1) / W)
  local heap, cost, parent = {}, {[start] = 0}, {[start] = start}

  local function Push(key, distance, estimate)
    local entry = {key = key, distance = distance, estimate = estimate}
    local index = #heap + 1
    while index > 1 do
      local parentIndex = floor(index / 2)
      if heap[parentIndex].estimate <= estimate then break end
      heap[index], index = heap[parentIndex], parentIndex
    end
    heap[index] = entry
  end
  local function Pop()
    local first, last = heap[1], heap[#heap]
    heap[#heap] = nil
    if #heap > 0 then
      local index = 1
      while true do
        local child = index * 2
        if child > #heap then break end
        if child < #heap and heap[child + 1].estimate < heap[child].estimate then child = child + 1 end
        if heap[child].estimate >= last.estimate then break end
        heap[index], index = heap[child], child
      end
      heap[index] = last
    end
    return first
  end
  local function Visit(from, key, x, y, distance)
    if zone and zone[key] or own and own[key] then return end
    local nextDistance = distance + 1
    if cost[key] and cost[key] <= nextDistance then return end
    cost[key], parent[key] = nextDistance, from
    local heuristic = math.abs(x - gx) + math.abs(y - gy)
    Push(key, nextDistance, nextDistance + heuristic)
  end

  Push(start, 0, math.abs((start - 1) % W - gx) + math.abs(floor((start - 1) / W) - gy))
  while #heap > 0 do
    local entry = Pop()
    local key = entry.key
    if entry.distance == cost[key] then
      if key == goal then break end
      local x, y = (key - 1) % W, floor((key - 1) / W)
      if x > 0 then Visit(key, key - 1, x - 1, y, entry.distance) end
      if x < W - 1 then Visit(key, key + 1, x + 1, y, entry.distance) end
      if y > 0 then Visit(key, key - W, x, y - 1, entry.distance) end
      if y < HEIGHT - 1 then Visit(key, key + W, x, y + 1, entry.distance) end
    end
  end
  if not parent[goal] then return false end

  local cells, key = {}, goal
  while true do
    cells[#cells + 1] = key
    if key == start then break end
    key = parent[key]
  end
  for i = 1, floor(#cells / 2) do
    cells[i], cells[#cells - i + 1] = cells[#cells - i + 1], cells[i]
  end
  local function Point(cell)
    return {map = map, x = ((cell - 1) % W + 0.5) / W, y = (floor((cell - 1) / W) + 0.5) / HEIGHT}
  end
  local anchor, firstCell, candidate = a, 1, {map = map}
  while firstCell <= #cells do
    if Clear(zone, own, anchor, b) then return true end
    local farthest, chosen = min(#cells, firstCell + 256)
    local function Visible(i)
      candidate.x = ((cells[i] - 1) % W + 0.5) / W
      candidate.y = (floor((cells[i] - 1) / W) + 0.5) / HEIGHT
      return Clear(zone, own, anchor, candidate)
    end
    for i = farthest, firstCell, -4 do
      if Visible(i) then chosen = i; break end
    end
    if chosen then
      for i = min(farthest, chosen + 3), chosen + 1, -1 do
        if Visible(i) then chosen = i; break end
      end
    else
      for i = farthest, firstCell, -1 do
        if Visible(i) then chosen = i; break end
      end
    end
    if not chosen then return false end
    anchor = Point(cells[chosen])
    out[#out + 1] = anchor
    firstCell = chosen + 1
  end
  return Clear(zone, own, anchor, b)
end

function R.PathClosed(route, points)
  if route and route.closed ~= nil then return not route.recorded and route.closed end
  return route and not route.recorded and #(points or route.points or {}) > 2 or false
end

local function Avoid(route, points, zone, own)
  if not zone and not own then return points end
  local out, previous, gap = {}, nil, false
  for _, p in ipairs(points) do
    gap = gap or p.gap
    if Clear(zone, own, p, p) then
      if previous and not gap and not Detour(zone, own, previous, p, out, route.map) then return nil, failure end
      if gap and not p.gap and previous then p = {map = route.map, x = p.x, y = p.y, gap = true} end
      out[#out + 1], previous, gap = p, p, false
    end
  end
  if #out < 2 then return nil, failure end
  if R.PathClosed(route, points) and not Detour(zone, own, previous, out[1], out, route.map) then return nil, failure end
  if #out == #points then
    local same = true
    for i, p in ipairs(out) do if points[i] ~= p then same = false; break end end
    if same then return points end
  end
  return out
end

function R.ClearSegment(route, a, b)
  return Clear(R.ZoneBlocks(route.map), route.blocked, a, b)
end
function R.ClearPath(route, points)
  return Avoid(route, points, R.ZoneBlocks(route.map), route.blocked)
end

-- Older routes kept the edit reason in their history, before the explicit flag.
function R.ManualPoints(route)
  if route.manualPoints ~= nil then return route.manualPoints end
  if route.versions then
    for _, version in ipairs(route.versions) do
      if version.reason == "Edit waypoints" then return true end
      if version.reason == "Edit filters" or version.reason == "Reviewed update" then return false end
    end
  end
  return false
end

local AUTO = "Automatic zone detour"
local function BeforeDetours(route)
  local original
  if route.versions then
    for _, version in ipairs(route.versions) do
      if version.reason ~= AUTO then break end
      original = version
    end
  end
  if original then
    local draft = R.ReadRevision(original)
    if draft then return draft.points end
  end
end

-- A detour can miss nodes that were covered by a straight leg. Rebuild
-- generated routes from their locations, but keep manual and recorded bends.
local function Reroute(route, mask, original)
  local source = original or route.points
  local draft = {map = route.map, name = route.name, recorded = route.recorded, blocked = mask,
    closed = R.PathClosed(route, source), spawns = route.spawns, trailSites = route.trailSites,
    mode = route.mode, radius = route.radius, profession = route.profession,
    ignoreUnreachable = route.ignoreUnreachable, ignoredSpawns = route.ignoredSpawns,
    color = route.color, opacity = route.opacity, thickness = route.thickness}
  if draft.spawns and draft.mode and not draft.recorded and not R.ManualPoints(route) and not R.UnsavedPoints(route) then
    return R.Plan(draft, draft.spawns, draft.mode, draft.radius)
  end
  local points, err = Avoid(draft, source, R.ZoneBlocks(route.map), mask)
  if not points then return nil, err end
  draft.points = points
  return draft
end

local function Affected(route)
  local points = route.points
  local previous = R.PathClosed(route, points) and points[#points]
  for _, p in ipairs(points) do
    if not R.ClearSegment(route, not p.gap and previous or p, p) then return true end
    previous = p
  end
end

local function ApplyPath(route, draft)
  route.points, route.closed, route.needsDetour = draft.points, draft.closed, nil
  route.ignoredSpawns, route.ignoreUnreachable = draft.ignoredSpawns, draft.ignoreUnreachable
end

local function TargetsChanged(route, previous, current)
  if not route.spawns or R.ManualPoints(route) or R.UnsavedPoints(route) then return false end
  for _, site in ipairs(route.spawns) do
    local key = Cell(site)
    if not (route.blocked and route.blocked[key]) and (previous and previous[key]) ~= (current and current[key]) then return true end
  end
  return false
end

function R.BlockReview(route, original, changed)
  if not original and not changed and not Affected(route) then return end
  local draft, err = Reroute(route, route.blocked, original)
  if original and not draft then return R.BlockReview(route) end
  if draft and draft.closed == route.closed and H.Storage.Equal(draft.points, route.points, true)
      and H.Storage.Equal(draft.ignoredSpawns, route.ignoredSpawns, true) then return end
  return {route = route, draft = draft, error = err, revision = route.revision, zoneMask = R.ZoneBlocks(route.map)}
end

function R.ApplyDetour(entry, automatic)
  local route = entry.route
  if route.trashed or not route.needsDetour or route.revision ~= entry.revision or R.ZoneBlocks(route.map) ~= entry.zoneMask then
    return nil, "Route or zone changed. Open Review update again."
  end
  local ok, err = R.Remember(route, automatic and AUTO or "Avoid zone blocks")
  if not ok then return nil, err end
  ApplyPath(route, entry.draft)
  R.Touch(route)
  if not automatic then H.Storage.Optimize(); R.Changed() end
  R.RefreshRoutePreview(route)
  return true
end

function R.SaveBlocks(map, route, localOnly, cells)
  local mask = next(cells) and cells or nil
  if localOnly then
    local draft, err = Reroute(route, mask)
    if not draft then return nil, err end
    ApplyPath(route, draft)
    route.blocked = mask
    if route.id then R.Touch(route) end
    H.Storage.Optimize()
    R.Changed()
    return true
  end

  local previous, erased = R.ZoneBlocks(map), false
  if previous then
    for key in pairs(previous) do
      if not cells[key] then erased = true; break end
    end
  end
  R.db.zoneBlocks = R.db.zoneBlocks or {}
  R.db.zoneBlocks[map] = mask
  local reviews, updated = {}, false
  for _, item in ipairs(R.items) do
    if item.map == map and not item.trashed then
      local manual = R.ManualPoints(item) or R.UnsavedPoints(item)
      local original = erased and not manual and BeforeDetours(item)
      local changed = not manual and TargetsChanged(item, previous, mask)
      local entry = (mask or original or changed) and R.BlockReview(item, original, changed)
      item.needsDetour = entry and true or nil
      if not entry then
        R.ResumeSiteUpdates(item)
      elseif not manual and entry.draft and R.ApplyDetour(entry, true) then
        updated = true
      elseif original and not R.BlockReview(item) then
        item.needsDetour = nil
      else
        R.EndRunTracking(item)
        reviews[#reviews + 1] = entry
      end
    end
  end
  if updated then H.Storage.Optimize() end
  -- Unsaved previews can change immediately. Save checks the path again.
  if route and not route.id then
    local draft = Reroute(route, route.blocked)
    if draft then ApplyPath(route, draft) end
  end
  R.Changed()
  return true, nil, reviews
end
