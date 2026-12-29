-- Sample outdoor activity into time and location buckets for farming reports.
local _, addonTable = ...
local H = addonTable.Harvest
local M, R = H.module, H.Routes
local I = {}
H.Insights = I
local floor, min, max = math.floor, math.min, math.max
local bucket, timer, lastSample, lastNode, lastAlert, nextPrices, lastPrune
local sampleInterval, dryAfter, alertInterval, quoteInterval = 2, 90, 300, 1800
local windowStart, cells, origins = nil, {}, {}
local playerWatch, pendingAttempt, attemptedAction, failedCast
local lastVisit, location, originLog, originCount
local sampling = 0

function I.Enabled(key)
  local flags = H.settings().insights
  if flags and flags[key] ~= nil then return flags[key] end
  return key ~= "alerts" and key ~= "background"
end

function I.Server()
  local t = GetServerTime and GetServerTime() or time()
  local clock = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
  if clock then
    return t, clock.weekday, clock.hour, clock.year * 10000 + clock.month * 100 + clock.monthDay
  end
  if GetGameTime then
    local hour, minute = GetGameTime()
    -- Match the realm clock to the nearest UTC day on clients without calendar data.
    local utc = date("!*t", t)
    local offset = (hour - utc.hour) * 60 + minute - utc.min
    local d = date("!*t", t + ((offset + 720) % 1440 - 720) * 60)
    return t, d.wday, hour, d.year * 10000 + d.month * 100 + d.day
  end
  return t
end

function I.Each(fn, check, skip)
  for _, log in ipairs(M.sessions) do
    if check then check() end
    if log ~= skip then
      local observations = H.Storage.Rows(log, "observations", check)
      if observations then
        for _, b in ipairs(observations) do
          if check then check() end
          fn(b, log)
        end
      end
    end
  end
end

function I.Match(b, f)
  if not f then return true end
  if f.period and f.period > 0 and b.at < (f.now or time()) - f.period * 86400 then return false end
  if f.zone and f.zone ~= b.zone or f.sub and f.sub ~= b.sub or f.route and f.route ~= b.route then return false end
  if f.hour and f.hour ~= b.hour then return false end
  if not f.day then return true end
  local weekend = b.day == 1 or b.day == 7
  return f.day == b.day or f.day == "weekend" and weekend or f.day == "weekday" and not weekend
end

function I.Bucket() return bucket end

-- Time, travel and sightings belong to the bucket, never to a profession.
-- Older observations only recorded Herbalism.
local empty = {nodes = 0, value = 0, actions = 0}
function I.Metrics(b, mode)
  mode = mode or M.mode
  if mode == "both" or mode == "all" then return b end
  if b.byProfession then return b.byProfession[mode] or empty end
  return mode == "mining" and empty or b
end

local function Group(b, profession)
  local groups = b.byProfession
  if not groups then groups = {}; b.byProfession = groups end
  local group = groups[profession]
  if not group then
    group = {nodes = 0, actions = 0, value = 0}
    groups[profession] = group
  end
  return group
end

function I.AddMetric(b, profession, key)
  local group = Group(b, profession)
  b[key] = (b[key] or 0) + 1
  group[key] = (group[key] or 0) + 1
end

local function Skill(profession)
  local skill = profession == "mining" and 186 or 182
  if GetProfessions and GetProfessionInfo then
    local first, second = GetProfessions()
    for i = 1, 2 do
      local slot = i == 1 and first or second
      if slot then
        local _, _, rank, _, _, _, id = GetProfessionInfo(slot)
        if id == skill then return rank end
      end
    end
  end
  if GetNumSkillLines and GetSkillLineInfo then
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(profession == "mining" and 2575 or 2366)
    for i = 1, GetNumSkillLines() do
      local label, header, _, rank = GetSkillLineInfo(i)
      if not header and label == name then return rank end
    end
  end
end

local function Add(b, key, value) b[key] = (b[key] or 0) + value end
local function Route(map, tracking)
  local db = R.db
  if db.hidden then return end
  local choice
  for _, r in ipairs(R.items) do
    if r.map == map and not r.trashed and (r.world and db.world or r.mini and db.mini)
        and R.LayerEnabled(r, map, tracking) then
      if choice then return "Multiple routes" end
      choice = r
    end
  end
  if choice then
    if not choice.tag then choice.tag = choice.name .. " #" .. choice.id .. " v" .. (choice.revision or 1) end
    return choice.tag
  end
end

