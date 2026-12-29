const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const itemsSource = fs.readFileSync(path.join(__dirname, "..", "Core", "Items.lua"), "utf8");
const modulePath = path.join(__dirname, "..", "Modules", "Inventory", "HerbPanel.lua");
const moduleSource = fs.readFileSync(modulePath, "utf8");
const widgetsSource = fs.readFileSync(path.join(__dirname, "..", "Modules", "Inventory", "PanelWidgets.lua"), "utf8");
const catalogSource = fs.readFileSync(path.join(__dirname, "..", "Modules", "Inventory", "AlchemyCatalog.lua"), "utf8");
const resourcesSource = fs.readFileSync(path.join(__dirname, "..", "Modules", "Economy", "Resources.lua"), "utf8");
const pricingSource = fs.readFileSync(path.join(__dirname, "..", "Modules", "Economy", "Pricing.lua"), "utf8");
const inventorySource = fs.readFileSync(path.join(__dirname, "..", "Modules", "Economy", "Inventory.lua"), "utf8");

function run(settings, assertions, label) {
  const state = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(state);
  const source = `
    local module = {IsEnabled = function() return false end}
    local addon = {db = {char = {merchantPrices = {}}, profile = {herbPanel = ${settings}}}}
    function addon:NewModule(name)
      assert(name == "HerbPanel")
      return module
    end
    local addonTable = {Addon = addon}
    assert(load(${JSON.stringify(itemsSource)}, "@Core/Items.lua"))("FictiveFixesForever", addonTable)
    assert(load(${JSON.stringify(pricingSource)}, "@Modules/Economy/Pricing.lua"))("FictiveFixesForever", addonTable)
    assert(load(${JSON.stringify(inventorySource)}, "@Modules/Economy/Inventory.lua"))("FictiveFixesForever", addonTable)
    assert(load(${JSON.stringify(resourcesSource)}, "@Modules/Economy/Resources.lua"))("FictiveFixesForever", addonTable)
    assert(load(${JSON.stringify(catalogSource)}, "@Modules/Inventory/AlchemyCatalog.lua"))("FictiveFixesForever", addonTable)
    assert(load(${JSON.stringify(widgetsSource)}, "@Modules/Inventory/PanelWidgets.lua"))("FictiveFixesForever", addonTable)
    assert(load(${JSON.stringify(moduleSource)}, "@Modules/Inventory/HerbPanel.lua"))("FictiveFixesForever", addonTable)
    ${assertions}
  `;
  const status = lauxlib.luaL_dostring(state, to_luastring(source));
  if (status !== lua.LUA_OK) {
    throw new Error(`${label}: ${to_jsstring(lua.lua_tostring(state, -1))}`);
  }
}

run(`{lists = {}, selectedList = "", showPanel = true}`, `
  module:LoadDraft()
  local settings = addon.db.profile.herbPanel
  local expected = {
    {id = "barrow-deeps-raid-night", name = "Full raid night Barrow Deeps", itemIDs = {8836, 13468, 8839, 13463, 4625, 13464, 13467, 3358, 13465, 8831, 8838, 3819}},
    {id = "flasks-elixirs-oil", name = "Flasks, Elixirs and Oil", itemIDs = {8836, 13468, 8839, 13463, 4625, 13464, 13465, 8838}},
    {id = "raid-potions", name = "Potions", itemIDs = {13463, 4625, 13464, 13467, 3358, 13465, 8831, 3819}},
  }
  assert(#settings.lists == #expected)
  assert(settings.selectedList == expected[1].id)
  assert(module.draftName == expected[1].name)
  for index, expectedList in ipairs(expected) do
    local actual = settings.lists[index]
    assert(actual.id == expectedList.id)
    assert(actual.name == expectedList.name)
    assert(#actual.itemIDs == #expectedList.itemIDs)
    for itemIndex, itemID in ipairs(expectedList.itemIDs) do
      assert(actual.itemIDs[itemIndex] == itemID)
    end
  end
  module:LoadDraft()
  assert(#settings.lists == #expected, "presets were added more than once")
  table.remove(settings.lists, 1)
  settings.selectedList = ""
  module:LoadDraft()
  assert(#settings.lists == #expected - 1, "a deleted preset was added again")
  assert(settings.selectedList == "", "an empty selection was changed")
`, "new profile presets");

run(`{lists = {{id = "custom", name = "My herb list", itemIDs = {12345}}}, selectedList = "custom"}`, `
  module:LoadDraft()
  local settings = addon.db.profile.herbPanel
  assert(#settings.lists == 4)
  assert(settings.selectedList == "custom")
  assert(settings.lists[1].name == "My herb list")
  assert(settings.lists[1].itemIDs[1] == 12345)
`, "existing profile preservation");

