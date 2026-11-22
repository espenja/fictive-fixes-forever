local _, addonTable = ...
local Addon = addonTable.Addon
-- Keep the existing module key so profile enable settings carry over.
local Module = Addon:NewModule("FindHerbsWarning")
Module.displayName = "Gather Tracking"
Module.description = "Warn when your selected gathering tracker is available but turned off."

local spellIDs = {
  herbs = 2383,
  mining = 2580,
}

Module.options = {
  type = "group",
  name = "Tracking settings",
  inline = true,
  args = {
    tracking = {
      type = "select",
      style = "radio",
      name = "Warn when tracking is off",
      desc = "Choose one tracking type for this character.",
      values = {herbs = "Find Herbs", mining = "Find Minerals"},
      sorting = {"herbs", "mining"},
      get = function() return Addon.db.char.gatherTracking end,
      set = function(_, value)
        Addon.db.char.gatherTracking = value
        if Module:IsEnabled() and Module.frame then
          Module:UpdateWarning()
        end
      end,
    },
  },
}

local updateEvents = {
  "MINIMAP_UPDATE_TRACKING",
  "PLAYER_ENTERING_WORLD",
  "PLAYER_DEAD",
  "PLAYER_ALIVE",
  "PLAYER_UNGHOST",
  "SPELLS_CHANGED",
}

function Module:OnEnable()
  if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then
    Addon:Print("Gather Tracking is inactive: this client does not expose minimap tracking.")
    return
  end

  if not self.frame then
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -150)
    frame:SetSize(480, 50)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    frame:Hide()

    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    text:SetPoint("CENTER")
    text:SetFont(STANDARD_TEXT_FONT, 36, "THICKOUTLINE")
    text:SetTextColor(1, 0.2, 0.15)
    self.frame, self.text = frame, text
  end

  for _, event in ipairs(updateEvents) do
    self:RegisterEvent(event, "UpdateWarning")
  end
  self:UpdateWarning()
end

function Module:UpdateWarning()
  local available = false
  if not UnitIsDeadOrGhost("player") then
    local spellID = spellIDs[Addon.db.char.gatherTracking]
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
    for index = 1, C_Minimap.GetNumTrackingTypes() do
      local tracking = C_Minimap.GetTrackingInfo(index)
      if tracking and (tracking.spellID == spellID or (not tracking.spellID and name and tracking.name == name)) then
        if tracking.active then
          self.frame:Hide()
          return
        end
        available = true
        self.text:SetText(tracking.name .. " is OFF")
      end
    end
  end
  self.frame:SetShown(available)
end

function Module:OnDisable()
  self:UnregisterAllEvents()
  if self.frame then
    self.frame:Hide()
  end
end
