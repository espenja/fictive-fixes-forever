-- Load saved settings and apply each profile's module choices.
local addonName, addonTable = ...
if addonTable.Startup then addonTable.Startup.EndFileGroup("Bundled libraries") end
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
      WhisperCleanup = false,
    },
    bisBadgeStyle = "center",
    bisSpecIconPlacement = "topRight",
    bisSpecIconSize = 10,
    mbbButtonScale = 1,
    whisperCleanupMinMessages = 5,
    herbPanel = {
      lists = {},
      selectedList = "",
      showPanel = true,
      position = {point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -28, y = -180},
    },
  },
}

-- Window settings belong to the character, but the old enable flag can appear in any profile.
local function MigrateBiSWindowSettings(char)
  char.bisContentScale = char.bisContentScale or char.balanceDruidBiSContentScale
  char.bisDetailsPosition = char.bisDetailsPosition or char.balanceDruidBiSDetailsPosition
  char.balanceDruidBiSContentScale, char.balanceDruidBiSDetailsPosition = nil, nil
end

local function MigrateBiSModuleFlag(modules)
  -- AceDB's wildcard default hides whether the profile has an explicit BiS setting.
  local legacy = rawget(modules, "BalanceDruidBiS")
  if legacy == nil then return end
  if rawget(modules, "BiS") == nil then modules.BiS = legacy end
  modules.BalanceDruidBiS = nil
end

function Addon:OnInitialize()
  self.db = LibStub("AceDB-3.0"):New("FictiveFixesForeverDB", defaults, true)
  MigrateBiSWindowSettings(self.db.char)
  addonTable.Pricing.InitializeMerchants(self)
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
  MigrateBiSModuleFlag(modules)
  for name, module in self:IterateModules() do
    local enabled = modules[name]
    -- Before startup, let AceAddon enable modules in load order.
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