-- Reuse a cell when the player doubles back within five minutes, but never
-- combine observations across zone, route or server-hour boundaries.
local function SelectBucket(t, day, hour, stamp, x, y, map, tracking)
  local zone = GetRealZoneText() or M.zone
  local sub = GetSubZoneText and GetSubZoneText() or ""
  if sub == "" then sub = zone end
  local route = map and Route(map, tracking)
  local col, row = x and min(23, floor(x * 24)), y and min(15, floor(y * 16))
  local start = floor(t / 300)
  if start ~= windowStart or bucket and (bucket.zone ~= zone or bucket.sub ~= sub or bucket.map ~= map or
    bucket.route ~= route or bucket.hour ~= hour or bucket.day ~= day) then
    windowStart = start
    wipe(cells)
  end
  local key = col and col + row * 24 or -1
  local b = cells[key]
  if not b then
    b = {at = t, day = day, hour = hour, date = stamp, zone = zone, sub = sub, map = map, route = route,
      x = col and (col + 0.5) / 24, y = row and (row + 0.5) / 16, seconds = 0, nodes = 0, value = 0,
      actions = 0, byProfession = {}}
    local log = M.log
    if not log.observations then log.observations = {} end
    log.observations[#log.observations + 1] = b
    cells[key] = b
  end
  return b
end

local function Accrue(now)
  if not bucket then return end
  local dt = now - lastSample
  lastSample = now
  if dt <= 0 then return end
  local b = bucket
  -- Discard exposure from a long gap too, so it cannot skew the next cell.
  if dt > 10 then
    if playerWatch then I.TickEncounters(b, 0) end
    return
  end
  b.seconds = b.seconds + dt
  if playerWatch then
    Add(b, "watched", dt)
    I.TickEncounters(b, dt)
  end
  if not I.Enabled("activity") then return end
  Add(b, "active", dt)
  if UnitAffectingCombat and UnitAffectingCombat("player") then Add(b, "combat", dt) end
  if IsMounted and IsMounted() then Add(b, "mounted", dt) end
  local speed = GetUnitSpeed and GetUnitSpeed("player")
  if (not issecretvalue or not issecretvalue(speed)) and speed and speed > 0 then
    Add(b, "moving", dt)
    Add(b, "yards", speed * dt)
    local drySeconds = now - lastNode - dryAfter
    if drySeconds > 0 then Add(b, "dry", min(dt, drySeconds)) end
  end
end

local function Remember(id, profession)
  if origins[id] and origins[id] ~= profession then profession = "both" end
  origins[id] = profession
end

local function Snapshot(t)
  if not I.Enabled("prices") or not next(origins) then return end
  local prices, sources
  for id, profession in pairs(origins) do
    local price = H.Price(id)
    if price then
      if not prices then prices, sources = {}, {} end
      prices[id], sources[id] = price, profession
    end
  end
  if prices then
    local log = M.log
    log.quotes = log.quotes or {}
    log.quotes[#log.quotes + 1] = {at = t, prices = prices, origins = sources, date = bucket.date, day = bucket.day,
      hour = bucket.hour, zone = bucket.zone, sub = bucket.sub, route = bucket.route}
  end
end

local function Sample()
  local now = GetTime()
  -- Charge elapsed time to the previous cell before switching to the new one.
  Accrue(now)
  local t, day, hour, stamp = I.Server()
  if not day then return end
  local x, y, map
  if I.Enabled("positions") then x, y, map = H.PlayerPosition() end
  local tracking = R.GatherTracking()
  bucket = SelectBucket(t, day, hour, stamp, x, y, map, tracking)
  if I.Enabled("visits") then I.VisitSample(bucket, x, y, map, tracking, I.Nearby()) end
  if now >= nextPrices then
    Snapshot(t)
    nextPrices = now + quoteInterval
  end
  if now - lastAlert >= alertInterval then
    lastAlert = now
    if I.Enabled("alerts") then I.CheckAlert() end
  end
  return x, y, map, tracking, t
end

local function RecordYield(b, e)
  b.herbs = b.herbs or {}
  b.herbValues = b.herbValues or {}
  Add(b.herbs, e.id, e.count)

  -- A vendor fallback isn't a market quote. Keep the missing-price flag
  -- even if a later stack of the same material has a quote.
  if e.vendorOnly or not e.price then
    b.missing, b.herbValues[e.id] = true, false
    return
  end
  local value = e.count * e.price
  Add(b, "value", value)
  if b.herbValues[e.id] ~= false then Add(b.herbValues, e.id, value) end
end

local function Capture(target, profession, visit, node)
  local x, y, map, tracking, t = Sample()
  if not t then return end
  target.serverAt = t
  target.tracking, target.skill = tracking == profession or tracking == "both", Skill(profession)
  if node then
    target.location = x and {x = x, y = y, map = map}
  elseif visit and visit == lastVisit then
    target.location = location
  end
  return bucket, I.Nearby()
end

-- Route discovery does not require a running Insights sampler or a movement trail.
local function GatherLocation()
  if H.Storage.clearing or not I.Enabled("positions") then return end
  local x, y, map = H.PlayerPosition()
  if x then return {x = x, y = y, map = map} end
end

-- Until item data confirms a material, keep the sample off the saved pickup.
function I.CapturePending(row)
  if not timer then
    row.anchor = GatherLocation()
    return
  end
  local a = row.action
  row.bucket, row.nearby = Capture(row, a.profession, a.visit, not a.visit)
  if not row.bucket then return end
  row.observations, row.sampling = M.log.observations, sampling
  row.watch = playerWatch
  -- Bind the cast attempt now so the next cast cannot claim it while we wait.
  if pendingAttempt == a.profession then attemptedAction, pendingAttempt = a.order, nil end
  row.attempt = I.Enabled("activity") and attemptedAction ~= a.order
  I.CaptureVisit(row)
end

function I.Pickup(e, row)
  if not e.gathered then return end
  local profession = H.Origin(e, M.log)
  if originLog == M.log then Remember(e.id, profession) end
  local b, nearby, watch, attempt
  if row then
    -- A clear can remove the original observations while item data loads.
    if H.Storage.clearing then return end
    if not row.bucket then
      if not e.point then e.location = row.anchor end
      return
    end
    if row.observations ~= M.log.observations then return end
    b, nearby, watch, attempt = row.bucket, row.nearby, row.watch, row.attempt
    e.serverAt, e.tracking, e.skill, e.location = row.serverAt, row.tracking, row.skill, row.location
  else
    if not timer then
      if not e.point then e.location = GatherLocation() end
      return
    end
    b, nearby = Capture(e, profession, e.visit, e.node)
    if not b then return end
    watch = playerWatch
    if e.firstAction or e.node then
      attempt = I.Enabled("activity") and pendingAttempt ~= profession and (not e.action or attemptedAction ~= e.action)
      pendingAttempt, attemptedAction = nil, nil
    end
  end
  e.serverDay, e.serverHour, e.subzone, e.routeTag = b.day, b.hour, b.sub, b.route
  if e.firstAction or e.node then
    I.AddMetric(b, profession, "actions")
    if attempt then I.AddMetric(b, profession, "attempts") end
  end
  if e.node then
    if not row or row.sampling == sampling and row.action.at >= lastNode then
      lastVisit, location = e.visit, e.location
      lastNode = row and row.action.at or GetTime()
    end
    I.AddMetric(b, profession, "nodes")
    if watch and nearby == 0 then I.AddMetric(b, profession, "quietNodes") end
  end
  RecordYield(b, e)
  RecordYield(Group(b, profession), e)
  I.VisitPickup(b, e, nearby, row)
end

function I.Cast(event, unit, cast, spell)
  if not bucket or not I.Enabled("activity") or (issecretvalue and (issecretvalue(unit) or issecretvalue(cast))) then return end
  if unit ~= "player" or (issecretvalue and issecretvalue(spell)) then return end
  local profession = H.GatherSpell(spell)
  if not profession then return end
  if event == "UNIT_SPELLCAST_START" then
    I.AddMetric(bucket, profession, "attempts")
    pendingAttempt, failedCast = profession, nil
  elseif not cast or failedCast ~= cast then
    if pendingAttempt ~= profession then I.AddMetric(bucket, profession, "attempts") end
    I.AddMetric(bucket, profession, "failed")
    pendingAttempt, failedCast = nil, cast
  end
end

function I.Death()
  if bucket and I.Enabled("activity") then Add(bucket, "deaths", 1) end
end

function I.Stop(closing)
  I.CancelAlert()
  if closing then
    originLog, originCount = nil, nil
    wipe(origins)
  end
  if not timer then return end
  sampling = sampling + 1
  Accrue(GetTime())
  if playerWatch then I.StopEncounters() end
  I.EndVisits(true)
  M:CancelTimer(timer)
  timer, bucket, playerWatch, windowStart = nil, nil, nil, nil
  pendingAttempt, attemptedAction, failedCast = nil, nil, nil
  wipe(cells)
  lastVisit, location = nil, nil
end

function I.Start()
  if timer or not M.log or M.paused or H.Storage.clearing or not I.Enabled("record") or not select(2, I.Server()) then return end
  if IsInInstance and IsInInstance() then return end
  lastSample = GetTime()
  lastNode, lastAlert, nextPrices = lastSample, lastSample, lastSample + quoteInterval
  playerWatch = I.Enabled("players")
  if originLog ~= M.log then
    wipe(origins)
    originLog, originCount = M.log, 0
  end
  if I.Enabled("prices") then
    -- Pickups only append during a session. Promotions update origins in Pickup.
    local pickups = M.log.pickups
    for i = originCount + 1, #pickups do
      local e = pickups[i]
      local profession = H.Origin(e, M.log)
      if profession then Remember(e.id, profession) end
    end
    originCount = #pickups
  end
  Sample()
  if playerWatch then I.StartEncounters() end
  timer = M:ScheduleRepeatingTimer(Sample, sampleInterval)
end

function I.Prune()
  I.Stop()
  for _, log in ipairs(M.sessions) do
    if not log.insightImported and I.Enabled("positions") and I.Enabled("record") and log.route then
      for _, e in ipairs(log.pickups) do
        local p = e.gathered and log.route[e.point]
        if p and not e.location then e.location = {map=p.map, x=p.x, y=p.y} end
      end
    end
    log.insightImported = true
  end
  I.ResetSites()
  lastPrune = I.Server()
end

function I.Load()
  I.Prune()
  I.LoadEncounterTotals(M.log)
  I.Start()
end

function I.SessionStarted()
  I.LoadEncounterTotals(nil)
  if lastPrune and I.Server() - lastPrune >= 86400 then H.Storage.Optimize(); lastPrune = I.Server() end
  M.log.insightImported = true
  I.Start()
end