run(`{lists = {{id = "custom-barrow", name = "Full raid night Barrow Deeps", itemIDs = {999}}}, selectedList = "custom-barrow"}`, `
  module:LoadDraft()
  local settings = addon.db.profile.herbPanel
  assert(#settings.lists == 3, "a same-named saved list was duplicated")
  assert(settings.selectedList == "custom-barrow")
  assert(settings.lists[1].itemIDs[1] == 999, "a same-named saved list was replaced")
`, "same-name saved list preservation");

run(`{lists = {{id = "raid-potions", name = "Potions", itemIDs = {13463, 4625, 13467, 3358, 13465, 8831, 3819}}}, selectedList = "raid-potions", installedDefaultLists = {["raid-potions"] = true}}`, `
  module:LoadDraft()
  local list = addon.db.profile.herbPanel.lists[1]
  assert(list.itemIDs[3] == 13464, "Golden Sansam was not added to the potion list")
  module:LoadDraft()
  local occurrences = 0
  for _, itemID in ipairs(list.itemIDs) do
    if itemID == 13464 then occurrences = occurrences + 1 end
  end
  assert(occurrences == 1, "Golden Sansam was added more than once")
`, "Major Healing Potion herb migration");

run(`{lists = {{id = "plan", name = "Raid plan", itemIDs = {}, targetCounts = {[13463] = 120}}}, selectedList = "plan"}`, `
  function addon:Print(message) self.lastMessage = message end
  LibStub = function() return nil end
  module:LoadDraft()
  assert(module.options.args.itemIDs == nil, "raw item IDs should not be the list editor")
  local craftTargets = module.options.args.craftTargets.args
  local recipeCount, craftsHeadingCount = 0, 0
  for _, category in pairs(craftTargets) do
    for key, option in pairs(category.args) do
      local itemID = key:match("^recipe_(%d+)$")
      if itemID then
        recipeCount = recipeCount + 1
        local amountOption = category.args["amount_" .. itemID]
        assert(option.type == "toggle" and option.width == "double")
        assert(amountOption and amountOption.type == "input" and amountOption.width == "half")
      end
      if key:match("^amount_") then
        if option.name == "Crafts" then
          craftsHeadingCount = craftsHeadingCount + 1
        else
          assert(option.name == "")
        end
      end
    end
  end
  assert(recipeCount == 24, "every recipe should have a checkbox and amount input")
  assert(craftsHeadingCount == 1, "show the Crafts heading only once")
  local potionOptions = craftTargets.potions.args
  local healingToggle = potionOptions.recipe_13446
  local healingAmount = potionOptions.amount_13446
  local flaskOptions = craftTargets.flasks.args
  local flaskToggle = flaskOptions.recipe_13512
  local flaskAmount = flaskOptions.amount_13512
  assert(healingToggle.type == "toggle" and healingAmount.type == "input")
  assert(healingToggle.width == "double" and healingAmount.width == "half")
  assert(not healingToggle.get(nil) and healingAmount.disabled(nil))
  assert(healingAmount.validate(nil, "20"))
  assert(not healingAmount.validate(nil, "0") and not healingAmount.validate(nil, "10000"))
  healingToggle.set(nil, true)
  assert(healingToggle.get(nil) and not healingAmount.disabled(nil))
  assert(healingAmount.get(nil) == "1", "checking an item should start its craft amount at one")
  healingAmount.set(nil, "20")
  flaskToggle.set(nil, true)
  flaskAmount.set(nil, "6")
  module:SaveDraft()
  local list = addon.db.profile.herbPanel.lists[1]
  assert(list.craftQuantities[13446] == 20)
  assert(list.craftQuantities[13512] == 6)
  assert(list.targetCounts == nil and #list.itemIDs == 0)
  assert(module.draftCraftQuantities[13446] == 20 and module.draftCraftQuantities[13512] == 6)
  assert(healingToggle.get(nil) and healingAmount.get(nil) == "20")
  healingAmount.set(nil, "0")
  assert(list.craftQuantities[13446] == 20)
  assert(addon.lastMessage == "Herb panel: craft amount must be a whole number from 1 to 9999.")
`, "craft quantity editing");

run(`{lists = {}, selectedList = ""}`, `
  function addon:Print(message) self.lastMessage = message end
  LibStub = function() return nil end
  time = function() return 12345 end
  module:LoadDraft()
  module.options.args.selectedList.set(nil, "none")
  module.options.args.listName.set(nil, "Evening potions")
  local potionOptions = module.options.args.craftTargets.args.potions.args
  potionOptions.recipe_13446.set(nil, true)
  potionOptions.amount_13446.set(nil, "12")
  module:SaveDraft()
  local settings = addon.db.profile.herbPanel
  local saved
  for _, list in ipairs(settings.lists) do
    if list.id == "herbs-12345" then saved = list end
  end
  assert(saved and saved.name == "Evening potions")
  assert(saved.craftQuantities[13446] == 12)
  assert(settings.selectedList == "herbs-12345")
`, "creating a craft list");

