local addonName, addonTable = ...
local Addon = addonTable.Addon
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceConfig = LibStub("AceConfig-3.0")

function Addon:InitializeOptions()
  local modulePages = {}
  for moduleName, module in self:IterateModules() do
    local name = moduleName
    local appName = addonName .. "_" .. name
    local pageName = module.displayName or name
    local settings = module.options
    if settings then
      local orderedSettings = {}
      for key, value in pairs(settings) do
        orderedSettings[key] = value
      end
      orderedSettings.order = 2
      settings = orderedSettings
    end

    AceConfig:RegisterOptionsTable(appName, {
      type = "group",
      name = pageName,
      args = {
        enabled = {
          type = "toggle",
          name = "Enable",
          desc = module.description or ("Enable the " .. name .. " module."),
          order = 1,
          get = function()
            return self.db.profile.modules[name]
          end,
          set = function(_, value)
            self:SetFeatureEnabled(name, value)
          end,
        },
        settings = settings,
      },
    })
    modulePages[#modulePages + 1] = {
      appName = appName,
      name = pageName,
      module = module,
    }
  end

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
        },
      },
      profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db),
    },
  }
  self.options.args.profiles.order = 2

  AceConfig:RegisterOptionsTable(addonName, self.options)
  self.settingsPanel, self.settingsCategoryID = AceConfigDialog:AddToBlizOptions(addonName, addonName)

  for _, page in ipairs(modulePages) do
    page.module.settingsPanel, page.module.settingsCategoryID = AceConfigDialog:AddToBlizOptions(
      page.appName,
      page.name,
      self.settingsCategoryID
    )
  end
end

function Addon:OpenSettings()
  Settings.OpenToCategory(self.settingsCategoryID)
end

local function CreateWindowMinimapButton(addon, name, iconPath, point, relativePoint, x, y, title, module)
  local button = CreateFrame("Button", name, Minimap)
  button:SetSize(31, 31)
  button:SetPoint(point, Minimap, relativePoint, x, y)
  button:SetFrameStrata("MEDIUM")
  button:RegisterForClicks("LeftButtonUp")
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

  button:SetScript("OnClick", function()
    if module:IsEnabled() then
      module:OpenPanel()
    else
      module:OpenSettings()
    end
  end)
  button:SetScript("OnEnter", function(frame)
    GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(module:IsEnabled() and "Click to open this window." or "Click to open its settings.", 1, 1, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function(frame)
    if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
  end)
  return button
end

function Addon:CreateMinimapButton()
  -- MBB discovers named, clickable children of Minimap and manages their placement.
  local button = CreateFrame("Button", "FictiveFixesForeverMinimapButton", Minimap)
  local bis = self:GetModule("BiS")
  local herbPanel = self:GetModule("HerbPanel")
  local alchemyProfits = self:GetModule("AlchemyProfits")
  button:SetSize(31, 31)
  button:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", 7, 7)
  button:SetFrameStrata("MEDIUM")
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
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
  button:SetScript("OnLeave", function(frame)
    if GameTooltip:IsOwned(frame) then
      GameTooltip:Hide()
    end
  end)
  self.herbPanelMinimapButton = CreateWindowMinimapButton(
    self,
    "FictiveFixesForeverHerbPanelMinimapButton",
    "Interface\\Icons\\INV_Misc_Herb_01",
    "BOTTOMRIGHT",
    "BOTTOMRIGHT",
    -7,
    7,
    "Herb panel",
    herbPanel
  )
  self.alchemyProfitsMinimapButton = CreateWindowMinimapButton(
    self,
    "FictiveFixesForeverAlchemyProfitsMinimapButton",
    "Interface\\Icons\\Trade_Alchemy",
    "TOPLEFT",
    "TOPLEFT",
    7,
    -7,
    "Alchemy profits",
    alchemyProfits
  )
end
