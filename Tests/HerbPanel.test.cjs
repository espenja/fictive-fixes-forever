const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const modulePath = path.join(__dirname, "..", "Modules", "Inventory", "HerbPanel.lua");
const moduleSource = fs.readFileSync(modulePath, "utf8");

function run(settings, assertions, label) {
  const state = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(state);
  const source = `
    local module = {}
    local addon = {db = {profile = {herbPanel = ${settings}}}}
    function addon:NewModule(name)
      assert(name == "HerbPanel")
      return module
    end
    local addonTable = {Addon = addon}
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

run(`{lists = {}, selectedList = ""}`, `
  addon.settingsCategoryID = 303
  local addCalls, openedCategory = 0, nil
  LibStub = function(name)
    assert(name == "AceConfigDialog-3.0")
    return {AddToBlizOptions = function(_, appName, categoryName, parent, groupName, moduleName, settingsName)
      addCalls = addCalls + 1
      assert(appName == "FictiveFixesForever")
      assert(categoryName == "Herb panel")
      assert(parent == 303)
      assert(groupName == "modules" and moduleName == "module_HerbPanel" and settingsName == "settings")
      return {}, 909
    end}
  end
  Settings = {OpenToCategory = function(categoryID) openedCategory = categoryID end}
  local function makeFrame()
    local frame = {scripts = {}}
    function frame:SetSize(width, height) self.size = {width, height} end
    function frame:SetScale(value) self.scale = value end
    function frame:SetClampedToScreen() end
    function frame:SetFrameStrata() end
    function frame:SetMovable() end
    function frame:EnableMouse() end
    function frame:SetBackdrop() end
    function frame:SetBackdropColor() end
    function frame:SetPoint(...) self.point = {...} end
    function frame:SetHeight(value) self.height = value end
    function frame:RegisterForDrag() end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    function frame:CreateFontString()
      local fontString = {}
      function fontString:SetPoint(...) self.point = {...} end
      function fontString:SetWidth(value) self.width = value end
      function fontString:SetJustifyH(value) self.justifyH = value end
      return fontString
    end
    function frame:SetText(value) self.text = value end
    return frame
  end
  local buttons = {}
  UIParent = {}
  CreateFrame = function(kind)
    local frame = makeFrame()
    if kind == "Button" then buttons[#buttons + 1] = frame end
    return frame
  end
  module:CreatePanel()
  assert(module.panel.size[1] == 360)
  local settingsButton = buttons[2]
  assert(settingsButton and settingsButton.text == "Options")
  assert(settingsButton.size[1] == 56)
  assert(settingsButton.point[1] == "RIGHT" and settingsButton.point[2] == buttons[1])
  settingsButton.scripts.OnClick()
  assert(addCalls == 1 and openedCategory == 909)
  settingsButton.scripts.OnClick()
  assert(addCalls == 1 and openedCategory == 909)
`, "settings button opens Herb Panel options");

run(`{lists = {}, selectedList = "", showPanel = true, showAllHerbs = true}`, `
  module:LoadDraft()
  local bags = {[0] = {13463, 13467}, [1] = {13463, 999}, [2] = {8836}}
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
  NUM_BAG_SLOTS = 2
  C_Container = {
    GetContainerNumSlots = function(bag) return #(bags[bag] or {}) end,
    GetContainerItemID = function(bag, slot) return bags[bag][slot] end,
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
  module.pendingItemInfo = {}
  module.panel = {
    SetHeight = function(self, value) self.height = value end,
    SetScale = function(self, value) self.scale = value end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
  }
  module.collapseButton = {SetText = function(self, value) self.value = value end}
  module.title = {SetText = function(self, value) self.value = value end}
  module.hint = {SetText = function(self, value) self.value = value end}
  module.rows = {}
  function module:IsEnabled() return true end
  function module:CreateRow(index)
    local row = {
      icon = {SetTexture = function(self, value) self.value = value end},
      name = {SetText = function(self, value) self.value = value end},
      count = {
        SetText = function(self, value) self.value = value end,
        SetTextColor = function(self, red, green, blue) self.color = {red, green, blue} end,
      },
      Show = function(self) self.shown = true end,
      Hide = function(self) self.shown = false end,
    }
    self.rows[index] = row
    return row
  end

  module:RefreshPanel()
  assert(module.panel.shown)
  assert(module.title.value == "All herbs in bags")
  assert(module.panel.height == 36 + 3 * 22)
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
  assert(module.panel.height == 26 and module.collapseButton.value == "+")
  assert(not module.rows[1].shown and not module.rows[2].shown)
  module:ToggleCollapsed()
  assert(module.panel.height == 36 + 4 * 22 and module.collapseButton.value == "-")
  module.options.args.panelScale.set(nil, 1.25)
  assert(module.panel.scale == 1.25)
  module.options.args.showAllHerbs.set(nil, true)

  bags[0], bags[1], bags[2] = {999}, {}, {}
  module:RefreshPanel()
  assert(module.panel.shown and module.panel.height == 36)
  assert(module.hint.value == "No herbs in bags")
  assert(not module.rows[1].shown and not module.rows[2].shown and not module.rows[3].shown)

  module.options.args.showAllHerbs.set(nil, false)
  assert(not addon.db.profile.herbPanel.showAllHerbs)
  assert(module.title.value == "Full raid night Barrow Deeps")
  module.options.args.showAllHerbs.set(nil, true)
  assert(module.title.value == "All herbs in bags")
`, "all herbs in bags mode");

console.log("Herb Panel tests passed.");