run(`{lists = {{id = "prices", name = "Price test", itemIDs = {}, craftQuantities = {[13512] = 2, [13459] = 3}}}, selectedList = "prices"}`, `
  local prices = {[13463] = 10, [13465] = 20, [13468] = 100, [13512] = 1000, [3824] = 300, [13459] = 500}
  addon.db.char.merchantPrices[13512] = 100
  local vialPriceCalls = 0
  local vialPrice = 20
  local blackLotusVendorPrice
  Auctionator = {API = {v1 = {
    GetAuctionPriceByItemID = function(callerID, itemID)
      assert(callerID == "FictiveFixesForever")
      return prices[itemID]
    end,
    GetVendorPriceByItemID = function(callerID, itemID)
      assert(callerID == "FictiveFixesForever")
      if itemID == 8925 then
        vialPriceCalls = vialPriceCalls + 1
        return vialPrice
      end
      if (itemID == 13468) then return blackLotusVendorPrice end
    end,
  }}}
  GetMoneyString = function(value) return tostring(value) .. "c" end
  module:LoadDraft()
  module:RefreshCraftPrices()
  local flask = module.craftEconomics[13512]
  assert(flask.unitCost == 440 and flask.salePrice == 1000)
  assert(flask.unitProfit == 510 and flask.totalCost == 880 and flask.totalProfit == 1020)
  local shadowPotion = module.craftEconomics[13459]
  assert(shadowPotion.unitCost == 330 and shadowPotion.unitProfit == 145)
  assert(shadowPotion.totalCost == 990 and shadowPotion.totalProfit == 435)
  assert(vialPriceCalls == 1, "shared vendor material price should be read once per refresh")

  local function makeText()
    local text = {}
    function text:SetText(value) self.value = value end
    function text:SetScript(name, callback)
      self.scripts = self.scripts or {}
      self.scripts[name] = callback
    end
    function text:SetTextColor() end
    function text:SetPoint(...) self.lastPoint = {...} end
    function text:SetWidth() end
    function text:SetJustifyH() end
    function text:ClearAllPoints() end
    function text:Show() self.shown = true end
    function text:Hide() self.shown = false end
    return text
  end
  local function makeRow()
    local row = makeText()
    row.icon = makeText()
    row.count = makeText()
    row.name = makeText()
    row.details = makeText()
    function row:SetHeight(value) self.height = value end
    row.icon.SetTexture = function(self, value) self.value = value end
    row.icon.SetSize = function(self, width, height) self.width, self.height = width, height end
    row.count.SetWidth = function() end
    row.count.SetJustifyH = function() end
    row.name.SetJustifyH = function() end
    row.details.SetJustifyH = function() end
    return row
  end
  module.viewMode = "crafts"
  local dataFrame, timer, refresh = {}, nil, nil
  function CreateFrame() return dataFrame end
  function dataFrame:SetScript(key, fn) self[key] = fn end
  function dataFrame:RegisterEvent(event) self.event = event end
  function dataFrame:UnregisterEvent() self.event = nil end
  C_Timer = {After = function(_, fn) timer = fn end}
  function module:ScheduleTimer(fn) refresh = fn; return fn end
  module.panel = {
    IsShown = function(self) return self.shown end,
    SetScale = function() end,
    SetHeight = function() end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
  }
  module.title, module.hint = makeText(), makeText()
  module.collapseButton, module.viewButton = makeText(), makeText()
  module.scopeButton = makeText()
  function module.scopeButton:SetEnabled(value) self.enabled = value end
  module.rows = {}
  function module:IsEnabled() return true end
  function module:CreateRow(index)
    self.rows[index] = makeRow()
    return self.rows[index]
  end
  local bagCounts = {[13463] = 40, [13465] = 12, [13468] = 2, [8925] = 0, [3824] = 3}
  C_Item = {
    GetItemCount = function(itemID) return bagCounts[itemID] or 0 end,
    GetItemInfo = function(itemID)
      local names = {[13512] = "Flask of Supreme Power", [13459] = "Greater Shadow Protection Potion", [13463] = "Dreamfoil", [13465] = "Mountain Silversage", [13468] = "Black Lotus", [8925] = "Crystal Vial"}
      if names[itemID] then return names[itemID], nil, nil, nil, nil, nil, nil, nil, nil, "icon" end
    end,
  }
  GameTooltip = {lines = {}}
  function GameTooltip:SetOwner(owner, anchor) self.owner, self.anchor = owner, anchor end
  function GameTooltip:ClearLines() self.lines = {} end
  function GameTooltip:AddLine(text) self.lines[#self.lines + 1] = text end
  function GameTooltip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. "|" .. right end
  function GameTooltip:Show() self.shown = true end
  function GameTooltip:Hide() self.shown = false end
  IsShiftKeyDown = function() return false end
  module:RefreshPanel()
  assert(module.rows[1].count.value == "2x/2x", "Crystal Vials should not limit craftable count")
  assert(module.rows[1].height == 36)
  assert(module.rows[1].icon.width == 20 and module.rows[1].icon.height == 20)
  assert(module.rows[1].icon.lastPoint[5] == 6)
  assert(module.rows[1].details.value:find("Each: cost 440c  sell 1000c", 1, true))
  assert(module.rows[1].details.value:find("+510c", 1, true))
  assert(module.rows[1].details.value:find("x2: cost 880c", 1, true))
  assert(module.rows[1].details.value:find("+1020c", 1, true))
  prices[13463], prices[13465], prices[13468], prices[13512] = 7720, 1502, 162500, 399582
  vialPrice = 45000
  blackLotusVendorPrice = 500000
  bagCounts[13463], bagCounts[13465], bagCounts[13468], bagCounts[8925] = 20, 6, 1, 1
  addon.db.profile.herbPanel.lists[1].craftQuantities = {[13512] = 2}
  module:RefreshCraftPrices()
  local screenshotFlask = module.craftEconomics[13512]
  assert(screenshotFlask.unitCost == 370912 and screenshotFlask.totalCost == 741824)
  assert(screenshotFlask.ingredients[1].source == "Auctionator" and screenshotFlask.ingredients[1].totalCost == 154400)
  assert(screenshotFlask.ingredients[2].totalCost == 9012 and screenshotFlask.ingredients[3].source == "Auctionator" and screenshotFlask.ingredients[3].totalCost == 162500)
  assert(screenshotFlask.ingredients[4].source == "Vendor" and screenshotFlask.ingredients[4].totalCost == 45000)
  module:RefreshPanel()
  assert(module.rows[1].count.value == "1x/2x")
  assert(module.rows[1].height == 36)
  module.rows[1].scripts.OnEnter(module.rows[1])
  local breakdown = table.concat(GameTooltip.lines, "\\n")
  assert(breakdown:find("20 x Dreamfoil|Auctionator: 7720c each; total 154400c", 1, true))
  assert(breakdown:find("1 x Black Lotus|Auctionator: 162500c each; total 162500c", 1, true))
  assert(breakdown:find("1 x Crystal Vial|Vendor: 45000c each; total 45000c", 1, true))
  assert(module.hint.value == "Lowest AH/vendor prices")
  blackLotusVendorPrice = 150000
  module:RefreshCraftPrices()
  local cheaperVendor = module.craftEconomics[13512]
  assert(cheaperVendor.ingredients[3].source == "Vendor" and cheaperVendor.ingredients[3].totalCost == 150000)
  assert(cheaperVendor.unitCost == 358412)
  blackLotusVendorPrice, prices[13468] = nil, 600000
  module:RefreshCraftPrices()
  local cappedFlask = module.craftEconomics[13512]
  assert(cappedFlask.ingredients[3].source == "Vendor" and cappedFlask.unitCost == 708412,
    "Use the confirmed Black Lotus ceiling without Auctionator vendor data")
  assert(cappedFlask.salePrice == 399582, "Do not cap the auction sale price of a crafted item")
  local realmTotals = {[13463] = 40, [13465] = 12, [13468] = 2, [8925] = 2}
  Syndicator = {API = {
    IsReady = function() return true end,
    GetCurrentCharacter = function() return "CurrentCharacter" end,
    GetByCharacterFullName = function()
      return {details = {realmNormalized = "CurrentRealm"}}
    end,
    GetInventoryInfoByItemID = function(itemID, sameConnectedRealm, sameFaction)
      assert(sameConnectedRealm == true and sameFaction == false)
      local total = realmTotals[itemID] or 0
      return {characters = {
        {realmNormalized = "CurrentRealm", bags = total / 2, bank = 0},
        {realmNormalized = "CurrentRealm", bags = total / 2, bank = 0},
        {realmNormalized = "OtherConnectedRealm", bags = 100, bank = 100},
      }}
    end,
  }}
  local settings = addon.db.profile.herbPanel
  settings.showRealmCounts = false
  module:RefreshPanel()
  assert(module.scopeButton.enabled and module.rows[1].count.value == "1x/2x")
  module:ToggleCountScope()
  assert(settings.showRealmCounts and module.rows[1].count.value == "2x/2x")
  assert(module.hint.value == "Realm bags + banks")
  module:ToggleCountScope()
  assert(not settings.showRealmCounts and module.rows[1].count.value == "1x/2x")
  settings.lists[1].craftQuantities = {[5634] = 1}
  bagCounts[6370], bagCounts[3820], bagCounts[3372] = 2, 1, 0
  module:RefreshPanel()
  assert(module.rows[1].count.value == "1x/1x", "Lead Vials should not limit craftable count")
  local get = C_Item.GetItemInfo
  C_Item.GetItemInfo = function(id)
    if id == 5634 then return "Free Action Potion", nil, nil, nil, nil, nil, nil, nil, nil, "potion" end
    return get(id)
  end
  dataFrame:OnEvent(dataFrame.event, 5634, true)
  timer()
  refresh()
  assert(module.rows[1].icon.value == "potion", "Replace the craft icon when the item loads")
  settings.lists[1].craftQuantities = {[274273] = 1}
  bagCounts[248822], bagCounts[248821], bagCounts[13464], bagCounts[18256] = 1, 12, 9, 0
  module:RefreshPanel()
  assert(module.rows[1].count.value == "1x/1x", "Imbued Vials should not limit craftable count")
  local api = Auctionator.API.v1
  Auctionator = nil
  module:RefreshPrices()
  assert(module.hint.value == "No Auctionator")
  prices[248822], prices[248821], prices[13464], prices[18256] = 10, 2, 3, 5
  Auctionator = {API = {v1 = api}}
  module:OnAddonLoaded("ADDON_LOADED", "Auctionator")
  assert(module.hint.value == "Missing prices")
  module.rows[1].scripts.OnEnter(module.rows[1])
  assert(table.concat(GameTooltip.lines, "\\n"):find("Total per craft: 66c", 1, true), "missing sale price must not hide known costs")
`, "full recipe cost and sale calculation");

