local addonName, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("HerbPanel")

Module.displayName = "Herb panel"
Module.description = "Track herb needs for saved craft plans and show herbs currently in bags."

local NO_LIST = "none"
local ROW_HEIGHT = 22
local PANEL_WIDTH = 360
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Herb_01"
local TRADE_GOODS_CLASS_ID = 7
local HERB_SUBCLASS_ID = 9
-- Herb requirements per craft; non-herb materials do not appear in this panel.
local HERB_CRAFT_RECIPES = {
  {itemID = 13512, name = "Flask of Supreme Power", category = "flasks", herbs = {{13463, 20}, {13465, 6}, {13468, 1}}},
  {itemID = 13511, name = "Flask of Distilled Wisdom", category = "flasks", herbs = {{13463, 20}, {13467, 6}, {13468, 1}}},
  {itemID = 13454, name = "Greater Arcane Elixir", category = "flasks", herbs = {{13463, 2}, {13465, 1}}},
  {itemID = 13452, name = "Elixir of the Mongoose", category = "flasks", herbs = {{13465, 2}, {13466, 2}}},
  {itemID = 250335, name = "Elixir of Greater Fortitude", category = "flasks", herbs = {{8838, 3}}},
  {itemID = 250341, name = "Greater Mageblood Elixir", category = "flasks", herbs = {{8839, 2}, {8836, 1}}},
  {itemID = 250343, name = "Elixir of Nature Power", category = "flasks", herbs = {{13464, 3}, {8838, 1}}},
  {itemID = 20750, name = "Wizard Oil", category = "oils", herbs = {{4625, 2}}},
  {itemID = 250337, name = "Elixir of the Owl", category = "flasks", herbs = {{13463, 3}, {13465, 2}}},
  {itemID = 250338, name = "Elixir of Sages", category = "flasks", herbs = {{13463, 3}, {13464, 2}}},
  {itemID = 250348, name = "Elixir of the Whale", category = "flasks", herbs = {{13463, 2}, {8846, 1}}},
  {itemID = 274273, name = "Flask of Natural Accuracy", category = "flasks", herbs = {{248822, 1}, {248821, 12}, {13464, 9}}},
  {itemID = 13444, name = "Major Mana Potion", category = "potions", herbs = {{13463, 2}, {13467, 1}}},
  {itemID = 13446, name = "Major Healing Potion", category = "potions", herbs = {{13464, 1}}},
  {itemID = 250937, name = "Major Spellblasting Potion", category = "potions", herbs = {{13463, 2}, {13465, 1}}},
  {itemID = 250954, name = "Potion of Elemental Purging", category = "potions", herbs = {{3819, 2}, {4625, 2}}},
  {itemID = 13457, name = "Greater Fire Protection Potion", category = "potions", herbs = {{13463, 1}}},
  {itemID = 13459, name = "Greater Shadow Protection Potion", category = "potions", herbs = {{13463, 1}, {3818, 4}, {3369, 4}}},
  {itemID = 13458, name = "Greater Nature Protection Potion", category = "potions", herbs = {{13463, 1}}},
  {itemID = 13461, name = "Greater Arcane Protection Potion", category = "potions", herbs = {{13463, 1}}},
  {itemID = 9036, name = "Magic Resistance Potion", category = "potions", herbs = {{3358, 1}, {8831, 1}}},
  {itemID = 3387, name = "Limited Invulnerability Potion", category = "potions", herbs = {{8839, 2}, {8845, 1}}},
  {itemID = 5634, name = "Free Action Potion", category = "potions", herbs = {{3820, 1}}},
  {itemID = 3824, name = "Shadow Oil", category = "oils", herbs = {{3818, 4}, {3369, 4}}},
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
  self:RefreshPanel()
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
  self:RefreshPanel()
  NotifyOptions()
  Addon:Print("Deleted the selected herb list.")
end

function Module:ToggleCollapsed()
  local settings = GetSettings()
  settings.collapsed = not settings.collapsed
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
  if not self.settingsCategoryID then
    local dialog = LibStub("AceConfigDialog-3.0")
    local _, categoryID = dialog:AddToBlizOptions(
      addonName,
      self.displayName,
      Addon.settingsCategoryID,
      "modules",
      "module_HerbPanel",
      "settings"
    )
    self.settingsCategoryID = categoryID
  end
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
      name = "Choose a saved list, tick each consumable you plan to craft, and set its craft amount. The panel combines the herb needs. Hold Shift to see tracked characters' bags and personal banks through Syndicator.",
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

function Module:CreatePanel()
  local settings = GetSettings()
  local position = settings.position
  local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  panel:SetSize(PANEL_WIDTH, 50)
  panel:SetScale(settings.panelScale or 1)
  panel:SetClampedToScreen(true)
  panel:SetFrameStrata("MEDIUM")
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
  panel:SetBackdropColor(0, 0, 0, 0.68)
  panel:SetPoint(position.point or "TOPRIGHT", UIParent, position.relativePoint or "TOPRIGHT", position.x or -28, position.y or -180)

  local header = CreateFrame("Frame", nil, panel)
  header:SetHeight(26)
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

  local title = CreateText(header, "GameFontNormalSmall")
  title:SetPoint("LEFT", header, "LEFT", 8, 0)
  title:SetWidth(165)
  title:SetJustifyH("LEFT")

  local hint = CreateText(header, "GameFontDisableSmall")
  hint:SetWidth(90)
  hint:SetJustifyH("RIGHT")
  local collapseButton = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
  collapseButton:SetSize(20, 18)
  collapseButton:SetPoint("RIGHT", header, "RIGHT", -4, 0)
  collapseButton:SetScript("OnClick", function()
    Module:ToggleCollapsed()
  end)
  local settingsButton = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
  settingsButton:SetSize(56, 18)
  settingsButton:SetPoint("RIGHT", collapseButton, "LEFT", -3, 0)
  settingsButton:SetText("Options")
  settingsButton:SetScript("OnClick", function()
    Module:OpenSettings()
  end)
  hint:SetPoint("RIGHT", settingsButton, "LEFT", -4, 0)


  self.panel = panel
  self.header = header
  self.title = title
  self.hint = hint
  self.collapseButton = collapseButton
  self.settingsButton = settingsButton
  self.rows = {}
end

function Module:CreateRow(index)
  local row = CreateFrame("Frame", nil, self.panel)
  row:SetHeight(ROW_HEIGHT)
  row:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 7, -28 - (index - 1) * ROW_HEIGHT)
  row:SetPoint("TOPRIGHT", self.panel, "TOPRIGHT", -7, -28 - (index - 1) * ROW_HEIGHT)

  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(18, 18)
  row.icon:SetPoint("LEFT", row, "LEFT", 1, 0)

  row.count = CreateText(row, "GameFontHighlightSmall")
  row.count:SetPoint("RIGHT", row, "RIGHT", -2, 0)
  row.count:SetWidth(48)
  row.count:SetJustifyH("RIGHT")

  row.name = CreateText(row, "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
  row.name:SetPoint("RIGHT", row.count, "LEFT", -7, 0)
  row.name:SetJustifyH("LEFT")

  self.rows[index] = row
  return row
end

local function GetBagCount(itemID)
  if C_Item and C_Item.GetItemCount then
    return C_Item.GetItemCount(itemID, false) or 0
  end
  return 0
end

local function GetTrackedCharacterCount(itemID)
  local api = Syndicator and Syndicator.API
  if not api or not api.GetInventoryInfoByItemID or (api.IsReady and not api.IsReady()) then
    return nil
  end

  local inventory = api.GetInventoryInfoByItemID(itemID, false, false)
  if not inventory or not inventory.characters then return nil end
  local total = 0
  for _, character in ipairs(inventory.characters) do
    total = total + (character.bags or 0) + (character.bank or 0)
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
local function GetCraftHerbRequirements(module, list)
  local required, itemIDs, names = {}, {}, {}
  for itemID, craftCount in pairs(list.craftQuantities or {}) do
    local recipe = HERB_CRAFT_RECIPES_BY_ITEM_ID[tonumber(itemID)]
    local amount = tonumber(craftCount)
    if recipe and amount and amount > 0 then
      for _, ingredient in ipairs(recipe.herbs) do
        local herbID, amountPerCraft = ingredient[1], ingredient[2]
        required[herbID] = (required[herbID] or 0) + amountPerCraft * amount
      end
    end
  end
  for herbID in pairs(required) do
    itemIDs[#itemIDs + 1] = herbID
    names[herbID] = module:UpdateItemInfo(herbID)
  end
  table.sort(itemIDs, function(left, right)
    local leftName, rightName = names[left]:lower(), names[right]:lower()
    if leftName == rightName then return left < right end
    return leftName < rightName
  end)
  return itemIDs, required
end


local function GetBagHerbItemIDs(module)
  local itemIDs, seen, names = {}, {}, {}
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
          itemIDs[#itemIDs + 1] = itemID
          names[itemID] = QueryItemInfo(itemID) or ("Item " .. itemID)
        elseif (classID == nil or subclassID == nil) and C_Item and C_Item.RequestLoadItemDataByID
          and not module.pendingItemInfo[itemID] then
          module.pendingItemInfo[itemID] = true
          C_Item.RequestLoadItemDataByID(itemID)
        end
      end
    end
  end
  table.sort(itemIDs, function(left, right)
    local leftName, rightName = names[left]:lower(), names[right]:lower()
    if leftName == rightName then return left < right end
    return leftName < rightName
  end)
  return itemIDs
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
  local allBagHerbs = settings.showAllHerbs
  local list = not allBagHerbs and FindList(settings, settings.selectedList) or nil
  if not settings.showPanel or (not allBagHerbs and not list) then
    self.panel:Hide()
    return
  end

  self.panel:SetScale(settings.panelScale or 1)
  self.title:SetText(allBagHerbs and "All herbs in bags" or list.name)
  self.collapseButton:SetText(settings.collapsed and "+" or "-")
  if settings.collapsed then
    self.hint:SetText("Collapsed")
    self.panel:SetHeight(26)
    for _, row in ipairs(self.rows) do
      row:Hide()
    end
    self.panel:Show()
    return
  end

  local itemIDs, requiredCounts
  if allBagHerbs then
    itemIDs = GetBagHerbItemIDs(self)
  elseif list.craftQuantities and next(list.craftQuantities) then
    itemIDs, requiredCounts = GetCraftHerbRequirements(self, list)
  else
    itemIDs = list.itemIDs or {}
  end
  local shiftDown = IsShiftKeyDown()
  local syndicatorReady = Syndicator and Syndicator.API
    and Syndicator.API.GetInventoryInfoByItemID
    and (not Syndicator.API.IsReady or Syndicator.API.IsReady())
  if #itemIDs == 0 then
    if allBagHerbs then
      self.hint:SetText("No herbs in bags")
    elseif list.craftQuantities and next(list.craftQuantities) then
      self.hint:SetText("No herb ingredients needed")
    else
      self.hint:SetText("Set craft quantities in options")
    end
  elseif shiftDown then
    self.hint:SetText(syndicatorReady and "All tracked bags + banks" or "Syndicator unavailable")
  else
    self.hint:SetText("Bags · Shift: all")
  end

  self.panel:SetHeight(36 + #itemIDs * ROW_HEIGHT)
  for index, itemID in ipairs(itemIDs) do
    local row = self.rows[index] or self:CreateRow(index)
    local name, icon = self:UpdateItemInfo(itemID)
    row.icon:SetTexture(icon)
    row.name:SetText(name)
    local count
    if shiftDown then
      if syndicatorReady then count = GetTrackedCharacterCount(itemID) end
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
    row:Show()
  end
  for index = #itemIDs + 1, #self.rows do
    self.rows[index]:Hide()
  end
  self.panel:Show()
end

function Module:OnModifierStateChanged(_, key)
  if key == "LSHIFT" or key == "RSHIFT" then
    self:RefreshPanel()
  end
end

function Module:OnItemInfoReceived(_, itemID)
  if self.pendingItemInfo[itemID] then
    self.pendingItemInfo[itemID] = nil
    self:RefreshPanel()
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "Syndicator" then
    self:ScheduleRefresh()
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
  self:LoadDraft()
  self:RefreshPanel()
  NotifyOptions()
end

function Module:OnEnable()
  self.pendingItemInfo = {}
  self:LoadDraft()
  if not self.panel then self:CreatePanel() end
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

