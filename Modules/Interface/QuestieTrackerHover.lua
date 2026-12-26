-- Hide Questie's tracker outside its bounds without changing how it handles clicks.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("QuestieTrackerHover")
Module.displayName = "Questie tracker: show on hover"
Module.description = "Make Questie's tracker invisible until the cursor is over it. Requires Questie."

local function IsCursorOver(frame)
  local left, bottom, width, height = frame:GetRect()
  if not (left and bottom and width and height) then
    return false
  end

  -- Check the bounds directly so this also works with Questie's click-through lock.
  local x, y = GetCursorPosition()
  local scale = frame:GetEffectiveScale()
  x, y = x / scale, y / scale
  return x >= left and x <= left + width and y >= bottom and y <= bottom + height
end

function Module:OnEnable()
  if C_AddOns.IsAddOnLoaded("Questie") then
    self:StartWatching()
  else
    self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "Questie" then
    self:UnregisterEvent("ADDON_LOADED")
    self:StartWatching()
  end
end

function Module:StartWatching()
  self:UpdateVisibility()
end

function Module:RestoreTrackerAlpha()
  if self.tracker and self.tracker:GetAlpha() == 0 then
    self.tracker:SetAlpha(self.trackerAlpha)
  end
  self.tracker, self.trackerAlpha = nil, nil
end

function Module:UpdateVisibility()
  local tracker = _G.Questie_BaseFrame
  if self.tracker and tracker ~= self.tracker then
    self:RestoreTrackerAlpha()
  end
  local visible = tracker and tracker:IsVisible()
  local interval = visible and 0.05 or 0.25
  if self.interval ~= interval then
    if self.hoverTimer then self:CancelTimer(self.hoverTimer) end
    self.interval = interval
    self.hoverTimer = self:ScheduleRepeatingTimer("UpdateVisibility", interval)
  end
  if not visible then return end
  if IsCursorOver(tracker) then
    if self.tracker then self:RestoreTrackerAlpha() end
    return
  end

  -- Save only the alpha we replace, so Questie's own changes survive hover and disable.
  local alpha = tracker:GetAlpha()
  if alpha ~= 0 then
    self.tracker, self.trackerAlpha = tracker, alpha
    -- Quest-item children can protect the tracker, but SetAlpha is not restricted.
    tracker:SetAlpha(0)
  end
end

function Module:OnDisable()
  self:UnregisterAllEvents()
  if self.hoverTimer then
    self:CancelTimer(self.hoverTimer)
    self.hoverTimer, self.interval = nil, nil
  end
  self:RestoreTrackerAlpha()
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("QuestieTrackerHover") end
