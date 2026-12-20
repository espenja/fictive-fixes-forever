local addonName, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("HerbPanel")

Module.displayName = "Herb panel"
Module.description = "Track herb needs and compare saved craft costs using the lower auction or vendor price."
Module.pendingItemInfo = {}

local targets = {}
addonTable.HerbTargets = targets

local NO_LIST = "none"
local ROW_HEIGHT = 22
local CRAFT_ROW_HEIGHT = 36
local PANEL_WIDTH = 520
local PANEL_MIN_WIDTH = 360
local PANEL_MIN_HEIGHT = 120
local PANEL_RESIZE_HANDLE_SIZE = 14
local PANEL_SCROLL_STEP = 36
local PANEL_HEADER_HEIGHT = 48
local PANEL_BASE_HEIGHT = 60
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Herb_01"
local TRADE_GOODS_CLASS_ID = 7
local HERB_SUBCLASS_ID = 9
-- Full recipe materials support craft pricing; only listed herb IDs count in the herb view.
local VIAL_ITEM_IDS = {[8925] = true, [3372] = true, [18256] = true}
local HERB_CRAFT_RECIPES = {
  {itemID = 13512, name = "Flask of Supreme Power", category = "flasks", ingredients = {{13463, 20}, {13465, 6}, {13468, 1}, {8925, 1}}},
  {itemID = 13511, name = "Flask of Distilled Wisdom", category = "flasks", ingredients = {{13463, 20}, {13467, 6}, {13468, 1}, {8925, 1}}},
  {itemID = 13454, name = "Greater Arcane Elixir", category = "flasks", ingredients = {{13463, 2}, {13465, 1}, {8925, 1}}},
  {itemID = 13452, name = "Elixir of the Mongoose", category = "flasks", ingredients = {{13465, 2}, {13466, 2}, {8925, 1}}},
  {itemID = 250335, name = "Elixir of Greater Fortitude", category = "flasks", ingredients = {{8838, 3}, {8925, 1}}},
  {itemID = 250341, name = "Greater Mageblood Elixir", category = "flasks", ingredients = {{8839, 2}, {8836, 1}, {8925, 1}}},
  {itemID = 250343, name = "Elixir of Nature Power", category = "flasks", ingredients = {{13464, 3}, {8838, 1}, {8925, 1}}},
  {itemID = 20750, name = "Wizard Oil", category = "oils", ingredients = {{16204, 3}, {4625, 2}, {8925, 1}}},
  {itemID = 250337, name = "Elixir of the Owl", category = "flasks", ingredients = {{13463, 3}, {13465, 2}, {8925, 1}}},
  {itemID = 250338, name = "Elixir of Sages", category = "flasks", ingredients = {{13463, 3}, {13464, 2}, {8925, 1}}},
  {itemID = 250348, name = "Elixir of the Whale", category = "flasks", ingredients = {{13463, 2}, {8846, 1}, {8925, 1}}},
  {itemID = 274273, name = "Flask of Natural Accuracy", category = "flasks", ingredients = {{248822, 1}, {248821, 12}, {13464, 9}, {18256, 1}}},
  {itemID = 13444, name = "Major Mana Potion", category = "potions", ingredients = {{13463, 2}, {13467, 1}, {8925, 1}}},
  {itemID = 13446, name = "Major Healing Potion", category = "potions", ingredients = {{8925, 1}, {3713, 3}, {13464, 1}}},
  {itemID = 250937, name = "Major Spellblasting Potion", category = "potions", ingredients = {{13463, 2}, {13465, 1}, {8925, 1}}},
  {itemID = 250954, name = "Potion of Elemental Purging", category = "potions", ingredients = {{3819, 2}, {4625, 2}, {8925, 1}}},
  {itemID = 13457, name = "Greater Fire Protection Potion", category = "potions", ingredients = {{7068, 1}, {13463, 1}, {8925, 1}}},
  {itemID = 13459, name = "Greater Shadow Protection Potion", category = "potions", ingredients = {{3824, 1}, {13463, 1}, {8925, 1}}},
  {itemID = 13458, name = "Greater Nature Protection Potion", category = "potions", ingredients = {{7067, 1}, {13463, 1}, {8925, 1}}},
  {itemID = 13461, name = "Greater Arcane Protection Potion", category = "potions", ingredients = {{11176, 1}, {13463, 1}, {8925, 1}}},
  {itemID = 9036, name = "Magic Resistance Potion", category = "potions", ingredients = {{3358, 1}, {8831, 1}, {8925, 1}}},
  {itemID = 3387, name = "Limited Invulnerability Potion", category = "potions", ingredients = {{8839, 2}, {8845, 1}, {8925, 1}}},
  {itemID = 5634, name = "Free Action Potion", category = "potions", ingredients = {{6370, 2}, {3820, 1}, {3372, 1}}},
  {itemID = 3824, name = "Shadow Oil", category = "oils", ingredients = {{3818, 4}, {3369, 4}, {3372, 1}}},
}
local HERB_ITEM_IDS = {
  [13463] = true, [13465] = true, [13468] = true, [13467] = true,
  [13466] = true, [8838] = true, [8839] = true, [8836] = true,
  [13464] = true, [4625] = true, [248822] = true, [248821] = true,
  [3819] = true, [3818] = true, [3369] = true, [3358] = true,
  [8831] = true, [8845] = true, [3820] = true, [8846] = true,
}
local HERB_CRAFT_RECIPES_BY_ITEM_ID = {}
for _, recipe in ipairs(HERB_CRAFT_RECIPES) do
  HERB_CRAFT_RECIPES_BY_ITEM_ID[recipe.itemID] = recipe
end

-- Install each preset once per profile without replacing saved lists.
local DEFAULT_LISTS = {
  {
    id = "barrow-deeps-raid-night",
    name = "Full raid night Barrow Deeps",
    itemIDs = {
      8836, 13468, 8839, 13463, 4625, 13464,
      13467, 3358, 13465, 8831, 8838, 3819,
    },
  },
  {
    id = "flasks-elixirs-oil",
    name = "Flasks, Elixirs and Oil",
    itemIDs = {8836, 13468, 8839, 13463, 4625, 13464, 13465, 8838},
  },
  {
    id = "raid-potions",
    name = "Potions",
    itemIDs = {13463, 4625, 13464, 13467, 3358, 13465, 8831, 3819},
  },
}

local function FindList(settings, id)
  if not id or id == "" then return nil end
  for _, list in ipairs(settings.lists) do
    if list.id == id then return list end
  end
end

