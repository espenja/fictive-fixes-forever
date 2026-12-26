-- Cluster route stops, not physical visits, before applying detection shortcuts.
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
local function FindStop(zone, route, p, profession)
  local col, row = floor(p.x * zone.width / radius), floor(p.y * zone.height / radius)
  local key = row * zone.stride + col
  for y = key - zone.stride, key + zone.stride, zone.stride do
    for x = y - 1, y + 1 do
      local other = zone.cells[x]
      while other do
        local candidate = route[other]
        if (not profession or candidate.profession == "both" or (candidate.profession or "herbs") == profession)
            and DistanceSquared(zone, p, candidate) <= radius * radius then return other end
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
  for i, p in ipairs(points) do
    local key = floor(p.y * zone.height / radius) * zone.stride + floor(p.x * zone.width / radius)
    zone.next[i], zone.cells[key] = zone.cells[key], i
  end
  return function(point, profession) return (FindStop(zone, points, point, profession)) end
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

-- Use today's quote when available. A missing price isn't a worthless yield.
local function AddValue(stats, stop, e, newVisit)
  local price = stats.prices[e.id]
  if price == nil then
    price = H.Price(e.id)
    stats.prices[e.id] = price
  end
  local s = stats[stop]
  if not s then
    s = {visits = 0, passes = 0, hits = 0}
    stats[stop] = s
  end
  if newVisit then s.visits = s.visits + 1 end
  if not price and not e.vendorOnly then price = e.price end
  if price then s.value = (s.value or 0) + price * e.count end
end

local function MatchesYield(pass, herbs)
  if not herbs or herbs[pass.id] then return true end
  if pass.ids then
    for id in pairs(pass.ids) do if herbs[id] then return true end end
  end
end

local function AddSamples(zone, points, stats, sites, map, herbs, kinds)
  for _, pass in ipairs(sites) do
    if pass.map == map and MatchesYield(pass, herbs) then
      local sampled, successes = H.Insights.SampledVisits(pass)
      local index = sampled > 0 and FindStop(zone, points, pass)
      local s = stats[index]
      if s and (kinds[index] == "both" or kinds[index] == (pass.profession or "herbs")) then
        s.passes = s.passes + sampled
        s.hits = s.hits + successes
      end
    end
  end
end

local function Adapt(zone, points, stats, map, selected, herbs, kinds)
  for _, log in ipairs(H.module.sessions) do
    if (not selected or selected[log]) and log.sites then
      AddSamples(zone, points, stats, log.sites, map, herbs, kinds)
    end
  end
  local stops, total, priced = zone.stops, 0, 0
  for _, index in ipairs(stops) do
    local s = stats[index]
    if s and s.value then
      s.value = s.value / s.visits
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

local function Mark(kinds, stop, profession)
  local previous = kinds[stop]
  kinds[stop] = previous and previous ~= profession and "both" or profession
end

-- A saved site proves a location and profession, not another visit or a specific yield.
local function AddRouteSites(map, context, profession, zone, points, kinds, contributions, check)
  for _, route in ipairs(R.items) do
    if check then check() end
    if route.map == map and not route.trashed then
      local sites = H.Storage.Rows(route, route.recorded and "trailSites" or "spawns", check)
      if sites then
        for _, p in ipairs(sites) do
          if check then check() end
          local kind = p.profession or route.profession or "herbs"
          if (profession == "both" or kind == "both" or profession == kind) and not R.IsExcluded(context, p) then
            local index = #points + 1
            points[index] = p
            local added, stop = AddStop(zone, points, index)
            if not added then points[index] = nil end
            if kinds then Mark(kinds, stop, profession == "both" and kind or profession) end
            if contributions and added then contributions[stop] = {} end
          end
        end
      end
    end
  end
end

-- Count one visit even when several casts and stacks match the filter.
local function Collect(map, selected, herbs, minVisits, existing, adaptive, context, logSet, profession, cache, check)
  local zone = NewZone(map)
  local points, visits, lastVisit = {}, {}, nil
  local kinds = not cache and {}
  local stats = adaptive and {prices = {}}
  -- Saved stops already qualified. Their original recordings may have expired.
  if existing then
    for _, p in ipairs(existing) do
      if not R.IsExcluded(context, p) then
        local i = #points + 1
        points[i], visits[i] = p, minVisits
        local _, stop = AddStop(zone, points, i)
        Mark(kinds, stop, p.profession or "herbs")
      end
    end
  end
  local contributions = logSet and {}
  local function Include(p, log, visit, e)
    local index = #points + 1
    points[index] = p
    local added, stop = AddStop(zone, points, index)
    if not added then points[index] = nil end
    if kinds then Mark(kinds, stop, H.Origin(e, log)) end
    if not log.imported then
      local newVisit = visit ~= lastVisit
      if stats then AddValue(stats, stop, e, newVisit) end
      if newVisit then visits[stop] = (visits[stop] or 0) + 1 end
      lastVisit = visit
    end
    if contributions then
      contributions[stop] = contributions[stop] or {}
      contributions[stop][log] = true
    end
  end
  if cache then
    local perf = addonTable.Perf
    if perf then perf:Count("Harvest.RouteFilterIndex") end
    for i = 1, #cache, 4 do
      if check then check() end
      if not herbs or herbs[cache[i]] then Include(cache[i+1], cache[i+2], cache[i+3]) end
    end
  else
    local _, err = R.EachHerb(map, selected, function(e, p, log, visit)
      if (not herbs or herbs[e.id]) and not R.IsExcluded(context, p) then Include(p, log, visit, e) end
    end, profession, check)
    if err then return nil, err end
  end
  if context and context.base and not selected and not herbs then
    AddRouteSites(map, context, profession, zone, points, kinds, contributions, check)
  end
  if cache then
    cache.visits, cache.contributions = visits, contributions
    return zone
  end
  local stops = zone.stops
  local n = 0
  for _, index in ipairs(stops) do
    if check then check() end
    -- Imported sites can seed a route but never count as repeat visits.
    if (visits[index] or 1) >= minVisits then
      n = n + 1
      stops[n] = index
      if contributions then
        for log in pairs(contributions[index]) do logSet[log] = true end
      end
    end
  end
  for i = #stops, n + 1, -1 do stops[i] = nil end
  return zone, points, stats, kinds
