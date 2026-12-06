const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

function execute(source, name, isModule = false) {
  let status = lauxlib.luaL_loadbuffer(state, to_luastring(source), null, to_luastring(name));
  if (status === lua.LUA_OK) {
    if (isModule) {
      lua.lua_pushstring(state, to_luastring("FictiveFixesForever"));
      lua.lua_getglobal(state, to_luastring("namespace"));
    }
    status = lua.lua_pcall(state, isModule ? 2 : 0, 0, 0);
  }
  if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
}

try {
  execute(`
    local db = {profile = {mbbButtonScale = 0.10}, callbacks = {}}
    function db.RegisterCallback(owner, event, method) db.callbacks[event] = {owner, method} end
    function db.UnregisterAllCallbacks() db.callbacks = {} end
    namespace = {Addon = {db = db, Print = function() end}}
    function namespace.Addon:NewModule()
      Module = {}
      function Module:IsEnabled() return self.enabled end
      function Module:RegisterEvent(_, method) self.addonLoaded = method end
      function Module:UnregisterEvent() self.addonLoaded = nil end
      function Module:Enable() self.enabled = true; self:OnEnable() end
      function Module:Disable() self.enabled = false; self:OnDisable() end
      return Module
    end
    function C_AddOns_IsLoaded() return loaded end
    C_AddOns = {IsAddOnLoaded = C_AddOns_IsLoaded}
    function InCombatLockdown() return combat end
    function CreateFrame()
      local f = {}
      function f:SetScript(_, fn) self.handler = fn end
      function f:RegisterEvent(event) self.event = event end
      function f:UnregisterEvent() self.event = nil end
      return f
    end
    function hooksecurefunc(name, hook)
      assert(name == "MBB_SetPositions" and not postHook)
      postHook = hook
    end
    function button(scale, visible)
      local f = {oscale = scale, isvisible = visible, scale = scale}
      function f:SetScale(value)
        assert(not combat, "Must not change scale in combat")
        self.scale = value
      end
      return f
    end
    function installMBB()
      loaded = true
      MBB_Options = {ButtonScale = 0.75}
      MBB_MinimapButtonFrame = button(1, true)
      MBB_Buttons = {"Collected", "Hidden"}
      Collected, Hidden = button(0.8, true), button(1, false)
      function MBB_SetPositions()
        MBB_MinimapButtonFrame:SetScale(MBB_Options.ButtonScale)
        Collected:SetScale(Collected.oscale * MBB_Options.ButtonScale)
        if postHook then postHook() end
      end
    end
    function near(actual, expected) assert(math.abs(actual - expected) < 0.000001) end
  `, "mocks");
  const file = path.resolve(__dirname, "..", "Modules", "Interface", "MBBButtonScale.lua");
  execute(fs.readFileSync(file, "utf8"), file, true);
  execute(`
    local slider = Module.options.args.scale
    assert(slider.isPercent and slider.min == 0.10 and slider.max == 1.50)
    Module:Enable()
    assert(Module.addonLoaded and not postHook, "Wait for a late-loading MMBB")
    installMBB()
    Module[Module.addonLoaded](Module, "ADDON_LOADED", "MBB")
    near(MBB_MinimapButtonFrame.scale, 0.10)
    near(Collected.scale, 0.08)
    near(Hidden.scale, 1)
    near(MBB_Options.ButtonScale, 0.75)

    slider.set(nil, 1.50)
    near(MBB_MinimapButtonFrame.scale, 1.50)
    near(Collected.scale, 1.20)
    MBB_Options = {ButtonScale = 0.95}
    MBB_SetPositions()
    near(MBB_MinimapButtonFrame.scale, 1.50)
    near(Collected.scale, 1.20)

    local db = namespace.Addon.db
    db.profile = {mbbButtonScale = 0.45}
    local callback = db.callbacks.OnProfileChanged
    callback[1][callback[2]](callback[1])
    near(MBB_MinimapButtonFrame.scale, 0.45)
    combat = true
    slider.set(nil, 0.55)
    near(MBB_MinimapButtonFrame.scale, 0.45)
    local frame = Module.combatFrame
    assert(frame.event == "PLAYER_REGEN_ENABLED")
    combat = false
    frame.handler(frame)
    near(MBB_MinimapButtonFrame.scale, 0.55)
    assert(not frame.event)

    combat = true
    Module:Disable()
    near(MBB_MinimapButtonFrame.scale, 0.55)
    assert(frame.event == "PLAYER_REGEN_ENABLED")
    combat = false
    frame.handler(frame)
    near(MBB_MinimapButtonFrame.scale, 0.95)
    near(Collected.scale, 0.76)
    near(MBB_Options.ButtonScale, 0.95)
    Module:Enable()
    near(MBB_MinimapButtonFrame.scale, 0.55)
  `, "override behavior");
  console.log("PASS: MMBB 10%-150% scale, relayout, profiles, and combat-safe restore");
} finally {
  lua.lua_close(state);
}
