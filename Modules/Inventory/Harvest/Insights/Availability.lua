-- Measure passes near known gathering sites, including passes without a gather.
local _, addonTable = ...
local H = addonTable.Harvest
local M, I = H.module, H.Insights
local floor, max, min = math.floor, math.max, math.min
local zones, active = {}, {}
local lastVisit, lastPass, lastSite
local cell = 100

local function DistanceSquared(zone, site, x, y)
  local dx, dy = (site.x - x) * zone.width, (site.y - y) * zone.height
  return dx * dx + dy * dy
end

local function Remember(site, id)
  if site.id == id then return end
  if not site.ids then site.ids = {[site.id] = true} end
  site.ids[id] = true
end

local function Site(zone, p, id, profession)
  -- Preserve historical herb clusters. Keep nearby veins apart even when
  -- a route would combine them into one waypoint.
  local merge = profession == "mining" and 1 or 15
  local col, row = floor(p.x * zone.width / cell), floor(p.y * zone.height / cell)
  local key = row * zone.stride + col
  for y = key - zone.stride, key + zone.stride, zone.stride do
    for x = y - 1, y + 1 do
      local site = zone.cells[x]
      while site do
        if site.profession == profession and DistanceSquared(zone, site, p.x, p.y) <= merge * merge then
          Remember(site, id)
          return site
        end
        site = site.next
      end
    end
  end
  local site = {x = p.x, y = p.y, map = p.map, id = id, profession = profession, next = zone.cells[key]}
  zone.cells[key] = site
  return site
end

local function Zone(map)
  if zones[map] then return zones[map] end
  local width, height = H.MapYards(map)
  -- Approximate distances can group pickups, but cannot establish a miss.
  local zone = {width = width or 4500, height = height or 3000, scaled = width ~= nil, cells = {}}
  zone.stride = floor(zone.width / cell) + 3
  zones[map] = zone
  for _, log in ipairs(M.sessions) do
    for _, p in ipairs(H.Storage.Catalog(log)) do
      if p.map == map then
        local site = Site(zone, p, p.id, p.profession or "herbs")
        if p.ids then for id in pairs(p.ids) do Remember(site, id) end end
      end
    end
  end
  return zone
end

local function Observe(site, b, nearby)
  local pass = active[site]
  if not pass then
    pass = {x = site.x, y = site.y, map = site.map, id = site.id, profession = site.profession,
      at = I.Server(), zone = b.zone, sub = b.sub, day = b.day, hour = b.hour, route = b.route}
    active[site], site.bucket, site.log = pass, b, M.log
  end
  if nearby and (not pass.nearby or nearby > pass.nearby) then pass.nearby = nearby end
  return pass
end

