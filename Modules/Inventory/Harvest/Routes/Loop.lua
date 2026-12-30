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

local function Reverse(points, left, right)
  while left < right do
    points[left], points[right] = points[right], points[left]
    left, right = left + 1, right - 1
  end
end

-- Sorting around the center gives a simple loop even when the database
-- contains interleaved trips. Keep the preferred starting location.
local function Circular(points)
  local n, x, y = #points, 0, 0
  for _, p in ipairs(points) do x, y = x + p.x, y + p.y end
  x, y = x / n, y / n
  local ring, angle = {}, {}
  for i, p in ipairs(points) do
    ring[i], angle[p] = p, math.atan2(p.y - y, p.x - x)
  end
  table.sort(ring, function(a, b)
    if angle[a] ~= angle[b] then return angle[a] < angle[b] end
    return (a.x - x)^2 + (a.y - y)^2 < (b.x - x)^2 + (b.y - y)^2
  end)
  local first = 1
  while ring[first] ~= points[1] do first = first + 1 end
  if first > 1 then
    Reverse(ring, 1, first - 1)
    Reverse(ring, first, n)
    Reverse(ring, 1, n)
  end
  return ring
end

local function Side(a, b, p)
  return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
end

-- Check distant edges too, including the closing leg. Sweep from left to
-- right and skip edges changed by a reversal until the next pass.
local function Uncross(points, barriers)
  local n, edges, left, stale = #points, {}, {}, {}
  local function Earlier(i, j) return left[i] < left[j] end
  local budget = math.max(32768, n * 96)
  for pass = 1, 12 do
    for i, p in ipairs(points) do
      edges[i], left[i], stale[i] = i, min(p.x, (points[i + 1] or points[1]).x), false
    end
    table.sort(edges, Earlier)
    local changed = false
    for k, i in ipairs(edges) do
      if not stale[i] then
        local a, b = points[i], points[i + 1] or points[1]
        local right = math.max(a.x, b.x)
        for l = k + 1, n do
          local j = edges[l]
          if left[j] >= right then break end
          budget = budget - 1
          if budget < 0 then return false end
          if not stale[j] then
            local c, d = points[j], points[j + 1] or points[1]
            if Side(a, b, c) * Side(a, b, d) < 0 and Side(c, d, a) * Side(c, d, b) < 0
                and (not barriers or R.ClearSegment(barriers, a, c) and R.ClearSegment(barriers, b, d)) then
              local lo, hi = min(i, j), math.max(i, j)
              Reverse(points, lo + 1, hi)
              for m = lo, hi do stale[m] = true end
              changed = true
              break
            end
          end
        end
      end
    end
    if not changed then return true end
  end
  return false
end

-- Start with nearby stops, then shorten pairs of edges. Search a smaller
-- neighborhood on long routes instead of building a matrix of distances.
function R.OrderLoop(points, width, height)
  local n = #points
  if n < 4 then return points end
  local ring, candidate = Circular(points), {}
  width, height = width or 3, height or 2
  local window = math.max(8, floor(32768 / n))
  local function Squared(a, b)
    local dx, dy = (a.x - b.x) * width, (a.y - b.y) * height
    return dx * dx + dy * dy
  end
  local function Length(path)
    local total, last = 0, path[n]
    for _, p in ipairs(path) do total, last = total + sqrt(Squared(last, p)), p end
    return total
  end
  for i, p in ipairs(ring) do candidate[i] = p end
  for i = 2, n - 1 do
    local a = candidate[i - 1]
    local best, distance = i, Squared(a, candidate[i])
    for j = i + 1, min(n, i + window * 2) do
      local d = Squared(a, candidate[j])
      if d < distance then best, distance = j, d end
    end
    candidate[i], candidate[best] = candidate[best], candidate[i]
  end
  if Length(points) < Length(candidate) then
    for i, p in ipairs(points) do candidate[i] = p end
  end
  for pass = 1, 4 do
    local changed = false
    for i = 1, n - 2 do
      local a, b = candidate[i], candidate[i + 1]
      local ab, best, saving = sqrt(Squared(a, b)), nil, 1e-10
      for j = i + 2, min(i + window, i == 1 and n - 1 or n) do
        local c, d = candidate[j], candidate[j + 1] or candidate[1]
        local gain = ab + sqrt(Squared(c, d)) - sqrt(Squared(a, c)) - sqrt(Squared(b, d))
        if gain > saving then best, saving = j, gain end
      end
      if best then
        Reverse(candidate, i + 1, best)
        changed = true
      end
    end
    if not changed then break end
  end
  if Uncross(candidate) and Length(candidate) < Length(ring) then return candidate end
  return ring
end

-- Moving or removing bends can introduce new crossings. Only use this on
-- draft waypoints, never on the list of known locations.
function R.UncrossLoop(points, barriers)
  if #points < 4 or Uncross(points, barriers) or barriers then return points end
  return Circular(points)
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

local function Adapt(zone, points, stats, map, herbs, kinds)
  for _, log in ipairs(H.module.sessions) do
    if log.sites then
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

