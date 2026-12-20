local _, addonTable = ...
local H = addonTable.Harvest
local M, R, Addon = H.module, H.Routes, addonTable.Addon
local mark, window
local sqrt, abs, min, max, floor = math.sqrt, math.abs, math.min, math.max, math.floor
local function Distance(dx, dy) return sqrt(dx * dx + dy * dy) end

-- A turn is evidence of a possible sighting, never a minimap event. Require a
-- steady approach before the turn and a direct run to the gathering position.
local function Turn(route, index)
  if not index or index < 3 then return end
  local node = route[index]
  local width, height = H.MapYards(node.map)
  if not width then return end
  local travel, first = 0, max(1, index - 32)
  for i = index - 1, first + 1, -1 do
    local p, q = route[i], route[i + 1]
    if q.gap or p.map ~= node.map or node.t - p.t > 45 or (p.stop or p.t) - p.t > 2 then break end
    local step = Distance((q.x - p.x) * width, (q.y - p.y) * height)
    if step > 24 * (q.t - p.t) + 6 then break end
    travel = travel + step
    local dx, dy = (node.x - p.x) * width, (node.y - p.y) * height
    local direct = Distance(dx, dy)
    if travel > 540 or travel > direct * 1.08 + 2 then break end
    if direct >= 20 and direct <= 500 then
      local incoming = 0
      for j = i - 1, first, -1 do
        local a, b = route[j], route[j + 1]
        if b.gap or a.map ~= node.map or p.t - (a.stop or a.t) > 20 then break end
        local leg = Distance((b.x - a.x) * width, (b.y - a.y) * height)
        if leg > 24 * (b.t - (a.stop or a.t)) + 6 then break end
        incoming = incoming + leg
        if incoming >= 20 then
          local ax, ay = (p.x - a.x) * width, (p.y - a.y) * height
          local straight = Distance(ax, ay)
          if straight >= incoming * 0.97 then
            local cosine = (ax * dx + ay * dy) / (straight * direct)
            if cosine >= -0.5 and cosine <= 0.82 then return floor(direct + 0.5) end
          end
          break
        end
        if a.stop then break end
      end
    end
  end
end

