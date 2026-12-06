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
  self.hoverTimer = self:ScheduleRepeatingTimer("UpdateVisibility", 0.05)
end

function Module:RestoreTrackerAlpha()
  if self.tracker then
    self.tracker:SetAlpha(self.trackerAlpha)
    self.tracker, self.trackerAlpha = nil, nil
  end
end

function Module:UpdateVisibility()
  local tracker = _G.Questie_BaseFrame
  if tracker ~= self.tracker then
    self:RestoreTrackerAlpha()
    if not tracker then
      return
    end
    self.tracker, self.trackerAlpha = tracker, tracker:GetAlpha()
  end

  if not tracker or not tracker:IsVisible() then
    return
  end

  local alpha = IsCursorOver(tracker) and self.trackerAlpha or 0
  if tracker:GetAlpha() ~= alpha then
    -- Quest-item children can protect the tracker, but SetAlpha is not restricted.
    tracker:SetAlpha(alpha)
  end
end

function Module:OnDisable()
  self:UnregisterAllEvents()
  if self.hoverTimer then
    self:CancelTimer(self.hoverTimer)
    self.hoverTimer = nil
  end
  self:RestoreTrackerAlpha()
end