end

local function SameFilter(a, b)
  if not a or not b then return a == b end
  for id in pairs(a) do if not b[id] then return false end end
  for id in pairs(b) do if not a[id] then return false end end
  return true
end

function R.CountStops(map, selected, herbs, minVisits, context, logSet, profession, cache, check)
  if not cache then
    local zone, err = Collect(map, selected, herbs, minVisits, nil, false, context, logSet, R.Profession(context, profession), nil, check)
    if not zone then return nil, err end
    return #zone.stops
  end
  -- Changing the minimum only filters the existing groups. A different set of
  -- yields can move the first point in each group, so rebuild those groups.
  if not cache.visits or not SameFilter(cache.herbs, herbs) then
    Collect(map, selected, herbs, minVisits, nil, false, context, logSet, profession, cache, check)
    cache.herbs = herbs and {}
    if herbs then for id in pairs(herbs) do cache.herbs[id] = true end end
  end
  local count = 0
  for stop, logs in ipairs(cache.contributions) do
    if check then check() end
    if (cache.visits[stop] or 1) >= minVisits then
      count = count + 1
      for log in pairs(logs) do logSet[log] = true end
    end
  end
  return count
end

function H.MergeHerbStops(map, selected, herbs, minVisits, existing, adaptive, context, profession)
  profession = R.Profession(context, profession)
  local zone, points, stats, kinds = Collect(map, selected, herbs, minVisits, existing, adaptive, context, nil, profession)
  if not zone then return nil, points end
  local stops = zone.stops
  if #stops < 2 then return end
  local first = stats and Adapt(zone, points, stats, map, selected, herbs, kinds)
  local n = #stops
  local ordered = Optimize(zone, points, math.max(3, floor(32768 / n)))
  local result, offset = {}, 0
  if first then
    while ordered[offset + 1] ~= first do offset = offset + 1 end
  end
  for i = 1, n do
    local index = ordered[(i + offset - 1) % n + 1]
    local p = points[index]
    result[i] = {map = map, x = p.x, y = p.y, profession = kinds[index]}
  end
  return result
end

function R.TrailSites(log, map)
  local zone, sites = NewZone(map), {}
  R.WalkGathered(log, map, function(e, p)
    local index = #sites + 1
    sites[index] = p
    local added, stop = AddStop(zone, sites, index)
    local profession = H.Origin(e, log)
    if added then
      sites[index] = {map = map, x = p.x, y = p.y, profession = profession}
    else
      sites[index] = nil
      if sites[stop].profession ~= profession then sites[stop].profession = "both" end
    end
  end)
  if sites[1] then return sites end
end

function H.BuildHerbLoops(log, mode)
  local loops = {}
  if not log or not log.route or not log.pickups then return loops end
  local route, zones, count = log.route, {}, 0
  local last, stop, zone
  R.WalkGathered(log, nil, function(entry, _, _, visit)
    local p = route[entry.point]
    if p and type(p.map) == "number" then
      if not entry.visit or last ~= visit then
        zone = zones[p.map]
        if not zone then
          zone = NewZone(p.map)
          zone.kinds = {}
          zones[p.map] = zone
        end
        local added
        added, stop = AddStop(zone, route, entry.point)
        if added then count = count + 1 end
        last = visit
      end
      Mark(zone.kinds, stop, H.Origin(entry, log))
    end
  end, R.Profession(nil, mode))
  if count < 2 then return loops end

  -- Share the search budget across maps. On long routes, shorten the search
  -- window rather than dropping stops or building a matrix of distances.
  local window = math.max(3, floor(32768 / count))
  for map, zone in pairs(zones) do
    local stops = Optimize(zone, route, window)
    if #stops >= 2 then
      stops.professions = zone.kinds
      loops[map] = stops
    end
  end
  return loops
end
