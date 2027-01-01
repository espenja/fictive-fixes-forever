-- Manage active time, zone changes, dungeon runs and pauses.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module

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

function M:OnZone()
  if not self.log or self.paused then return end
  H.SaveLog()
  self.zone = Zone()
  H.ZoneStats(self.log, self.zone)
end

function H.EndRun()
  local runs = M.log and M.log.runs
  local run = runs and runs[#runs]
  if run and not run.done then
    H.SaveLog()
    run.done = true
  end
end

local function SyncDungeon()
  if M.inCity == "loading" then return end
  local name, kind, difficulty, _, _, _, _, map = GetInstanceInfo()
  local dungeon = kind == "party" and (map or name) or nil
  if dungeon ~= M.dungeon or M.inCity then
    M.dungeon = dungeon
    H.DismissDungeonPrompt()
    if dungeon and not M.log and not M.inCity then H.ShowDungeonPrompt(true) end
  end
  if not M.log then return end
  local runs = M.log.runs
  local run = runs and runs[#runs]
  if run and not run.done then
    if kind == "party" and run.name == name and run.map == map and run.difficulty == difficulty then return end
    H.EndRun()
    if M.log.dungeonStart then
      M.log.dungeonStart = nil
      -- The city prompt already offers to stop when teleporting home.
      if not M.inCity then H.ShowDungeonPrompt(false) end
    end
  end
  if kind ~= "party" or not name or M.paused then return end
  runs = runs or {}
  M.log.runs = runs
  runs[#runs + 1] = {name = name, map = map, difficulty = difficulty, at = time(),
    from = M.log.seconds, seconds = 0, count = 0, value = 0, herbs = {count = 0, value = 0}}
  M.session = H.View(M.log)
end

function H.BeginLog()
  H.DismissDungeonPrompt()
  local _, kind = GetInstanceInfo()
  if kind == "party" then H.SetMode("all") end
  M.started = GetTime()
  M.log = {start = time(), manualStart = true, allLoot = true, filtered = true, count = 0, nodes = 0, actions = 0,
    value = 0, seconds = 0, pickups = {}, zones = {}}
  if kind == "party" then M.log.dungeonStart = true end
  M.sessions[#M.sessions + 1] = M.log
  addonTable.Addon.db.char.herbSessionActive = true
  M.zone = Zone()
  H.ZoneStats(M.log, M.zone)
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
  -- Neither side of a pause can claim the other side's loot or mining visit.
  H.ClearGather(true)
  if paused then
    M.pausedAt, M.paused = GetTime(), true
    H.Routes.PauseTracking()
    H.SaveLog()
  else
    H.ResetActivity()
    M.started = M.started + GetTime() - M.pausedAt
    M.pausedAt, M.paused = nil, false
  end
  H.SessionRangeChanged()
end

function M:OnWorld()
  H.ClearGather(true)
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
  H.ClearGather()
  H.StopPauseChecks()
  H.Routes.EndRunTracking()
  H.DismissStart()
  H.DismissCityPrompt()
  H.DismissDungeonPrompt()
  H.Insights.Stop(true)
  H.StopRoute()
  H.SaveLog()
  M.log, M.session, M.pausedAt, M.zone = nil, nil, nil, nil
  M.paused = false
  M.started = nil
end

function H.LoadLog()
  local char = addonTable.Addon.db.char
  local ok, problem = H.Storage.Load()
  if not ok then return nil, problem end
  M.inCity = InCity()
  M.paused = false
  if char.herbSessionActive then
    M.log = M.sessions[#M.sessions]
    -- Only the active log can receive new loot. Mark its original herb-only entries first.
    if not M.log.filtered then
      if not M.log.allLoot then
        for _, entry in ipairs(M.log.pickups) do if entry.id ~= 0 then entry.gathered = true end end
      end
      M.log.filtered, M.log.allLoot = true, true
    end
    M.log.actions = M.log.actions or M.log.nodes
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
      H.ZoneStats(M.log, M.zone)
    end
  end
  return true
end
