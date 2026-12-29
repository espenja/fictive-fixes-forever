-- Shorten paths without moving the resource sites or copying their tags onto waypoints.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt
local GRID_W, GRID_H = R.gridWidth, R.gridHeight

-- Vector from the nearest point on AB to the spawn, in yards.
local function Offset(x, y, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local px, py = x - ax, y - ay
  local dot = px * dx + py * dy
  if dot <= 0 then return px, py end
  local squared = dx * dx + dy * dy
  if dot >= squared then return x - bx, y - by end
  local t = dot / squared
  return px - t * dx, py - t * dy
end

local function Distance(a, b, w, h)
  local dx, dy = (a.x - b.x) * w, (a.y - b.y) * h
  return sqrt(dx * dx + dy * dy)
end

-- Two points describe a single run. Longer routes return to the first stop.
local function LegCount(n, closed)
  if closed == nil then return n == 2 and 1 or n end
  return closed and n or max(0, n - 1)
end

-- Allow for rounding when converting a point on the boundary back to map units.
local function Tolerance(w, h, radius)
  return radius + max(w, h) * 1e-12
end

function R.MeasureCoverage(spawns, points, w, h, radius, flags, closed)
  local count, length = 0, 0
  radius = Tolerance(w, h, radius)
  local limit = radius * radius
  -- Index unvisited spawns by map cell. A leg only searches cells inside
  -- its padded bounds. Remove each hit so later legs cannot count it twice.
  local cells, links = {}, {}
  local side = floor(sqrt(#spawns / 4))
  local stride = side + 1
  for i, p in ipairs(spawns) do
    local cell = floor(p.y * side) * stride + floor(p.x * side)
    links[i], cells[cell] = cells[cell], i
    if flags then flags[i] = false end
  end
  if flags then
    for i = #flags, #spawns + 1, -1 do flags[i] = nil end
  end
  local rx, ry = radius / w, radius / h
  for i = 1, LegCount(#points, closed) do
    local a, b = points[i], points[i + 1] or points[1]
    length = length + Distance(a, b, w, h)
    if count < #spawns then
      local ax, ay, bx, by = a.x * w, a.y * h, b.x * w, b.y * h
      local left = max(0, floor((min(a.x, b.x) - rx) * side))
      local right = min(side, floor((max(a.x, b.x) + rx) * side))
      local top = max(0, floor((min(a.y, b.y) - ry) * side))
      local bottom = min(side, floor((max(a.y, b.y) + ry) * side))
      for row = top, bottom do
        for cell = row * stride + left, row * stride + right do
          local previous, j = nil, cells[cell]
          while j do
            local p = spawns[j]
            local dx, dy = Offset(p.x * w, p.y * h, ax, ay, bx, by)
            if dx * dx + dy * dy <= limit then
              -- Only a miss advances previous. Consecutive hits share the same predecessor.
              if previous then
                links[previous] = links[j]
              else
                cells[cell] = links[j]
              end
              if flags then flags[j] = true end
              count = count + 1
            else
              previous = j
            end
            j = links[j]
          end
        end
      end
    end
  end
  return count, length
end

local function Copy(spawns)
  local points = {}
  for i, p in ipairs(spawns) do points[i] = {x = p.x, y = p.y, map = p.map} end
  return points
end

-- The first and last stops in a loop may sit next to each other. Also try
-- the direction of greatest spread, which follows a tilted band of spawns.
local function Heading(spawns, w, h)
  local sx, sy, xx, yy, xy = 0, 0, 0, 0, 0
  local origin = spawns[1]
  for _, p in ipairs(spawns) do
    local x, y = (p.x - origin.x) * w, (p.y - origin.y) * h
    sx, sy = sx + x, sy + y
    xx, yy, xy = xx + x * x, yy + y * y, xy + x * y
  end
  local diff = xx - yy - (sx * sx - sy * sy) / #spawns
  local cross = 2 * (xy - sx * sy / #spawns)
  local span = sqrt(diff * diff + cross * cross)
  if diff < 0 then return cross, span - diff end
  return span + diff, cross
end

-- Try a straight run midway between the outermost spawns on either side.
-- Each detection circle cuts out an interval along this line. The shortest
-- run must reach both the earliest interval end and the latest start.
local function Straight(spawns, w, h, radius, ux, uy, best)
  local size = sqrt(ux * ux + uy * uy)
  if size == 0 then return best end
  ux, uy = ux / size, uy / size
  local low, high = math.huge, -math.huge
  local width = 2 * Tolerance(w, h, radius)
  for _, p in ipairs(spawns) do
    local across = p.y * h * ux - p.x * w * uy
    low, high = min(low, across), max(high, across)
    if high - low > width then return best end
  end
  local center = (low + high) / 2
  local first, last = math.huge, -math.huge
  local left, right = math.huge, -math.huge
  for _, p in ipairs(spawns) do
    local x, y = p.x * w, p.y * h
    local along, offset = x * ux + y * uy, y * ux - x * uy - center
    local reach = sqrt(max(0, radius * radius - offset * offset))
    first, last = min(first, along + reach), max(last, along - reach)
    left, right = min(left, along), max(right, along)
  end
  if left == right then return best end
  -- Overlapping circles still need two distinct, editable endpoints.
  if first >= last then
    local middle, half = (first + last) / 2, min(0.5, (right - left) / 4)
    first, last = middle - half, middle + half
  end
  if best and last - first >= Distance(best[1], best[2], w, h) then return best end
  local start = spawns[1]
  if start.x * w * ux + start.y * h * uy > (first + last) / 2 then first, last = last, first end
  local ax, ay = (first * ux - center * uy) / w, (first * uy + center * ux) / h
  local bx, by = (last * ux - center * uy) / w, (last * uy + center * ux) / h
  if min(ax, ay, bx, by) < 0 or max(ax, ay, bx, by) > 1 then return best end
  if ax == bx and ay == by then return best end
  best = best or {{map = start.map}, {map = start.map}}
  best[1].x, best[1].y = ax, ay
  best[2].x, best[2].y = bx, by
  return best
end

-- Pull each turn toward the chord between its neighbors. Keep it inside
-- its own spawn's circle until we know which turns can be removed.
local function Pull(spawns, anchors, points, w, h, radius, barriers)
  local n = #points
  for pass = 1, 5 do
    for i, p in ipairs(spawns) do
      local a, b = points[i - 1] or points[n], points[i + 1] or points[1]
      local x, y = p.x * w, p.y * h
      local dx, dy = Offset(x, y, a.x * w, a.y * h, b.x * w, b.y * h)
      local squared = dx * dx + dy * dy
      local scale = squared > radius * radius and radius / sqrt(squared) or 1
      local turn, anchor = points[i], anchors[i]
      turn.x, turn.y = (x - dx * scale) / w, (y - dy * scale) / h
      -- Both ends are in range of the actual node. Stop at the near edge
      -- of a painted region rather than losing the turn inside it.
      if barriers and not R.ClearSegment(barriers, anchor, turn) then
        local vx, vy = turn.x - anchor.x, turn.y - anchor.y
        local low, high = 0, 1
        for step = 1, 8 do
          local t = (low + high) / 2
          turn.x, turn.y = anchor.x + vx * t, anchor.y + vy * t
          if R.ClearSegment(barriers, anchor, turn) then low = t else high = t end
        end
        turn.x, turn.y = anchor.x + vx * low, anchor.y + vy * low
      end
    end
  end
end

local function CanJoin(spawns, points, i, j, w, h, limit)
  local a, b = points[i], points[j]
  local ax, ay, bx, by = a.x * w, a.y * h, b.x * w, b.y * h
  local n = #spawns
  -- Check every original spawn between the stops, even across the end of the loop.
  if j <= i then j = j + n end
  for k = i + 1, j - 1 do
    local p = spawns[k > n and k - n or k]
    local dx, dy = Offset(p.x * w, p.y * h, ax, ay, bx, by)
    if dx * dx + dy * dy > limit then return false end
  end
  return true
end

-- Keep the original indices in a ring. A nil link marks a removed turn.
local function Simplify(spawns, points, w, h, limit, barriers)
  local following, n = {}, #points
  for i = 1, n do following[i] = i % n + 1 end
  for pass = 1, 12 do
    local before = n
    for i = 1, #points do
      if n <= 2 then break end
      local turn = following[i]
      local after = turn and following[turn]
      if after and CanJoin(spawns, points, i, after, w, h, limit)
          and (not barriers or R.ClearSegment(barriers, points[i], points[after])) then
        following[i], following[turn] = after, nil
        n = n - 1
      end
    end
    if n == before or n <= 2 then break end
  end
  local kept = 0
  for i = 1, #points do
    if following[i] then
      kept = kept + 1
      points[kept] = points[i]
    end
  end
  for i = #points, kept + 1, -1 do points[i] = nil end
end

-- A clear site's coordinate can touch a neighbouring blocked cell after rounding.
local function SafeCoveragePoint(site, w, h, radius, route)
  local point = {map = site.map, x = site.x, y = site.y}
  local zone = route and R.ZoneBlocks(route.map)
  local own = route and route.blocked
  if not route or R.ClearSegment(route, site, site) then return point end
  local left = max(0, floor((site.x - radius / w) * GRID_W))
  local right = min(GRID_W - 1, floor((site.x + radius / w) * GRID_W))
  local top = max(0, floor((site.y - radius / h) * GRID_H))
  local bottom = min(GRID_H - 1, floor((site.y + radius / h) * GRID_H))
  local limit, best = Tolerance(w, h, radius) ^ 2, math.huge
  local epsilon = 0.000002
  for row = top, bottom do
    for col = left, right do
      local key = row * GRID_W + col + 1
      if not (zone and zone[key] or own and own[key]) then
        local x = max(col / GRID_W + epsilon, min((col + 1) / GRID_W - epsilon, site.x))
        local y = max(row / GRID_H + epsilon, min((row + 1) / GRID_H - epsilon, site.y))
        local dx, dy = (x - site.x) * w, (y - site.y) * h
        local distance = dx * dx + dy * dy
        if distance <= limit and distance < best then point.x, point.y, best = x, y, distance end
      end
    end
  end
  if best == math.huge then return nil end
  return point
end

local function Masked(zone, own, key)
  return zone and zone[key] or own and own[key]
end

local function AddCell(labels, queue, zone, own, component, key)
  if not labels[key] and not Masked(zone, own, key) then
    labels[key] = component
    queue[#queue + 1] = key
  end
end

local function Components(route)
  local zone, own = R.ZoneBlocks(route.map), route.blocked
  local labels, sizes, queue = {}, {}, {}
  local component, total = 0, GRID_W * GRID_H
  for seed = 1, total do
    if not labels[seed] and not Masked(zone, own, seed) then
      component = component + 1
      labels[seed], queue[1] = component, seed
      local first = 1
      while first <= #queue do
        local key = queue[first]
        first = first + 1
        local x, y = (key - 1) % GRID_W, floor((key - 1) / GRID_W)
        if x > 0 then AddCell(labels, queue, zone, own, component, key - 1) end
        if x < GRID_W - 1 then AddCell(labels, queue, zone, own, component, key + 1) end
        if y > 0 then AddCell(labels, queue, zone, own, component, key - GRID_W) end
        if y < GRID_H - 1 then AddCell(labels, queue, zone, own, component, key + GRID_W) end
      end
      sizes[component] = #queue
      for i = #queue, 1, -1 do queue[i] = nil end
    end
  end
  return labels, sizes
end

local function ComponentChoices(site, w, h, radius, labels, route)
  local left = max(0, floor((site.x - radius / w) * GRID_W))
  local right = min(GRID_W - 1, floor((site.x + radius / w) * GRID_W))
  local top = max(0, floor((site.y - radius / h) * GRID_H))
  local bottom = min(GRID_H - 1, floor((site.y + radius / h) * GRID_H))
  local limit, best, result = Tolerance(w, h, radius) ^ 2, {}, {}
  -- A coordinate on a grid line is still an Exact stop when the adjoining
  -- cells are clear. Only nudge sites that actually touch a barrier.
  if R.ClearSegment(route, site, site) then
    local col = min(GRID_W - 1, floor(site.x * GRID_W))
    local row = min(GRID_H - 1, floor(site.y * GRID_H))
    local component = labels[row * GRID_W + col + 1]
    best[component], result[component] = 0, {map = site.map, x = site.x, y = site.y}
    if radius == 0 then return result end
  end
  local epsilon = 0.000002
  for row = top, bottom do
    for col = left, right do
      local key = row * GRID_W + col + 1
      local component = labels[key]
      if component then
        local x = max(col / GRID_W + epsilon, min((col + 1) / GRID_W - epsilon, site.x))
        local y = max(row / GRID_H + epsilon, min((row + 1) / GRID_H - epsilon, site.y))
        local dx, dy = (x - site.x) * w, (y - site.y) * h
        local distance = dx * dx + dy * dy
        if distance <= limit and distance < (best[component] or math.huge) then
          best[component] = distance
          result[component] = {map = site.map, x = x, y = y}
        end
      end
    end
  end
  return result
end

-- Keep the original indices for saved routes. Painted sites are never targets,
-- even when a nearby leg would detect them. Erasing the mask restores them.
local function Targets(spawns, route, ignored)
  local skip, active, indexes, blocked
  if ignored and #ignored > 0 then
    skip = {}
    for _, i in ipairs(ignored) do skip[i] = true end
  end
  if not skip and not route.blocked and not R.ZoneBlocks(route.map) then return spawns end
  active, indexes, blocked = {}, {}, 0
  for i, site in ipairs(spawns) do
    if R.BlockedSite(route, site) then blocked = blocked + 1
    elseif not (skip and skip[i]) then
      active[#active + 1], indexes[#indexes + 1] = site, i
    end
  end
  return active, indexes, blocked
end

-- Pick the walkable component that can cover the most sites. Other components
-- are optional only when the user explicitly enables ignore-unreachable.
function R.SelectCoverageSpawns(spawns, w, h, radius, route, ignore)
  local zone, own = route and R.ZoneBlocks(route.map), route and route.blocked
  if not (zone and next(zone) or own and next(own)) then
    return {active = spawns, anchors = Copy(spawns)}
  end
  local targets, original = Targets(spawns, route)
  if #targets == 0 then return nil, "All known locations are inside blocked areas. Erase some blocks to plan a path." end
  if not w then return nil, "Map scale unavailable; cannot plan around blocked areas." end
  if not ignore then
    local anchors = {}
    for i, site in ipairs(targets) do
      local point = SafeCoveragePoint(site, w, h, radius, route)
      if not point then return nil, "No clear route can reach every location within this detection range." end
      anchors[i] = point
    end
    return {active = targets, anchors = anchors, indexes = original}
  end

  local labels, sizes = Components(route)
  local counts, choices, bestComponent, bestCount, bestSize = {}, {}, nil, 0, 0
  for i, site in ipairs(targets) do
    choices[i] = ComponentChoices(site, w, h, radius, labels, route)
    for component in pairs(choices[i]) do counts[component] = (counts[component] or 0) + 1 end
  end
  for component, count in pairs(counts) do
    if count > bestCount or count == bestCount and sizes[component] > bestSize then
      bestComponent, bestCount, bestSize = component, count, sizes[component]
    end
  end
  if not bestComponent then return nil, "No known location is reachable outside the blocked areas." end
  local active, anchors, indexes, ignored = {}, {}, {}, {}
  for i, site in ipairs(targets) do
    local point = choices[i][bestComponent]
    if point then
      active[#active + 1], anchors[#anchors + 1], indexes[#indexes + 1] = site, point, original[i]
    else
      ignored[#ignored + 1] = original[i]
    end
  end
  return {active = active, anchors = anchors, indexes = indexes, ignored = ignored,
    component = bestComponent, labels = labels}
end

function R.CoverageLocations(route, override)
  local spawns = route.spawns
  if not spawns then return nil end
  local ignored = override == nil and route.ignoredSpawns or override
  return Targets(spawns, route, ignored)
end

function R.OptimizeCoverage(spawns, w, h, radius, route, ignore)
  local selection, problem = R.SelectCoverageSpawns(spawns, w, h, radius, route, ignore)
  if not selection then return nil, problem end
  local active, n = selection.active, #selection.active
  if n < 2 or radius <= 0 then return R.OrderLoop(selection.anchors, w, h), nil, selection end

  local zone, own = route and R.ZoneBlocks(route.map), route and route.blocked
  local barriers = (zone and next(zone) or own and next(own)) and route
  -- A corridor needs no loop search. Test it first, using all active nodes.
  local a, b = active[1], active[n]
  local points = Straight(active, w, h, radius, (b.x - a.x) * w, (b.y - a.y) * h)
  if n > 2 then
    local ux, uy = Heading(active, w, h)
    points = Straight(active, w, h, radius, ux, uy, points)
    points = Straight(active, w, h, radius, 1, 0, points)
    points = Straight(active, w, h, radius, 0, 1, points)
  end
  if points and (not barriers or R.ClearSegment(barriers, points[1], points[2])) then
    return points, nil, selection
  end

  local anchors = R.OrderLoop(selection.anchors, w, h)
  -- Measure from the resource, even if its anchor is in a different component.
  local targets = anchors
  if barriers then
    local sites = {}
    for i, anchor in ipairs(selection.anchors) do sites[anchor] = active[i] end
    targets = {}
    for i, anchor in ipairs(anchors) do targets[i] = sites[anchor] end
  end
  points = Copy(anchors)
  Pull(targets, anchors, points, w, h, radius, barriers)
  Simplify(targets, points, w, h, Tolerance(w, h, radius) ^ 2, barriers)
  points = R.UncrossLoop(points, barriers)
  local count, length = R.MeasureCoverage(active, points, w, h, radius)
  if count < n or length <= 0 then
    -- A removed turn may have relied on an edge that was later uncrossed.
    -- Keep the shifted turns in this case, not the original resource sites.
    points = Copy(anchors)
    Pull(targets, anchors, points, w, h, radius, barriers)
    points = R.UncrossLoop(points, barriers)
  end
  return points, nil, selection
end
