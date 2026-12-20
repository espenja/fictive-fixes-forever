const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const optionsPath = path.join(__dirname, "..", "Core", "Options.lua");
const optionsSource = fs.readFileSync(optionsPath, "utf8");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

const script = `
  local modules = {
    HerbPanel = {
      displayName = "Herb panel",
      description = "Track herbs.",
      options = {
        type = "group",
        name = "Herb lists and craft targets",
        inline = true,
        args = {craftTargets = {type = "group"}},
      },
    },
    Inventory = {displayName = "Inventory"},
    Harvest = {displayName = "Harvest", options = {type="group", childGroups="tab", args={
      tracker={type="group", name="Tracker", args={}}, pauses={type="group", name="Automatic pauses", args={}},
    }}},
  }
  local registered = {}
  local categories = {}
  local nextCategoryID = 99
  local aceConfig = {}
  function aceConfig:RegisterOptionsTable(appName, options)
    assert(not registered[appName], "option app was registered more than once")
    registered[appName] = options
  end
  local aceConfigDialog = {}
  function aceConfigDialog:AddToBlizOptions(appName, name, parent, ...)
    nextCategoryID = nextCategoryID + 1
    local category = {
      appName = appName,
      name = name,
      parent = parent,
      path = {...},
      id = nextCategoryID,
    }
    categories[#categories + 1] = category
    return category, category.id
  end
  local aceDBOptions = {
    GetOptionsTable = function()
      return {type = "group", name = "Profiles", args = {}}
    end,
  }
  LibStub = function(name)
    if name == "AceConfig-3.0" then return aceConfig end
    if name == "AceConfigDialog-3.0" then return aceConfigDialog end
    if name == "AceDBOptions-3.0" then return aceDBOptions end
    error("Unexpected library: " .. name)
  end

  local addon = {
    db = {profile = {modules = {HerbPanel = true, Inventory = false}}},
  }
  function addon:IterateModules()
    return next, modules, nil
  end
  function addon:SetFeatureEnabled(name, enabled)
    self.lastFeature = {name, enabled}
  end
  assert(load(${JSON.stringify(optionsSource)}, "@Core/Options.lua"))(
    "FictiveFixesForever",
    {Addon = addon}
  )
  addon:InitializeOptions()

  local root = registered.FictiveFixesForever
  assert(root and root.args.general and root.args.profiles)
  assert(root.args.modules == nil, "module pages should be in the Blizzard options tree")
  assert(root.args.profiles.order == 2)
  assert(addon.settingsCategoryID == 100)
  assert(#categories == 4, "register a root category and one category per module")

  local categoriesByApp = {}
  for _, category in ipairs(categories) do
    categoriesByApp[category.appName] = category
  end
  assert(categoriesByApp.FictiveFixesForever.parent == nil)
  for moduleName, module in pairs(modules) do
    local appName = "FictiveFixesForever_" .. moduleName
    local category = categoriesByApp[appName]
    local page = registered[appName]
    assert(category and page, "each module needs a registered options category")
    assert(category.parent == addon.settingsCategoryID)
    assert(#category.path == 0, "module pages must not depend on a nested path")
    assert(module.settingsCategoryID == category.id)
    assert(page.args.enabled and page.args.enabled.type == "toggle")
    if moduleName == "Harvest" then
      assert(page.childGroups=="tab" and page.args.tracker and page.args.pauses and not page.args.settings)
    elseif module.options then
      assert(page.args.settings.name == module.options.name)
      assert(page.args.settings.args == module.options.args)
      assert(page.args.settings.order == 2)
    else
      assert(page.args.settings == nil)
    end
  end

  local herbPage = registered.FictiveFixesForever_HerbPanel
  assert(herbPage.args.enabled.get() == true)
  herbPage.args.enabled.set(nil, false)
  assert(addon.lastFeature[1] == "HerbPanel" and addon.lastFeature[2] == false)

  local buttons = {}
  local function noop() end
  local texture = {SetTexture = noop, SetSize = noop, SetPoint = noop, SetTexCoord = noop,
    AddMaskTexture = noop, SetAllPoints = noop}
  function CreateFrame(_, name)
    local button = {SetSize = noop, SetPoint = noop, SetFrameStrata = noop,
      RegisterForClicks = noop, SetHighlightTexture = noop,
      CreateTexture = function() return texture end, CreateMaskTexture = function() return texture end,
      SetScript = function(self, key, callback) self[key] = callback end}
    buttons[name] = button
    return button
  end
  modules.BiS = {active = false, Open = function(self) self.opened = true end}
  modules.AlchemyProfits = {displayName = "Alchemy profits"}
  function addon:GetModule(name) return modules[name] end
  for _, module in ipairs({modules.HerbPanel, modules.AlchemyProfits}) do
    function module:IsEnabled() return self.enabled end
    function module:OpenSettings() self.destination = "settings" end
    function module:OpenPanel() self.destination = "panel" end
  end
  addon:CreateMinimapButton()
  for _, name in ipairs({"HerbPanel", "AlchemyProfits"}) do
    local module = modules[name]
    local button = buttons["FictiveFixesForever" .. name .. "MinimapButton"]
    button:OnClick("LeftButton")
    assert(module.destination == "settings", "A disabled launcher must open its own settings")
    module.enabled = true
    button:OnClick("LeftButton")
    assert(module.destination == "panel", "Re-enabling must restore the launcher without a reload")
  end
  local gear = buttons.FictiveFixesForeverMinimapButton
  gear:OnClick("RightButton")
  assert(not modules.BiS.opened, "Do not open disabled BiS")
  modules.BiS.active = true
  gear:OnClick("RightButton")
  assert(modules.BiS.opened, "Right-click should open active BiS")
`;

const status = lauxlib.luaL_dostring(state, to_luastring(script));
if (status !== lua.LUA_OK) {
  throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
}
console.log("Core Options tests passed.");
