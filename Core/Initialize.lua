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
    bisTooltipMode = "summary",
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

-- Check the saved root before AceDB can install defaults or change profile keys.
-- Version 1 keeps the original AceDB layout. Migrate characters and profiles
-- on first use, since another character may not have logged in since the update.
local schema = 1
addonTable.schema = schema
local function CheckRoot(saved)
  if saved == nil then return end
  if type(saved) ~= "table" then return "Invalid SavedVariables root." end
  if saved.fffVersion ~= nil and saved.fffVersion ~= schema then return "Unsupported FictiveFixesForever data version." end
  for _, group in ipairs({"profiles", "char", "namespaces", "profileKeys"}) do
    local records = saved[group]
    if records ~= nil then
      if type(records) ~= "table" then return "Invalid database section: " .. group end
      for _, record in pairs(records) do
        if type(record) ~= (group == "profileKeys" and "string" or "table") then return "Invalid record in " .. group end
      end
    end
  end
  for _, profile in pairs(saved.profiles or {}) do
    for _, key in ipairs({"modules", "herbSession", "herbPanel"}) do
      if profile[key] ~= nil and type(profile[key]) ~= "table" then return "Invalid profile section: " .. key end
    end
    local panel = profile.herbPanel
    if panel and panel.lists ~= nil and type(panel.lists) ~= "table" then return "Invalid herb lists." end
    if profile.herbSession and profile.herbSession.theme and not addonTable.Harvest.themeNames[profile.herbSession.theme] then
      return "Unknown tracker theme."
    end
  end
end

function Addon:OnInitialize()
  local issue = CheckRoot(FictiveFixesForeverDB)
  addonTable.databaseProblem = issue
  -- A private, temporary database lets AceAddon initialize its module options
  -- without opening the unsupported saved table. No feature can run on it.
  self.db = LibStub("AceDB-3.0"):New(issue and {} or "FictiveFixesForeverDB", defaults, true)
  self:InitializeOptions()
  if issue then
    local function Explain() self:Print(issue .. " Features disabled. Back up SavedVariables before recovery.") end
    self:RegisterChatCommand("fff", Explain)
    self:RegisterChatCommand("fictivefixesforever", Explain)
    Explain()
    return
  end
  MigrateBiSWindowSettings(self.db.char)
  if FictiveFixesForeverDB then FictiveFixesForeverDB.fffVersion = schema end
  addonTable.Pricing.InitializeMerchants(self)
  self.db.RegisterCallback(self, "OnProfileChanged", "ApplyModuleStates")
  self.db.RegisterCallback(self, "OnProfileCopied", "ApplyModuleStates")
  self.db.RegisterCallback(self, "OnProfileReset", "ApplyModuleStates")

  self:ApplyModuleStates()
  self:CreateMinimapButton()
  self:RegisterChatCommand("fff", "OpenSettings")
  self:RegisterChatCommand("fictivefixesforever", "OpenSettings")
end

function Addon:ApplyModuleStates()
  if addonTable.databaseProblem then return end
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
  if addonTable.databaseProblem then return end
  self:GetModule(name)
  self.db.profile.modules[name] = enabled
  self:ApplyModuleStates()
end
