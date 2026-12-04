const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const args = process.argv.slice(2);
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(args[0] && args[0] !== "--guide" ? args.shift() : "fengari");
assert(args.length === 0 || (args.length === 2 && args[0] === "--guide"), "Usage: node BalanceDruidBiS.test.cjs [fengari] [--guide <html|->]");
const addon = path.resolve(__dirname, "..");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

function execute(source, label) {
  try {
    const status = lauxlib.luaL_dostring(state, to_luastring(source));
    if (status !== lua.LUA_OK) throw new Error(`${label}: ${to_jsstring(lua.lua_tostring(state, -1))}`);
    const result = lua.lua_tostring(state, -1);
    if (result) return to_jsstring(result);
  } finally {
    lua.lua_settop(state, 0);
  }
}

function load(relative) {
  const source = fs.readFileSync(path.join(addon, relative), "utf8");
  execute(`assert(load(${JSON.stringify(source)}, ${JSON.stringify(`@${relative}`)}))("FictiveFixesForever", addonTable)`, relative);
}

function text(html) {
  const entities = { amp: "&", apos: "'", quot: '"', nbsp: " ", rsquo: "’", ndash: "–", lt: "<", gt: ">" };
  return html.replace(/<br\s*\/?\s*>/gi, " ").replace(/<[^>]+>/g, "")
    .replace(/&(#x[\da-f]+|#\d+|\w+);/gi, (_, key) => {
      if (key.startsWith("#x")) return String.fromCodePoint(parseInt(key.slice(2), 16));
      if (key.startsWith("#")) return String.fromCodePoint(Number(key.slice(1)));
      assert(key in entities, `Unrecognized HTML entity: ${key}`);
      return entities[key];
    }).replace(/\s+/g, " ").trim();
}

