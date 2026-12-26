-- Compare active session progress with a saved run at the same elapsed time.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local R = H.Routes
local target, reference, totals, cursor, referencePickups

local function UpdateButtons(w)
  local log = w.log
  w.favorite:SetShown(log.route ~= nil)
  w.follow:SetShown(log.route ~= nil and log ~= M.log)
  w.favorite:SetText(log.favorite and "Unfavorite" or "Favorite")
  w.follow:SetText(log == target and R.ghost and "Stop following" or "Follow route")
  w.pace:SetShown(log ~= M.log)
  w.pace:SetText(log == target and "Stop pace" or "Pace only")
  local a = w.analysis
  a.plan:SetText(a.mode == 9 and "Back to playback" or "Plan gathering loop")
end

local function SetTarget(log, paceOnly)
  if target then target.follow = nil end
  target, reference, totals, cursor, referencePickups = log, nil, nil, 0, nil
  R.ghost, R.ghostLog = nil, nil
  if log then
    log.follow = paceOnly and "pace" or true
    if not paceOnly then
      log.favorite = true
      R.ghost, R.ghostLog = log.route, log
    end
  end
  R.RefreshMaps()
  if M.playback and M.playback.log then UpdateButtons(M.playback) end
  M:RedrawTracker()
end

function H.CreateGuideButtons(w)
  w.analysis.useLoop = H.UI.Button(w, "Save to Routes", -495, 145, function()
    local ok, err = R.SaveLoops(w.analysis.drafts)
    if not ok then w.analysis.second:SetText(err); return end
    R.Open()
  end, -474, "primary")
  w.pace = H.UI.Button(w, "Pace only", -206, 73, function()
    if target == w.log then SetTarget(nil) else SetTarget(w.log, true) end
  end, -440)
  w.favorite = H.UI.Button(w, "Favorite", -362, 86, function()
    local log = w.log
    if log.favorite and log == target and R.ghost then SetTarget(nil) end
    log.favorite = not log.favorite or nil
    UpdateButtons(w)
    H.TrimRoutes()
  end, -9)
  w.follow = H.UI.Button(w, "Follow route", -245, 111, function()
    if target == w.log and R.ghost then SetTarget(nil) else SetTarget(w.log) end
  end, -9)
end
H.UpdateGuideButtons = UpdateButtons

function H.RestoreGuide()
  for i = #M.sessions, 1, -1 do
    local log = M.sessions[i]
    if log.follow and (log.route or log.follow == "pace") then SetTarget(log, log.follow == "pace"); return end
  end
  R.RefreshMaps()
end

function H.StopGuide()
  target, reference, totals, R.ghost, R.ghostLog, referencePickups = nil, nil, nil, nil, nil, nil
  R.StopMaps()
end

function H.ForgetGuide(log)
  if target == log then SetTarget(nil) end
end

function H.GuideHeight()
  return target and 35 or 0
end

function H.UpdateGuide(panel, seconds)
  if not target then return end
  if target == M.log then
    panel.guideName:SetText("Pace: " .. H.FarmName(target))
    panel.guidePace:SetText("Start a new session to compare")
    return
  end
  local s = H.View(target)
  if reference ~= s then
    referencePickups = s.pickups
    reference, totals, cursor = s, H.PlaybackStats(referencePickups), 0
  end
  local pickups = referencePickups
  if cursor > 0 and pickups[cursor].elapsed > seconds then cursor = 0 end
  while pickups[cursor + 1] and pickups[cursor + 1].elapsed <= seconds do cursor = cursor + 1 end
  local saved = totals[cursor]
  local current = M.session
  local header = (R.ghost and "Following: " or "Pace: ") .. H.FarmName(target)
  local text
  if not current then
    text = "Waiting for the next session"
  elseif seconds > s.seconds then
    text = "Route ended at " .. H.Clock(s.seconds) .. "  ·  " .. H.Money(s.value, s.missing)
  else
    local diff = current.value - saved.value
    local gold = (diff >= 0 and "+" or "-") .. H.Money(math.abs(diff))
    if current.missing or saved.missing then gold = "Unpriced items" end
    text = ("%+d nodes  ·  "):format(current.nodes - saved.nodes) .. gold .. "  ·  Past: " .. H.Rate(saved.value, seconds, saved.missing) .. "/hr"
  end
  panel.guideName:SetText(header)
  panel.guidePace:SetText(text)
end

function H.CreateGuidePanel(panel)
  panel.guideName = H.Label(panel, "GameFontNormalSmall", "BOTTOMLEFT", 12, 69)
  panel.guidePace = H.Label(panel, "GameFontHighlightSmall", "BOTTOMLEFT", 12, 53)
  for _, label in ipairs({panel.guideName, panel.guidePace}) do
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
  end
  panel.guideName:SetWidth(238)
  panel.guidePace:SetWidth(298)
  panel.stopGuide = H.Action(panel, "Stop", -6, 54, function() SetTarget(nil) end)
  panel.stopGuide:ClearAllPoints()
  panel.stopGuide:SetPoint("BOTTOMRIGHT", -6, 63)
end
