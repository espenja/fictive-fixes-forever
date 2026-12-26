-- Keep pickup history, filtered views and rolling totals in sync.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local views = {}

function H.Origin(entry, log)
  if entry.profession then return entry.profession end
  if entry.gathered or (log and not log.filtered and not log.allLoot and entry.id and entry.id ~= 0) then return "herbs" end
end

function H.Includes(entry, log, mode)
  mode = mode or M.mode
  if mode == "all" then return true end
  local origin = H.Origin(entry, log)
  return origin ~= nil and (mode == "both" or mode == origin)
end

function H.ReleaseHistory()
  for log in pairs(views) do
    if log ~= M.log and not log.follow then views[log] = nil end
  end
end

function H.ZoneStats(session, name)
  local zone = session.zones[name]
  if not zone then
    zone = {seconds = 0, count = 0, value = 0, nodes = 0}
    session.zones[name] = zone
  end
  return zone
end

function H.SaveLog()
  local session = M.log
  if not session then return end
  local seconds = M:Seconds()
  if not M.zone then return end
  local zone = session.zones[M.zone]
  zone.seconds = zone.seconds + seconds - session.seconds
  session.seconds = seconds
  local run = session.runs and session.runs[#session.runs]
  if run and not run.done then run.seconds = seconds - run.from end
  local view = views[session]
  if view then
    view.seconds = seconds
    H.ZoneStats(view, M.zone).seconds = zone.seconds
  end
end

function H.RouteRemoved(log)
  if log.follow ~= "pace" then H.ForgetGuide(log) end
  local w = M.playback
  if w and (w.log == log or w.analysis.other == log or w.analysis.all) then w:Hide() end
  local view = views[log]
  if view then
    for _, entry in ipairs(view.pickups) do entry.point = nil end
  end
end

function H.DeleteSession(index)
  H.Insights.Stop()
  H.Routes.KeepKnowledge(M.sessions[index])
  local log = table.remove(M.sessions, index)
  if log.follow == "pace" then H.ForgetGuide(log) end
  H.RouteRemoved(log)
  views[log] = nil
  if log == M.log then M:Reset() end
  H.Insights.ResetSites()
  H.Insights.Start()
end

local function AddAction(target, entry, node)
  if node then target.nodes = target.nodes + 1 end
  if entry.firstAction or node then target.actions = (target.actions or 0) + 1 end
end

local function Add(target, entry, node)
  if entry.id ~= 0 then target.count = target.count + entry.count end
  AddAction(target, entry, node)
  if entry.price then target.value = target.value + entry.count * entry.price else target.missing = true end
end

local function Append(s, entry)
  local zone = H.ZoneStats(s, entry.zone)
  if not s.allLoot and entry.vendorOnly then
    -- Keep the original sell price for All loot without losing the gathering details.
    local copy = {}
    for key, value in pairs(entry) do copy[key] = value end
    copy.price = nil
    entry = copy
  end
  Add(s, entry, entry.node)
  Add(zone, entry, entry.node)
  s.pickups[#s.pickups + 1] = entry
  local best = s.pickups[s.best]
  if entry.id ~= 0 and entry.price and (not best or entry.price * entry.count > best.price * best.count) then
    s.best = #s.pickups
  end
end

-- Keep at most one filtered view per loaded log. One-off archive summaries must not
-- replace the active session's view or the pace guide's cursor.
function H.View(log, mode)
  mode = mode or M.mode
  if not log or mode == "all" then return log end
  local view = views[log]
  if view and view.mode == mode then return view end
  view = {mode = mode, start = log.start, seconds = log.seconds, count = 0, nodes = 0, actions = 0,
    value = 0, pickups = {}, zones = {}}
  if mode == M.mode then
    if log ~= M.log then H.ReleaseHistory() end
    views[log] = view
  end
  for _, entry in ipairs(log.pickups) do
    if H.Includes(entry, log, mode) then Append(view, entry) end
  end
  for name, zone in pairs(log.zones) do H.ZoneStats(view, name).seconds = zone.seconds end
  return view
end

local emptyRun = {count = 0, value = 0}
function H.RunStats(run, mode)
  if mode == "all" then return run end
  if mode == "both" then return run.both or run.herbs or emptyRun end
  return run[mode] or emptyRun
end

local function AddYield(run, mode, entry)
  local stats = run[mode]
  if not stats then
    stats = {value = 0, count = 0}
    run[mode] = stats
  end
  stats.count = stats.count + entry.count
  if entry.price and not entry.vendorOnly then stats.value = stats.value + entry.price * entry.count
  else stats.missing = true end
end

local function GatherYield(run, entry)
  if not run.both and run.herbs then
    run.both = {count = run.herbs.count, value = run.herbs.value, missing = run.herbs.missing}
  end
  AddYield(run, "both", entry)
  AddYield(run, H.Origin(entry), entry)
end

local function ConfirmGather(entry, row)
  H.Insights.Pickup(entry, row)
  local routes = H.Routes
  if row then routes.knowledgeRevision = routes.knowledgeRevision + 1 end
  routes.TrackPickup(entry)
  routes.Discover(M.log, entry)
  if entry.node and not row then H.MeasureSighting(entry) end
end

-- All loot already counted this stack. Only add the gathering metrics.
function H.PromoteGather(row)
  local log, entry, run = row.log, row.entry, row.run
  AddAction(log, entry, entry.node)
  AddAction(log.zones[entry.zone], entry, entry.node)
  if run then
    AddAction(run, entry)
    GatherYield(run, entry)
  end
  views[log] = nil
  ConfirmGather(entry, row)
end

local function Track(entry)
  if entry.id == 0 then
    M.cash = M.cash + entry.price
    M.recentCash = M.recentCash + entry.price
  else
    M.quantity = M.quantity + entry.count
    if H.Origin(entry, M.log) then
      M.gatheredQuantity = M.gatheredQuantity + entry.count
      M.gatheredCounts[entry.id] = (M.gatheredCounts[entry.id] or 0) + entry.count
    end
    local key = entry.variant or entry.id
    M.itemEntries[key] = entry
    M.counts[key] = (M.counts[key] or 0) + entry.count
    M.rollingCounts[key] = (M.rollingCounts[key] or 0) + entry.count
  end
end

function H.Filter()
  M.session = H.View(M.log)
  M.quantity, M.cash, M.recentCash, M.firstRecent = 0, 0, 0, 1
  M.counts, M.rollingCounts, M.history, M.itemEntries = {}, {}, {}, {}
  M.gatheredCounts, M.gatheredQuantity = {}, 0
  if not M.session then return end
  local pickups = M.session.pickups
  for _, entry in ipairs(pickups) do Track(entry) end
  for i = #pickups, math.max(1, #pickups - 9), -1 do M.history[#M.history + 1] = pickups[i] end
end

function H.Record(entry, price)
  if not M.log or M.paused then return end
  M:OnZone()
  local pending = entry.at ~= nil
  entry.at, entry.zone, entry.elapsed = entry.at or time(), M.zone, M.log.seconds
  entry.price = price or nil
  -- Don't attach a later position or observation to loot gathered before consent.
  if not pending then H.RoutePickup(entry) end
  Append(M.log, entry)
  if not pending and entry.gathered then ConfirmGather(entry) end
  local view = views[M.log]
  if view and H.Includes(entry, M.log, view.mode) then Append(view, entry) end
  M.session = H.View(M.log)
  local runs = M.log.runs
  local run = runs and runs[#runs]
  if run and not run.done then
    Add(run, entry)
    if entry.gathered then GatherYield(run, entry) end
  end
  if not H.Includes(entry, M.log) then return end
  local visible = M.session.pickups[#M.session.pickups]
  Track(visible)
  table.insert(M.history, 1, visible)
  M.history[11] = nil
  return visible
end

function H.Clock(seconds)
  return ("%02d:%02d:%02d"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, math.floor(seconds) % 60)
end

function H.Rate(value, seconds, missing)
  return seconds >= 1 and H.Money(value * 3600.0 / seconds, missing) or "—"
end

function H.RecentRate(seconds)
  local session = M.session
  local recent = M.rollingCounts
  local pickup = session.pickups[M.firstRecent]
  while pickup and pickup.elapsed <= seconds - 900 do
    if pickup.id == 0 then
      M.recentCash = M.recentCash - pickup.price
    else
      local key = pickup.variant or pickup.id
      local count = recent[key] - pickup.count
      recent[key] = count > 0 and count or nil
    end
    M.firstRecent = M.firstRecent + 1
    pickup = session.pickups[M.firstRecent]
  end
  local value, missing = M.recentCash, false
  for id, count in pairs(recent) do
    local price = M.prices[id]
    if price then value = value + count * price else missing = true end
  end
  return H.Rate(value, math.min(seconds, 900), missing)
end
