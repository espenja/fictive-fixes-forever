local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local options = M.options.args.pauses.args
local lastActive, timer

local function Timeout()
  return H.settings().idleMinutes or 5
end

function H.PauseReason()
  local s = H.settings()
  if s.pauseAFK and UnitIsAFK("player") then return "AFK" end
  if s.pauseTaxi and UnitOnTaxi("player") then return "Taxi" end
  -- Resting is the client signal for inns. Cities have their own pause and resume policy.
  if s.pauseInn and not M.inCity and IsResting() then return "Inn" end
  if s.pauseIdle and not M.inCity and lastActive and GetTime() - lastActive >= Timeout() * 60 then
    -- Don't mistake time on a taxi, in an inn or AFK for a second, idle pause.
    if M.log.autoPause and M.log.autoPause ~= "Idle" then return end
    return "Idle"
  end
end

function H.ResetActivity()
  lastActive = GetTime()
end

function H.Activity()
  if not M.log or not H.settings().pauseIdle then return end
  H.ResetActivity()
  if M.log.autoPause == "Idle" then M:CheckPause() end
end

local function CheckMovement()
  if M.inCity or M.log.paused then return end
  if H.settings().pauseIdle and (not M.log.autoPause or M.log.autoPause == "Idle") then
    local speed = GetUnitSpeed("player")
    if InCombatLockdown() or ((not issecretvalue or not issecretvalue(speed)) and speed and speed > 0) then
      H.ResetActivity()
    end
  end
  M:CheckPause()
end

function H.StopPauseChecks()
  if timer then M:CancelTimer(timer); timer = nil end
  lastActive = nil
end

function H.ConfigurePauseChecks()
  if not M.log then return end
  local s = H.settings()
  if s.pauseIdle or s.pauseTaxi then
    -- Taxi flags can change after PLAYER_CONTROL_GAINED. Keep checking even with the tracker hidden.
    if not timer then timer = M:ScheduleRepeatingTimer(CheckMovement, 1) end
  else
    H.StopPauseChecks()
  end
  if s.pauseIdle and not lastActive then H.ResetActivity() end
  M:CheckPause()
end

local function Setter(key)
  return function(_, value)
    H.settings()[key] = value
    if M:IsEnabled() then H.ConfigurePauseChecks() end
  end
end

local function Toggle(key, name, order, desc)
  options[key] = {type = "toggle", name = name, desc = desc, order = order,
    get = function() return H.settings()[key] or false end, set = Setter(key)}
end
options.help = {type = "description", order = 1, name = "Pauses stop session recording, but you can still discover herb and mining locations. Manual pauses always require Resume. City-only pauses end when you leave."}
Toggle("pauseAFK", "Pause when AFK", 4.31, "Pause while WoW marks you away.")
Toggle("pauseTaxi", "Pause on taxi flights", 4.32, "Pause on flight paths, not on your own mount.")
Toggle("pauseInn", "Pause at inns", 4.33, "Pause in resting areas outside cities.")
Toggle("pauseIdle", "Pause when inactive", 4.34, "Movement, successful casts, combat and looting reset the timer.")
options.idleMinutes = {type = "range", name = "Inactive minutes", order = 4.35, min = 1, max = 60, step = 1,
  disabled = function() return not H.settings().pauseIdle end, get = Timeout, set = Setter("idleMinutes")}
Toggle("autoResume", "Resume automatically", 4.36,
  "Resume when all automatic pauses clear. Manual pauses always require Resume. City-only pauses still end when you leave.")
