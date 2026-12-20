-- Merge repeated herb stops and order them before applying detection shortcuts.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes

local radius = 15
local floor, min, sqrt = math.floor, math.min, math.sqrt

local function NewZone(map)
  local width, height = H.MapYards(map)
  -- Estimate a 3:2 outdoor zone when the client has no yard scale.
  if not width then width, height = 4500, 3000 end
  return {width = width, height = height, stride = floor(width / radius) + 3,
    stops = {}, cells = {}, next = {}}
end

local function DistanceSquared(zone, a, b)
  local dx, dy = (a.x - b.x) * zone.width, (a.y - b.y) * zone.height
  return dx * dx + dy * dy
end

-- Keep the first pickup at each stop. Only the same cell and its eight
-- neighbors can hold a stop within the merge radius.
local function FindStop(zone, route, p)
  local col, row = floor(p.x * zone.width / radius), floor(p.y * zone.height / radius)
  local key = row * zone.stride + col
  for y = key - zone.stride, key + zone.stride, zone.stride do
    for x = y - 1, y + 1 do
      local other = zone.cells[x]
      while other do
        if DistanceSquared(zone, p, route[other]) <= radius * radius then return other end
        other = zone.next[other]
      end
    end
  end
  return nil, key
end

local function AddStop(zone, route, index)
  local stop, key = FindStop(zone, route, route[index])
  if stop then return false, stop end
  if zone.cells[key] then zone.next[index] = zone.cells[key] end
  zone.cells[key] = index
  zone.stops[#zone.stops + 1] = index
  return true, index
end

R.NewZone, R.AddStop = NewZone, AddStop

function R.SpawnLookup(map, points)
  local zone = NewZone(map)
  for i = 1, #points do AddStop(zone, points, i) end
  return function(point) return (FindStop(zone, points, point)) end
end

local function Length(zone, route, stops)
  local total, last = 0, route[stops[#stops]]
  for _, index in ipairs(stops) do
    local p = route[index]
    total = total + sqrt(DistanceSquared(zone, last, p))
    last = p
  end
  return total
end

local function Nearest(zone, route, window)
  local stops = {}
  for i, index in ipairs(zone.stops) do stops[i] = index end
  local n = #stops
  for i = 2, n - 1 do
    local a = route[stops[i - 1]]
    local best, distance = i, DistanceSquared(zone, a, route[stops[i]])
    for j = i + 1, min(n, i + window) do
      local d = DistanceSquared(zone, a, route[stops[j]])
      if d < distance then best, distance = j, d end
    end
    stops[i], stops[best] = stops[best], stops[i]
  end
  return stops
end

-- Replace edges AB and CD with AC and BD by reversing the section B..C.
-- Pick at most one reversal per starting edge, including D at the first stop.
local function Improve(zone, route, stops, window)
  local n = #stops
  for pass = 1, min(3, math.ceil(window / n)) do
    local changed = false
    for i = 1, n - 2 do
      local a, b = route[stops[i]], route[stops[i + 1]]
      local ab = sqrt(DistanceSquared(zone, a, b))
      local best, saving = nil, 0
      -- The closing edge shares a stop with the first edge, so don't pair them.
      local last = i == 1 and n - 1 or n
      for j = i + 2, min(i + window, last) do
        local c, d = route[stops[j]], route[stops[j + 1] or stops[1]]
        local gain = ab + sqrt(DistanceSquared(zone, c, d))
          - sqrt(DistanceSquared(zone, a, c)) - sqrt(DistanceSquared(zone, b, d))
        if gain > saving then best, saving = j, gain end
      end
      if best then
        local left, right = i + 1, best
        while left < right do
          stops[left], stops[right] = stops[right], stops[left]
          left, right = left + 1, right - 1
        end
        changed = true
      end
    end
    if not changed then break end
  end
end

local function Optimize(zone, route, window)
  local stops = zone.stops
  if #stops < 4 then return stops end
  local candidate = Nearest(zone, route, window * 2)
  Improve(zone, route, candidate, window)
  if Length(zone, route, candidate) < Length(zone, route, stops) then return candidate end
  return stops
end

-- Use today's quote when available. A missing price isn't a worthless herb.
local function AddValue(stats, stop, e, newCast)
  local price = stats.prices[e.id]
  if price == nil then
    price = H.Price(e.id)
    stats.prices[e.id] = price
  end
  local s = stats[stop]
  if not s then
    s = {casts = 0, passes = 0, hits = 0}
    stats[stop] = s
  end
  if newCast then s.casts = s.casts + 1 end
  if not price and not e.vendorOnly then price = e.price end
  if price then s.value = (s.value or 0) + price * e.count end
end

local function AddSamples(zone, points, stats, sites, map, herbs)
  for _, pass in ipairs(sites) do
    if pass.map == map and (not herbs or herbs[pass.id]) then
      local sampled, successes = H.Insights.SampledVisits(pass)
      local s = sampled > 0 and stats[FindStop(zone, points, pass)]
      if s then
        s.passes = s.passes + sampled
        s.hits = s.hits + successes
      end
    end
  end
end

local function Adapt(zone, points, stats, map, selected, herbs)
  for _, log in ipairs(H.module.sessions) do
    if (not selected or selected[log]) and log.sites then
      AddSamples(zone, points, stats, log.sites, map, herbs)
    end
  end
  local stops, total, priced = zone.stops, 0, 0
  for _, index in ipairs(stops) do
    local s = stats[index]
    if s and s.value then
      s.value = s.value / s.casts
      total, priced = total + s.value, priced + 1
    end
  end
  -- Give equal weight to the chance of gathering and the expected value
  -- per pass. Keep new stops until we have at least five observations.
  local best, second, bestScore, secondScore = nil, nil, -1, -1
  for _, index in ipairs(stops) do
    local s, score = stats[index], 0.5
    if s and s.passes >= 5 then
      local rate = s.hits / s.passes
      -- Treat an unpriced stop as average, not as a zero-value stop.
      local relative = s.value and s.value * priced / total or 1
      score = rate * (1 + relative) / 2
      s.skip = rate <= 0.25 and score <= 0.25
    end
    -- Keep at least two stops. Earlier stops win ties.
    if score > bestScore then
      second, secondScore = best, bestScore
      best, bestScore = index, score
    elseif score > secondScore then
      second, secondScore = index, score
    end
  end
  local n = 0
  for _, index in ipairs(stops) do
    local s = stats[index]
    if index == best or index == second or not s or not s.skip then
      n = n + 1
      stops[n] = index
    end
  end
  for i = #stops, n + 1, -1 do stops[i] = nil end
  return best
end

-- Count one visit per gathering cast, even if it yielded several matching stacks.
local function Collect(map, selected, herbs, minVisits, existing, adaptive, context, logSet)
  local zone = NewZone(map)
  local points, visits, lastVisit = {}, {}, {}
  local stats = adaptive and {prices = {}}
  -- Saved stops already qualified. Their original recordings may have expired.
  if existing then
    for _, p in ipairs(existing) do
      if not R.IsExcluded(context, p) then
        local i = #points + 1
        points[i], visits[i] = p, minVisits
        AddStop(zone, points, i)
      end
    end
  end
  local contributions = logSet and {}
  R.EachHerb(map, selected, function(e, p, log, cast)
    if (herbs and not herbs[e.id]) or R.IsExcluded(context, p) then return end
    local index = #points + 1
    points[index] = p
    local added, stop = AddStop(zone, points, index)
    if not added then points[index] = nil end
    local newCast = cast ~= lastVisit[stop]
    if stats then AddValue(stats, stop, e, newCast) end
    if newCast then
      visits[stop] = (visits[stop] or 0) + 1
      lastVisit[stop] = cast
    end
    if contributions then
      contributions[stop] = contributions[stop] or {}
      contributions[stop][log] = true
    end
  end)
  local stops = zone.stops
  local n = 0
  for _, index in ipairs(stops) do
    if visits[index] >= minVisits then
      n = n + 1
      stops[n] = index
      if contributions then
        for log in pairs(contributions[index]) do logSet[log] = true end
      end
    end
  end
  for i = #stops, n + 1, -1 do stops[i] = nil end
  return zone, points, stats
end

function R.CountStops(map, selected, herbs, minVisits, context, logSet)
  local zone = Collect(map, selected, herbs, minVisits, nil, false, context, logSet)
  return #zone.stops
end

function H.MergeHerbStops(map, selected, herbs, minVisits, existing, adaptive, context)
  local zone, points, stats = Collect(map, selected, herbs, minVisits, existing, adaptive, context)
  local stops = zone.stops
  if #stops < 2 then return end
  local first = stats and Adapt(zone, points, stats, map, selected, herbs)
  local n = #stops
  local ordered = Optimize(zone, points, math.max(3, floor(32768 / n)))
  local result, offset = {}, 0
  if first then
    while ordered[offset + 1] ~= first do offset = offset + 1 end
  end
  for i = 1, n do
    local p = points[ordered[(i + offset - 1) % n + 1]]
    result[i] = {map = map, x = p.x, y = p.y}
  end
  return result
end

function H.BuildHerbLoops(log)
  local loops = {}
  if not log or not log.route or not log.pickups then return loops end
  local route, zones, count = log.route, {}, 0
  for _, entry in ipairs(log.pickups) do
    local p = entry.gathered and route[entry.point]
    if p and type(p.map) == "number" then
      local zone = zones[p.map]
      if not zone then
        zone = NewZone(p.map)
        zones[p.map] = zone
      end
      if AddStop(zone, route, entry.point) then count = count + 1 end
    end
  end
  if count < 2 then return loops end

  -- Share the search budget across maps. On long routes, shorten the search
  -- window rather than dropping stops or building a matrix of distances.
  local window = math.max(3, floor(32768 / count))
  for map, zone in pairs(zones) do
    local stops = Optimize(zone, route, window)
    if #stops >= 2 then loops[map] = stops end
  end
  return loops
end