run(`{lists = {{id = "prices", name = "Price test", itemIDs = {}, craftQuantities = {[13459] = 1}}}, selectedList = "prices"}`, `
  Auctionator = {API = {v1 = {
    GetAuctionPriceByItemID = function(_, itemID)
      if itemID == 13459 then return 500 end
      if itemID == 13463 then return 10 end
    end,
    GetVendorPriceByItemID = function() end,
  }}}
  module:LoadDraft()
  module:RefreshCraftPrices()
  local economics = module.craftEconomics[13459]
  assert(module.craftPriceStatus == "Missing prices")
  assert(economics.missingCount == 2 and economics.unitCost == nil and economics.totalProfit == nil)
  Auctionator = nil
  module:RefreshCraftPrices()
  assert(module.craftPriceStatus == "Auctionator unavailable")
`, "missing and unavailable Auctionator prices");

run(`{lists = {}, selectedList = ""}`, `
  module.settingsCategoryID = 909
  local openCalls, openedCategory = 0, nil
  Settings = {OpenToCategory = function(categoryID)
    openCalls = openCalls + 1
    openedCategory = categoryID
  end}
  local function makeFrame()
    local frame = {scripts = {}}
    function frame:SetSize(width, height) self.size = {width, height} end
    function frame:GetSize() return self.size[1], self.size[2] end
    function frame:GetWidth() return self.size and self.size[1] or self.width or 520 end
    function frame:SetWidth(width) self.width = width end
    function frame:SetHeight(height) self.height = height end
    function frame:GetLeft() return self.left or 100 end
    function frame:GetTop() return self.top or 700 end
    function frame:GetFrameLevel() return self.frameLevel or 1 end
    function frame:SetFrameLevel(level) self.frameLevel = level end
    function frame:SetResizable(value) self.resizable = value end
    function frame:SetResizeBounds(...) self.resizeBounds = {...} end
    function frame:SetMinResize(...) self.minResize = {...} end
    function frame:SetScale(value) self.scale = value end
    function frame:SetClampedToScreen() end
    function frame:SetFrameStrata() end
    function frame:SetToplevel(value) self.toplevel = value end
    function frame:SetMovable() end
    function frame:EnableMouse() end
    function frame:EnableMouseWheel() end
    function frame:SetBackdrop() end
    function frame:SetBackdropColor() end
    function frame:SetPoint(...) self.point = {...} end
    function frame:ClearAllPoints() self.point = nil end
    function frame:StartSizing(point)
      assert(self.resizable)
      self.sizing = point
    end
    function frame:StopMovingOrSizing() self.sizing = nil end
    function frame:GetVerticalScrollRange() return self.scrollRange or 0 end
    function frame:GetVerticalScroll() return self.verticalScroll or 0 end
    function frame:SetVerticalScroll(value) self.verticalScroll = value end
    function frame:SetScrollChild(child) self.scrollChild = child end
    function frame:UpdateScrollChildRect() end
    function frame:RegisterForDrag() end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:CreateFontString()
      local fontString = {}
      function fontString:SetPoint(...) self.point = {...} end
      function fontString:SetWidth(value) self.width = value end
      function fontString:SetJustifyH(value) self.justifyH = value end
      function fontString:SetText(value) self.text = value end
      function fontString:SetTextColor(red, green, blue) self.color = {red, green, blue} end
      return fontString
    end
    function frame:CreateTexture()
      local texture = {}
      function texture:SetColorTexture(...) self.color = {...} end
      function texture:SetPoint(...) self.point = {...} end
      function texture:SetHeight(value) self.height = value end
      function texture:SetAllPoints() self.allPoints = true end
      function texture:SetTexture(value) self.texture = value end
      return texture
    end
    function frame:SetText(value) self.text = value end
    return frame
  end
  UIParent = {
    GetLeft = function() return 0 end,
    GetTop = function() return 768 end,
  }
  CreateFrame = function(kind, _, _, template)
    local frame = makeFrame()
    frame.template = template
    return frame
  end
  module:CreatePanel()
  assert(module.panel.size[1] == 520)
  assert(module.panel.size[2] == 60 and module.header.height == 48)
  assert(module.panel.resizable and module.panel.resizeBounds[1] == 360)
  assert(module.resizeHandle.size[1] == 14)
  local closeButton, settingsButton = module.closeButton, module.settingsButton
  assert(closeButton.point[2] == module.controlsHeader and closeButton.size[2] == 16)
  assert(closeButton.template == nil and settingsButton.template == nil, "header buttons should have no default texture template")
  assert(settingsButton.label.text == "Options")
  assert(settingsButton.size[1] == 56)
  assert(settingsButton.point[1] == "RIGHT" and settingsButton.point[2] == module.collapseButton)
  settingsButton.scripts.OnClick()
  assert(openCalls == 1 and openedCategory == 909)
  settingsButton.scripts.OnClick()
  assert(openCalls == 2 and openedCategory == 909)
  local viewButton, scopeButton, refreshButton = module.viewButton, module.scopeButton, module.refreshButton
  assert(viewButton.label.text == "Crafts" and scopeButton.label.text == "Realm" and refreshButton.label.text == "Refresh")
  local priceRefreshes = 0
  function module:RefreshCraftPrices() priceRefreshes = priceRefreshes + 1 end
  function module:RefreshPanel() end
  module.resizeHandle.scripts.OnMouseDown(module.resizeHandle, "LeftButton")
  assert(module.panel.sizing == "BOTTOMRIGHT")
  module.panel:SetSize(640, 420)
  module.resizeHandle.scripts.OnMouseUp(module.resizeHandle, "LeftButton")
  local panelSettings = addon.db.profile.herbPanel
  assert(panelSettings.panelSize.width == 640 and panelSettings.panelSize.height == 420)
  assert(panelSettings.position.point == "TOPLEFT")
  assert(panelSettings.position.x == 100 and panelSettings.position.y == -68)
  module:CreatePanel()
  assert(module.panel.size[1] == 640 and module.panel.size[2] == 420)
  assert(module.panel.point[1] == "TOPLEFT")
  assert(module.panel.point[4] == 100 and module.panel.point[5] == -68)
  LibStub = function() return nil end
  addon.db.profile.herbPanel = {}
  module:OnProfileChanged()
  assert(module.panel.point[1] == "TOPRIGHT" and module.panel.size[1] == 520)
  addon.db.profile.herbPanel = panelSettings
  module:OnProfileChanged()
  assert(module.panel.point[1] == "TOPLEFT" and module.panel.point[4] == 100 and module.panel.point[5] == -68)
  assert(module.panel.size[1] == 640 and module.panel.size[2] == 420)
  viewButton.scripts.OnClick()
  assert(module.viewMode == "crafts" and priceRefreshes == 1)
  refreshButton.scripts.OnClick()
  assert(priceRefreshes == 2, "Refresh should reload craft prices")
  viewButton.scripts.OnClick()
  assert(module.viewMode == "herbs" and priceRefreshes == 2)
  refreshButton.scripts.OnClick()
  assert(priceRefreshes == 3, "Refresh should reload craft prices from either view")
  scopeButton.scripts.OnClick()
  assert(addon.db.profile.herbPanel.showRealmCounts)
  scopeButton.scripts.OnClick()
  assert(not addon.db.profile.herbPanel.showRealmCounts)
`, "settings button opens Herb Panel options");