local function FindListByName(settings, name)
  local key = name:lower()
  for _, list in ipairs(settings.lists) do
    if list.name:lower() == key then return list end
  end
end

local function InstallDefaultLists(settings)
  settings.installedDefaultLists = settings.installedDefaultLists or {}
  for _, defaultList in ipairs(DEFAULT_LISTS) do
    if not settings.installedDefaultLists[defaultList.id] then
      if not FindList(settings, defaultList.id) and not FindListByName(settings, defaultList.name) then
        local itemIDs = {}
        for _, itemID in ipairs(defaultList.itemIDs) do
          itemIDs[#itemIDs + 1] = itemID
        end
        settings.lists[#settings.lists + 1] = {
          id = defaultList.id,
          name = defaultList.name,
          itemIDs = itemIDs,
        }
      end
      settings.installedDefaultLists[defaultList.id] = true
    end
  end

  if not settings.majorHealingAddedToPotionList then
    local potionList = FindList(settings, "raid-potions")
    if potionList then
      local hasGoldenSansam, insertAt = false, #potionList.itemIDs + 1
      for index, itemID in ipairs(potionList.itemIDs) do
        if itemID == 13464 then hasGoldenSansam = true end
        if itemID == 13467 then insertAt = index end
      end
      if not hasGoldenSansam then table.insert(potionList.itemIDs, insertAt, 13464) end
    end
    settings.majorHealingAddedToPotionList = true
  end
  if not settings.defaultListSelectionInitialized then
    if not FindList(settings, settings.selectedList) then
      local firstList = DEFAULT_LISTS[1]
      local defaultList = FindList(settings, firstList.id) or FindListByName(settings, firstList.name)
      settings.selectedList = defaultList and defaultList.id or ""
    end
    settings.defaultListSelectionInitialized = true
  end
end

local function GetSettings()
  local settings = Addon.db.profile.herbPanel
  settings.lists = settings.lists or {}
  settings.selectedList = settings.selectedList or ""
  if settings.showAllHerbs == nil then settings.showAllHerbs = false end
  if settings.showRealmCounts == nil then settings.showRealmCounts = false end
  if settings.showPanel == nil then settings.showPanel = true end
  if settings.panelScale == nil then settings.panelScale = 1 end
  if settings.collapsed == nil then settings.collapsed = false end
  settings.position = settings.position or {point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -28, y = -180}
  InstallDefaultLists(settings)
  return settings
end

local function Trim(value)
  return value:match("^%s*(.-)%s*$")
end


local function IsValidCraftAmount(value)
  local amount = tonumber(value)
  return amount ~= nil and amount >= 1 and amount <= 9999 and amount == math.floor(amount)
end

local function CopyCraftQuantities(craftQuantities)
  local copy = {}
  for itemID, amount in pairs(craftQuantities or {}) do
    itemID, amount = tonumber(itemID), tonumber(amount)
    if itemID and IsValidCraftAmount(amount) then
      copy[itemID] = amount
    end
  end
  return copy
end


local function NotifyOptions()
  local registry = LibStub("AceConfigRegistry-3.0", true)
  if registry then registry:NotifyChange(addonName) end
end

local function NewListID(settings)
  local base = "herbs-" .. time()
  local id, suffix = base, 1
  while FindList(settings, id) do
    id = base .. "-" .. suffix
    suffix = suffix + 1
  end
  return id
end

function Module:LoadDraft()
  local settings = GetSettings()
  local list = FindList(settings, settings.selectedList)
  self.draftListID = settings.selectedList
  self.draftName = list and list.name or ""
  self.draftCraftQuantities = list and CopyCraftQuantities(list.craftQuantities) or {}
end

function Module:EnsureDraft()
  local settings = GetSettings()
  if self.draftListID ~= settings.selectedList then
    self:LoadDraft()
  end
end

function Module:SaveDraft()
  self:EnsureDraft()
  local settings = GetSettings()
  local name = Trim(self.draftName or "")
  if name == "" then
    Addon:Print("Herb panel: enter a list name.")
    return
  end

  local selected = FindList(settings, settings.selectedList)
  local named = FindListByName(settings, name)
  if selected and named and selected ~= named then
    Addon:Print("Herb panel: a list already uses that name. Select it before replacing it.")
    return
  end

  local list = selected or named
  local itemIDs = list and list.itemIDs or {}
  local craftQuantities = CopyCraftQuantities(self.draftCraftQuantities)
  if next(craftQuantities) then itemIDs = {} end
  if #itemIDs == 0 and not next(craftQuantities) then
    Addon:Print("Herb panel: select a craft item before saving a new list.")
    return
  end
  if not list then
    list = {id = NewListID(settings)}
    settings.lists[#settings.lists + 1] = list
  end
  list.name = name
  list.itemIDs = itemIDs
  if next(craftQuantities) then list.targetCounts = nil end
  list.craftQuantities = craftQuantities
  settings.selectedList = list.id
  self:LoadDraft()
  if self.viewMode == "crafts" then self:RefreshCraftPrices() end
  self:RefreshPanel()
  if targets.Changed then targets.Changed(list.id) end
  NotifyOptions()
  Addon:Print("Saved herb list: " .. name)
end

function Module:DeleteSelectedList()
  local settings = GetSettings()
  local selectedID = settings.selectedList
  if selectedID == "" then return end
  for index = #settings.lists, 1, -1 do
    if settings.lists[index].id == selectedID then
      table.remove(settings.lists, index)
      break
    end
  end
  settings.selectedList = ""
  self:LoadDraft()
  if self.viewMode == "crafts" then self:RefreshCraftPrices() end
  self:RefreshPanel()
  if targets.Changed then targets.Changed(selectedID) end
  NotifyOptions()
  Addon:Print("Deleted the selected herb list.")
end

function Module:ToggleCollapsed()
  local settings = GetSettings()
  settings.collapsed = not settings.collapsed
  self:RefreshPanel()
end

function Module:ClosePanel()
  GetSettings().showPanel = false
  self:RefreshPanel()
end

function Module:OpenPanel()
  GetSettings().showPanel = true
  self:RefreshPanel()
end

function Module:ToggleView()
  self.viewMode = self.viewMode == "crafts" and "herbs" or "crafts"
  if self.viewMode == "crafts" then self:RefreshCraftPrices() end
  self:RefreshPanel()
end

function Module:ToggleCountScope()
  local settings = GetSettings()
  settings.showRealmCounts = not settings.showRealmCounts
  self:RefreshPanel()
end

function Module:RefreshPrices()
  self:RefreshCraftPrices()
  self:RefreshPanel()
end

local function GetListValues()
  local values = {[NO_LIST] = "No list selected"}
  for _, list in ipairs(GetSettings().lists) do
    values[list.id] = list.name
  end
  return values
end

local function BuildCraftTargetOptions()
  local groups = {
    flasks = {type = "group", name = "Flasks and elixirs", order = 1, inline = true, args = {}},
    potions = {type = "group", name = "Potions", order = 2, inline = true, args = {}},
    oils = {type = "group", name = "Oils", order = 3, inline = true, args = {}},
  }
  local categoryOrders = {flasks = 0, potions = 0, oils = 0}
  local hasCraftHeading = false
  for _, recipe in ipairs(HERB_CRAFT_RECIPES) do
    local itemID, name = recipe.itemID, recipe.name
    local group = groups[recipe.category]
    local rowOrder = (categoryOrders[recipe.category] + 1) * 2
    categoryOrders[recipe.category] = categoryOrders[recipe.category] + 1
    local amountName = hasCraftHeading and "" or "Crafts"
    hasCraftHeading = true
    group.args["recipe_" .. itemID] = {
      type = "toggle",
      order = rowOrder,
      name = name,
      width = "double",
      get = function()
        Module:EnsureDraft()
        return Module.draftCraftQuantities[itemID] ~= nil
      end,
      set = function(_, selected)
        Module:EnsureDraft()
        if selected then
          if not Module.draftCraftQuantities[itemID] then Module.draftCraftQuantities[itemID] = 1 end
        else
          Module.draftCraftQuantities[itemID] = nil
        end
        NotifyOptions()
      end,
    }
    group.args["amount_" .. itemID] = {
      type = "input",
      order = rowOrder + 1,
      name = amountName,
      desc = "Number of " .. name .. " crafts.",
      width = "half",
      pattern = "^%d+$",
      validate = function(_, value) return IsValidCraftAmount(value) end,
      disabled = function()
        Module:EnsureDraft()
        return Module.draftCraftQuantities[itemID] == nil
      end,
      get = function()
        Module:EnsureDraft()
        local amount = Module.draftCraftQuantities[itemID]
        return amount and tostring(amount) or ""
      end,
      set = function(_, value)
        Module:EnsureDraft()
        if not IsValidCraftAmount(value) then
          Addon:Print("Herb panel: craft amount must be a whole number from 1 to 9999.")
          NotifyOptions()
          return
        end
        Module.draftCraftQuantities[itemID] = tonumber(value)
      end,
    }
  end
  return groups
end

function Module:OpenSettings()
  Settings.OpenToCategory(self.settingsCategoryID)
end

Module.options = {
  type = "group",
  name = "Herb lists and craft targets",
  inline = true,
  args = {
    description = {
      type = "description",
      order = 1,
      name = "Choose a saved list, tick each consumable you plan to craft, and set its craft amount. The panel combines herb needs. Use the Realm button or hold Shift to include this realm's characters through Syndicator.",
    },
    showAllHerbs = {
      type = "toggle",
      order = 2,
      name = "Show all herbs in bags",
      get = function()
        return GetSettings().showAllHerbs
      end,
      set = function(_, value)
        GetSettings().showAllHerbs = value
        Module:RefreshPanel()
      end,
    },
    selectedList = {
      type = "select",
      order = 3,
      name = "List shown in game",
      values = GetListValues,
      get = function()
        local settings = GetSettings()
        return FindList(settings, settings.selectedList) and settings.selectedList or NO_LIST
      end,
      set = function(_, value)
        local settings = GetSettings()
        settings.selectedList = value == NO_LIST and "" or value
        Module:LoadDraft()
        if Module.viewMode == "crafts" then Module:RefreshCraftPrices() end
        Module:RefreshPanel()
        NotifyOptions()
      end,
    },
    listName = {
      type = "input",
      order = 4,
      name = "List name",
      get = function()
        Module:EnsureDraft()
        return Module.draftName or ""
      end,
      set = function(_, value)
        Module:EnsureDraft()
        Module.draftName = value
      end,
    },
    craftTargets = {
      type = "group",
      order = 5,
      name = "Craft items",
      desc = "Tick the consumables you plan to make, then enter how many to craft.",
      inline = true,
      args = BuildCraftTargetOptions(),
    },
    saveList = {
      type = "execute",
      order = 6,
      name = "Save list",
      desc = "Save the selected consumables and craft amounts under this list name.",
      func = function()
        Module:SaveDraft()
      end,
    },
    deleteList = {
      type = "execute",
      order = 7,
      name = "Delete selected list",
      confirm = true,
      disabled = function()
        return not FindList(GetSettings(), GetSettings().selectedList)
      end,
      func = function()
        Module:DeleteSelectedList()
      end,
    },
    showPanel = {
      type = "toggle",
      order = 8,
      name = "Show the herb panel",
      get = function()
        return GetSettings().showPanel
      end,
      set = function(_, value)
        GetSettings().showPanel = value
        Module:RefreshPanel()
      end,
    },
    panelScale = {
      type = "range",
      order = 9,
      name = "Herb panel scale",
      desc = "Scale the panel from 60% to 150%.",
      min = 0.6,
      max = 1.5,
      step = 0.05,
      isPercent = true,
      get = function()
        return GetSettings().panelScale
      end,
      set = function(_, value)
        GetSettings().panelScale = value
        Module:RefreshPanel()
      end,
    },
  },
}

local function CreateText(parent, template)
  return parent:CreateFontString(nil, "OVERLAY", template)
end

local function SetButtonLabel(button, value)
  if button.label then
    button.label:SetText(value)
  else
    button:SetText(value)
  end
end

local function CreateTextButton(parent, width, text)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, 16)
  button.label = CreateText(button, "GameFontHighlightSmall")
  button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.label:SetJustifyH("CENTER")
  SetButtonLabel(button, text)
  button.label:SetTextColor(0.9, 0.9, 0.9)
  button:SetScript("OnEnter", function(self)
    if self:IsEnabled() then
      self.label:SetTextColor(1, 0.82, 0.2)
    end
  end)
  button:SetScript("OnLeave", function(self)
    local color = self:IsEnabled() and 0.9 or 0.5
    self.label:SetTextColor(color, color, color)
  end)
  return button
end

local function RestorePanelLayout(panel, settings)
  local position, size = settings.position, settings.panelSize
  panel:ClearAllPoints()
  panel:SetScale(settings.panelScale)
  panel:SetSize(size and size.width or PANEL_WIDTH, size and size.height or PANEL_BASE_HEIGHT)
  panel:SetPoint(position.point or "TOPRIGHT", UIParent, position.relativePoint or "TOPRIGHT", position.x or -28, position.y or -180)
end

function Module:CreatePanel()
  local settings = GetSettings()
  self.viewMode = self.viewMode or "herbs"
  local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  RestorePanelLayout(panel, settings)
  panel:SetClampedToScreen(true)
  panel:SetFrameStrata("MEDIUM")
  panel:SetMovable(true)
  panel:SetResizable(true)
  if panel.SetResizeBounds then
    panel:SetResizeBounds(PANEL_MIN_WIDTH, PANEL_MIN_HEIGHT)
  elseif panel.SetMinResize then
    panel:SetMinResize(PANEL_MIN_WIDTH, PANEL_MIN_HEIGHT)
  end
  panel:EnableMouse(true)
  panel:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
  panel:SetBackdropColor(0, 0, 0, 0.68)

  local header = CreateFrame("Frame", nil, panel)
  header:SetHeight(PANEL_HEADER_HEIGHT)
  header:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
  header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function()
    panel:StartMoving()
  end)
  header:SetScript("OnDragStop", function()
    panel:StopMovingOrSizing()
    local point, _, relativePoint, x, y = panel:GetPoint(1)
    local currentSettings = GetSettings()
    currentSettings.position = {
      point = point or "TOPRIGHT",
      relativePoint = relativePoint or "TOPRIGHT",
      x = x or -28,
      y = y or -180,
    }
  end)

  local title = CreateText(header, "GameFontNormal")
  title:SetPoint("TOPLEFT", header, "TOPLEFT", 8, -4)
  title:SetJustifyH("LEFT")

  local hint = CreateText(header, "GameFontDisableSmall")
  hint:SetPoint("TOPRIGHT", header, "TOPRIGHT", -8, -5)
  hint:SetWidth(145)
  hint:SetJustifyH("RIGHT")

  local divider = panel:CreateTexture(nil, "BORDER")
  divider:SetColorTexture(1, 1, 1, 0.12)
  divider:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -26)
  divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -26)
  divider:SetHeight(1)

  local controlsHeader = CreateFrame("Frame", nil, panel)
  controlsHeader:SetHeight(20)
  controlsHeader:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -28)
  controlsHeader:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -28)

  local closeButton = CreateTextButton(controlsHeader, 22, "x")
  closeButton:SetPoint("RIGHT", controlsHeader, "RIGHT", -8, 0)
  closeButton:SetScript("OnClick", function()
    Module:ClosePanel()
  end)
  local collapseButton = CreateTextButton(controlsHeader, 20, "-")
  collapseButton:SetPoint("RIGHT", closeButton, "LEFT", -3, 0)
  collapseButton:SetScript("OnClick", function()
    Module:ToggleCollapsed()
  end)
  local settingsButton = CreateTextButton(controlsHeader, 56, "Options")
  settingsButton:SetPoint("RIGHT", collapseButton, "LEFT", -3, 0)
  settingsButton:SetScript("OnClick", function()
    Module:OpenSettings()
  end)
  local viewButton = CreateTextButton(controlsHeader, 52, self.viewMode == "crafts" and "Herbs" or "Crafts")
  viewButton:SetPoint("RIGHT", settingsButton, "LEFT", -3, 0)
  viewButton:SetScript("OnClick", function()
    Module:ToggleView()
  end)
  local scopeButton = CreateTextButton(controlsHeader, 56, settings.showRealmCounts and "Bags" or "Realm")
  scopeButton:SetPoint("RIGHT", viewButton, "LEFT", -3, 0)
  scopeButton:SetScript("OnClick", function()
    Module:ToggleCountScope()
  end)
  local refreshButton = CreateTextButton(controlsHeader, 50, "Refresh")
  refreshButton:SetPoint("RIGHT", scopeButton, "LEFT", -3, 0)
  refreshButton:SetScript("OnClick", function()
    Module:RefreshPrices()
  end)
  refreshButton:SetScript("OnEnter", function(button)
    button.label:SetTextColor(1, 0.82, 0.2)
    if not GameTooltip then return end
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:AddLine("Prices use Auctionator's latest scan.")
    GameTooltip:AddLine("Net profit includes the 5% auction cut, not listing deposits.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  refreshButton:SetScript("OnLeave", function(button)
    button.label:SetTextColor(0.9, 0.9, 0.9)
    if GameTooltip then GameTooltip:Hide() end
  end)
  local scrollFrame = CreateFrame("ScrollFrame", nil, panel)
  scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -52)
  scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -PANEL_RESIZE_HANDLE_SIZE, 0)
  scrollFrame:EnableMouseWheel(true)
  local rowContainer = CreateFrame("Frame", nil, scrollFrame)
  rowContainer:SetSize(math.max(1, panel:GetWidth() - PANEL_RESIZE_HANDLE_SIZE), 1)
  scrollFrame:SetScrollChild(rowContainer)
  scrollFrame:SetScript("OnSizeChanged", function(frame)
    rowContainer:SetWidth(math.max(1, frame:GetWidth()))
  end)
  scrollFrame:SetScript("OnMouseWheel", function(frame, delta)
    local maximum = frame:GetVerticalScrollRange()
    local offset = frame:GetVerticalScroll() - delta * PANEL_SCROLL_STEP
    frame:SetVerticalScroll(math.max(0, math.min(maximum, offset)))
  end)

  local resizeHandle = CreateFrame("Frame", nil, panel)
  resizeHandle:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
  resizeHandle:SetSize(PANEL_RESIZE_HANDLE_SIZE, PANEL_RESIZE_HANDLE_SIZE)
  resizeHandle:SetFrameLevel(panel:GetFrameLevel() + 6)
  resizeHandle:EnableMouse(true)
  local resizeGrip = resizeHandle:CreateTexture(nil, "ARTWORK")
  resizeGrip:SetAllPoints()
  resizeGrip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  resizeHandle:SetScript("OnEnter", function()
    resizeGrip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  end)
  resizeHandle:SetScript("OnLeave", function()
    resizeGrip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  end)
  local resizeStartWidth, resizeStartHeight
  resizeHandle:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    resizeStartWidth, resizeStartHeight = panel:GetSize()
    local left = panel:GetLeft() - UIParent:GetLeft()
    local top = panel:GetTop() - UIParent:GetTop()
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top)
    panel:StartSizing("BOTTOMRIGHT")
  end)
  local function StopResize()
    if not resizeStartWidth then return end
    panel:StopMovingOrSizing()
    local width, height = panel:GetSize()
    local currentSettings = GetSettings()
    if width ~= resizeStartWidth or height ~= resizeStartHeight then
      currentSettings.panelSize = {width = width, height = height}
    end
    currentSettings.position = {
      point = "TOPLEFT",
      relativePoint = "TOPLEFT",
      x = panel:GetLeft() - UIParent:GetLeft(),
      y = panel:GetTop() - UIParent:GetTop(),
    }
    resizeStartWidth, resizeStartHeight = nil, nil
    Module:RefreshPanel()
  end
  resizeHandle:SetScript("OnMouseUp", function(_, button)
    if button == "LeftButton" then StopResize() end
  end)


  self.panel = panel
  self.header = header
  self.controlsHeader = controlsHeader
  self.headerDivider = divider
  self.title = title
  self.hint = hint
  self.closeButton = closeButton
  self.collapseButton = collapseButton
  self.settingsButton = settingsButton
  self.viewButton = viewButton
  self.scopeButton = scopeButton
  self.refreshButton = refreshButton
  self.scrollFrame = scrollFrame
  self.rowContainer = rowContainer
  self.resizeHandle = resizeHandle
  self.rows = {}