local function Save(site, pass)
  local log, b = site.log, site.bucket
  if not log.sites then log.sites = {} end
  log.sites[#log.sites + 1] = pass
  I.AddMetric(b, site.profession, "visits")
  if not pass.hit then
    if site.ids then for id in pairs(site.ids) do Remember(pass, id) end end
    I.AddMetric(b, site.profession, "misses")
  end
end

local function Leave(site, pass)
  if not pass.hit then Save(site, pass) end
  active[site], site.log, site.bucket = nil, nil, nil
end

function I.EndVisits(stopping)
  for site, pass in pairs(active) do Leave(site, pass) end
  if stopping then lastVisit, lastPass, lastSite = nil, nil, nil end
end

function I.ResetSites()
  lastVisit, lastPass, lastSite = nil, nil, nil
  wipe(active)
  wipe(zones)
end

function I.VisitSample(b, x, y, map, tracking, nearby)
  if not b or not x or not tracking or not I.Enabled("visits") or not I.Enabled("positions") then
    I.EndVisits()
    return
  end
  local range = H.settings().detectionYards or 0
  if range <= 0 then I.EndVisits(); return end
  local zone = Zone(map)
  if not zone.scaled then I.EndVisits(); return end

  -- Leave a five-yard margin so small movements at the edge of detection
  -- don't turn a single pass into several missed visits.
  local leave = (range + 5) ^ 2
  for site, pass in pairs(active) do
    if site.map ~= map or (tracking ~= "both" and tracking ~= site.profession)
        or DistanceSquared(zone, site, x, y) > leave then Leave(site, pass) end
  end
  local px, py = x * zone.width, y * zone.height
  local left = max(0, floor((px - range) / cell))
  local right = min(zone.stride - 3, floor((px + range) / cell))
  for row = max(0, floor((py - range) / cell)), floor((py + range) / cell) do
    local offset = row * zone.stride
    for col = left, right do
      local site = zone.cells[offset + col]
      while site do
        if (tracking == "both" or tracking == site.profession) and DistanceSquared(zone, site, x, y) <= range * range then
          Observe(site, b, nearby)
        end
        site = site.next
      end
    end
  end
end

function I.VisitPickup(b, e, nearby)
  if not e.node then
    if e.visit and e.visit == lastVisit then
      if lastSite then Remember(lastSite, e.id) end
      if lastPass then Remember(lastPass, e.id) end
    end
    return
  end
  lastVisit, lastPass, lastSite = e.visit, nil, nil
  local p = e.gathered and e.location
  if not p or not b or not I.Enabled("positions") then return end
  local visits = I.Enabled("visits")
  local zone = visits and Zone(p.map) or zones[p.map]
  if not zone then return end
  local site = Site(zone, p, e.id, H.Origin(e, M.log))
  lastSite = site
  if not visits then return end
  -- Two confirmed visits can share one estimated site. Only the first
  -- can use the sampled approach as evidence for the success rate.
  if active[site] and active[site].hit then Leave(site, active[site]) end
  local direct = not active[site]
  local pass = Observe(site, b, nearby)
  lastPass = pass
  -- A pickup proves a gather even without tracking, but adding such pickups
  -- to the sampled success rate would bias it toward successful visits.
  if direct then pass.direct = true end
  pass.hit, pass.id = I.Server(), e.id
  Save(site, pass)
end

local function Interval(seconds)
  if seconds >= 86400 then return ("%.1fd"):format(seconds / 86400) end
  if seconds >= 3600 then return ("%.1fh"):format(seconds / 3600) end
  if seconds >= 60 then return ("%.1fm"):format(seconds / 60) end
  return ("%.0fs"):format(seconds)
end

function I.SiteKey(pass)
  return ("%s:%d:%.6f:%.6f"):format(pass.profession or "herbs", pass.map, pass.x, pass.y)
end

function I.SampledVisits(pass)
  if pass.sampled then return pass.sampled, pass.successes end
  if pass.direct then return 0, 0 end
  return 1, pass.hit and 1 or 0
end

-- Hit positions are relative to the start of each summary. Count intervening
-- misses and direct gathers when joining runs, including across sessions.
function I.AddPass(s, pass)
  local offset = s.visits or 0
  local sampled, successes = I.SampledVisits(pass)
  s.visits = offset + (pass.visits or 1)
  s.sampled = (s.sampled or 0) + sampled
  s.successes = (s.successes or 0) + successes
  s.gathers = (s.gathers or 0) + (pass.gathers or (pass.hit and 1 or 0))
  s.last = pass.last or pass.at
  if pass.firstHit or pass.hit then
    if not s.firstHit then
      s.firstHit, s.firstVisit = pass.firstHit or pass.hit, offset + (pass.firstVisit or 1)
    end
    s.lastHit, s.lastVisit = pass.lastHit or pass.hit, offset + (pass.lastVisit or 1)
  end
  local peak = pass.peak or pass.nearby
  if peak then s.peak = max(s.peak or 0, peak) end
end

function I.SiteRows(filter)
  local rows, groups = {}, {}
  local mode = filter.mode or M.mode
  for _, log in ipairs(M.sessions) do
    local sites = log.sites
    if sites then
      for _, pass in ipairs(sites) do
        local profession = pass.profession or "herbs"
        if (mode == "both" or mode == "all" or mode == profession)
            and (not filter.herb or pass.id == filter.herb or pass.ids and pass.ids[filter.herb]) and I.Match(pass, filter) then
          local key = I.SiteKey(pass)
          local s = groups[key]
          if not s then
            s = {first = pass.at}
            groups[key] = s
          end
          I.AddPass(s, pass)
          s.pass = pass
        end
      end
    end
  end
  local now = I.Server()
  for _, s in pairs(groups) do
    local p = s.pass
    local id = filter.herb or p.id
    local name = C_Item.GetItemInfo(id) or ("Item " .. id)
    local rate = s.sampled > 0 and ("%d/%d sampled (%.0f%%)"):format(s.successes, s.sampled,
      100 * s.successes / s.sampled) or "No sampled passes"
    local revisit = s.visits > 1 and Interval((s.last - s.first) / (s.visits - 1)) or "—"
    local repeatHit = s.gathers > 1 and ("%s / %.1f visits"):format(
      Interval((s.lastHit - s.firstHit) / (s.gathers - 1)), (s.lastVisit - s.firstVisit) / (s.gathers - 1)) or "—"
    local last = now and s.lastHit and Interval(max(0, now - s.lastHit)) .. " ago" or "—"
    rows[#rows + 1] = {
      left = ("%s %.1f, %.1f · %s · %s"):format(p.zone, p.x * 100, p.y * 100, H.modeNames[p.profession or "herbs"], name), right = rate,
      detail = ("%d gathers · Last %s · Avg return %s · Between gathers %s · Peak players %s"):format(
        s.gathers, last, revisit, repeatHit, s.peak or "—")}
  end
  table.sort(rows, function(a, b) return a.left < b.left end)
  return rows
end