local function Median(sorted)
  local middle = floor((#sorted + 1) / 2)
  if #sorted % 2 == 1 then return sorted[middle] end
  return (sorted[middle] + sorted[middle + 1]) / 2
end

-- Reject isolated detours without letting them raise the threshold themselves.
local function Summary(values)
  if #values == 0 then return {count = 0, rejected = 0} end
  table.sort(values)
  local center = Median(values)
  local deviations = {}
  for i, v in ipairs(values) do deviations[i] = abs(v - center) end
  table.sort(deviations)
  local cutoff = max(6, 3 * Median(deviations))
  local kept = 0
  for _, v in ipairs(values) do
    if abs(v - center) <= cutoff then kept = kept + 1; values[kept] = v end
  end
  local rejected = #values - kept
  for i = #values, kept + 1, -1 do values[i] = nil end
  if kept == 0 then return {count = 0, rejected = rejected} end
  center = Median(values)
  local low = values[math.ceil(kept * 0.25)]
  local spread = values[math.ceil(kept * 0.75)] - low
  return {count = kept, rejected = rejected, median = center, low = low, spread = spread}
end

local function Collect()
  local marked, turns = {}, {}
  for i = #M.sessions, 1, -1 do
    local log = M.sessions[i]
    for j = #log.pickups, 1, -1 do
      local e = log.pickups[j]
      if e.node then
        if e.sighting then
          if #marked < 50 then marked[#marked + 1] = e.sighting end
        elseif e.point and #turns < 200 then
          local yards = e.turnYards or Turn(log.route, e.point)
          if yards then turns[#turns + 1] = yards end
        end
      end
      if #marked == 50 and #turns == 200 then break end
    end
    if #marked == 50 and #turns == 200 then break end
  end
  return Summary(marked), Summary(turns)
end

local function Estimate(marked, turns)
  -- Never let a large number of inferred turns overwhelm deliberate marks.
  if marked.count >= 3 and marked.spread <= marked.median * 0.25 then
    local strong = marked.count >= 7 and marked.spread <= marked.median * 0.12
    return marked, "Marked sightings", strong and "High" or "Moderate"
  end
  if turns.count >= 8 and turns.spread <= turns.median * 0.4 then
    return turns, "Inferred turns", "Low"
  end
end

local function Recommendation(marked, turns, visible)
  local estimate, source, confidence = Estimate(marked, turns)
  if not estimate then return end
  -- Allow for late reactions and the visible edge of the current minimap.
  local margin = estimate == turns and 0.9 or 0.95
  local radius = floor(min(estimate.low * margin, visible or math.huge))
  if radius >= 1 then return radius, source, confidence end
end

function R.RecommendedRadius()
  local marked, turns = Collect()
  return Recommendation(marked, turns, H.MinimapRadius())
end

local function Describe(stats)
  if stats.count == 0 then return "No usable samples" end
  return ("%d used   ·   %.1f yd median   ·   %d rejected"):format(stats.count, stats.median, stats.rejected)
end

local function Refresh(scan)
  if not window or not window:IsShown() then return end
  local w = window
  if scan then
    w.marked, w.turns = Collect()
    w.manual:SetText(Describe(w.marked))
    w.auto:SetText(Describe(w.turns))
  end
  local visible, approximate = H.MinimapRadius()
  w.visible:SetText(visible and ((approximate and "~" or "") .. ("%.1f yd"):format(visible)) or "Unavailable")
  local radius, source, confidence = Recommendation(w.marked, w.turns, visible)
  w.recommended = radius
  if radius then
    w.source:SetText(source .. "   ·   " .. confidence .. " confidence")
  else
    w.source:SetText("Need 3 consistent marks or 8 consistent turns.")
  end
  w.apply:SetShown(w.recommended ~= nil)
  w.suggestion:SetText(w.recommended and (w.recommended .. " yd before route safety margins") or "Not enough evidence")
  local value = H.settings().detectionYards or 0
  w.current:SetText(value > 0 and (value .. " yd") or "Not set (Exact)")
  w.key:SetText("Mark herb sighting: " .. (GetBindingKey("FFFHERBSIGHTING") or "Unbound"))
  w.cancel:SetShown(mark ~= nil)
end

local function Feedback(text)
  if window and window:IsShown() then window.status:SetText(text) else Addon:Print(text) end
end

function H.ClearSighting()
  if not mark then return end
  M:CancelTimer(mark.timer)
  mark = nil
  if window and window:IsShown() then
    window.cancel:Hide()
    window.status:SetText("Sighting cancelled.")
  end
end

_G.BINDING_NAME_FFFHERBSIGHTING = "Mark herb sighting"
function _G.FictiveFixesForever_HerbSighting()
  if not M:IsEnabled() then return end
  if M.paused then Feedback("Resume the session before marking a herb."); return end
  local x, y, map = H.PlayerPosition()
  if not x or not H.MapYards(map) then
    H.ClearSighting()
    Feedback("Cannot measure herb distance on this map.")
    return
  end
  H.ClearSighting()
  mark = {x = x, y = y, map = map, time = GetTime()}
  mark.timer = M:ScheduleTimer(function()
    mark = nil
    Feedback("Herb sighting expired. Mark another herb to try again.")
    Refresh(false)
  end, 45)
  Feedback("Herb marked. Gather that herb within 45 seconds.")
  Refresh(false)
end

function H.MeasureSighting(entry)
  if mark then
    local start = mark
    M:CancelTimer(start.timer)
    mark = nil
    local elapsed = GetTime() - start.time
    local x, y, map = H.PlayerPosition()
    if x and start.map == map and elapsed <= 45 then
      local width, height = H.MapYards(map)
      local yards = Distance((x - start.x) * width, (y - start.y) * height)
      if yards >= 5 and yards <= min(500, elapsed * 24 + 6) then
        entry.sighting = floor(yards + 0.5)
        Feedback(entry.name .. ": marked at about " .. entry.sighting .. " yd.")
      end
    end
    if not entry.sighting then Feedback("Sighting expired or position changed too far. Mark another herb.") end
  end
  if not entry.sighting and entry.point then entry.turnYards = Turn(M.log.route, entry.point) end
  Refresh(true)
end

local function CreateWindow()
  local w = CreateFrame("Frame", nil, UIParent)
  w:SetSize(535, 440)
  w:SetPoint("CENTER")
  w:SetFrameStrata("FULLSCREEN_DIALOG")
  w:SetClampedToScreen(true)
  w:EnableMouse(true)
  w:SetMovable(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", w.StartMoving)
  w:SetScript("OnDragStop", w.StopMovingOrSizing)
  w.bg = w:CreateTexture(nil, "BACKGROUND")
  w.bg:SetAllPoints()
  w.title = H.Label(w, "GameFontNormalLarge", "TOPLEFT", 18, -16, "Herb detection range")
  H.Action(w, "Close", -12, 58, function() w:Hide() end, -12)
  w.key = H.Label(w, "GameFontNormal", "TOPLEFT", 18, -53)
  H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -77, "Set the key in Key Bindings > AddOns > Fictive Fixes Forever.")
  H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -96, "Press it when a dot first appears, then gather that herb. Works with this window closed.")
  w.status = H.Label(w, "GameFontNormalSmall", "TOPLEFT", 18, -127)
  w.cancel = H.Action(w, "Cancel mark", -12, 102, H.ClearSighting, -120)
  local function Row(label, y)
    H.Label(w, "GameFontNormal", "TOPLEFT", 18, y, label)
    return H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 180, y)
  end
  w.manual = Row("Marked sightings", -164)
  w.auto = Row("Inferred turns", -191)
  w.visible = Row("Minimap radius", -218)
  w.source = Row("Estimate source", -245)
  w.suggestion = Row("Recommended", -272)
  w.current = Row("Current default", -299)
  H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -335, "Turns are guesses. The recommendation uses the safer end of the sample range.")
  H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -355, "Zoom out first. For saved routes, choose View > Use recommended.")
  H.Action(w, "Back to routes", -379, 143, R.Open, -396)
  w.scan = H.Action(w, "Analyze history", -220, 150, function() Refresh(true) end, -396)
  w.apply = H.Action(w, "Apply to new routes", -13, 202, function()
    Refresh(true)
    if not w.recommended then return end
    H.settings().detectionYards = w.recommended
    w.status:SetText("New routes will use Balanced with " .. w.recommended .. " yd.")
    Refresh(false)
  end, -396)
  w:SetScript("OnEvent", function() Refresh(false) end)
  w:SetScript("OnHide", w.UnregisterAllEvents)
  return w
end

function R.OpenCalibration()
  window = window or CreateWindow()
  local theme = H.themes[H.settings().theme]
  window.title:SetTextColor(unpack(theme.accent))
  window.bg:SetColorTexture(theme.base[1], theme.base[2], theme.base[3], 1)
  window:RegisterEvent("MINIMAP_UPDATE_ZOOM")
  window:RegisterEvent("UPDATE_BINDINGS")
  window:Show()
  window.status:SetText(mark and "Gather the marked herb within 45 seconds." or "Analyzed saved gathering sessions.")
  Refresh(true)
  return window
end

function R.CloseCalibration()
  if window then window:Hide() end
end
