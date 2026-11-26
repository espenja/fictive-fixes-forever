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
      GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, 0 end,
      GetItemInfo = function(id)
        local item = catalog[id]
        if not item.loading then return item.name, nil, nil, nil, item.level end
      end,
      IsUsableItem = function(id) return not catalog[id].unusable end,
    }
    function CreateFrame(kind, name)
      if kind ~= "GameTooltip" then return frame end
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
    local Addon = {db = {char = {gatherTracking = "mining", remindWellRested = true, remindXPFood = true}}}
    function Addon:NewModule(key)
      assert(key == "FindHerbsWarning", "Keep the existing profile module key")
      Module = {events = {}, enabled = true}
      function Module:IsEnabled() return self.enabled end
      function Module:RegisterEvent(event, method) self.events[event] = method end
      function Module:UnregisterAllEvents() self.events = {} end
      return Module
    end
    namespace = {Addon = Addon}
    function emit(event, ...)
      local method = Module.events[event]
      if method then Module[method](Module, event, ...) end
    end
    function shown()
      return frame.shown and text.value or nil
    end
    level, buff, dead = 59, false, false
    function UnitLevel(unit) assert(unit == "player"); return level end
    function UnitIsDeadOrGhost(unit) assert(unit == "player"); return dead end
    activeAuras = {}
    C_UnitAuras = {
      GetPlayerAuraBySpellID = function(id)
        if id == 429959 then return buff and {} or nil end
        assert(id == 1243969)
        return xpBuff and {} or nil
      end,
      GetAuraDataByIndex = function(unit, index, filter)
        assert(unit == "player" and filter == "HELPFUL")
        return activeAuras[index]
      end,
    }
    mining = {spellID = 2580, name = "Find Minerals", active = false}
    C_Minimap = {
      GetNumTrackingTypes = function() return 1 end,
      GetTrackingInfo = function() return mining end,
    }
  `);
  const moduleSource = fs.readFileSync(path.join(__dirname, "..", "Modules", "GatherTracking.lua"), "utf8");
  run(`(function(...)\n${moduleSource}\nend)("FictiveFixesForever", namespace)`);
  run(`
    local rested = "Well Rested is missing (Sleeping Bag)"
    local tracking = "Find Minerals is OFF"
    Module:OnEnable()
    assert(shown() == tracking .. "\\n" .. rested, "Both missing reminders appear together")
    buff = true
    emit("UNIT_AURA", "target")
    assert(shown() == tracking .. "\\n" .. rested, "Ignore other units' aura changes")
    emit("UNIT_AURA", "player")
    assert(shown() == tracking, "Gaining Well Rested clears only its reminder")
    mining.active = true
    emit("MINIMAP_UPDATE_TRACKING")
    assert(not shown())
    buff = false
    emit("UNIT_AURA", "player")
    assert(shown() == rested, "Losing Well Rested warns even with tracking on")
    emit("PLAYER_LEVEL_UP", 60)
    assert(not shown(), "The level-up event clears the warning even before UnitLevel updates")
    level = 60
    mining.active = false
    emit("UNIT_AURA", "player")
    assert(shown() == tracking, "The level cap does not suppress tracking reminders")

    level = 59
    local options = Module.options.args
    options.wellRested.set(nil, false)
    assert(shown() == tracking)
    options.tracking.set(nil, "off")
    assert(not shown())
    options.wellRested.set(nil, true)
    assert(shown() == rested, "Well Rested can run without a gathering reminder")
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
    options.wellRested.set(nil, false)
    Module.enabled = true
    Module:OnEnable()
    assert(not shown(), "No warning for uncached, ordinary, unusable, or non-food items")

    catalog[2680].loading = false
    emit("GET_ITEM_INFO_RECEIVED", 2680, true)
    assert(shown() == wolf and tooltipReads == 5, "Cached food is scanned once per item ID")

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

    bagItems = {2}
    emit("BAG_UPDATE_DELAYED")
    assert(not shown(), "Removing the last XP food clears the warning")
    bagItems = {2680}
    emit("BAG_UPDATE_DELAYED")
    assert(shown() == wolf, "Acquiring XP food does not require opening the bags")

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
    emit("PLAYER_LEVEL_UP", 60)
    assert(not shown(), "XP food reminder stops at level 60")
  `);
  console.log("PASS: gathering, Well Rested, and bonus XP food reminders");
} finally {
  lua.lua_close(state);
}
