const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

function run(source) {
  let status = lauxlib.luaL_loadstring(state, to_luastring(source));
  if (status === lua.LUA_OK) status = lua.lua_pcall(state, 0, 0, 0);
  if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
}

try {
  run(`
    UIParent, STANDARD_TEXT_FONT = {}, "font"
    local noop = function() end
    local text = {
      SetPoint = noop, SetFont = noop, SetTextColor = noop,
      SetText = function(self, value) self.value = value end,
    }
    frame = {
      SetPoint = noop, SetSize = noop, SetFrameStrata = noop, EnableMouse = noop,
      SetShown = function(self, value) self.shown = value end,
      Hide = function(self) self.shown = false end,
      CreateFontString = function() return text end,
    }
    NUM_BAG_SLOTS, Enum = 4, {ItemClass = {Consumable = 0}}
    bagItems, tooltipReads = {}, 0
    C_Container = {
      GetContainerNumSlots = function(bag) return bag == 0 and #bagItems or 0 end,
      GetContainerItemID = function(_, slot) return bagItems[slot] end,
    }
    catalog = {}
    C_Item = {
      GetItemCount = function(id, includeBank)
        local count = includeBank and bankedItem == id and 1 or 0
        for _, item in ipairs(bagItems) do
          if item == id then count = count + 1 end
        end
        return count
      end,
      GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, id ~= 211527 and 0 or 15 end,
      GetItemInfo = function(id)
        local item = catalog[id]
        if not item.loading then return item.name, nil, nil, nil, item.level end
      end,
      IsUsableItem = function(id) return not catalog[id].unusable end,
    }
    local itemFrame = {}
    function itemFrame:RegisterEvent(event) self.event = event end
    function itemFrame:UnregisterEvent() self.event = nil end
    function itemFrame:SetScript(script, fn) self[script] = fn end
    function CreateFrame(kind, name, parent)
      if kind ~= "GameTooltip" then return parent and frame or itemFrame end
      local function setLines(self, lines)
        self.lines = lines
        for index, value in ipairs(lines) do
          _G[name .. "TextLeft" .. index] = {GetText = function() return value end}
        end
      end
      return {
        SetOwner = function(_, _, anchor) assert(anchor == "ANCHOR_NONE") end,
        ClearLines = noop, Hide = noop,
        SetBagItem = function(self, bag, slot)
          assert(bag == 0)
          tooltipReads = tooltipReads + 1
          setLines(self, catalog[bagItems[slot]].lines)
        end,
        SetUnitAura = function(self, unit, index, filter)
          assert(unit == "player" and filter == "HELPFUL")
          setLines(self, activeAuras[index].lines)
        end,
        NumLines = function(self) return #self.lines end,
      }
    end
    local pendingTimers = {}
    C_Timer = {After = function(_, callback) pendingTimers[#pendingTimers + 1] = callback end}
    function runTimers()
      local timers = pendingTimers
      pendingTimers = {}
      for _, method in ipairs(timers) do
        if type(method) == "function" then method() else Module[method](Module) end
      end
    end
    local Addon = {db = {char = {gatherTracking = "mining", remindWellRested = true, remindXPFood = true}}}
    function Addon:NewModule(key)
      assert(key == "FindHerbsWarning", "Keep the existing profile module key")
      Module = {events = {}, enabled = true}
      function Module:IsEnabled() return self.enabled end
      function Module:RegisterEvent(event, method) self.events[event] = method end
      function Module:UnregisterEvent(event) self.events[event] = nil end
      function Module:UnregisterAllEvents() self.events = {} end
      function Module:ScheduleTimer(method) pendingTimers[#pendingTimers + 1] = method end
      return Module
    end
    namespace = {Addon = Addon}
    function emit(event, ...)
      if event == itemFrame.event then itemFrame:OnEvent(event, ...) end
      local method = Module.events[event]
      if method then Module[method](Module, event, ...) end
    end
    function shown()
      return frame.shown and text.value or nil
    end
    level, buff, dead = 59, false, false
    function InCombatLockdown() return inCombat end
    function UnitLevel(unit) assert(unit == "player"); return level end
    function UnitIsDeadOrGhost(unit) assert(unit == "player"); return dead end
    activeAuras = {}
    C_UnitAuras = {
      GetPlayerAuraBySpellID = function(id)
        assert(not aurasSecret, "Cannot look up an aura by spell while aura data is restricted")
        if id == 429959 then return not inCombat and buff and {} or nil end
        assert(id == 1243969)
        return xpBuff and {} or nil
      end,
      GetAuraDataByIndex = function(unit, index, filter)
        assert(unit == "player" and filter == "HELPFUL")
        assert(not aurasSecret, "Cannot scan restricted auras")
        return activeAuras[index]
      end,
    }
    mining = {spellID = 2580, name = "Find Minerals", active = false}
    C_Minimap = {
      GetNumTrackingTypes = function() return 1 end,
      GetTrackingInfo = function() return mining end,
    }
  `);
  const itemsSource = fs.readFileSync(path.join(__dirname, "..", "Core", "Items.lua"), "utf8");
  run(`(function(...)\n${itemsSource}\nend)("FictiveFixesForever", namespace)`);
  const moduleSource = fs.readFileSync(path.join(__dirname, "..", "Modules", "Leveling", "GatherTracking.lua"), "utf8");
  run(`(function(...)\n${moduleSource}\nend)("FictiveFixesForever", namespace)`);
  run(`
    local rested = "Well Rested is missing (Sleeping Bag)"
    local tracking = "Find Minerals is OFF"
    local sleepingBag = 211527
    Module:OnEnable()
    assert(shown() == tracking, "A character without a sleeping bag only gets the tracking reminder")
    bankedItem = sleepingBag
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == tracking, "A sleeping bag in the bank does not count")
    bankedItem, bagItems = nil, {sleepingBag}
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == tracking .. "\\n" .. rested, "Both missing reminders appear together")
    buff = true
    emit("UNIT_AURA", "target")
    assert(shown() == tracking .. "\\n" .. rested, "Ignore other units' aura changes")
    emit("UNIT_AURA", "player")
    assert(shown() == tracking, "Gaining Well Rested clears only its reminder")
    inCombat = true
    emit("PLAYER_REGEN_DISABLED")
    emit("UNIT_AURA", "player")
    assert(shown() == tracking, "An unavailable combat aura lookup must not warn that Well Rested is missing")
    inCombat = false
    emit("PLAYER_REGEN_ENABLED")
    assert(shown() == tracking, "An active buff still suppresses the warning after combat")
    mining.active = true
    emit("MINIMAP_UPDATE_TRACKING")
    assert(not shown())
    buff = false
    emit("UNIT_AURA", "player")
    assert(shown() == rested, "Losing Well Rested warns even with tracking on")
    inCombat = true
    emit("PLAYER_REGEN_DISABLED")
    assert(not shown(), "Pause the Well Rested warning on combat entry")
    inCombat = false
    emit("PLAYER_REGEN_ENABLED")
    assert(shown() == rested, "Recheck the buff on combat exit without waiting for UNIT_AURA")
    level = 60
    emit("PLAYER_ENTERING_WORLD")
    assert(not shown(), "Entering the world at level 60 with a sleeping bag shows no Well Rested warning")
    mining.active = false
    emit("MINIMAP_UPDATE_TRACKING")
    assert(shown() == tracking, "The level cap does not suppress tracking reminders")

    level = 59
    local options = Module.options.args
    options.wellRested.set(nil, false)
    assert(shown() == tracking)
    options.tracking.set(nil, "off")
    assert(not shown())
    options.wellRested.set(nil, true)
    assert(shown() == rested, "Well Rested can run without a gathering reminder")
    options.xpFood.set(nil, false)
    bankedItem, bagItems = sleepingBag, {}
    emit("BAG_UPDATE_DELAYED")
    assert(not shown(), "Depositing the sleeping bag immediately clears the reminder with XP food reminders disabled")
    bankedItem, bagItems = nil, {sleepingBag}
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == rested, "Taking the bag back restores the reminder without an aura change")
    dead = true
    emit("PLAYER_DEAD")
    assert(not shown())
    dead = false
    emit("PLAYER_ALIVE")
    assert(shown() == rested)
    Module.enabled = false
    Module:OnDisable()
    emit("UNIT_AURA", "player")
    assert(not shown(), "Disabling hides the warning and stops aura updates")
  `);
  run(`
    local rested = "Well Rested is missing (Sleeping Bag)"
    local sleepingBag = 211527
    local wolf = "Eat Spiced Wolf Meat (+5% kill XP, 15 min)"
    catalog[2680] = {name = "Spiced Wolf Meat", level = 0, loading = true,
      lines = {"Spiced Wolf Meat", "|cff00ff00Use: Restores 59 health over 18 sec. Must remain seated while eating.",
        "If you spend at least 10 sec eating, you will become well fed and gain 1 Agility for 15 min.",
        "Additionally, experience gained from kills is increased by 5%.|r"}}
    catalog[2] = {name = "Plain Food", level = 0, lines = {"Become well fed and gain 1 Agility for 15 min."}}
    catalog[3] = {name = "Higher-Level Food", level = 60, lines = catalog[2680].lines}
    catalog[4] = {name = "Unusable Food", level = 0, unusable = true, lines = catalog[2680].lines}
    catalog[5] = {name = "Other XP Consumable", level = 0,
      lines = {"Experience gained from kills is increased by 10% for 60 min."}}
    bagItems = {2680, 2680, 2, 3, 4, 5}
    level = 59
    local options = Module.options.args
    options.xpFood.set(nil, true)
    options.wellRested.set(nil, false)
    C_Secrets = {ShouldAurasBeSecret = function() return aurasSecret end}
    Module.enabled = true
    Module:OnEnable()
    assert(not shown(), "No warning for uncached, ordinary, unusable, or non-food items")

    emit("GET_ITEM_INFO_RECEIVED", 2680, false)
    runTimers()
    assert(not shown(), "A failed lookup must not suggest food")
    emit("BAG_UPDATE_DELAYED")
    local beforeCache = tooltipReads
    catalog[2680].loading = false
    emit("GET_ITEM_INFO_RECEIVED", 2680, true)
    runTimers()
    assert(shown() == wolf and tooltipReads == beforeCache + 1, "Read only the newly loaded food")
    emit("GET_ITEM_INFO_RECEIVED", 2680, true)
    runTimers()
    emit("BAG_UPDATE_DELAYED")
    assert(tooltipReads == beforeCache + 1, "Reuse both positive and negative tooltip results")
    catalog[2680].unusable = true
    emit("BAG_UPDATE_DELAYED")
    assert(not shown(), "Recheck usability even for known food")
    catalog[2680].unusable = false
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == wolf and tooltipReads == beforeCache + 1)

    local reads = tooltipReads
    xpBuff = true
    emit("UNIT_AURA", "player")
    assert(not shown(), "The XP aura clears the warning")
    xpBuff = false
    emit("UNIT_AURA", "player")
    assert(shown() == wolf and tooltipReads == reads, "Aura changes reuse bag scan results")

    activeAuras = {{name = "Well Fed", lines = {"Well Fed", "Your Agility is increased by 1."}}}
    emit("UNIT_AURA", "player")
    assert(shown() == wolf, "Ordinary Well Fed does not silence the reminder")
    activeAuras[1].lines[2] = "Your Agility is increased by 1.\\nExperience gained from kills increased by 5%."
    emit("UNIT_AURA", "player")
    assert(not shown(), "The XP effect inside Well Fed clears the reminder without a separate aura")
    activeAuras = {}
    emit("UNIT_AURA", "player")
    assert(shown() == wolf and tooltipReads == reads, "The reminder returns when the XP-granting Well Fed expires")

    options.tracking.set(nil, "mining")
    local tracking = "Find Minerals is OFF"
    buff = true
    options.wellRested.set(nil, true)
    assert(shown() == tracking .. "\\n" .. wolf)
    emit("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
    aurasSecret = true
    runTimers()
    assert(shown() == tracking, "Hide buff reminders when aura restrictions activate, without hiding tracking")
    emit("UNIT_AURA", "player")
    assert(shown() == tracking, "Aura updates during restrictions do not query secret data")
    aurasSecret = false
    emit("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
    runTimers()
    assert(shown() == tracking .. "\\n" .. wolf and tooltipReads == reads,
      "Recheck buffs as soon as access returns without rescanning bags or waiting for UNIT_AURA")
    options.wellRested.set(nil, false)
    options.tracking.set(nil, "off")

    bagItems = {2}
    emit("BAG_UPDATE_DELAYED")
    assert(not shown(), "Removing the last XP food clears the warning")
    bagItems = {2680}
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == wolf, "Acquiring XP food does not require opening the bags")
    assert(tooltipReads == reads + 1, "Removing the last stack invalidates its parsed tooltip")

    catalog[6] = {name = "Longer-lasting Food", level = 0, lines = {
      "Become well fed and gain 1 Agility for 30 minutes. Experience gained from kills is increased by 5%.",
    }}
    bagItems = {2680, 6}
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == "Eat Longer-lasting Food (+5% kill XP, 30 min)", "Prefer longer duration for equal XP bonuses")
    bagItems = {2680}
    emit("BAG_UPDATE_DELAYED")
    options.xpFood.set(nil, false)
    assert(not shown())
    options.xpFood.set(nil, true)
    assert(shown() == wolf)
    catalog[7] = {name = "Delayed", level = 0, loading = true, lines = catalog[2680].lines}
    bagItems = {7}
    emit("BAG_UPDATE_DELAYED")
    bagItems = {}
    emit("BAG_UPDATE_DELAYED")
    options.xpFood.set(nil, false)
    catalog[7].loading = false
    bagItems = {7}
    options.xpFood.set(nil, true)
    assert(shown() == "Eat Delayed (+5% kill XP, 15 min)", "A previous scan must not block a new lookup after disabling food reminders")
    bagItems, level, buff = {2680, sleepingBag}, 60, false
    options.wellRested.set(nil, true)
    reads = tooltipReads
    emit("PLAYER_ENTERING_WORLD")
    assert(not shown() and tooltipReads == reads, "Entering the world at level 60 skips both reminders and the food scan")

    level = 59
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == rested .. "\\n" .. wolf, "Both buff reminders can appear below the cap")

    reads = tooltipReads
    emit("PLAYER_LEVEL_UP", 60)
    assert(not shown(), "Reaching level 60 immediately clears both buff reminders")
    emit("UNIT_AURA", "player")
    assert(not shown(), "An aura refresh cannot bring Well Rested back while UnitLevel still reads 59")
    emit("BAG_UPDATE_DELAYED")
    assert(not shown() and tooltipReads == reads, "A bag update cannot bring XP food back or rescan it after level-up")
  `);
  console.log("PASS: gathering, Well Rested, and bonus XP food reminders, including aura restrictions");
} finally {
  lua.lua_close(state);
}