end

function Module:CreateRow(index)
  local row = CreateFrame("Frame", nil, self.rowContainer)
  row:EnableMouse(true)
  row:SetHeight(ROW_HEIGHT)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.count = CreateText(row, "GameFontHighlightSmall")
  row.count:SetJustifyH("RIGHT")
  row.name = CreateText(row, "GameFontHighlightSmall")
  row.name:SetJustifyH("LEFT")
  row.details = CreateText(row, "GameFontDisableSmall")
  row.details:SetJustifyH("LEFT")
  self.rows[index] = row
  return row
end

local function ConfigureRow(module, row, index, craftView)
  local rowHeight = craftView and CRAFT_ROW_HEIGHT or ROW_HEIGHT
  row:SetHeight(rowHeight)
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", module.rowContainer, "TOPLEFT", 7, -(index - 1) * rowHeight)
  row:SetPoint("TOPRIGHT", module.rowContainer, "TOPRIGHT", -7, -(index - 1) * rowHeight)
  row.icon:SetSize(craftView and 20 or 18, craftView and 20 or 18)
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 1, craftView and 6 or 0)
  row.count:ClearAllPoints()
  row.count:SetPoint("RIGHT", row, "RIGHT", -2, 0)
  row.count:SetWidth(craftView and 56 or 48)
  row.name:ClearAllPoints()
  if craftView then
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 28, -2)
    row.details:ClearAllPoints()
    row.details:SetPoint("TOPLEFT", row, "TOPLEFT", 28, -16)
    row.details:SetPoint("BOTTOMRIGHT", row.count, "BOTTOMLEFT", -7, 3)
    row.details:Show()
  else
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
    row.details:Hide()
  end
  row.name:SetPoint("RIGHT", row.count, "LEFT", -7, 0)