run(`{lists = {}, selectedList = "", showPanel = true, showAllHerbs = true}`, `
  module:LoadDraft()
  local bags = {[0] = {13463, 13467}, [1] = {13463, 999}, [2] = {8836}, [3] = {13468}}
  local itemData = {
    [13463] = {name = "Dreamfoil", classID = 7, subclassID = 9},
    [13464] = {name = "Golden Sansam", classID = 7, subclassID = 9},
    [13465] = {name = "Mountain Silversage", classID = 7, subclassID = 9},
    [13467] = {name = "Icecap", classID = 7, subclassID = 9},
    [13468] = {name = "Black Lotus", classID = 7, subclassID = 9},
    [8836] = {name = "Arthas' Tears", classID = 7, subclassID = 9},
    [999] = {name = "Not an herb", classID = 7, subclassID = 8},
  }
  local bagCounts = {[13463] = 40, [13464] = 0, [13465] = 47, [13467] = 5, [13468] = 2, [8836] = 1}
  NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 1, 2
  C_Container = {
    GetContainerNumSlots = function(bag) return #(bags[bag] or {}) end,
    GetContainerItemInfo = function(bag, slot)
      local id = bags[bag][slot]
      if id then return {itemID = id, stackCount = 1} end
    end,
  }
  C_Item = {
    GetItemInfoInstant = function(itemID)
      local item = itemData[itemID]
      return itemID, nil, nil, nil, nil, item and item.classID, item and item.subclassID
    end,
    GetItemInfo = function(itemID)
      local item = itemData[itemID]
      return item and item.name, nil, nil, nil, nil, nil, nil, nil, nil, "icon"
    end,
    GetItemCount = function(itemID) return bagCounts[itemID] or 0 end,
  }
  IsShiftKeyDown = function() return false end
  module.panel = {
    IsShown = function(self) return self.shown end,
    SetHeight = function(self, value) self.height = value end,
    SetScale = function(self, value) self.scale = value end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
  }
  module.collapseButton = {SetText = function(self, value) self.value = value end}
  module.title = {SetText = function(self, value) self.value = value end}
  module.hint = {SetText = function(self, value) self.value = value end}
  module.viewButton = {SetText = function(self, value) self.value = value end}
  module.scopeButton = {
    SetText = function(self, value) self.value = value end,
    SetEnabled = function(self, value) self.enabled = value end,
  }
  module.rows = {}
  function module:IsEnabled() return true end
  function module:CreateRow(index)
    local function makeText()
      local text = {}
      function text:SetText(value) self.value = value end
      function text:SetTextColor(red, green, blue) self.color = {red, green, blue} end
      function text:SetWidth() end
      function text:SetJustifyH() end
      function text:ClearAllPoints() end
      function text:SetPoint() end
      function text:Show() self.shown = true end
      function text:Hide() self.shown = false end
      return text
    end
    local row = makeText()
    row.icon = makeText()
    row.icon.SetSize = function() end
    row.icon.SetTexture = function(self, value) self.value = value end
    row.count = makeText()
    row.name = makeText()
    row.details = makeText()
    function row:SetHeight(value) self.height = value end
    function row:Show() self.shown = true end
    function row:Hide() self.shown = false end
    self.rows[index] = row
    return row
  end

  module:RefreshPanel()
  assert(module.panel.shown)
  assert(module.title.value == "All herbs in bags")
  assert(module.panel.height == 60 + 3 * 22)
  assert(module.rows[1].name.value == "Arthas' Tears" and module.rows[1].count.value == "1")
  assert(module.rows[2].name.value == "Dreamfoil" and module.rows[2].count.value == "40")
  assert(module.rows[3].name.value == "Icecap" and module.rows[3].count.value == "5")
  local raidList = addon.db.profile.herbPanel.lists[1]
  raidList.itemIDs = {13463}
  raidList.targetCounts = {[13463] = 120}
  module.options.args.showAllHerbs.set(nil, false)
  assert(module.rows[1].name.value == "Dreamfoil" and module.rows[1].count.value == "40/120")
  raidList.targetCounts[13463] = 999
  raidList.craftQuantities = {[13446] = 20, [13512] = 6}
  bagCounts[13463] = 10
  module:RefreshPanel()
  assert(module.rows[1].name.value == "Black Lotus" and module.rows[1].count.value == "2/6")
  assert(module.rows[2].name.value == "Dreamfoil" and module.rows[2].count.value == "10/120")
  assert(module.rows[3].name.value == "Golden Sansam" and module.rows[3].count.value == "0/20")
  assert(module.rows[4].name.value == "Mountain Silversage" and module.rows[4].count.value == "47/36")
  assert(module.rows[2].count.color[1] == 1 and module.rows[2].count.color[2] == 0.35)
  assert(module.rows[4].count.color[2] == 1, "amounts at or above target must be green")
  bagCounts[13463] = 60
  module:RefreshPanel()
  assert(module.rows[2].count.color[1] == 1 and module.rows[2].count.color[2] == 0.8)
  bagCounts[13463] = 120
  module:RefreshPanel()
  assert(module.rows[2].count.color[2] == 1)
  module:ToggleCollapsed()
  assert(module.panel.height == 48 and module.collapseButton.value == "+")
  assert(not module.rows[1].shown and not module.rows[2].shown)
  module:ToggleCollapsed()
  assert(module.panel.height == 60 + 4 * 22 and module.collapseButton.value == "-")
  module.options.args.panelScale.set(nil, 1.25)
  assert(module.panel.scale == 1.25)
  module.options.args.showAllHerbs.set(nil, true)

  bags[0], bags[1], bags[2] = {999}, {}, {}
  module:RefreshPanel()
  assert(module.panel.shown and module.panel.height == 60)
  assert(module.hint.value == "No herbs in bags")
  assert(not module.rows[1].shown and not module.rows[2].shown and not module.rows[3].shown)

  module.options.args.showAllHerbs.set(nil, false)
  assert(not addon.db.profile.herbPanel.showAllHerbs)
  assert(module.title.value == "Full raid night Barrow Deeps")
  module.options.args.showAllHerbs.set(nil, true)
  assert(module.title.value == "All herbs in bags")
  local settings = addon.db.profile.herbPanel
  bags[0], bags[1], bags[2] = {999}, {}, {}
  bagCounts[13463] = 0
  settings.showRealmCounts = true
  Syndicator = {API = {
    IsReady = function() return true end,
    GetCurrentCharacter = function() return "CurrentCharacter" end,
    GetByCharacterFullName = function()
      return {details = {realmNormalized = "CurrentRealm"}}
    end,
    GetInventoryInfoByItemID = function(itemID, sameConnectedRealm, sameFaction)
      assert(sameConnectedRealm == true and sameFaction == false, "query should stay within the connected realm")
      return {characters = {
        {realmNormalized = "CurrentRealm", bags = itemID == 13463 and 6 or 0, bank = itemID == 13463 and 3 or 0},
        {realmNormalized = "OtherConnectedRealm", bags = 100, bank = 100},
      }}
    end,
  }}
  module:RefreshPanel()
  assert(module.title.value == "Tracked herbs on realm")
  assert(module.rows[1].name.value == "Dreamfoil" and module.rows[1].count.value == "9")

  settings.showAllHerbs = false
  settings.showRealmCounts = false
  settings.lists[1].itemIDs = {13463}
  settings.lists[1].craftQuantities = {}
  settings.lists[1].targetCounts = {[13463] = 120}
  bagCounts[13463] = 8
  module:RefreshPanel()
  assert(module.rows[1].count.value == "8/120" and module.scopeButton.value == "Realm")
  module:ToggleCountScope()
  assert(settings.showRealmCounts and module.rows[1].count.value == "9/120")
  assert(module.scopeButton.value == "Bags")
  module:ToggleCountScope()
  assert(not settings.showRealmCounts and module.rows[1].count.value == "8/120")
  local held, paints = true, 0
  IsShiftKeyDown = function() return held end
  function module.panel:Show() self.shown = true; paints = paints + 1 end
  module:OnModifierStateChanged(nil, "LSHIFT")
  assert(module.rows[1].count.value == "9/120" and not settings.showRealmCounts)
  module:OnModifierStateChanged(nil, "RSHIFT")
  assert(paints == 1, "Holding both Shift keys should not repeat the realm lookup")
  held = false
  module:OnModifierStateChanged(nil, "RSHIFT")
  assert(module.rows[1].count.value == "8/120" and paints == 2)
  held = true
  module:ToggleCountScope()
  module:OnModifierStateChanged(nil, "LSHIFT")
  assert(paints == 3, "A saved realm view ignores Shift")
  settings.showRealmCounts = false
  module:ToggleCollapsed()
  module:OnModifierStateChanged(nil, "LSHIFT")
  assert(paints == 4, "Collapsed counts ignore Shift")
  module:ClosePanel()
  settings.collapsed = false
  module:OnModifierStateChanged(nil, "LSHIFT")
  assert(paints == 4 and not module.panel.shown)
`, "all herbs in bags mode");

