const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const modulePath = path.resolve(__dirname, "..", "Modules", "Leveling", "WellRestedQuestGuard.lua");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

function execute(source, filename, isModule = false) {
  let status = lauxlib.luaL_loadbuffer(state, to_luastring(source), null, to_luastring(filename));
  if (status === lua.LUA_OK) {
    if (isModule) {
      lua.lua_pushstring(state, to_luastring("FictiveFixesForever"));
      lua.lua_getglobal(state, to_luastring("namespace"));
    }
    status = lua.lua_pcall(state, isModule ? 2 : 0, 0, 0);
  }
  if (status !== lua.LUA_OK) {
    throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
  }
}

try {
  execute(`
    WOW_PROJECT_ID, WOW_PROJECT_CAMELOT = 99, 99
    local Addon = {}
    local now, timers = 0, {}
    function advance(seconds)
      now = now + seconds
      for timer in pairs(timers) do
        if timer.deadline <= now then
          timers[timer] = nil
          Module[timer.method](Module)
        end
      end
    end

    function Addon:NewModule()
      local events = {}
      Module = {
        RegisterEvent = function(_, event, method) events[event] = method end,
        ScheduleTimer = function(_, method, delay)
          local timer = {method = method, deadline = now + delay}
          timers[timer] = true
          return timer
        end,
        CancelTimer = function(_, timer) timers[timer] = nil end,
        Enable = function(self) self:OnEnable() end,
        Disable = function(self) self:OnDisable(); events = {} end,
      }
      function emit(event, ...)
        local method = events[event]
        if method then Module[method](Module, event, ...) end
      end
      return Module
    end
    function Addon:Print() end
    namespace = {Addon = Addon}

    local function newButton(click)
      local button = {enabled = true}
      function button:IsProtected() return false end
      function button:IsEnabled() return self.enabled end
      function button:Disable() self.enabled = false end
      function button:Enable() self.enabled = true end
      function button:Click(...) if self:IsEnabled() then return click(...) end end
      return button
    end

    QuestFrameProgressPanel = {IsVisible = function() return panel == "progress" end}
    QuestFrameRewardPanel = {IsVisible = function() return panel == "reward" end}
    QuestFrameCompleteButton = newButton(function() questEvent("QUEST_COMPLETE") end)
    QuestFrameCompleteQuestButton = newButton(function(choice) return GetQuestReward(choice) end)
    local hooks = {}
    QuestFrame = {HookScript = function(_, script, callback)
      local callbacks = hooks[script] or {}
      hooks[script] = callbacks
      callbacks[#callbacks + 1] = callback
    end}
    function QuestFrame:IsVisible() return panel ~= nil end
    local warningFrame
    local function noop() end
    function CreateFrame()
      local lines = {}
      warningFrame = {
        SetPoint = noop, SetHeight = noop, EnableMouse = noop,
        SetShown = function(self, shown) self.shown = shown end,
        IsShown = function(self) return self.shown end,
        CreateTexture = function() return {SetAllPoints = noop, SetColorTexture = noop} end,
        CreateFontString = function()
          local index = #lines + 1
          lines[index] = ""
          return {SetPoint = noop, SetTextColor = noop, SetText = function(_, text) lines[index] = text end}
        end,
        lines = lines,
      }
      return warningFrame
    end
    function warningText()
      return warningFrame and warningFrame.shown and table.concat(warningFrame.lines, "\\n") or nil
    end
    local function runQuestScript(script, ...)
      for _, hook in ipairs(hooks[script] or {}) do hook(QuestFrame, ...) end
    end
    function closeQuest()
      panel = nil
      runQuestScript("OnHide")
    end
    function questEvent(event)
      if event == "QUEST_PROGRESS" then
        panel = "progress"
        if IsQuestCompletable() then QuestFrameCompleteButton:Enable() else QuestFrameCompleteButton:Disable() end
      elseif event == "QUEST_COMPLETE" then
        panel = "reward"
        QuestFrameCompleteQuestButton:Enable()
      elseif event == "QUEST_FINISHED" then
        closeQuest()
      end
      runQuestScript("OnEvent", event)
    end

    local shift = {}
    function IsShiftKeyDown() return shift.LSHIFT or shift.RSHIFT end
    function setShift(key, down)
      shift[key] = down
      emit("MODIFIER_STATE_CHANGED", key, down and 1 or 0)
    end
    function GetQuestID() return questID end
    level = 59
    function UnitLevel(unit) assert(unit == "player"); return level end
    function UnitExists(unit) return unit == "npc" and atNPC end
    function IsQuestCompletable() return questCompletable end
    C_Secrets = {ShouldAurasBeSecret = function() return aurasSecret end}
    C_UnitAuras = {GetPlayerAuraBySpellID = function(id)
      assert(not aurasSecret, "Never query a restricted aura")
      if id == 429959 and rested and not aurasUnavailable then return {} end
    end}
    messages = 0
    UIErrorsFrame = {AddMessage = function() messages = messages + 1 end}
    claims = 0
    function GetQuestReward(choice) claims = claims + 1; return choice end
  `, "quest UI harness");
  execute(fs.readFileSync(modulePath, "utf8"), modulePath, true);
  execute(`
    local continue, complete = QuestFrameCompleteButton, QuestFrameCompleteQuestButton
    atNPC, questCompletable = true, true
    Module:Enable()
    assert(GetQuestReward(1) == nil and claims == 0, "Block guide automation even before the reward panel opens")
    questEvent("QUEST_PROGRESS")
    assert(not continue:IsEnabled(), "Blocked Continue stays disabled after Blizzard enables it")
    assert(warningText(), "Explain why Continue is blocked")
    continue:Click()
    assert(panel == "progress", "A blocked Continue cannot advance the dialog")
    rested = true
    emit("UNIT_AURA", "player")
    assert(continue:IsEnabled(), "Gaining the buff unlocks the open progress dialog")
    assert(not warningText(), "Gaining the buff hides the warning panel")
    continue:Click()
    assert(panel == "reward" and complete:IsEnabled(), "Continue works normally with the buff")
    rested = false
    emit("UNIT_AURA", "player")
    assert(not complete:IsEnabled(), "Losing the buff locks the open reward dialog")
    local warning = warningText()
    assert(warning and warning:find("Well Rested", 1, true) and warning:find("Shift", 1, true),
      "Explain the requirement and how to unlock Complete Quest")
    complete:Click(2)
    assert(claims == 0, "A blocked Complete Quest cannot claim XP")
    questEvent("QUEST_COMPLETE")
    assert(not complete:IsEnabled(), "Refreshing the reward panel cannot reopen the guard")

    rested = true
    emit("UNIT_AURA", "player")
    assert(complete:Click(2) == 2 and claims == 1, "The selected reward reaches Blizzard with the buff")
    aurasUnavailable = true
    emit("PLAYER_REGEN_DISABLED")
    assert(not complete:IsEnabled() and GetQuestReward(2) == nil and claims == 1,
      "Do not claim rewards when the client can't confirm the aura")
    aurasUnavailable = false
    emit("PLAYER_REGEN_ENABLED")
    assert(complete:IsEnabled(), "Restore normal turn-in once the buff is readable")
    emit("ADDON_RESTRICTION_STATE_CHANGED")
    aurasSecret = true
    advance(0)
    assert(not complete:IsEnabled() and GetQuestReward(2) == nil and claims == 1,
      "Block both buttons and direct claims while aura access is restricted")
    emit("ADDON_RESTRICTION_STATE_CHANGED")
    aurasSecret = false
    advance(0)
    assert(complete:IsEnabled(), "Restore the reward button when aura access returns")

    rested = false
    emit("UNIT_AURA", "player")
    closeQuest()
    assert(not warningText(), "Closing the dialog directly hides the warning panel")
    assert(complete:IsEnabled(), "Closing the dialog releases the guard's button lock")
    atNPC, rested = false, false
    questEvent("QUEST_COMPLETE")
    assert(complete:Click(3) == 3 and claims == 2, "Leave non-NPC quest dialogs and claims alone")

    atNPC = true
    questEvent("QUEST_PROGRESS")
    questCompletable = false
    questEvent("QUEST_PROGRESS")
    assert(not warningText(), "Do not blame the buff for missing quest requirements")
    Module:Disable()
    assert(not continue:IsEnabled(), "Disabling the module does not unlock a quest missing requirements")
    assert(GetQuestReward(2) == 2 and claims == 3, "Disabling restores the normal reward API")
    questEvent("QUEST_COMPLETE")
    Module:Enable()
    assert(not complete:IsEnabled(), "Enabling the setting locks a reward dialog that's already open")

    local guard = GetQuestReward
    local function otherWrapper(choice) return guard(choice) end
    GetQuestReward = otherWrapper
    Module:Disable()
    assert(complete:IsEnabled(), "Disabling the setting unlocks the already-open reward dialog")
    assert(not warningText(), "Disabling the module hides the warning panel")
    assert(GetQuestReward == otherWrapper and GetQuestReward(1) == 1 and claims == 4,
      "Disabling preserves another addon's wrapper without leaving the guard active")
    Module:Enable()
    assert(GetQuestReward(1) == nil and claims == 4, "Re-enabling also guards calls through another wrapper")
    Module:Disable()
  `, "Well Rested quest turn-ins");
  execute(`
    local continue, complete = QuestFrameCompleteButton, QuestFrameCompleteQuestButton
    local initialClaims = claims
    atNPC, rested, questCompletable, questID = true, false, true, 123
    Module:Enable()
    questEvent("QUEST_PROGRESS")

    questCompletable = false
    questEvent("QUEST_PROGRESS")
    setShift("LSHIFT", true)
    advance(2)
    setShift("LSHIFT", false)
    questCompletable = true
    questEvent("QUEST_PROGRESS")
    assert(not continue:IsEnabled(), "Holding Shift on an incomplete quest cannot pre-authorize a later turn-in")

    setShift("LSHIFT", true)
    advance(1)
    rested = true
    emit("UNIT_AURA", "player")
    advance(1)
    setShift("LSHIFT", false)
    rested = false
    emit("UNIT_AURA", "player")
    assert(not continue:IsEnabled(), "Gaining Well Rested cancels a pending hold instead of leaving an unlock")

    setShift("LSHIFT", true)
    advance(1)
    assert(not continue:IsEnabled() and GetQuestReward(1) == nil, "A short hold cannot bypass the guard")
    setShift("LSHIFT", false)
    advance(2)
    assert(not continue:IsEnabled(), "Releasing Shift early cancels the hold")

    setShift("RSHIFT", true)
    advance(1)
    assert(not continue:IsEnabled(), "A fresh press starts a new two-second hold")
    advance(1)
    setShift("RSHIFT", false)
    assert(continue:IsEnabled() and claims == initialClaims, "Unlocking persists after release and never claims the reward itself")
    assert(not warningText(), "The Shift override hides the warning panel")
    continue:Click()
    assert(panel == "reward" and complete:IsEnabled(), "An unlock carries from Continue to Complete Quest")
    assert(GetQuestReward(2) == 2 and claims == initialClaims + 1, "Automation can claim the unlocked quest")
    emit("QUEST_TURNED_IN", questID)
    assert(not complete:IsEnabled() and GetQuestReward(2) == nil, "A successful turn-in consumes the unlock")

    setShift("LSHIFT", true)
    advance(1)
    closeQuest()
    questEvent("QUEST_COMPLETE")
    advance(2)
    assert(not complete:IsEnabled(), "Reopening the same quest does not inherit a pending hold")
    setShift("LSHIFT", false)
    setShift("LSHIFT", true)
    advance(2)
    assert(complete:IsEnabled(), "A new hold can unlock the new dialog")
    questID = 124
    assert(GetQuestReward(1) == nil, "A different quest is guarded even before its panel refreshes")
    questEvent("QUEST_COMPLETE")
    assert(not complete:IsEnabled(), "Switching quests resets the unlock while Shift is still held")
    setShift("LSHIFT", false)
    Module:Disable()
  `, "temporary Shift override");
  execute(`
    local continue, complete = QuestFrameCompleteButton, QuestFrameCompleteQuestButton
    local initialClaims, initialMessages = claims, messages
    atNPC, rested, questCompletable = true, false, true
    level = 60
    Module:Enable()
    questEvent("QUEST_PROGRESS")
    assert(continue:IsEnabled() and not warningText(), "An already max-level character can continue without the buff")
    continue:Click()
    assert(complete:Click(2) == 2 and claims == initialClaims + 1 and messages == initialMessages,
      "At level 60 quest rewards pass through without a Well Rested warning")
    Module:Disable()

    level = 59
    Module:Enable()
    questEvent("QUEST_COMPLETE")
    assert(not complete:IsEnabled() and warningText(), "An open turn-in remains guarded below level 60")
    setShift("LSHIFT", true)
    emit("PLAYER_LEVEL_UP", 60)
    assert(complete:IsEnabled() and not warningText(), "Reaching level 60 immediately unlocks the open quest dialog")
    advance(2)
    emit("UNIT_AURA", "player")
    assert(GetQuestReward(3) == 3 and claims == initialClaims + 2 and messages == initialMessages,
      "Stale level reads and a pending Shift hold cannot warn or block rewards at the cap")
    setShift("LSHIFT", false)
    Module:Disable()
  `, "max-level Well Rested bypass");
  console.log("PASS: Well Rested quest guard, warning panel, direct claims, and two-second Shift override/reset");
} finally {
  lua.lua_close(state);
}
