local addonName, addonTable = ...
local Addon = LibStub("AceAddon-3.0"):NewAddon(addonName, "AceConsole-3.0", "AceEvent-3.0")
addonTable.Addon = Addon

Addon:SetDefaultModuleLibraries("AceEvent-3.0", "AceTimer-3.0")
Addon:SetDefaultModuleState(false)

local defaults = {
  char = {
    gatherTracking = "herbs",
    remindWellRested = true,
    remindXPFood = true,
  },
  profile = {
    modules = {
      ["*"] = true,
      QuestieTrackerHover = false,
      MBBButtonScale = false,
      WellRestedQuestGuard = false,
    },
    bisBadgeStyle = "center",
    bisSpecIconPlacement = "topRight",
    bisSpecIconSize = 10,
    mbbButtonScale = 1,
    herbPanel = {
      lists = {},
      selectedList = "",
      showPanel = true,
      position = {point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -28, y = -180},
    },
  },
}

function Addon:OnInitialize()
  self.db = LibStub("AceDB-3.0"):New("FictiveFixesForeverDB", defaults, true)
  local char = self.db.char
  char.bisContentScale = char.bisContentScale or char.balanceDruidBiSContentScale
  char.bisDetailsPosition = char.bisDetailsPosition or char.balanceDruidBiSDetailsPosition
  char.balanceDruidBiSContentScale, char.balanceDruidBiSDetailsPosition = nil, nil
  self.db.RegisterCallback(self, "OnProfileChanged", "ApplyModuleStates")
  self.db.RegisterCallback(self, "OnProfileCopied", "ApplyModuleStates")
  self.db.RegisterCallback(self, "OnProfileReset", "ApplyModuleStates")

  self:ApplyModuleStates()
  self:InitializeOptions()
  self:CreateMinimapButton()
  self:RegisterChatCommand("fff", "OpenSettings")
  self:RegisterChatCommand("fictivefixesforever", "OpenSettings")
end

function Addon:ApplyModuleStates()
  local modules = self.db.profile.modules
  local legacy = rawget(modules, "BalanceDruidBiS")
  if legacy ~= nil then
    if rawget(modules, "BiS") == nil then modules.BiS = legacy end
    modules.BalanceDruidBiS = nil
  end
  for name, module in self:IterateModules() do
    local enabled = modules[name]
    if not self:IsEnabled() then
      module:SetEnabledState(enabled)
    elseif enabled then
      self:EnableModule(name)
    else
      self:DisableModule(name)
    end
  end
end

function Addon:SetFeatureEnabled(name, enabled)
  self:GetModule(name)
  self.db.profile.modules[name] = enabled
  self:ApplyModuleStates()
end
