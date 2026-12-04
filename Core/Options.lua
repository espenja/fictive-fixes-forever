local addonName, addonTable = ...
local Addon = addonTable.Addon
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

function Addon:InitializeOptions()
  local moduleOptions = {
    description = {
      type = "description",
      name = "Each feature is a separate module. No feature modules have been added yet.",
      order = 1,
      hidden = function()
        return next(self.modules) ~= nil
      end,
    },
  }

  for moduleName, module in self:IterateModules() do
    local name = moduleName
    moduleOptions["module_" .. name] = {
      type = "group",
      name = module.displayName or name,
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
        settings = module.options,
      },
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
            name = "A personal collection of small fixes and useful features. Feature settings appear under Modules.",
            order = 1,
          },
        },
      },
      modules = {
        type = "group",
        name = "Modules",
        order = 2,
        args = moduleOptions,
      },
      profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db),
    },
  }
  self.options.args.profiles.order = 3

  LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, self.options)
  self.settingsPanel, self.settingsCategoryID = AceConfigDialog:AddToBlizOptions(addonName, addonName)
end

function Addon:OpenSettings()
  Settings.OpenToCategory(self.settingsCategoryID)
end

function Addon:CreateMinimapButton()
  -- MBB discovers named, clickable children of Minimap and manages their placement.
  local button = CreateFrame("Button", "FictiveFixesForeverMinimapButton", Minimap)
  local bis = self:GetModule("BalanceDruidBiS")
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
      GameTooltip:AddLine("Right-click to open Balance Druid BiS.", 1, 1, 1)
    end
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function(frame)
    if GameTooltip:IsOwned(frame) then
      GameTooltip:Hide()
    end
  end)
end