end

local function GetBagCount(itemID)
  if C_Item and C_Item.GetItemCount then
    return C_Item.GetItemCount(itemID, false) or 0
  end
  return 0
end

local function GetCurrentRealmNormalized(api)
  if api.GetCurrentCharacter and api.GetByCharacterFullName then
    local currentCharacter = api.GetCurrentCharacter()
    local currentData = currentCharacter and api.GetByCharacterFullName(currentCharacter)
    local details = currentData and currentData.details
    if details and details.realmNormalized then return details.realmNormalized end
  end
  if GetNormalizedRealmName then return GetNormalizedRealmName() end
end

local function GetTrackedCharacterCount(itemID)
  local api = Syndicator and Syndicator.API
  if not api or not api.GetInventoryInfoByItemID or (api.IsReady and not api.IsReady()) then
    return nil
  end

  local currentRealm = GetCurrentRealmNormalized(api)
  if not currentRealm then return nil end
  local inventory = api.GetInventoryInfoByItemID(itemID, true, false)
  if not inventory or not inventory.characters then return nil end
  local total = 0
  for _, character in ipairs(inventory.characters) do
    if character.realmNormalized == currentRealm then
      total = total + (character.bags or 0) + (character.bank or 0)
    end
  end
  return total
end

local function QueryItemInfo(itemID)
  if C_Item and C_Item.GetItemInfo then
    return C_Item.GetItemInfo(itemID)
  elseif GetItemInfo then
    return GetItemInfo(itemID)
  end