function guideAudit(html) {
  const labels = {
    "Head Armor": "Head", "Shoulder Armor": "Shoulders", "Back Armor": "Back", "Chest Armor": "Chest",
    "Wrist Armor": "Wrists", "Hand Armor": "Hands", "Waist Armor": "Waist", "Leg Armor": "Legs", "Feet Armor": "Feet",
    "Neck Jewelry": "Neck", "Ring Jewelry": "Rings", Trinkets: "Trinkets", "One-Handed Weapons": "1H Weapons",
    "Two-Handed Weapons": "2H Weapons", Offhands: "Offhands", Idols: "Idols",
  };
  const contents = /<h3\b[^>]*>([\s\S]*?)<\/h3>|<table\b[^>]*>([\s\S]*?)<\/table>/gi;
  const itemLink = /<a\b[^>]*href="(?:https:\/\/www\.wowhead\.com)?\/forever\/item=(\d+)[^"]*"[^>]*>([\s\S]*?)<\/a>/gi;
  const expected = [];
  const reals = new Map();
  let heading;
  for (const [, title, table] of html.matchAll(contents)) {
    if (title) {
      heading = text(title);
      continue;
    }
    const rows = [...table.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(([, row]) =>
      [...row.matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/gi)].map(([, cell]) => cell));
    if (!rows.length) continue;
    const columns = rows.shift().map(text).join("|");
    if (columns === "Item|Slot|Reals" && heading?.startsWith("Reals Vendor")) {
      for (const [item, , price] of rows) {
        const [[, id]] = [...item.matchAll(itemLink)];
        reals.set(Number(id), Number(text(price)));
      }
    }
    if (columns !== "Rank|Item|Source") continue;
    const label = labels[heading?.match(/^Best in Slot (.+) for Balance Druid in WoW: Forever$/)?.[1]];
    assert(label, `Unrecognized gear heading: ${heading}`);
    for (const [rank, itemCell, sourceCell] of rows) {
      const rankText = text(rank);
      const source = text(sourceCell);
      const links = [...itemCell.matchAll(itemLink)];
      assert(links.length, `No item links for ${label} ${rankText}: ${text(itemCell)}`);
      const items = links.map(([link, id, name], i) => {
        const after = text(itemCell.slice(links[i].index + link.length, links[i + 1]?.index));
        return [Number(id), text(name) + (after.startsWith("of Magic") ? " of Magic" : ""), after.match(/^\((Alliance|Horde)\)/)?.[1] ?? ""];
      });
      const companion = text(itemCell).includes(" (with ") ? items.pop().slice(0, 2) : ["", ""];
      let sources = [];
      if (items.length === 3) {
        const split = source.match(/^(.+) \(Alliance\) or (.+) \(Horde\), and (.+)$/);
        assert(split, `Unexpected three-item source in ${label}: ${source}`);
        sources = split.slice(1);
      } else if (items.length === 2) {
        const split = items[0][2]
          ? source.match(/^(.+) or (.+) (Exalted|Revered)$/)
          : source.match(/^(.+) and (.+)$/);
        assert(split, `Unexpected paired source in ${label}: ${source}`);
        sources = items[0][2] ? [`${split[1]} ${split[3]}`, `${split[2]} ${split[3]}`] : split.slice(1);
      }
      for (const [i, item] of items.entries()) expected.push([label, rankText, source, ...item, sources[i] ?? "", ...companion].join("\t"));
    }
  }
  assert(expected.length > 0 && reals.size > 0, "No ranked gear or Reals tables found; pass the Wowhead guide's HTML source");
  const actual = execute(`
    local data = addonTable.BalanceDruidBiSData
    local records = {}
    for _, slot in ipairs(data.slots) do
      for _, row in ipairs(slot.rows) do
        local companion = row.companion or {"", ""}
        for _, item in ipairs(row[3]) do
          records[#records + 1] = table.concat({slot.label, row[1], row[2], item[1], item[2],
            item.faction or "", item.source or "", companion[1], companion[2]}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, "read bundled gear rows").split("\n");
  assert.deepEqual(actual, expected, "Gear rows differ from Wowhead (slot, rank, source, ID, name, faction, per-item source, companion)");
  const vendor = execute(`
    local prices = {}
    for id, price in pairs(addonTable.BalanceDruidBiSData.reals) do prices[#prices + 1] = id .. ":" .. price end
    return table.concat(prices, "\\n")
  `, "read bundled Reals prices").split("\n").sort();
  assert.deepEqual(vendor, [...reals].map(([id, price]) => `${id}:${price}`).sort());
  const updated = html.match(/"dateModified"\s*:\s*"(\d{4}-\d{2}-\d{2})T/)?.[1];
  assert(updated, "No revision date found in the Wowhead guide's HTML");
  const snapshot = execute("return addonTable.BalanceDruidBiSData.updated", "read bundled guide revision");
  if (updated !== snapshot) console.warn(`Guide date changed: bundled ${snapshot}, guide ${updated}. Review guide prose before updating the revision.`);
  console.log(`Wowhead ${updated}: ${actual.length} picks across ${new Set(actual.map(line => line.split("\t")[0])).size} slots and ${vendor.length} Reals prices match.`);
}

try {
  execute(`
    local function noop() end
    function MakeLink(id, name) return "|cffffffff|Hitem:" .. id .. "|h[" .. name .. "]|h|r" end
    local IDs = { [226773] = "Feralheart Cowl", [10250] = "Master's Hat", [22267] = "Spellweaver's Turban" }
    cached, inventory, chat = {}, {}, {}
    C_Item = {
      GetItemInfo = function(id)
        if cached[id] then return IDs[id], MakeLink(id, IDs[id]) end
      end,
      GetItemInfoInstant = function(value)
        local id = tonumber(value) or tonumber(value:match("|Hitem:(%d+)"))
        return id, nil, nil, id == 20069 and "INVTYPE_2HWEAPON" or "INVTYPE_WEAPON", id == 226773 and 133153
      end,
    }
    function GetInventorySlotInfo(slot) return slot, "slot texture" end
    function GetInventoryItemLink(_, slot, extra)
      assert(not extra)
      return inventory[slot]
    end
    local function tooltip()
      return {
        SetOwner = function(self, owner) self.owner, self.lines = owner, {} end,
        SetText = function(self, value) self.title = value end,
        SetHyperlink = function(self, value) self.link = value end,
        AddLine = function(self, value) self.lines[#self.lines + 1] = value end,
        IsOwned = function(self, owner) return self.owner == owner end,
        GetItem = function(self) return self.name end,
        GetPrimaryTooltipData = function(self) return self.primary end,
        IsForbidden = function(self) return self.forbidden end,
        Hide = function(self) self.shown = false end,
        Show = function(self) self.shown = true end,
      }
    end
    GameTooltip, ItemRefTooltip = tooltip(), tooltip()
    Enum = {TooltipDataType = {Item = 1}}
    callbacks = {}
    TooltipDataProcessor = {AddTooltipPostCall = function(_, callback) callbacks[#callbacks + 1] = callback end}
    function Hover(tooltip, id, name, appended)
      tooltip.lines, tooltip.name, tooltip.primary = {}, name, {id = id}
      local data = appended and {id = id} or tooltip.primary
      for _, callback in ipairs(callbacks) do callback(tooltip, data) end
      return table.concat(tooltip.lines, ", ")
    end
    ChatFrameUtil = {InsertLink = function(link) chat[#chat + 1] = link end}
    function IsModifiedClick() return shift end
    function UnitClass() return "Druid", playerClass or "DRUID" end
    local gui = {Release = function(_, widget) widget.released = true end}
    local function setters(widget, keys)
      for key in keys:gmatch("%S+") do
        widget["Set" .. key] = function(self, value) self[key] = value end
      end
      return widget
    end
    function gui:Create(kind)
      local widget = setters({kind = kind, children = {}, frame = {}, callbacks = {}},
        "Title StatusText Layout Height Width FullWidth Text Label List Value Scroll Image ImageSize FontObject Highlight")
      function widget:SetCallback(event, callback) self.callbacks[event] = callback end
      function widget:AddChild(child) self.children[#self.children + 1] = child end
      function widget:ReleaseChildren() self.children = {} end
      function widget:Hide() self.callbacks.OnClose(self) end
      function widget:Fire(event, value) return self.callbacks[event](self, event, value) end
      widget.DisableButton, widget.EnableResize, widget.PauseLayout, widget.ResumeLayout, widget.DoLayout = noop, noop, noop, noop, noop
      return widget
    end
    function CreateFrame(_, name)
      local frame = setters({scripts = {}}, "Size Point FrameStrata HighlightTexture")
      function frame:RegisterForClicks(...) self.clicks = {...} end
      function frame:SetScript(event, callback) self.scripts[event] = callback end
      local function region() return setters({}, "Texture Size Point TexCoord AllPoints") end
      function frame:CreateTexture() local tex = region(); tex.AddMaskTexture = noop; return tex end
      frame.CreateMaskTexture = region
      _G[name] = frame
      return frame
    end
    UISpecialFrames = {}
    chats, events, messages = {}, {}, {}
    Addon = {
      NewModule = function()
        Module = {RegisterEvent = function(self, event, method) events[event] = self[method] end}
        return Module
      end,
      GetModule = function() return Module end,
      RegisterChatCommand = function(_, command, callback) chats[command] = callback end,
      UnregisterChatCommand = function(_, command) chats[command] = nil end,
      Print = function(_, text) messages[#messages + 1] = text end,
    }
    addonTable = {Addon = Addon}
    function LibStub() return gui end
  `, "mock WoW and AceGUI");
  load("Modules/BalanceDruidBiSData.lua");
  load("Modules/BalanceDruidBiS.lua");
  load("Core/Options.lua");
  execute(`
    local function has(text, value) return text:find(value, 1, true) end
    WOW_PROJECT_CAMELOT, WOW_PROJECT_ID = 5, 2
    Module:OnEnable()
    Module.options.args.open.func()
    assert(not chats.fffbis and not Module.window and has(messages[1], "only on WoW Forever"))
    WOW_PROJECT_ID = WOW_PROJECT_CAMELOT
    Module:OnEnable()
    Addon:CreateMinimapButton()
    local settingsOpens = 0
    Addon.OpenSettings = function() settingsOpens = settingsOpens + 1 end
    local button = FictiveFixesForeverMinimapButton
    button.scripts.OnClick(button, "LeftButton")
    assert(settingsOpens == 1 and not Module.window)
    assert(button.clicks[2] == "RightButtonUp")
    button.scripts.OnClick(button, "RightButton")
    local window = Module.window
    local function pick(slot)
      local dropdown = window.children[1].children[1]
      for index, label in ipairs(dropdown.List) do
        if label == slot then dropdown:Fire("OnValueChanged", index); return end
      end
      error("Missing slot: " .. slot)
    end
    local function row(index) return Module.list.children[index] end
    assert(has(window.StatusText, "2026-12-03"))
    assert(has(row(1).Text, "BiS") and has(row(1).Text, "Feralheart Cowl") and has(row(1).Text, "226773"))
    assert(has(row(2).Text, "Great") and has(row(2).Text, "Spellweaver's Turban"))
    assert(has(row(3).Text, "Good") and has(row(3).Text, "Master's Hat of Magic"))
    assert(has(row(4).Text, "Option") and has(row(4).Text, "Mask of the Unforgiven"))
    row(1):Fire("OnEnter")
    assert(has(GameTooltip.lines[1], "not cached") and row(1).Image == 133153)
    cached[226773] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 226773, true)
    assert(GameTooltip.link == MakeLink(226773, "Feralheart Cowl"))
    row(1):Fire("OnClick", "LeftButton")
    assert(Module.url.Text == "https://www.wowhead.com/forever/item=226773")
    shift = true
    row(1):Fire("OnClick", "LeftButton")
    assert(chat[1] == MakeLink(226773, "Feralheart Cowl"))
    shift = nil
    window.children[1].children[2]:Fire("OnClick")
    assert(has(Module.url.Text, "/guide/classes/druid/balance/bis-gear"))
    inventory.HeadSlot = MakeLink(10250, "Master's Hat of the Owl")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(not has(row(3).Text, "Equipped"))
    cached[10250] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
    row(3):Fire("OnEnter")
    assert(has(GameTooltip.lines[1], "Base item preview"))
    inventory.HeadSlot = MakeLink(10250, "Master's Hat of Magic")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(has(row(3).Text, "Equipped"))
    assert(Hover(GameTooltip, 10250, "Master's Hat of the Owl") == "")
    assert(Hover(GameTooltip, 10250, "Master's Hat of Magic") == "Balance Druid pre-raid: Good (Head)")
    assert(Hover(ItemRefTooltip, 226773, "Feralheart Cowl") == "Balance Druid pre-raid: BiS (Head)")
    assert(Hover(GameTooltip, 226773, "Feralheart Cowl", true) == "")
    assert(Hover(GameTooltip, 123, "Unlisted item") == "")
    pick("Shoulders")
    assert(has(row(4).Text, "Pair with Ironfeather Breastplate") and not has(row(4).Text, "Item 15066"))
    pick("Rings")
    inventory.Finger0Slot = MakeLink(12543, "Songstone of Ironforge")
    inventory.Finger1Slot = MakeLink(22339, "Rune Band of Wizardry")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(has(row(1).Text, "Alliance") and has(row(1).Text, "Equipped"))
    assert(has(row(2).Text, "Horde") and not has(row(2).Text, "Equipped"))
    assert(has(row(3).Text, "Lord Valthalak") and has(row(3).Text, "Equipped"))
    assert(has(row(4).Text, "75 Undermine Reals"))
    pick("Trinkets")
    assert(has(row(1).Text, "125 Undermine Reals") and has(row(2).Text, "General Drakkisath's Demise"))
    inventory.MainHandSlot = MakeLink(20069, "Ironbark Staff")
    pick("1H Weapons")
    assert(has(Module.equipped.Text, "None in this slot"))
    pick("2H Weapons")
    assert(has(row(1).Text, "Equipped") and not has(row(2).Text, "Equipped"))
    Module:OnDisable()
    assert(not Module.window and not chats.fffbis and window.released)
    button.scripts.OnClick(button, "RightButton")
    assert(not Module.window and Hover(GameTooltip, 226773, "Feralheart Cowl") == "")
    Module:OnEnable()
    chats.fffbis()
    assert(has(Module.list.children[1].Text, "Ironbark Staff"))
    assert(Hover(GameTooltip, 226773, "Feralheart Cowl") == "Balance Druid pre-raid: BiS (Head)")
    Module:OnDisable()
    playerClass = "MAGE"
    Module:OnEnable()
    chats.fffbis()
    assert(Module.window and Hover(GameTooltip, 226773, "Feralheart Cowl") == "")
  `, "Balance Druid BiS behaviors");
  console.log("Balance Druid BiS: slot views, item links, gear changes, tooltip badges, and minimap controls passed in Fengari.");
  if (args.length) guideAudit(fs.readFileSync(args[1] === "-" ? 0 : args[1], "utf8"));
} finally {
  lua.lua_close(state);
}
