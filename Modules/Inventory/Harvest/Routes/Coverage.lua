-- Shorten paths without moving the resource sites or copying their tags onto waypoints.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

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
local function LegCount(n)
  if n == 2 then return 1 end
  return n
end

-- Allow for rounding when converting a point on the boundary back to map units.
local function Tolerance(w, h, radius)
  return radius + max(w, h) * 1e-12
end

function R.MeasureCoverage(spawns, points, w, h, radius, flags)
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
  for i = 1, LegCount(#points) do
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
local function Pull(spawns, points, w, h, radius)
  local n = #points
  for pass = 1, 5 do
    for i, p in ipairs(spawns) do
      local a, b = points[i - 1] or points[n], points[i + 1] or points[1]
      local x, y = p.x * w, p.y * h
      local dx, dy = Offset(x, y, a.x * w, a.y * h, b.x * w, b.y * h)
      local squared = dx * dx + dy * dy
      local scale = squared > radius * radius and radius / sqrt(squared) or 1
      points[i].x, points[i].y = (x - dx * scale) / w, (y - dy * scale) / h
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
local function Simplify(spawns, points, w, h, limit)
  local following, n = {}, #points
  for i = 1, n do following[i] = i % n + 1 end
  for pass = 1, 12 do
    local before = n
    for i = 1, #points do
      if n <= 2 then break end
      local turn = following[i]
      local after = turn and following[turn]
      if after and CanJoin(spawns, points, i, after, w, h, limit) then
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

function R.OptimizeCoverage(spawns, w, h, radius)
  local n = #spawns
  if n < 2 or radius <= 0 then return Copy(spawns) end
  local exact = 0
  for i = 1, LegCount(n) do
    exact = exact + Distance(spawns[i], spawns[i + 1] or spawns[1], w, h)
  end
  local a, b = spawns[1], spawns[n]
  local points = Straight(spawns, w, h, radius, (b.x - a.x) * w, (b.y - a.y) * h)
  if n > 2 then
    local ux, uy = Heading(spawns, w, h)
    points = Straight(spawns, w, h, radius, ux, uy, points)
    points = Straight(spawns, w, h, radius, 1, 0, points)
    points = Straight(spawns, w, h, radius, 0, 1, points)
  end
  if not points then
    points = Copy(spawns)
    Pull(spawns, points, w, h, radius)
    Simplify(spawns, points, w, h, Tolerance(w, h, radius) ^ 2)
  end
  local count, length = R.MeasureCoverage(spawns, points, w, h, radius)
  if count < n or length <= 0 or length > exact then return Copy(spawns) end
  return points
end
