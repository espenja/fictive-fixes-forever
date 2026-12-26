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
    loaded = false
    C_AddOns = {IsAddOnLoaded = function(name) assert(name == "Questie"); return loaded end}
    x, y = 0, 0
    function GetCursorPosition() return x, y end
    namespace = {Addon = {}}
    function namespace.Addon:NewModule(name)
      assert(name == "QuestieTrackerHover")
      Module = {events = {}}
      function Module:RegisterEvent(event, method) self.events[event] = method end
      function Module:UnregisterEvent(event) self.events[event] = nil end
      function Module:UnregisterAllEvents() self.events = {} end
      function Module:ScheduleRepeatingTimer(method, delay)
        interval = delay
        assert(not tick)
        tick = function() self[method](self) end
        return "timer"
      end
      function Module:CancelTimer(timer) assert(timer == "timer"); tick = nil end
      return Module
    end
    function emit(name)
      local method = Module.events.ADDON_LOADED
      if method then Module[method](Module, "ADDON_LOADED", name) end
    end
    function tracker(alpha)
      local f = {alpha = alpha, shown = true, writes = 0}
      function f:GetRect() if not self.unresolved then return 10, 20, 40, 50 end end
      function f:GetEffectiveScale() return 2 end
      function f:IsVisible() return self.shown end
      function f:IsProtected() return self.protected end
      function f:GetAlpha() return self.alpha end
      function f:SetAlpha(alpha)
        self.alpha, self.writes = alpha, self.writes + 1
      end
      return f
    end
  `, "mocks");
  const file = path.resolve(__dirname, "..", "Modules", "Interface", "QuestieTrackerHover.lua");
  execute(fs.readFileSync(file, "utf8"), file, true);
  execute(`
    Module:OnEnable()
    emit("AnotherAddon")
    assert(not tick, "No polling when Questie is absent")
    loaded = true
    emit("Questie")
    assert(tick and not Module.events.ADDON_LOADED)
    tick()

    Questie_BaseFrame = tracker(0.8)
    local f = Questie_BaseFrame
    tick()
    assert(f.alpha == 0, "A tracker initialized after load is fully transparent outside its bounds")
    x, y = 90, 100
    tick()
    assert(f.alpha == 0.8, "Hover reveals the original alpha without requiring mouse input")
    tick()
    assert(f.writes == 2, "Do not change alpha again when hover is unchanged")
    x = 101
    tick()
    assert(f.alpha == 0, "Leaving the tracker hides it")

    x, f.shown = 90, false
    tick()
    assert(f.alpha == 0 and not f.shown, "Hover must not show a tracker Questie hid")
    local hiddenInterval = interval
    f.shown, f.unresolved = true, true
    tick()
    assert(f.alpha == 0, "Unresolved bounds are not a hover")
    assert(interval < hiddenInterval, "Resume responsive polling when the tracker returns")
    f.unresolved = false
    tick()
    assert(f.alpha == 0.8)

    Questie_BaseFrame = tracker(0.6)
    x = 0
    tick()
    assert(f.alpha == 0.8 and Questie_BaseFrame.alpha == 0)
    Module:OnDisable()
    assert(not tick and Questie_BaseFrame.alpha == 0.6, "Disabling restores alpha and stops polling")

    local trackerWithQuestItem = Questie_BaseFrame
    trackerWithQuestItem.protected = true
    local function questTextAlpha()
      return trackerWithQuestItem:GetAlpha() * 0.5
    end
    Module:OnEnable()
    assert(questTextAlpha() == 0, "A secure quest item must not prevent fading the tracker or its text")
    x, y = 90, 100
    tick()
    assert(questTextAlpha() == 0.3 and trackerWithQuestItem.shown, "Hover restores the inherited alpha")
    x = 101
    tick()
    assert(questTextAlpha() == 0)
    Module:OnDisable()
    assert(not tick and questTextAlpha() == 0.3, "Disabling restores alpha even with a secure quest item")

    Questie_BaseFrame = tracker(0.8)
    Module:OnEnable()
    Questie_BaseFrame:SetAlpha(0.4)
    tick()
    assert(Questie_BaseFrame.alpha == 0, "A Questie opacity change does not reveal the tracker outside its bounds")
    x = 90
    tick()
    assert(Questie_BaseFrame.alpha == 0.4, "Hover uses Questie's latest opacity")
    Questie_BaseFrame:SetAlpha(0.7)
    Module:OnDisable()
    assert(Questie_BaseFrame.alpha == 0.7, "Disabling while hovered leaves Questie's own opacity unchanged")
  `, "hover visibility behavior");
  console.log("PASS: Questie hover, scaled bounds, late loading, and alpha restoration");
} finally {
  lua.lua_close(state);
}