-- Recovery preserves locations, not item identities or extra visits.
local function AddRecovered(sites, context, profession, zone, points, kinds, check)
  for _, p in ipairs(sites) do
    if check then check() end
    if (profession == "both" or profession == p.profession) and not R.IsExcluded(context, p) then
      local index = #points + 1
      points[index] = p
      local added, stop = AddStop(zone, points, index)
      if not added then points[index] = nil end
      if kinds then Mark(kinds, stop, p.profession) end
    end
  end
end

local function Collect(map, herbs, minVisits, existing, adaptive, context, profession, cache, check, events)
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

  local function Include(p, log, visit, e, kind)
    local index = #points + 1
    points[index] = p
    local added, stop = AddStop(zone, points, index)
    if not added then points[index] = nil end
    if kinds then Mark(kinds, stop, kind or H.Origin(e, log)) end
    if not log.imported then
      local newVisit = visit ~= lastVisit
      if stats then AddValue(stats, stop, e, newVisit) end
      if newVisit then visits[stop] = (visits[stop] or 0) + 1 end
      lastVisit = visit
    end

  end
  if events then
    for i = 1, #events, 8 do
      local point, kind = events[i+1], events[i+5]
      if (profession == "both" or profession == kind) and (not herbs or herbs[events[i]])
          and not R.IsExcluded(context, point) then
        Include(point, events[i+2], events[i+3], nil, kind)
      end
      check()
    end
  elseif cache then
    local perf = addonTable.Perf
    if perf then perf:Count("Harvest.RouteFilterIndex") end
    for i = 1, #cache, 4 do
      if check then check() end
      if not herbs or herbs[cache[i]] then Include(cache[i+1], cache[i+2], cache[i+3]) end
    end
  else
    local _, err = R.EachHerb(map, function(e, p, log, visit)
      if (not herbs or herbs[e.id]) and not R.IsExcluded(context, p) then Include(p, log, visit, e) end
    end, profession, check)
    if err then return nil, err end
  end
  local recovered = not herbs and R.db and R.db.recoveredSites
  if recovered and recovered[map] then
    AddRecovered(recovered[map], context, profession, zone, points, kinds, check)
  end
  if cache then
    cache.visits, cache.stops = visits, zone.stops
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

function R.CountStops(map, herbs, minVisits, context, profession, cache, check)
  if not cache then
    local zone, err = Collect(map, herbs, minVisits, nil, false, context, R.Profession(context, profession), nil, check)
    if not zone then return nil, err end
    return #zone.stops
  end
  -- Changing the minimum only filters the existing groups. A different set of
  -- yields can move the first point in each group, so rebuild those groups.
  if not cache.visits or not SameFilter(cache.herbs, herbs) then
    Collect(map, herbs, minVisits, nil, false, context, profession, cache, check)
    cache.herbs = herbs and {}
    if herbs then for id in pairs(herbs) do cache.herbs[id] = true end end
  end
  local count = 0
  for _, stop in ipairs(cache.stops) do
    if check then check() end
    if (cache.visits[stop] or 1) >= minVisits then count = count + 1 end
  end
  return count
end

function H.MergeHerbStops(map, herbs, minVisits, existing, adaptive, context, profession)
  profession = R.Profession(context, profession)
  local zone, points, stats, kinds = Collect(map, herbs, minVisits, existing, adaptive, context, profession)
  if not zone then return nil, points end
  local stops = zone.stops
  if #stops < 2 then return end
  local first = stats and Adapt(zone, points, stats, map, herbs, kinds)
  local n = #stops
  -- Keep database order stable. Plan the loop only after choosing reachable sites.
  local result, offset = {}, 0
  if first then
    while stops[offset + 1] ~= first do offset = offset + 1 end
  end
  for i = 1, n do
    local index = stops[(i + offset - 1) % n + 1]
    local p = points[index]
    result[i] = {map = map, x = p.x, y = p.y, profession = kinds[index]}
  end
  return result
end

-- Compare eligible locations, not waypoints. New sites are display-only until
-- the player applies an update, even when the path already passes near them.
function R.PendingSites(route, check)
  local events, rows
  local map, profession = route.map, R.Profession(route)
  if not route.adaptive then
    local catalog, err = R.ResourceCatalog(check)
    if not catalog then return nil, err end
    events = catalog[map] or {}
    if route.rule then rows = R.HerbStats(map, route, profession, nil, check, false, events) end
  end
  local herbs, err = R.ResolveRule(map, route.herbs, route.rule, route, rows, profession)
  if err then return nil, err end
  local existing = not route.parentID and not route.rule and route.spawns or nil
  local zone, points, stats, kinds = Collect(map, herbs, route.minVisits or 1, existing,
    route.adaptive, route, profession, nil, check, events)
  if not zone then return nil, points end
  if stats and #zone.stops >= 2 then Adapt(zone, points, stats, map, herbs, kinds) end
  local known, pending = R.SpawnLookup(map, route.spawns), {}
  for _, index in ipairs(zone.stops) do
    local point = points[index]
    if not known(point) then
      pending[#pending + 1] = {map = map, x = point.x, y = point.y, profession = kinds[index]}
    end
    check()
  end
  return pending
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