end

function Module:UpdateItemInfo(itemID)
  local name, _, _, _, _, _, _, _, _, icon = QueryItemInfo(itemID)
  if not name and C_Item and C_Item.RequestLoadItemDataByID and not self.pendingItemInfo[itemID] then
    self.pendingItemInfo[itemID] = true
    C_Item.RequestLoadItemDataByID(itemID)
  end
  if not icon and C_Item and C_Item.GetItemInfoInstant then
    icon = select(5, C_Item.GetItemInfoInstant(itemID))
  end
  return name or ("Item " .. itemID), icon or FALLBACK_ICON
end

local function GetCraftCount(list, itemID)
  local quantities = list and list.craftQuantities or nil
  return tonumber(quantities and (quantities[itemID] or quantities[tostring(itemID)])) or 0
end
local function GetCraftableCount(itemID, bagCounts, useRealmCounts)
  local recipe = HERB_CRAFT_RECIPES_BY_ITEM_ID[itemID]
  if not recipe then return 0 end
  local craftableCount
  for _, ingredient in ipairs(recipe.ingredients) do
    local ingredientID = ingredient[1]
    if not VIAL_ITEM_IDS[ingredientID] then
      local count = bagCounts[ingredientID]
      if count == nil then
        count = useRealmCounts and GetTrackedCharacterCount(ingredientID) or nil
        if count == nil then
          count = GetBagCount(ingredientID)
        end
        bagCounts[ingredientID] = count
      end
      local possibleCrafts = math.floor(count / ingredient[2])
      if craftableCount == nil or possibleCrafts < craftableCount then
        craftableCount = possibleCrafts
      end
    end
  end
  return craftableCount or 0
end

