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
    local items = {[226773] = {"Feralheart Cowl", 4}, [10250] = {"Master's Hat", 2}, [22267] = {"Spellweaver's Turban", 3}}
    ITEM_QUALITY_COLORS = {
      [2] = {r = 0.12, g = 1, b = 0},
      [3] = {r = 0, g = 0.44, b = 0.87},
      [4] = {r = 0.64, g = 0.21, b = 0.93},
    }
    cached, inventory, chat = {}, {}, {}
    C_Item = {
      GetItemInfo = function(id)
        if cached[id] then
          local name, quality = table.unpack(items[id])
          return name, MakeLink(id, name), quality
        end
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
    local function setters(widget, keys)
      for key in keys:gmatch("%S+") do
        widget["Set" .. key] = function(self, value) self[key] = value end
      end
      return widget
    end
    local origin = {
      TOPLEFT = {0, 1}, TOPRIGHT = {1, 1}, BOTTOMLEFT = {0, 0}, BOTTOMRIGHT = {1, 0},
      LEFT = {0, 0.5}, RIGHT = {1, 0.5}, CENTER = {0.5, 0.5},
    }
    local function extent(coords, size)
      if coords[0] and coords[1] then return coords[0], coords[1] - coords[0] end
      size = size or 0
      for fraction, value in pairs(coords) do return value - fraction * size, size end
      return 0, size
    end
    local function region(parent)
      local frame = setters({parent = parent, scripts = {}, points = {}, children = {}, regions = {}, shown = true},
        "Width Height FrameStrata HighlightTexture Texture Text Orientation ThumbTexture ClipsChildren Scale")
      function frame:SetSize(width, height) self.Width, self.Height = width, height end
      function frame:SetPoint(point, target, relative, x, y)
        if type(target) ~= "table" then target, relative, x, y = self.parent, point, target, relative end
        self.points[point] = {target, relative, x or 0, y or 0}
      end
      function frame:ClearAllPoints() self.points = {}; self.allPoints = nil end
      function frame:SetAllPoints(target) self.allPoints = target or self.parent end
      function frame:GetRect()
        if self.allPoints then return self.allPoints:GetRect() end
        local xs, ys = {}, {}
        for point, anchor in pairs(self.points) do
          local l, b, w, h = anchor[1]:GetRect()
          local from, to = origin[point], origin[anchor[2]]
          xs[from[1]], ys[from[2]] = l + w * to[1] + anchor[3], b + h * to[2] + anchor[4]
        end
        local l, w = extent(xs, self.Width)
        local b, h = extent(ys, self.Height)
        return l, b, w, h
      end
      function frame:GetWidth() local _, _, w = self:GetRect(); return w end
      function frame:GetHeight() local _, _, _, h = self:GetRect(); return h end
      function frame:SetFont(_, size) self.fontSize = size end
      function frame:SetTextColor(r, g, b) self.TextColor = {r, g, b} end
      function frame:SetScript(event, callback) self.scripts[event] = callback end
      function frame:Fire(event, ...) if self.scripts[event] then self.scripts[event](self, ...) end end
      function frame:RegisterForClicks(...) self.clicks = {...} end
      function frame:IsShown() return self.shown end
      function frame:IsVisible()
        local left, bottom, width, height = self:GetRect()
        local right, top = left + width, bottom + height
        local frame = self
        while frame do
          if not frame:IsShown() then return false end
          if frame.ClipsChildren then
            local x, y, w, h = frame:GetRect()
            left, right = math.max(left, x), math.min(right, x + w)
            bottom, top = math.max(bottom, y), math.min(top, y + h)
          end
          frame = frame.parent
        end
        return right > left and top > bottom
      end
      function frame:SetShown(shown)
        if self.shown == shown then return end
        self.shown = shown
        self:Fire(shown and "OnShow" or "OnHide")
      end
      function frame:Show() self:SetShown(true) end
      function frame:Hide() self:SetShown(false) end
      function frame:SetMinMaxValues(min, max) self.min, self.max = min, max end
      function frame:GetValue() return self.value or 0 end
      function frame:SetValue(value)
        self.value = math.max(self.min, math.min(self.max, value))
        self:Fire("OnValueChanged", self.value)
      end
      function frame:CreateTexture()
        local child = region(self)
        self.regions[#self.regions + 1] = child
        return child
      end
      frame.CreateFontString, frame.CreateMaskTexture = frame.CreateTexture, frame.CreateTexture
      for method in ("AddMaskTexture SetTexCoord SetColorTexture SetJustifyH SetWordWrap EnableMouse EnableMouseWheel "
          .. "SetMovable SetClampedToScreen RegisterForDrag SetTextInsets SetAutoFocus ClearFocus HighlightText"):gmatch("%S+") do
        frame[method] = noop
      end
      return frame
    end
    UIParent = region()
    UIParent:SetSize(1200, 900)
    function CreateFrame(kind, name, parent)
      local frame = region(parent)
      if kind == "EditBox" then
        function frame:SetFont(fontFile, size, flags)
          assert(type(fontFile) == "string" and type(size) == "number" and type(flags) == "string",
            "EditBox:SetFont requires a font file, height, and flags")
          self.fontSize = size
        end
      end
      if parent then parent.children[#parent.children + 1] = frame end
      if name then _G[name] = frame end
      return frame
    end
    STANDARD_TEXT_FONT = "test font"
    unpack = table.unpack
    function wipe(values) for key in pairs(values) do values[key] = nil end end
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
    function LibStub() end
  `, "mock WoW frames and item APIs");
  load("Modules/BalanceDruidBiSData.lua");
  load("Modules/BalanceDruidBiS.lua");
  load("Core/Options.lua");
  execute(`
    local function has(text, value) return text:find(value, 1, true) end
    local function colorOf(card) return table.concat(card.name.TextColor, ",") end
    cached[22267] = true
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
      for _, tab in ipairs(Module.slotButtons) do
        if tab.label.Text == slot then tab:Fire("OnClick"); return tab end
      end
      error("Missing slot: " .. slot)
    end
    local function row(index) return Module.cards[index] end
    local function pressAction(parent, label)
      for _, child in ipairs(parent.children) do
        for _, region in ipairs(child.regions) do
          if region.Text == label then child:Fire("OnClick"); return true end
        end
        if pressAction(child, label) then return true end
      end
      return false
    end
    local head = pick("Head")
    assert(Module.heading.Text == "Head" and head.marker:IsShown())
    local navLeft, _, navWidth = head.parent:GetRect()
    local bodyLeft = Module.list:GetRect()
    assert(navLeft + navWidth < bodyLeft, "The slot list must sit to the left of the scroll pane")
    inventory.HeadSlot = MakeLink(999, "Undercity Reservist's Cap")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(has(Module.equipped.Text, "Undercity Reservist's Cap"))
    for index = 1, 4 do
      assert(row(index):IsVisible(), "An unranked equipped item must not hide the guide cards")
      assert(not row(index).equippedLabel:IsShown())
    end
    local cardLeft, cardBottom = row(1):GetRect()
    local iconLeft = row(1).icon:GetRect()
    local _, nextBottom, _, nextHeight = row(2):GetRect()
    assert(iconLeft - cardLeft >= 10 and cardBottom - nextBottom - nextHeight >= 6, "Cards need internal padding and vertical gaps")
    assert(row(1).icon:GetWidth() > 26 and row(1).name.fontSize > row(1).detail.fontSize)
    assert(has(row(1).rank.Text, "BiS") and row(1).name.Text == "Feralheart Cowl" and has(row(1).detail.Text, "226773"))
    assert(has(row(2).rank.Text, "Great") and row(2).name.Text == "Spellweaver's Turban")
    assert(has(row(3).rank.Text, "Good") and row(3).name.Text == "Master's Hat of Magic")
    assert(has(row(4).rank.Text, "Option") and row(4).name.Text == "Mask of the Unforgiven")
    local uncachedColor = colorOf(row(1))
    assert(colorOf(row(2)) == "0,0.44,0.87", "A cached Rare item should open with its blue name")
    row(1):Fire("OnEnter")
    assert(has(GameTooltip.lines[1], "not cached") and row(1).icon.Texture == 133153)
    cached[226773] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 226773, true)
    assert(GameTooltip.link == MakeLink(226773, "Feralheart Cowl"))
    assert(colorOf(row(1)) == "0.64,0.21,0.93", "An Epic name should turn purple as soon as the item loads")
    row(1):Fire("OnClick", "LeftButton")
    assert(Module.url.Text == "https://www.wowhead.com/forever/item=226773")
    shift = true
    row(1):Fire("OnClick", "LeftButton")
    assert(chat[1] == MakeLink(226773, "Feralheart Cowl"))
    shift = nil
    assert(pressAction(window, "Guide URL"))
    assert(has(Module.url.Text, "/guide/classes/druid/balance/bis-gear"))
    inventory.HeadSlot = MakeLink(10250, "Master's Hat of the Owl")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(not row(3).equippedLabel:IsShown())
    cached[10250] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
    assert(colorOf(row(3)) == "0.12,1,0", "A random-roll item should use its base item's quality color")
    row(3):Fire("OnEnter")
    assert(has(GameTooltip.lines[1], "Base item preview"))
    inventory.HeadSlot = MakeLink(10250, "Master's Hat of Magic")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(row(3).equippedLabel:IsShown())
    assert(Hover(GameTooltip, 10250, "Master's Hat of the Owl") == "")
    assert(Hover(GameTooltip, 10250, "Master's Hat of Magic") == "Balance Druid pre-raid: Good (Head)")
    assert(Hover(ItemRefTooltip, 226773, "Feralheart Cowl") == "Balance Druid pre-raid: BiS (Head)")
    assert(Hover(GameTooltip, 226773, "Feralheart Cowl", true) == "")
    assert(Hover(GameTooltip, 123, "Unlisted item") == "")
    local shoulders = pick("Shoulders")
    assert(Module.heading.Text == "Shoulders" and shoulders.marker:IsShown() and not head.marker:IsShown())
    assert(colorOf(row(1)) == uncachedColor, "An uncached item should not inherit the reused card's previous color")
    assert(has(row(4).detail.Text, "Pair with Ironfeather Breastplate") and not has(row(4).detail.Text, "Item 15066"))
    pick("Rings")
    inventory.Finger0Slot = MakeLink(12543, "Songstone of Ironforge")
    inventory.Finger1Slot = MakeLink(22339, "Rune Band of Wizardry")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(has(row(1).name.Text, "Alliance") and row(1).equippedLabel:IsShown())
    assert(has(row(2).name.Text, "Horde") and not row(2).equippedLabel:IsShown())
    assert(has(row(3).detail.Text, "Lord Valthalak") and row(3).equippedLabel:IsShown())
    assert(has(row(4).detail.Text, "75 Undermine Reals"))
    pick("Trinkets")
    assert(has(row(1).detail.Text, "125 Undermine Reals") and has(row(2).detail.Text, "General Drakkisath's Demise"))
    inventory.MainHandSlot = MakeLink(20069, "Ironbark Staff")
    pick("1H Weapons")
    assert(has(Module.equipped.Text, "None in this slot"))
    pick("2H Weapons")
    assert(row(1).equippedLabel:IsShown() and not row(2).equippedLabel:IsShown())
    assert(Module.scroll:IsShown() and row(1):IsVisible() and not row(12):IsVisible())
    local _, firstBottom = row(1):GetRect()
    Module.list:Fire("OnMouseWheel", -1)
    local _, scrolledBottom = row(1):GetRect()
    assert(scrolledBottom > firstBottom)
    for _ = 1, 20 do Module.list:Fire("OnMouseWheel", -1) end
    local _, lastBottom = row(12):GetRect()
    local _, paneBottom = Module.list:GetRect()
    assert(row(12):IsVisible() and not row(1):IsVisible() and lastBottom == paneBottom,
      "Scrolling must reveal the final card without moving the viewport")
    local idol = pick("Idols")
    local _, navBottom = idol.parent:GetRect()
    local _, idolBottom = idol:GetRect()
    assert(idolBottom >= navBottom and idol.marker:IsShown() and row(1).name.Text == "Swarming Idol")
    assert(row(1):IsVisible() and not row(12):IsVisible() and not Module.scroll:IsShown())
    assert(row(1).icon.Texture ~= 133153, "Reused cards must not retain an unrelated icon")
    pick("2H Weapons")
    assert(row(1):IsVisible() and not row(12):IsVisible())
    row(1):Fire("OnEnter")
    assert(pressAction(window, "×") and not window:IsShown() and not GameTooltip.shown)
    UIParent:SetSize(800, 580)
    chats.fffbis()
    assert(window:GetWidth() * window.Scale <= UIParent:GetWidth() and window:GetHeight() * window.Scale <= UIParent:GetHeight())
    Module:OnDisable()
    assert(not window:IsShown() and not chats.fffbis)
    button.scripts.OnClick(button, "RightButton")
    assert(not window:IsShown() and Hover(GameTooltip, 226773, "Feralheart Cowl") == "")
    Module:OnEnable()
    chats.fffbis()
    assert(window:IsShown() and has(row(1).name.Text, "Ironbark Staff"))
    assert(Hover(GameTooltip, 226773, "Feralheart Cowl") == "Balance Druid pre-raid: BiS (Head)")
    Module:OnDisable()
    playerClass = "MAGE"
    Module:OnEnable()
    chats.fffbis()
    assert(window:IsShown() and Hover(GameTooltip, 226773, "Feralheart Cowl") == "")
  `, "Balance Druid BiS behaviors");
  console.log("Balance Druid BiS: sidebar layout, expanded cards, scrolling, small screens, item links, gear changes, tooltip badges, and minimap controls passed in Fengari.");
  if (args.length) guideAudit(fs.readFileSync(args[1] === "-" ? 0 : args[1], "utf8"));
} finally {
  lua.lua_close(state);
}