run(`{lists = {{id = "oil", name = "Oil", craftQuantities = {[3824] = 3}}}, selectedList = "oil", showPanel = false}`, `
  local prices = {[3824] = 300, [3818] = 10, [3369] = 20, [3372] = 5}
  Auctionator = {API = {v1 = {GetAuctionPriceByItemID = function(_, id) return prices[id] end}}}
  function module:IsEnabled() return true end
  module:RefreshPanel()
  module:ScheduleRefresh()
  assert(not module.panel and not module.refreshTimer)
  module:RefreshCraftPrices()
  local oil = module.craftEconomics[3824]
  assert(oil.totalCost == 375 and oil.totalProfit == 1335, "Sell both oils from each of three crafts")
  local _, herbs = addonTable.HerbTargets.Requirements(addonTable.HerbTargets.Find("oil"))
  assert(herbs[3818] == 12 and herbs[3369] == 12 and not herbs[3372])
`, "multi-output targets and hidden panels");

run(`{lists = {}}`, `
  local loaded = false
  C_Item = {
    GetItemInfo = function(id) if loaded then return "Dreamfoil" end end,
    GetItemInfoInstant = function() return nil end,
    RequestLoadItemDataByID = function() error("Disabled panel must not request items") end,
  }
  NUM_BAG_SLOTS = 0
  C_Container = {
    GetContainerNumSlots = function() return 1 end,
    GetContainerItemInfo = function() return {itemID = 9999, stackCount = 1} end,
  }
  local targets = addonTable.HerbTargets
  assert(targets.Name(13463) == "Item 13463")
  local _, required = targets.Requirements({craftQuantities = {[13512] = 1}})
  assert(required[13463] == 20 and not targets.Herbs()[9999])
  loaded = true
  assert(targets.Name(13463) == "Dreamfoil", "A later planner lookup sees newly available data")
`, "shared lookups with the herb panel disabled");

console.log("Herb Panel tests passed.");