local function GetSelectedCraftItemIDs(list)
  local itemIDs = {}
  if not list then return itemIDs end
  for _, recipe in ipairs(HERB_CRAFT_RECIPES) do
    if GetCraftCount(list, recipe.itemID) > 0 then
      itemIDs[#itemIDs + 1] = recipe.itemID
    end
  end
  return itemIDs
end

local function FormatMoney(amount)
  local rounded = math.floor(amount + 0.5)
  if type(GetMoneyString) == "function" then
    return GetMoneyString(rounded, true)
  end
  return tostring(rounded) .. "c"
end

local function FormatSignedMoney(amount)
  local sign = amount >= 0 and "+" or "-"
  local color = amount >= 0 and "|cff46df6a" or "|cffff6b6b"
  return color .. sign .. FormatMoney(math.abs(amount)) .. "|r"
end

local function FormatCraftPriceDetails(economics, status)
  if not economics then
    if status == "Auctionator unavailable" then
      return "Auctionator prices unavailable."
    end
    return "Scan the Auction House in Auctionator, then refresh."
  end
  if economics.missingCount > 0 then
    return "Missing " .. economics.missingCount .. " item price(s); scan and refresh."
  end
  local each = "Each: cost " .. FormatMoney(economics.unitCost)
    .. "  sell " .. FormatMoney(economics.salePrice)
    .. "  net " .. FormatSignedMoney(economics.unitProfit)
  local total = "x" .. economics.craftCount .. ": cost " .. FormatMoney(economics.totalCost)
    .. "  net " .. FormatSignedMoney(economics.totalProfit)
  return each .. "\n" .. total
end

local function ShowCraftPriceTooltip(row)
  local economics = row.craftEconomics
  if not economics or not GameTooltip then return end

  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  GameTooltip:ClearLines()
  GameTooltip:AddLine("Herb Panel ingredient price sources")
  for _, ingredient in ipairs(economics.ingredients or {}) do
    local name = QueryItemInfo(ingredient.itemID) or ("Item " .. ingredient.itemID)
    local amount = "price missing"
    if ingredient.unitPrice then
      amount = (ingredient.source or "Unknown") .. ": " .. FormatMoney(ingredient.unitPrice)
        .. " each; total " .. FormatMoney(ingredient.totalCost)
    end
    GameTooltip:AddDoubleLine(ingredient.quantity .. " x " .. name, amount, 1, 1, 1, 0.8, 0.8, 0.8)
  end
  if economics.unitCost then
    GameTooltip:AddLine("Total per craft: " .. FormatMoney(economics.unitCost), 1, 0.82, 0.2)
  end
  GameTooltip:AddLine("Item tooltips may use another price source.", 0.7, 0.7, 0.7, true)
  GameTooltip:Show()
end

local function HideCraftPriceTooltip(row)
  if GameTooltip and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

function Module:RefreshCraftPrices()
  local settings = GetSettings()
  local list = FindList(settings, settings.selectedList)
  local itemIDs = GetSelectedCraftItemIDs(list)
  self.craftEconomics = {}
  if #itemIDs == 0 then
    self.craftPriceStatus = "No crafts selected"
    return
  end

  local auctionator = Auctionator
  local api = auctionator and auctionator.API and auctionator.API.v1
  if not api or type(api.GetAuctionPriceByItemID) ~= "function" then
    self.craftPriceStatus = "Auctionator unavailable"
    return
  end

  local auctionPrices, checkedAuctionPrices = {}, {}
  local materialPrices, materialSources, checkedMaterialPrices = {}, {}, {}
  local function GetAuctionPrice(itemID)
    if not checkedAuctionPrices[itemID] then
      checkedAuctionPrices[itemID] = true
      local price = api.GetAuctionPriceByItemID(addonName, itemID)
      if type(price) == "number" and price > 0 then
        auctionPrices[itemID] = price
      end
    end
    return auctionPrices[itemID]
  end
  local function GetMaterialPrice(itemID)
    if not checkedMaterialPrices[itemID] then
      checkedMaterialPrices[itemID] = true
      local vendorPrice
      if type(api.GetVendorPriceByItemID) == "function" then
        vendorPrice = api.GetVendorPriceByItemID(addonName, itemID)
      end
      local auctionPrice = GetAuctionPrice(itemID)
      if type(vendorPrice) == "number" and vendorPrice > 0 and (not auctionPrice or vendorPrice < auctionPrice) then
        materialPrices[itemID] = vendorPrice
        materialSources[itemID] = "Vendor"
      elseif auctionPrice then
        materialPrices[itemID] = auctionPrice
        materialSources[itemID] = "Auctionator"
      end
    end
    return materialPrices[itemID], materialSources[itemID]
  end

  local hasMissingPrices = false
  for _, itemID in ipairs(itemIDs) do
    local recipe = HERB_CRAFT_RECIPES_BY_ITEM_ID[itemID]
    local craftCount = GetCraftCount(list, itemID)
    local unitCost, missingCount = 0, 0
    local ingredients = {}
    for _, ingredient in ipairs(recipe.ingredients) do
      local quantity = ingredient[2]
      local ingredientPrice, source = GetMaterialPrice(ingredient[1])
      local ingredientTotal = ingredientPrice and quantity * ingredientPrice or nil
      ingredients[#ingredients + 1] = {
        itemID = ingredient[1],
        quantity = quantity,
        unitPrice = ingredientPrice,
        totalCost = ingredientTotal,
        source = source,
      }
      if ingredientPrice == nil then
        missingCount = missingCount + 1
      else
        unitCost = unitCost + ingredientTotal
      end
    end
    local salePrice = GetAuctionPrice(itemID)
    local economics = {
      craftCount = craftCount,
      missingCount = missingCount + (salePrice and 0 or 1),
      ingredients = ingredients,
      salePrice = salePrice,
    }
    self.craftEconomics[itemID] = economics
    if missingCount == 0 then
      economics.unitCost = unitCost
      economics.totalCost = unitCost * craftCount
    end
    if economics.missingCount > 0 then
      hasMissingPrices = true
    else
      local netSalePrice = math.floor(salePrice * 0.95 + 0.5)
      economics.unitProfit = netSalePrice - unitCost
      economics.totalProfit = economics.unitProfit * craftCount
    end
  end
  self.craftPriceStatus = hasMissingPrices and "Missing prices" or "Prices refreshed"
end

local function SortHerbsByName(module, itemIDs)
  local names = {}
  for _, itemID in ipairs(itemIDs) do
    names[itemID] = module:UpdateItemInfo(itemID):lower()
  end
  table.sort(itemIDs, function(left, right)
    if names[left] == names[right] then return left < right end
    return names[left] < names[right]
  end)
end

local function GetCraftHerbRequirements(module, list)
  local required, itemIDs = {}, {}
  for itemID, craftCount in pairs(list.craftQuantities or {}) do
    local recipe = HERB_CRAFT_RECIPES_BY_ITEM_ID[tonumber(itemID)]
    local amount = tonumber(craftCount)
    if recipe and amount and amount > 0 then
      for _, ingredient in ipairs(recipe.ingredients) do
        local herbID, amountPerCraft = ingredient[1], ingredient[2]
        if HERB_ITEM_IDS[herbID] then
          required[herbID] = (required[herbID] or 0) + amountPerCraft * amount
        end
      end
    end
  end
  for herbID in pairs(required) do
    itemIDs[#itemIDs + 1] = herbID
  end
  SortHerbsByName(module, itemIDs)
  return itemIDs, required
end

local function CollectBagHerbs(module, herbs)
  local seen = {}
  for bag = 0, NUM_BAG_SLOTS do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local itemID = C_Container.GetContainerItemID(bag, slot)
      if itemID and not seen[itemID] then
        seen[itemID] = true
        local classID, subclassID
        if C_Item and C_Item.GetItemInfoInstant then
          local _, _, _, _, _, itemClassID, itemSubclassID = C_Item.GetItemInfoInstant(itemID)
          classID, subclassID = itemClassID, itemSubclassID
        end
        if classID == TRADE_GOODS_CLASS_ID and subclassID == HERB_SUBCLASS_ID then
          herbs[itemID] = true
        elseif (classID == nil or subclassID == nil) and C_Item and C_Item.RequestLoadItemDataByID
          and not module.pendingItemInfo[itemID] then
          module.pendingItemInfo[itemID] = true
          C_Item.RequestLoadItemDataByID(itemID)
        end
      end
    end
  end
end

-- The session planner reads saved quantities, not the current options draft.
targets.Lists = GetListValues
targets.Bag = GetBagCount
targets.Realm = GetTrackedCharacterCount

function targets.Find(id)
  return FindList(GetSettings(), id)
end

function targets.Requirements(list)
  return GetCraftHerbRequirements(Module, list)
end

function targets.Name(id)
  return Module:UpdateItemInfo(id)
end

function targets.Herbs()
  local herbs = {}
  CollectBagHerbs(Module, herbs)
  for id in pairs(HERB_ITEM_IDS) do herbs[id] = true end
  return herbs
end

local function GetAllHerbItemIDs(module, showRealmCounts)
  local candidates, itemIDs = {}, {}
  CollectBagHerbs(module, candidates)
  if not showRealmCounts then
    for herbID in pairs(candidates) do itemIDs[#itemIDs + 1] = herbID end
    SortHerbsByName(module, itemIDs)
    return itemIDs
  end

  local counts = {}
  for herbID in pairs(HERB_ITEM_IDS) do
    candidates[herbID] = true
  end
  for herbID in pairs(candidates) do
    local count = GetTrackedCharacterCount(herbID)
    if (count and count > 0) or (count == nil and GetBagCount(herbID) > 0) then
      itemIDs[#itemIDs + 1] = herbID
      counts[herbID] = count
    end
  end
  SortHerbsByName(module, itemIDs)
  return itemIDs, counts
end
local function SetTargetCountColor(fontString, count, targetCount)
  if not targetCount or count == nil then
    fontString:SetTextColor(1, 1, 1)
  elseif count >= targetCount then
    fontString:SetTextColor(0.35, 1, 0.35)
  elseif count * 2 >= targetCount then
    fontString:SetTextColor(1, 0.8, 0.2)
  else
    fontString:SetTextColor(1, 0.35, 0.35)
  end
end


function Module:RefreshPanel()
  if not self.panel then return end
  if not self:IsEnabled() then
    self.panel:Hide()
    return
  end
  local settings = GetSettings()
  local craftView = self.viewMode == "crafts"
  local allBagHerbs = settings.showAllHerbs
  local list = FindList(settings, settings.selectedList)
  if not settings.showPanel or (not craftView and not allBagHerbs and not list) then
    self.panel:Hide()
    return
  end

  local shiftDown = not craftView and IsShiftKeyDown()
  local showRealmCounts = settings.showRealmCounts or shiftDown
  self.panel:SetScale(settings.panelScale or 1)
  self.title:SetText(craftView and (list and list.name or "Crafts")
    or (allBagHerbs and (showRealmCounts and "Tracked herbs on realm" or "All herbs in bags") or list.name))
  SetButtonLabel(self.collapseButton, settings.collapsed and "+" or "-")
  SetButtonLabel(self.viewButton, craftView and "Herbs" or "Crafts")
  SetButtonLabel(self.scopeButton, settings.showRealmCounts and "Bags" or "Realm")
  self.scopeButton:SetEnabled(true)
  if self.scopeButton.label then
    local color = 0.9
    self.scopeButton.label:SetTextColor(color, color, color)
  end
  if settings.collapsed then
    if self.scrollFrame then self.scrollFrame:Hide() end
    if self.resizeHandle then self.resizeHandle:Hide() end
    self.hint:SetText("Collapsed")
    self.panel:SetHeight(PANEL_HEADER_HEIGHT)
    for _, row in ipairs(self.rows) do
      row:Hide()
    end
    self.panel:Show()
    return
  end

  local itemIDs, requiredCounts, realmCounts
  if craftView then
    itemIDs = GetSelectedCraftItemIDs(list)
  elseif allBagHerbs then
    itemIDs, realmCounts = GetAllHerbItemIDs(self, showRealmCounts)
  elseif list.craftQuantities and next(list.craftQuantities) then
    itemIDs, requiredCounts = GetCraftHerbRequirements(self, list)
  else
    itemIDs = list.itemIDs or {}
  end

  local syndicatorReady = Syndicator and Syndicator.API
    and Syndicator.API.GetInventoryInfoByItemID
    and (not Syndicator.API.IsReady or Syndicator.API.IsReady())
  if craftView then
    if not list then
      self.hint:SetText("No list selected")
    elseif #itemIDs == 0 then
      self.hint:SetText("No crafts selected")
    elseif self.craftPriceStatus == "Auctionator unavailable" then
      self.hint:SetText("No Auctionator")
    elseif self.craftPriceStatus == "Missing prices" then
      self.hint:SetText("Missing prices")
    elseif showRealmCounts then
      self.hint:SetText(syndicatorReady and "Realm bags + banks" or "Syndicator unavailable")
    else
      self.hint:SetText("Lowest AH/vendor prices")
    end
  elseif #itemIDs == 0 then
    if allBagHerbs and showRealmCounts and not syndicatorReady then
      self.hint:SetText("Syndicator unavailable")
    elseif allBagHerbs then
      self.hint:SetText(showRealmCounts and "No herbs on realm" or "No herbs in bags")
    elseif list.craftQuantities and next(list.craftQuantities) then
      self.hint:SetText("No herb ingredients needed")
    else
      self.hint:SetText("Set craft quantities in options")
    end
  elseif showRealmCounts then
    self.hint:SetText(syndicatorReady and (shiftDown and not settings.showRealmCounts and "Shift: realm" or "Realm bags + banks") or "Syndicator unavailable")
  else
    self.hint:SetText("Local bags")
  end

  local rowHeight = craftView and CRAFT_ROW_HEIGHT or ROW_HEIGHT
  local contentHeight = #itemIDs * rowHeight
  local panelSize = settings.panelSize
  local panelWidth = panelSize and panelSize.width or PANEL_WIDTH
  local defaultHeight = PANEL_BASE_HEIGHT + contentHeight
  if contentHeight > 0 then defaultHeight = math.max(PANEL_MIN_HEIGHT, defaultHeight) end
  local panelHeight = panelSize and panelSize.height or defaultHeight
  if panelSize then
    self.panel:SetSize(panelWidth, panelHeight)
  else
    self.panel:SetHeight(panelHeight)
  end
  if self.scrollFrame and self.rowContainer then
    self.rowContainer:SetSize(math.max(1, self.scrollFrame:GetWidth()), math.max(1, contentHeight))
    self.scrollFrame:UpdateScrollChildRect()
    local scrollRange = self.scrollFrame:GetVerticalScrollRange()
    if self.scrollFrame:GetVerticalScroll() > scrollRange then
      self.scrollFrame:SetVerticalScroll(scrollRange)
    end
    self.scrollFrame:Show()
  end
  if self.resizeHandle then self.resizeHandle:Show() end
  local craftBagCounts = craftView and {} or nil
  for index, itemID in ipairs(itemIDs) do
    local row = self.rows[index] or self:CreateRow(index)
    ConfigureRow(self, row, index, craftView)
    local name, icon = self:UpdateItemInfo(itemID)
    row.icon:SetTexture(icon)
    local economics = craftView and self.craftEconomics and self.craftEconomics[itemID] or nil
    if economics and not row.craftEconomics then
      row:SetScript("OnEnter", ShowCraftPriceTooltip)
      row:SetScript("OnLeave", HideCraftPriceTooltip)
    elseif not economics and row.craftEconomics then
      row:SetScript("OnEnter", nil)
      row:SetScript("OnLeave", nil)
    end
    row.craftEconomics = economics
    if craftView then
      local recipe = HERB_CRAFT_RECIPES_BY_ITEM_ID[itemID]
      local craftCount = GetCraftCount(list, itemID)
      row.name:SetText(recipe.name)
      local craftableCount = GetCraftableCount(itemID, craftBagCounts, showRealmCounts)
      row.count:SetText(craftableCount .. "x/" .. craftCount .. "x")
      SetTargetCountColor(row.count, craftableCount, craftCount)
      row.details:SetText(FormatCraftPriceDetails(economics, self.craftPriceStatus))
    else
      row.name:SetText(name)
      local count
      if showRealmCounts then
        count = realmCounts and realmCounts[itemID] or GetTrackedCharacterCount(itemID)
      else
        count = GetBagCount(itemID)
      end
      local targetCount = requiredCounts and requiredCounts[itemID]
        or (not requiredCounts and not allBagHerbs and list.targetCounts and list.targetCounts[itemID])
      local displayCount = count ~= nil and tostring(count) or "—"
      if targetCount then
        displayCount = displayCount .. "/" .. tostring(targetCount)
      end
      row.count:SetText(displayCount)
      SetTargetCountColor(row.count, count, targetCount)
    end
    row:Show()
  end
  for index = #itemIDs + 1, #self.rows do
    self.rows[index]:Hide()
  end
  self.panel:Show()
end

function Module:OnModifierStateChanged(_, key)
  if self.viewMode ~= "crafts" and (key == "LSHIFT" or key == "RSHIFT") then
    self:RefreshPanel()
  end
end

function Module:OnItemInfoReceived(_, itemID, success)
  if self.pendingItemInfo[itemID] then
    self.pendingItemInfo[itemID] = nil
    if success ~= false then self:ScheduleRefresh() end
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "Syndicator" then
    self:ScheduleRefresh()
  elseif name == "Auctionator" and self.viewMode == "crafts" then
    self:RefreshPrices()
  end
end
function Module:ScheduleRefresh()
  if self.refreshTimer then self:CancelTimer(self.refreshTimer, true) end
  self.refreshTimer = self:ScheduleTimer(function()
    self.refreshTimer = nil
    self:RefreshPanel()
  end, 0.1)
end

function Module:OnProfileChanged()
  RestorePanelLayout(self.panel, GetSettings())
  self:LoadDraft()
  if self.viewMode == "crafts" then self:RefreshCraftPrices() end
  self:RefreshPanel()
  NotifyOptions()
end

function Module:OnEnable()
  self.pendingItemInfo = {}
  self:LoadDraft()
  if self.panel then
    RestorePanelLayout(self.panel, GetSettings())
  else
    self:CreatePanel()
  end
  if self.viewMode == "crafts" then self:RefreshCraftPrices() end
  Addon:RegisterChatCommand("fffherbs", function() self:OpenPanel() end)
  self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
  self:RegisterEvent("BAG_UPDATE_DELAYED", "ScheduleRefresh")
  self:RegisterEvent("BANKFRAME_OPENED", "ScheduleRefresh")
  self:RegisterEvent("BANKFRAME_CLOSED", "ScheduleRefresh")
  self:RegisterEvent("PLAYERBANKSLOTS_CHANGED", "ScheduleRefresh")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfoReceived")
  self:RegisterEvent("MODIFIER_STATE_CHANGED", "OnModifierStateChanged")
  self:RegisterEvent("PLAYER_ENTERING_WORLD", "ScheduleRefresh")
  Addon.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
  Addon.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
  Addon.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
  self:RefreshPanel()
end
function Module:OnDisable()
  Addon:UnregisterChatCommand("fffherbs")
  self:UnregisterAllEvents()
  Addon.db.UnregisterCallback(self, "OnProfileChanged")
  Addon.db.UnregisterCallback(self, "OnProfileCopied")
  Addon.db.UnregisterCallback(self, "OnProfileReset")
  if self.refreshTimer then
    self:CancelTimer(self.refreshTimer, true)
    self.refreshTimer = nil
  end
  if self.panel then self.panel:Hide() end
end

