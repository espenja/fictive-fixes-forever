-- Keep one session clock and derive the herb view from the full pickup history.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local herbViews = {}

function H.ReleaseHistory()
  for log in pairs(herbViews) do
    if log ~= M.log and not log.follow then herbViews[log] = nil end
  end
end

local function Zone()
  local name = GetRealZoneText()
  return name and name ~= "" and name or GetZoneText()
end

-- Use map IDs on localized clients. Zone names also work while the map is loading.
local cityMaps = {
  [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true,
  [84] = true, [85] = true, [87] = true, [88] = true, [89] = true, [90] = true,
  [1947] = true, [1954] = true, [1955] = true, [125] = true, [126] = true,
}
local cities = {
  ["Thunder Bluff"] = true, Orgrimmar = true, Undercity = true, Darnassus = true,
  ["Stormwind City"] = true, Stormwind = true, Ironforge = true,
  ["The Exodar"] = true, ["Silvermoon City"] = true, ["Shattrath City"] = true, Dalaran = true,
}

function H.IsCity(zone, map, sub)
  return cities[zone] or cityMaps[map] or cities[sub] or false
end

local function InCity()
  local zone = Zone()
  if H.IsCity(zone, nil, GetZoneText and GetZoneText()) then return true end
  if C_Map and C_Map.GetBestMapForUnit then
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and not (issecretvalue and issecretvalue(map)) and cityMaps[map] then return true end
  end
  -- Don't start sampling on login until the client knows the zone.
  if not zone or zone == "" then return "loading" end
  return false
end

function M:Seconds()
  return self.started and (self.pausedAt or GetTime()) - self.started or 0
end

local function ZoneStats(session, name)
  local zone = session.zones[name]
  if not zone then
    zone = {seconds = 0, count = 0, value = 0, nodes = 0}
    session.zones[name] = zone
  end
  return zone
end

local function SaveTime()
  local session = M.log
  if not session then return end
  local seconds = M:Seconds()
  if not M.zone then return end
  local zone = session.zones[M.zone]
  zone.seconds = zone.seconds + seconds - session.seconds
  session.seconds = seconds
  local run = session.runs and session.runs[#session.runs]
  if run and not run.done then run.seconds = seconds - run.from end
  local view = herbViews[session]
  if view then
    view.seconds = seconds
    ZoneStats(view, M.zone).seconds = zone.seconds
  end
end

function M:OnZone()
  if not self.log or self.paused then return end
  SaveTime()
  self.zone = Zone()
  ZoneStats(self.log, self.zone)
end

function H.EndRun()
  local runs = M.log and M.log.runs
  local run = runs and runs[#runs]
  if run and not run.done then
    SaveTime()
    run.done = true
  end
end

local function SyncDungeon()
  if not M.log then return end
  local name, kind, difficulty, _, _, _, _, map = GetInstanceInfo()
  local runs = M.log.runs
  local run = runs and runs[#runs]
  if run and not run.done then
    if kind == "party" and run.name == name and run.map == map and run.difficulty == difficulty then return end
    H.EndRun()
  end
  if kind ~= "party" or not name or M.paused then return end
  runs = runs or {}
  M.log.runs = runs
  runs[#runs + 1] = {name = name, map = map, difficulty = difficulty, at = time(),
    from = M.log.seconds, seconds = 0, count = 0, value = 0, herbs = {count = 0, value = 0}}
  M.session = H.View(M.log)
end

function H.BeginLog()
  M.started = GetTime()
  M.log = {start = time(), manualStart = true, allLoot = true, filtered = true, count = 0, nodes = 0,
    value = 0, seconds = 0, pickups = {}, zones = {}}
  M.sessions[#M.sessions + 1] = M.log
  addonTable.Addon.db.char.herbSessionActive = true
  M.zone = Zone()
  ZoneStats(M.log, M.zone)
  H.Filter()
  H.ResetActivity()
  H.ConfigurePauseChecks()
  SyncDungeon()
  H.StartRoute()
  H.Insights.SessionStarted()
  H.SessionRangeChanged()
end

-- Manual pauses take precedence. A completed automatic pause becomes a manual
-- hold unless the player opted into resuming. Cities alone never set that hold.
local function SyncPause(reason)
  local log = M.log
  if not log then return end
  if log.autoPause and not reason and not H.settings().autoResume then log.paused = true end
  log.autoPause = reason
  local paused = M.inCity ~= false or log.paused or reason ~= nil
  if paused == M.paused then return end
  if paused then
    M.pausedAt, M.paused = GetTime(), true
    H.Routes.PauseTracking()
    SaveTime()
    M.gathering, M.untilTime, M.newNode = false, 0, false
  else
    H.ResetActivity()
    M.started = M.started + GetTime() - M.pausedAt
    M.pausedAt, M.paused = nil, false
  end
  H.SessionRangeChanged()
end

function M:OnWorld()
  H.Insights.Stop()
  H.StopRoute(true)
  H.DismissStart()
  local wasCity = self.inCity
  self.inCity = InCity()
  if wasCity and not self.inCity then H.ResetActivity() end
  SyncPause(self.log and not self.log.paused and H.PauseReason() or nil)
  H.UpdateCityPrompt()
  self:OnZone()
  SyncDungeon()
  H.StartRoute()
  H.Insights.Start()
  self:Refresh()
end

function M:CheckCity()
  if InCity() ~= self.inCity then self:OnWorld() end
end

local function ApplyPause(reason)
  local wasPaused = M.paused
  if not wasPaused then
    H.Insights.Stop()
    H.StopRoute()
  end
  SyncPause(reason)
  if wasPaused and not M.paused then
    M:OnZone()
    SyncDungeon()
    H.StartRoute()
    H.Insights.Start()
  end
  M:Refresh()
end

function M:CheckPause(_, unit)
  if unit and unit ~= "player" then return end
  if not self.log or self.log.paused or self.inCity then return end
  local reason = H.PauseReason()
  if reason ~= self.log.autoPause then ApplyPause(reason) end
end

function M:Pause()
  if not self.log or self.inCity then return end
  H.ResetActivity()
  local reason = self.paused and H.PauseReason() or nil
  if reason then return end
  self.log.paused = not self.paused
  self.log.manualStart, self.log.autoPause = true, nil
  ApplyPause(nil)
end

function H.CloseSession()
  H.StopPauseChecks()
  H.Routes.EndRunTracking()
  H.DismissStart()
  H.DismissCityPrompt()
  H.Insights.Stop()
  H.StopRoute()
  SaveTime()
  M.log, M.session, M.pausedAt, M.zone = nil, nil, nil, nil
  M.paused, M.newNode = false, false
  M.gathering, M.untilTime = false, 0
  M.started = nil
end

function H.RouteRemoved(log)
  if log.follow ~= "pace" then H.ForgetGuide(log) end
  local w = M.playback
  if w and (w.log == log or w.analysis.other == log or w.analysis.all) then w:Hide() end
  local view = herbViews[log]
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
  herbViews[log] = nil
  if log == M.log then M:Reset() end
  H.Insights.ResetSites()
  H.Insights.Start()
end

function H.LoadLog()
  local char = addonTable.Addon.db.char
  char.herbSessions = char.herbSessions or {}
  M.sessions = char.herbSessions
  H.Storage.Load()
  M.inCity = InCity()
  M.paused = false
  if char.herbSessionActive then
    M.log = M.sessions[#M.sessions]
    -- Older versions started on any loot. Keep that session, but require an explicit Resume.
    if not M.log.manualStart then M.log.paused = true end
    local now = GetTime()
    M.started = now - M.log.seconds
    H.ResetActivity()
    local reason = not M.log.paused and H.PauseReason() or nil
    if M.log.autoPause and not reason and not H.settings().autoResume then M.log.paused = true end
    M.log.autoPause = reason
    M.paused = M.inCity ~= false or M.log.paused or reason ~= nil
    M.pausedAt = M.paused and now or nil
    if not M.paused then
      M.zone = Zone()
      ZoneStats(M.log, M.zone)
    end
  end
end

local function Add(target, entry, node)
  if entry.id ~= 0 then target.count = target.count + entry.count end
  if node then target.nodes = target.nodes + 1 end
  if entry.price then target.value = target.value + entry.count * entry.price else target.missing = true end
end

local function Append(s, entry)
  local zone = ZoneStats(s, entry.zone)
  if not s.allLoot and entry.vendorOnly then
    -- The herb view excludes NPC sell proceeds when there is no market estimate.
    entry = {id = entry.id, name = entry.name, icon = entry.icon, count = entry.count,
      node = entry.node, zone = entry.zone, elapsed = entry.elapsed, at = entry.at, point = entry.point}
  end
  Add(s, entry, entry.node)
  Add(zone, entry, entry.node)
  s.pickups[#s.pickups + 1] = entry
  local best = s.pickups[s.best]
  if entry.id ~= 0 and entry.price and (not best or entry.price * entry.count > best.price * best.count) then
    s.best = #s.pickups
  end
end

-- Save each pickup once. Older sessions lack gathering tags, so keep their original view.
function H.View(log)
  if not log or not log.filtered or M.allLoot then return log end
  local view = herbViews[log]
  if not view then
    if log ~= M.log then H.ReleaseHistory() end
    view = {start = log.start, count = 0, nodes = 0, value = 0, pickups = {}, zones = {}}
    herbViews[log] = view
    for _, entry in ipairs(log.pickups) do
      if entry.gathered then Append(view, entry) end
    end
    view.seconds = log.seconds
    for name, zone in pairs(log.zones) do ZoneStats(view, name).seconds = zone.seconds end
  end
  return view
end

local function Track(entry)
  if entry.id == 0 then
    M.cash = M.cash + entry.price
    M.recentCash = M.recentCash + entry.price
  else
    M.quantity = M.quantity + entry.count
    local key = entry.variant or entry.id
    M.counts[key] = (M.counts[key] or 0) + entry.count
    M.rollingCounts[key] = (M.rollingCounts[key] or 0) + entry.count
  end
end

function H.Filter()
  M.session = H.View(M.log)
  M.quantity, M.cash, M.recentCash, M.firstRecent = 0, 0, 0, 1
  M.counts, M.rollingCounts, M.history = {}, {}, {}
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
  -- A herb gathered before consent has no recorded position. Don't use the player's later location.
  if not pending then H.RoutePickup(entry) end
  Append(M.log, entry)
  if not pending then
    H.Insights.Pickup(entry)
    if entry.gathered then
      H.Routes.TrackPickup(entry)
      H.Routes.Discover(M.log, entry)
    end
    if entry.node then H.MeasureSighting(entry) end
  end
  local herbs = herbViews[M.log]
  if herbs and entry.gathered then Append(herbs, entry) end
  M.session = H.View(M.log)
  local runs = M.log.runs
  local run = runs and runs[#runs]
  if run and not run.done then
    Add(run, entry)
    if entry.gathered then
      run.herbs.count = run.herbs.count + entry.count
      if entry.price and not entry.vendorOnly then
        run.herbs.value = run.herbs.value + entry.price * entry.count
      else
        run.herbs.missing = true
      end
    end
  end
  if not M.allLoot and not entry.gathered then return end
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
  return seconds >= 1 and H.Money(value * 3600 / seconds, missing) or "—"
end

function H.UpdateStats(seconds)
  local panel, session = M.panel, M.session
  local rate = "—"
  if session then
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
    rate = H.Rate(value, math.min(seconds, 900), missing)
  end
  panel.recent:SetText("15m/hr: " .. rate)
  local unit = M.allLoot and " items/hr" or " nodes/hr"
  local count = M.allLoot and M.quantity or (session and session.nodes)
  panel.nodes:SetText((seconds >= 1 and ("%.1f"):format(count * 3600 / seconds) or "—") .. unit)
end

H.SaveLog = SaveTime
