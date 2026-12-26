-- Register native settings pages and create the addon's minimap buttons.
local addonName, addonTable = ...
local Addon = addonTable.Addon
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceConfig = LibStub("AceConfig-3.0")

local function CreateModuleOptions(addon, name, module)
  local settings = module.options
  local pages = settings and settings.childGroups
  if settings and not pages then settings.order = 2 end
  local page = {
    type = "group",
    name = module.displayName or name,
    args = {
      enabled = {
        type = "toggle",
        name = "Enable",
        desc = module.description or ("Enable the " .. name .. " module."),
        order = 1,
        get = function() return addon.db.profile.modules[name] end,
        set = function(_, value) addon:SetFeatureEnabled(name, value) end,
      },
    },
  }
  if pages then
    page.childGroups = pages
    for key, group in pairs(settings.args) do page.args[key] = group end
    if module == (addonTable.Harvest and addonTable.Harvest.module) then
      for key, group in pairs(page.args) do
        if key ~= "enabled" and not group.disabled then
          group.disabled = function() return not module:IsEnabled() or module.loadProblem ~= nil end
        end
      end
    end
  else
    page.args.settings = settings
  end
  return page
end

function Addon:InitializeOptions()
  self.options = {
    type = "group",
    name = addonName,
    args = {
      general = {
        type = "group",
        name = "General",
        order = 1,
        args = {
          description = {
            type = "description",
            name = "A personal collection of useful features. Choose a module under FictiveFixesForever to change its settings.",
            order = 1,
          },
          database = {
            type = "execute", name = "Manage saved data", order = 2,
            func = function() addonTable.Database.Open() end,
          },
        },
      },
      profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db),
    },
  }
  self.options.args.profiles.order = 2

  AceConfig:RegisterOptionsTable(addonName, self.options)
  self.settingsPanel, self.settingsCategoryID = AceConfigDialog:AddToBlizOptions(addonName, addonName)

  for name, module in self:IterateModules() do
    local appName = addonName .. "_" .. name
    local page = CreateModuleOptions(self, name, module)
    AceConfig:RegisterOptionsTable(appName, page)
    module.settingsPanel, module.settingsCategoryID = AceConfigDialog:AddToBlizOptions(
      appName, page.name, self.settingsCategoryID
    )
  end
end

function Addon:OpenSettings()
  Settings.OpenToCategory(self.settingsCategoryID)
end

local function HideButtonTooltip(frame)
  if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
end

local function CreateMinimapButton(name, iconPath, point, x, y)
  local button = CreateFrame("Button", name, Minimap)
  button:SetSize(31, 31)
  button:SetPoint(point, Minimap, point, x, y)
  button:SetFrameStrata("MEDIUM")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(iconPath)
  icon:SetSize(21, 21)
  icon:SetPoint("CENTER", 1, 1)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  local mask = button:CreateMaskTexture()
  mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(icon)
  icon:AddMaskTexture(mask)

  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  button:SetScript("OnLeave", HideButtonTooltip)
  return button
end

local function CreateWindowMinimapButton(name, iconPath, point, x, y, module)
  local button = CreateMinimapButton(name, iconPath, point, x, y)
  button:RegisterForClicks("LeftButtonUp")
  button:SetScript("OnClick", function()
    if module:IsEnabled() then
      module:OpenPanel()
    else
      module:OpenSettings()
    end
  end)
  button:SetScript("OnEnter", function(frame)
    GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
    GameTooltip:SetText(module.displayName)
    GameTooltip:AddLine(module:IsEnabled() and "Click to open this window." or "Click to open its settings.", 1, 1, 1)
    GameTooltip:Show()
  end)
  return button
end

function Addon:CreateMinimapButton()
  -- MBB discovers named, clickable children of Minimap and manages their placement.
  local button = CreateMinimapButton(
    "FictiveFixesForeverMinimapButton", "Interface\\Icons\\INV_Misc_Gear_01", "BOTTOMLEFT", 7, 7
  )
  local bis = self:GetModule("BiS")
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  button:SetScript("OnClick", function(_, mouseButton)
    if mouseButton == "LeftButton" then
      self:OpenSettings()
    elseif mouseButton == "RightButton" and bis.active then
      bis:Open()
    end
  end)
  button:SetScript("OnEnter", function(frame)
    GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
    GameTooltip:SetText(addonName)
    GameTooltip:AddLine("Left-click to open settings.", 1, 1, 1)
    if bis.active then
      GameTooltip:AddLine("Right-click to open Best in Slot.", 1, 1, 1)
    end
    GameTooltip:Show()
  end)
  self.herbPanelMinimapButton = CreateWindowMinimapButton(
    "FictiveFixesForeverHerbPanelMinimapButton",
    "Interface\\Icons\\INV_Misc_Herb_01",
    "BOTTOMRIGHT",
    -7,
    7,
    self:GetModule("HerbPanel")
  )
  self.alchemyProfitsMinimapButton = CreateWindowMinimapButton(
    "FictiveFixesForeverAlchemyProfitsMinimapButton",
    "Interface\\Icons\\Trade_Alchemy",
    "TOPLEFT",
    7,
    -7,
    self:GetModule("AlchemyProfits")
  )
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("Core") end
