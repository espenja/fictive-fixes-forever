-- Apply a temporary scale after MiniMapButtonBag lays out its buttons.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("MBBButtonScale")
Module.displayName = "MiniMapButtonBag Reborn button size"
Module.description = "Override the size of the MiniMapButtonBag Reborn launcher and its collected buttons."

local minScale, maxScale = 0.10, 1.50
Module.options = {
  type = "group",
  name = "Override settings",
  inline = true,
  args = {
    scale = {
      type = "range",
      name = "Button size",
      desc = "Applies to the launcher and collected buttons. MiniMapButtonBag Reborn's own size setting is kept for when the override is disabled.",
      min = minScale,
      max = maxScale,
      step = 0.01,
      isPercent = true,
      disabled = function() return not Module:IsEnabled() end,
      get = function() return Addon.db.profile.mbbButtonScale end,
      set = function(_, value)
        Addon.db.profile.mbbButtonScale = math.max(minScale, math.min(maxScale, value))
        Module:Refresh()
      end,
    },
  },
}

function Module:OnEnable()
  if C_AddOns.IsAddOnLoaded("MBB") then
    self:Connect()
  else
    self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
    Addon:Print("MiniMapButtonBag Reborn button size is inactive until MiniMapButtonBag Reborn loads.")
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "MBB" then
    self:UnregisterEvent("ADDON_LOADED")
    self:Connect()
  end
end

local function HookPositions(self)
  -- The hook survives disable. Profile callbacks below do not.
  if self.hooked then return true end
  if type(MBB_SetPositions) ~= "function" or not MBB_MinimapButtonFrame or type(MBB_Buttons) ~= "table" then
    Addon:Print("MiniMapButtonBag Reborn button size is inactive: this version is not supported.")
    return false
  end
  hooksecurefunc("MBB_SetPositions", function()
    if self:IsEnabled() then self:ApplyScale() end
  end)
  self.hooked = true
  return true
end

function Module:Connect()
  if not HookPositions(self) then return end
  local db = Addon.db
  db.RegisterCallback(self, "OnProfileChanged", "Refresh")
  db.RegisterCallback(self, "OnProfileCopied", "Refresh")
  db.RegisterCallback(self, "OnProfileReset", "Refresh")
  self:Refresh()
end

local function RefreshAfterCombat(self)
  if not self.combatFrame then
    -- A pending restore must survive AceEvent's module-disable cleanup.
    local frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(eventFrame)
      eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
      self:Refresh()
    end)
    self.combatFrame = frame
  end
  self.combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end

function Module:Refresh()
  if not self.hooked or not MBB_Options then return end
  if InCombatLockdown() then return RefreshAfterCombat(self) end
  -- MBB restores its own sizes first. The hook reapplies ours only while enabled.
  MBB_SetPositions()
end

function Module:ApplyScale()
  if InCombatLockdown() then
    self:Refresh()
    return
  end
  local scale = Addon.db.profile.mbbButtonScale
  MBB_MinimapButtonFrame:SetScale(scale)
  for _, name in ipairs(MBB_Buttons) do
    local button = _G[name]
    if button and button.isvisible and (not button.hasParentFrame or button.parentisvisible) then
      button:SetScale((button.oscale or 1) * scale)
    end
  end
end

function Module:OnDisable()
  Addon.db.UnregisterAllCallbacks(self)
  self:Refresh()
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("MBBButtonScale") end
