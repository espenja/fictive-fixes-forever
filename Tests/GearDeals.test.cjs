const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");
const addon = path.resolve(__dirname, "..");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

function execute(source, label) {
  const status = lauxlib.luaL_dostring(state, to_luastring(source));
  if (status !== lua.LUA_OK) throw new Error(`${label}: ${to_jsstring(lua.lua_tostring(state, -1))}`);
}

function load(filename, args = "") {
  execute(`assert(load(${JSON.stringify(fs.readFileSync(filename, "utf8"))}, "@${path.basename(filename)}"))(${args})`, filename);
}

try {
  execute(`
    local function forbidden() error("Gear Deals must not call auction actions") end
    C_AuctionHouse = setmetatable({GetItemKeyInfo = function() end}, {__index = forbidden})
    PlaceAuctionBid, BuyAuctionItem, QueryAuctionItems = forbidden, forbidden, forbidden
    Enum = {ItemClass = {Weapon = 2, Armor = 4}}
    local function noop() end
    function time() return 100 end
    function date(_, value) return tostring(value) end
    function tIndexOf(t, value)
      for i, v in ipairs(t) do if v == value then return i end end
    end
    function CreateAndInitFromMixin(mixin)
      local object = setmetatable({}, {__index = mixin})
      object:Init()
      return object
    end
    Auctionator = {
      Debug = {Message = noop}, Utilities = {Slice = function(t, a, b) return {table.unpack(t, a, b)} end},
      FullScan = {Events = {ScanComplete = "complete"}},
      IncrementalScan = {Events = {
        ScanComplete = "full_incremental_scan_complete", PricesProcessed = "prices_processed",
      }},
    }
    catalog, requested = {}, {}
    ITEM_QUALITY_COLORS = {[2] = {color = {WrapTextInColorCode = function(_, text)
      return "|cff1eff00" .. text .. "|r"
    end}}}
    ITEM_QUALITY_COLORS[3] = {color = {WrapTextInColorCode = function(_, text)
     return "|cff0070dd" .. text .. "|r"
    end}}
    C_Item = {}
    local function getItem(reference)
      return catalog[type(reference) == "number" and "item:" .. reference or reference]
    end
    function C_Item.GetItemInfoInstant(link)
      local item = getItem(link)
      return item.id, nil, nil, item.slot, 134400, item.class
    end
    function C_Item.GetItemInfo(link)
      local item = getItem(link)
      if not item.pending then
        return item.name, type(link) == "number" and "item:" .. link or link,
          item.quality, item.level, item.requiredLevel, nil, item.subtype, nil, nil, nil, item.vendor
      end
    end
    function C_Item.GetDetailedItemLevelInfo(link) return getItem(link).level end
    function C_Item.GetItemStats(link) return getItem(link).stats end
    function C_Item.RequestLoadItemDataByID(id) requested[id] = true end
    local gui = {constructors = {}}
    local frame = {textures = {}}
    function frame:HookScript(_, callback) self.resizeHook = callback end
    local resizeTimer
    local clock, timers = 0, {}
    C_Timer = {After = function(_, callback) resizeTimer = callback end,
      NewTimer = function(delay, callback)
        local timer = {due = clock + delay, callback = callback}
        function timer:Cancel() timers[self] = nil end
        timers[timer] = true
        return timer
      end,
    }
    function advanceScanClock(seconds)
      clock = clock + seconds
      for timer in pairs(timers) do
        if timer.due <= clock then
          timers[timer] = nil
          timer.callback()
        end
      end
    end
    function resizeGearWindow(height)
      Module.body.scrollframe.height = height
      frame.resizeHook(frame)
      assert(resizeTimer)
      local callback = resizeTimer
      resizeTimer = nil
      callback()
    end
    function frame:CreateTexture()
      local texture = {}
      function texture:SetColorTexture(_, _, _, alpha) self.opacity = alpha end
      function texture:SetTexture(file) self.image = file end
      function texture:Show() self.shown = true end
      function texture:Hide() self.shown = false end
      for _, key in ipairs({"SetPoint", "SetAllPoints", "SetHorizTile", "SetVertTile", "SetAlpha"}) do
        texture[key] = noop
      end
      self.textures[#self.textures + 1] = texture
      return texture
    end
    function CreateFrame()
      local button = {textures = {}, CreateTexture = frame.CreateTexture}
      function button:CreateFontString()
        return {SetAllPoints = noop, SetTextColor = noop, SetJustifyH = noop, SetJustifyV = noop,
          SetText = function(_, text) button.text = text end}
      end
      button.SetHighlightTexture = noop
      function button:Enable() self.disabled = false end
      function button:Disable() self.disabled = true end
      function button:SetScript(_, callback) self.click = callback end
      return button
    end
    UISpecialFrames = {}
    local function initWidget(widget, kind)
      widget.kind, widget.children, widget.callbacks, widget.userData = kind, {}, {}, {}
      widget.frame = widget.frame or {}
      function widget.frame:GetWidth() return 750 end
      function widget.frame:GetHeight() return widget.height or 14 end
      function widget:SetCallback(event, fn) self.callbacks[event] = fn end
      function widget:AddChild(child, before)
        table.insert(self.children, before and assert(tIndexOf(self.children, before)) or #self.children + 1, child)
        child.frame.parent = self.frame
      end
      function widget.frame:GetParent() return self.parent end
      if kind == "Frame" then
        function widget.frame:Hide() widget:Hide() end
      elseif kind == "EditBox" then
        widget.editbox = {GetParent = function() return widget.frame end}
        function widget.editbox:HookScript(event, fn) self[event] = fn end
      end
      function widget:ReleaseChildren() self.children = {} end
      widget.SetText = widget.SetText or function(self, text) self.text = text end
      function widget:SetLabel(label) self.label = label end
      widget.SetDisabled = widget.SetDisabled or function(self, disabled) self.disabled = disabled end
      function widget:SetList(values, order) self.values, self.order, self.checked = values, order, {} end
      function widget:SetValue(value) self.value = value end
      function widget:SetUserData(key, value) self.userData[key] = value end
      function widget:GetUserData(key) return self.userData[key] end
      function widget:SetMultiselect(enabled) self.multiselect = enabled end
      function widget:SetItemValue(key, value)
        assert(self.multiselect and self.values[key] and value)
        self.checked[key] = value
      end
      function widget:Hide() self.callbacks.OnClose(self) end
      function widget:Fire(event) self.callbacks[event](self) end
      function widget:SetLayout(layout) self.layout = layout end
      function widget:SetHeight(height) self.height = height end
      function widget:DoLayout()
        if not self.layout then return end
        local height = 0
        for _, child in ipairs(self.children) do
          child:DoLayout()
          local childHeight = child.frame:GetHeight()
          height = self.layout == "Flow" and math.max(height, childHeight) or height + childHeight
        end
        if self.content then self.content.height = height else self.height = height end
      end
      if kind == "ScrollFrame" then
        local function getHeight(region) return region.height end
        widget.scrollframe = {height = 650, GetHeight = getHeight}
        widget.content = {height = 0, GetHeight = getHeight}
      end
      for _, key in ipairs({"SetTitle", "SetWidth", "SetHeight", "SetLayout", "SetFullWidth",
          "SetRelativeWidth", "DisableButton", "SetValue", "Show", "SetFontObject",
          "SetStatusText", "SetScroll", "DoLayout", "SetImageSize", "SetImage"}) do
        widget[key] = widget[key] or noop
      end
      return widget
    end
    function gui:RegisterWidgetType(kind, constructor) self.constructors[kind] = constructor end
    function gui:RegisterAsWidget(widget) return initWidget(widget, widget.type) end
    function gui:ClearFocus() end
    function gui:Create(kind)
      if self.constructors[kind] then
        local widget = self.constructors[kind]()
        widget:OnAcquire()
        return widget
      end
      return initWidget({frame = kind == "Frame" and frame or nil}, kind)
    end
    function gui:Release(widget) widget:ReleaseChildren() end
    function LibStub(name) assert(name == "AceGUI-3.0"); return gui end
    local Addon = {db = {}, commands = {}}
    function Addon:NewModule()
      Module = {enabled = true, RegisterEvent = noop, UnregisterEvent = noop}
      function Module:IsEnabled() return self.enabled end
      return Module
    end
    function Addon.db:RegisterNamespace(_, defaults)
      if not saved then
        local current = {cart = defaults.char.cart, snapshot = {listings = {}}}
        local other = {cart = {lead = {buyout = 250}}, snapshot = {listings = {}}}
        saved = {char = current, sv = {char = {current = current, other = other}}}
      end
      return saved
    end
    function Addon:RegisterChatCommand(name, callback) self.commands[name] = callback end
    function Addon:UnregisterChatCommand(name) self.commands[name] = nil end
    Addon.Print = noop
    namespace = {Addon = Addon}
    function item(id, name, class, slot, level, vendor, agility, strength)
      local link = "item:" .. id
      catalog[link] = {id = id, name = name, class = class, slot = slot, level = level, vendor = vendor,
        requiredLevel = level - 10,
        subtype = class == 2 and "Swords" or "Plate",
        stats = {ITEM_MOD_AGILITY_SHORT = agility, ITEM_MOD_STRENGTH_SHORT = strength}}
      return link
    end
    function row(link, quantity, buyout, legacy)
      return {itemLink = link, [legacy and "auctionInfo" or "replicateInfo"] = {[3] = quantity, [10] = buyout}}
    end
    function gearFilter(weapons, slots, types)
      return {weapons = weapons or {}, slots = slots or {}, types = types or {}}
    end
    function findWidget(parent, predicate)
      for _, child in ipairs(parent.children) do
        if predicate(child) then return child end
        local nested = findWidget(child, predicate)
        if nested then return nested end
      end
    end
    function findText(parent, fragment)
      return findWidget(parent, function(child) return child.text and child.text:find(fragment, 1, true) end)
    end
    function click(parent, text)
      local button = assert(findWidget(parent, function(child)
        return child.frame and child.frame.text == text and not child.frame.disabled
      end), "No enabled button: " .. text)
      button.frame.click()
    end
  `, "mocks");
  load(path.join(addon, "..", "Auctionator", "Source", "Utilities", "EventBusMixin.lua"));
  const modulePath = path.join(addon, "Modules", "Economy", "GearDeals.lua");
  const bis = path.join(addon, "Modules", "BiS");
  const manifest = fs.readFileSync(path.join(bis, "BiS.xml"), "utf8");
  for (const [, script] of manifest.matchAll(/<Script file="([^"]+)"/g)) {
    load(path.join(bis, ...script.split("\\")), '"FictiveFixesForever", namespace');
    if (script === "Catalog.lua") break;
  }
  load(modulePath, '"FictiveFixesForever", namespace');
  execute(`
    Module:OnInitialize()
    assert(not saved.char.snapshot and not saved.sv.char.other.snapshot and saved.sv.char.other.cart.lead.buyout == 250,
      "Remove legacy snapshots for all characters without changing other characters' leads")
    Module:OnEnable()
    local source, bus = {}, Auctionator.EventBus
    bus:RegisterSource(source, "scan")
    local sword = item(1, "Quickblade", 2, "INVTYPE_WEAPONMAINHAND", 30, 118000, 4)
    local greatsword = item(2, "Longblade", 2, "INVTYPE_2HWEAPON", 35, 100000, 2, 5)
    local armor = item(3, "Sturdy Plate", 4, "INVTYPE_CHEST", 32, 5000, nil, 4)
    local other = item(4, "Crafting Powder", 7, "", 35, 100000)
    local delayed = item(5, "Uncached Axe", 2, "INVTYPE_2HWEAPON", 33, 100, nil, 1)
    catalog[delayed].subtype = "Axes"
    local tool = item(6, "Artisan Needle", 20, "INVTYPE_PROFESSION_TOOL", 35, 1000)
    local dagger = item(7, "Dagger", 2, "INVTYPE_WEAPONMAINHAND", 30, 100)
    catalog[sword].quality, catalog[greatsword].quality, catalog[armor].quality = 3, 2, 4
    catalog[dagger].subtype = "Daggers"
    catalog[dagger].requiredLevel = 0
    catalog[tool].subtype = "Tailoring"
    catalog[tool].stats = {ITEM_MOD_CRAFTING_SPEED_SHORT = 2, ITEM_MOD_MULTICRAFT_SHORT = 4}
    catalog[armor].stats.ITEM_MOD_MULTICRAFT_SHORT = 1
    ITEM_MOD_MULTICRAFT_SHORT = "Multicraft"
    catalog[delayed].pending = true
    local scan = {
      row(sword, 1, 150000), row(sword, 1, 120000), row(greatsword, 2, 199500, true),
      row(armor, 1, 5000), row(other, 1, 1), row(delayed, 1, 101), row(sword, 1, 0),
      row(tool, 1, 1000), row(dagger, 1, 100),
    }
    bus:Fire(source, "complete", scan)
    scan[2].replicateInfo[10] = 999999
    local primaryStats = {ITEM_MOD_AGILITY_SHORT = true, ITEM_MOD_STRENGTH_SHORT = true}
    local deals, _, missing, gear, stats = Module:FindDeals({
      gear = gearFilter(nil, {weapon = true}), stats = primaryStats, statMode = "any",
      minRequiredLevel = "20", maxRequiredLevel = "25", maxLoss = "0.20", query = "sword",
    })
    assert(missing == 1 and requested[5])
    assert(#deals == 2 and deals[1].link == greatsword and deals[1].quantity == 2)
    assert(deals[1].buyout == 199500 and deals[1].vendor == 200000 and deals[1].loss == -500)
    assert(deals[2].buyout == 120000 and deals[2].loss == 2000, "Use captured cheapest exact buyout")
    assert(deals[1].requiredLevel == 25 and deals[2].requiredLevel == 20,
      "Use the required character level, not the item's level")
    assert(gear.slots.INVTYPE_PROFESSION_TOOL and gear.types.Tailoring and gear.weapons.Swords)
    assert(stats.ITEM_MOD_MULTICRAFT_SHORT == "Multicraft" and stats.ITEM_MOD_CRAFTING_SPEED_SHORT,
      "Discover stats across the full snapshot, not only the current results")
    local filtered = assert(Module:FindDeals({
      gear = gearFilter(nil, {INVTYPE_2HWEAPON = true}), stats = primaryStats, statMode = "all", maxLoss = "0",
    }))
    assert(#filtered == 1 and filtered[1].link == greatsword)
    local strength = {ITEM_MOD_STRENGTH_SHORT = true}
    filtered = assert(Module:FindDeals({gear = gearFilter(), stats = strength, maxRequiredLevel = "22", maxLoss = "0"}))
    assert(#filtered == 1 and filtered[1].link == armor)
    local craftingStats = {ITEM_MOD_CRAFTING_SPEED_SHORT = true, ITEM_MOD_MULTICRAFT_SHORT = true}
    filtered = assert(Module:FindDeals({gear = gearFilter(), stats = craftingStats, statMode = "any"}))
    assert(#filtered == 2, "Match any should include both items that provide Multicraft")
    filtered = assert(Module:FindDeals({gear = gearFilter(), stats = craftingStats, statMode = "all"}))
    assert(#filtered == 1 and filtered[1].link == tool)
    filtered = assert(Module:FindDeals({gear = gearFilter(nil, nil, {Tailoring = true}), stats = {}}))
    assert(#filtered == 1 and filtered[1].link == tool, "Include equipment outside weapon and armor classes")
    filtered = assert(Module:FindDeals({gear = gearFilter(), stats = {}, maxRequiredLevel = "0"}))
    assert(#filtered == 1 and filtered[1].link == dagger and filtered[1].requiredLevel == 0)
    assert(not Module:FindDeals({gear = gearFilter(), stats = {}, minRequiredLevel = "25", maxRequiredLevel = "20"}))
    assert(not Module:FindDeals({gear = gearFilter(), stats = {}, minRequiredLevel = "20.5"}))
    assert(not Module:FindDeals({gear = gearFilter(), stats = {}, maxLoss = "-1"}))
    catalog[delayed].pending = false
    filtered = assert(Module:FindDeals({gear = gearFilter(nil, {weapon = true}), stats = strength, query = "uncached"}))
    assert(#filtered == 1 and filtered[1].link == delayed)

    namespace.Addon.commands.fffgear()
    assert(Module.window.layout == "Fill" and Module.body.kind == "ScrollFrame")
    local rarity = assert(findWidget(Module.body, function(widget) return widget.label == "Item rarity" end))
    assert(rarity.multiselect and rarity.values[3] == "|cff0070ddRare|r" and rarity.text == "Any rarity")
    rarity.callbacks.OnValueChanged(rarity, nil, 3, true)
    rarity.callbacks.OnClosed(rarity)
    assert(rarity.text == "|cff0070ddRare|r")
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].link == sword, "Rare-only filter shows blue gear")
    rarity.callbacks.OnValueChanged(rarity, nil, 4, true)
    click(Module.window, "Search")
    assert(#Module.results == 2, "Two selected rarities match either quality")
    local filteredRarity = assert(Module:FindDeals({
      gear = gearFilter(nil, {weapon = true}), stats = {}, qualities = Module.filters.qualities,
    }))
    assert(#filteredRarity == 1 and filteredRarity[1].link == sword, "Rarity combines with gear filters")
    rarity.callbacks.OnValueChanged(rarity, nil, 3, false)
    rarity.callbacks.OnValueChanged(rarity, nil, 4, false)
    click(Module.window, "Search")
    assert(#Module.results > 2, "Clearing rarity selection restores all qualities")
    catalog[sword].quality = nil
    assert(findText(Module.body, "Find an upgrade") and findText(Module.body, "COST TO USE"))
    assert(findText(Module.body, "Profit") and findText(Module.body, "Break-even") and findText(Module.body, "Net cost"))
    local background = Module.window.frame.textures
    assert(background[1].opacity == 1 and background[1].shown, "The game world must not show through the window")
    assert(background[2].image and background[2].shown, "The opaque backing must have a visible texture over it")
    assert(Module.statDropdown.multiselect and Module.statDropdown.values.ITEM_MOD_MULTICRAFT_SHORT)
    local weapons, slots, types = Module.gearDropdowns.weapons, Module.gearDropdowns.slots, Module.gearDropdowns.types
    assert(weapons.multiselect and slots.multiselect and types.multiselect and types.values.Tailoring)
    assert(table.concat(weapons.order, ",") == "Axes,Daggers,Swords" and not weapons.values.Plate)
    weapons.callbacks.OnValueChanged(weapons, nil, "Axes", true)
    weapons.callbacks.OnValueChanged(weapons, nil, "Swords", true)
    click(Module.window, "Search")
    assert(#Module.results == 3 and weapons.checked.Axes and weapons.checked.Swords and weapons.text == "2 selected")
    assert(Module.results[1].link == greatsword and Module.results[2].link == delayed and Module.results[3].link == sword,
      "Match either selected weapon type, but exclude unselected types")
    slots.callbacks.OnValueChanged(slots, nil, "INVTYPE_CHEST", true)
    types.callbacks.OnValueChanged(types, nil, "Tailoring", true)
    click(Module.window, "Search")
    assert(#Module.results == 5, "Match any choice across weapon types, slots, and other gear types")
    Module.statDropdown.callbacks.OnValueChanged(nil, nil, "ITEM_MOD_MULTICRAFT_SHORT", true)
    click(Module.window, "Clear gear")
    assert(Module.clearGearButton.frame.disabled and weapons.text == "None selected" and not next(weapons.checked))
    assert(#Module.results == 2, "Clearing gear selections must preserve the stats filter")

    weapons.callbacks.OnValueChanged(weapons, nil, "Axes", true)
    bus:Fire(source, "complete", {row(sword, 1, 120000)})
    assert(#Module.results == 0 and weapons.checked.Axes and weapons.values.Axes == "Axes (not in scan)")
    weapons.callbacks.OnValueChanged(weapons, nil, "Axes", false)
    weapons.callbacks.OnValueChanged(weapons, nil, "Axes", true)
    weapons.callbacks.OnClosed(weapons)
    assert(weapons.text == "Axes", "An unavailable selection can still be toggled")
    click(Module.window, "Clear gear")
    scan[2].replicateInfo[10] = 120000
    bus:Fire(source, "complete", scan)
    click(Module.window, "Search")
    assert(#Module.results == 2)
    Module.statDropdown.callbacks.OnValueChanged(nil, nil, "ITEM_MOD_MULTICRAFT_SHORT", false)
    Module.filters.query = "Quickblade"
    click(Module.window, "Search")
    local deal = Module.results[1]
    assert(findText(Module.list, "Requires level 20"))
    click(Module.list, "Add to list")
    Module:AddToCart(deal)
    assert(saved.char.cart[deal.key] == deal and next(saved.char.cart, deal.key) == nil)
    deal.level, deal.requiredLevel = 30, nil -- Mimic an entry saved before required-level filtering.
    click(Module.window, "Shopping list")
    bus:Fire(source, "complete", {row(sword, 1, 200000)})
    assert(saved.char.cart[deal.key].buyout == 120000 and Module.results == nil)
    Module.enabled = false
    Module:OnDisable()
    assert(not Module.window and not namespace.Addon.commands.fffgear)
    assert(not background[1].shown and not background[2].shown, "Don't change other windows that reuse this frame")
    bus:Fire(source, "complete", {})
    assert(not Module.snapshot and not Module.scanTimer and not Module.itemMetadata and not Module.results,
      "Disabling must release scan data and ignore subsequent scans")
    assert(not saved.char.snapshot, "Full scans must not be written to saved variables")
  `, "scan format, exact buyouts, gear filters and read-only shopping list");
  load(modulePath, '"FictiveFixesForever", namespace');
  execute(`
    Module:OnInitialize()
    Module:OnEnable()
    namespace.Addon.commands.fffgear()
    local background = Module.window.frame.textures
    assert(#background == 2 and background[1].shown and background[2].shown)
    click(Module.window, "Search")
    assert(not Module.results and Module.searchNote:find("Run an Auctionator full scan", 1, true),
      "A fresh session must ask for a scan rather than show old results")
    click(Module.window, "Shopping list")
    assert(next(saved.char.cart), "Saved shopping list should be available on a fresh module instance")
    assert(findText(Module.list, "Requires level 20"))
    click(Module.list, "Remove")
    assert(next(saved.char.cart) == nil)
  `, "saved list reopening and removal");
  execute(`
    local source, bus = {}, Auctionator.EventBus
    bus:RegisterSource(source, "summary scan")
    Module.filters.maxLoss = "1"
    click(Module.window, "Gear results")
    click(Module.window, "Search")
    assert(Module.searchNote:find("Run an Auctionator full scan", 1, true))
    local function summary(itemID, level, suffix, price)
      return {
        itemKey = {itemID = itemID, itemLevel = level, itemSuffix = suffix, battlePetSpeciesID = 0},
        minPrice = price, totalQuantity = 27,
      }
    end
    local unresolved = summary(1, 35, 41, 118500)
    unresolved.itemLink = "item:1"
    bus:Fire(source, "full_incremental_scan_complete", {
      summary(1, 30, 0, 120000), unresolved,
      summary(1, 35, 52, 118600), summary(1, 35, 70, 118700), summary(4, 0, 0, 1),
    })
    assert(Module.snapshot.summary and not saved.char.snapshot and #Module.results == 2,
      "Repeated unresolved results collapse to one estimate per item and item level")
    local summaryDeal = Module.results[1]
    assert(summaryDeal.summary and summaryDeal.baseItem and summaryDeal.requiredLevel == 20)
    assert(summaryDeal.quantity == 1 and summaryDeal.vendor == 118000 and summaryDeal.loss == 500,
      "Use the per-item quote, not the total available quantity")
    assert(findText(Module.list, "Summary scan: minimum price per item") and findText(Module.list, "Base vendor"))
    assert(findText(Module.list, "Quickblade") and not findText(Module.list, "item:1"))
    local filters = {gear = gearFilter(), stats = {ITEM_MOD_AGILITY_SHORT = true}, minRequiredLevel = "25"}
    local rows = assert(Module:FindDeals(filters))
    assert(#rows == 0, "Do not use base stats for unresolved suffixes")
    rows = assert(Module:FindDeals({gear = gearFilter(), stats = filters.stats}))
    assert(#rows == 1 and rows[1].itemKey.itemSuffix == 0,
      "Only the matching base level can use base stats, even when a summary variant carries the same link")

    catalog["item:1:variant"] = {
      id = 1, name = "Quickblade of Agility", subtype = "Swords", level = 35, requiredLevel = 25, vendor = 117000,
      stats = {ITEM_MOD_AGILITY_SHORT = 8},
    }
    local wrappedVariant = "|cff00ff00|Hitem:1:variant|h[Quickblade of the Monkey]|h|r"
    catalog[wrappedVariant] = catalog["item:1:variant"]
    catalog["item:1:strength"] = {
      id = 1, name = "Quickblade of Strength", subtype = "Swords", level = 35, requiredLevel = 25, vendor = 117000,
      stats = {ITEM_MOD_STRENGTH_SHORT = 8},
    }
    C_TooltipInfo = {GetItemKey = function(id, level, suffix)
      if id == 1 and level == 35 and suffix == 52 then return {hyperlink = "item:1:variant"} end
      if id == 1 and level == 35 and suffix == 70 then return {hyperlink = wrappedVariant} end
      if id == 1 and level == 35 and suffix == 80 then return {hyperlink = "item:1:strength"} end
    end}
    bus:Fire(source, "full_incremental_scan_complete", {
      summary(1, 30, 0, 120000), summary(1, 35, 41, 118500),
      summary(1, 35, 52, 118600), summary(1, 35, 70, 118700), summary(1, 35, 80, 119000),
    })
    rows = assert(Module:FindDeals(filters))
    assert(#rows == 1 and rows[1].link == "item:1:variant" and rows[1].loss == 1600
      and not rows[1].baseItem, "Show the cheapest result when multiple keys resolve to the same variant")
    rows = assert(Module:FindDeals({gear = gearFilter(), stats = {}, query = "  mOnKeY  "}))
    assert(#rows == 1 and rows[1].name == "Quickblade of the Monkey" and rows[1].link == wrappedVariant,
      "Match a partial suffix in the visible link even when the API name differs")
    rows = assert(Module:FindDeals({gear = gearFilter(), stats = {}, minRequiredLevel = "25"}))
    assert(#rows == 2 and rows[1].link == "item:1:variant" and rows[2].link == "item:1:strength",
      "Keep distinct resolved variants of the same item")
    rows = assert(Module:FindDeals({gear = gearFilter(), stats = {}, maxRequiredLevel = "20"}))
    assert(#rows == 2 and rows[1].requiredLevel == 20 and rows[2].requiredLevel == 20,
      "An unresolved variant uses its base requirement; a resolved variant uses its own")

    local tooltipAPI = C_TooltipInfo
    Module.filters.query = "monkey"
    Module.filters.stats = {ITEM_MOD_AGILITY_SHORT = true}
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].link == wrappedVariant)
    catalog[wrappedVariant].pending = true
    C_TooltipInfo = nil
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].link == wrappedVariant
      and Module.results[1].loss == 1700, "A previously resolved result survives a temporary item-cache miss")

    Module.filters.query, Module.filters.stats = "", {}
    bus:Fire(source, "full_incremental_scan_complete", {
      summary(1, 30, 0, 120000), summary(1, 35, 41, 118500),
      summary(1, 35, 52, 118600), summary(1, 35, 70, 118700), summary(1, 35, 80, 119000),
    })
    rows = assert(Module:FindDeals({gear = gearFilter(), stats = {}, query = "monkey"}))
    assert(#rows == 0, "A new scan must not reuse metadata associated with an older snapshot")
    catalog[wrappedVariant].pending = false
    C_TooltipInfo = tooltipAPI
    click(Module.list, "Add to list")
    click(Module.window, "Shopping list")
    assert(findText(Module.list, "Min price") and findText(Module.list, "Base vendor"), "Saved estimates stay labeled")

    local baseLink = "|cff00ff00|Hitem:1|h[Quickblade]|h|r"
    catalog[baseLink] = catalog["item:1"]
    local getItemInfo = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(reference)
      if reference == 1 then
        local _, _, quality, level, required, class, subtype, stack, slot, icon, vendor = getItemInfo(reference)
        return "Quickblade", baseLink, quality, level, required, class, subtype, stack, slot, icon, vendor
      end
      return getItemInfo(reference)
    end
    C_TooltipInfo = nil
    C_AuctionHouse.GetItemKeyInfo = function(key)
      assert(key.itemID == 1 and key.itemLevel == 35 and key.battlePetSpeciesID == 0)
      if key.itemSuffix == 41 or key.itemSuffix == 70 then
        return {itemName = "Quickblade of the Monkey"}
      end
      return {itemName = "Quickblade of Strength"}
    end
    click(Module.window, "Gear results")
    Module.filters.query = "MonKEY"
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].buyout == 118500
      and Module.results[1].baseItem, "Find the cheapest named variant even with only the base tooltip")
    Module.results[1].link = baseLink
    Module:RenderResults()
    local label = assert(findText(Module.list, "|cff00ff00Quickblade of the Monkey|r"),
      "Keep the base link's quality color when displaying the variant name")
    local tooltipKey, tooltipNotice
    GameTooltip = {
      SetOwner = function() end, Show = function() end,
      SetHyperlink = function() error("Do not use the base hyperlink for an auction variant") end,
      SetItemKey = function(_, ...) tooltipKey = {...} end,
      AddLine = function(_, line) tooltipNotice = line end,
    }
    C_AuctionHouse.GetItemKeyRequiredLevel = function(key)
      assert(key.itemID == 1 and key.itemLevel == 35 and key.itemSuffix == 41)
      return 25
    end
    label:Fire("OnEnter")
    assert(tooltipKey and table.concat(tooltipKey, ":") == "1:35:41:25",
      "Hover uses the auction key that supplied the winning price, including the suffix")
    assert(tooltipNotice:find("Exact enchant stats require a listing scan", 1, true))
    assert(findText(Module.list, "Use alternate slower scan mode by default"))
    GameTooltip, Module.tooltipOwner = nil, nil
    catalog["item:1"].quality = 2
    Module.results[1].link = "item:1"
    Module:RenderResults()
    assert(findText(Module.list, "|cff1eff00Quickblade of the Monkey|r"),
      "Use the game's quality color for names without a colored link, including older saved entries")
    C_AuctionHouse.GetItemKeyInfo = function() end
    click(Module.window, "Search")
    assert(#Module.results == 1, "Retain a variant name after the client stops providing it")
    C_Item.GetItemInfo = getItemInfo
    catalog["item:1"].pending = true
    C_AuctionHouse.GetItemKeyInfo = function() return {itemName = "Quickblade of the Monkey"} end
    bus:Fire(source, "full_incremental_scan_complete", {summary(1, 35, 41, 118500)})
    assert(#Module.results == 0, "Wait for the vendor price before listing a deal")
    C_AuctionHouse.GetItemKeyInfo = function() end
    catalog["item:1"].pending = false
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].name == "Quickblade of the Monkey",
      "Keep the auction suffix when item data arrives after the auction house closes")
    Module.filters.query = ""
    click(Module.window, "Search")

    local exactLink = "|cff00ff00|Hitem:1::::::41:12345|h[Quickblade of the Monkey]|h|r"
    catalog[exactLink] = catalog[wrappedVariant]
    catalog[exactLink].class, catalog[exactLink].slot = 2, "INVTYPE_WEAPON"
    bus:Fire(source, Auctionator.FullScan.Events.ScanComplete, {row(exactLink, 1, 117500)})
    local listingLabel = assert(findText(Module.list, exactLink))
    local tooltipLink
    GameTooltip = {
      SetOwner = function() end, Show = function() end,
      SetHyperlink = function(_, link) tooltipLink = link end,
      SetItemKey = function() error("Exact listing links must not use the summary tooltip") end,
    }
    listingLabel:Fire("OnEnter")
    assert(tooltipLink == exactLink, "Hover keeps the complete listing link, including its roll data")
    GameTooltip, Module.tooltipOwner = nil, nil

    local snapshot = Module.snapshot
    bus:Fire(source, "prices_processed", {summary(1, 30, 0, 1)})
    assert(Module.snapshot == snapshot, "Ordinary browse processing does not replace the snapshot")
    Module.enabled = false
    Module:OnDisable()
    bus:Fire(source, "full_incremental_scan_complete", {summary(1, 30, 0, 1)})
    assert(not Module.snapshot and not Module.results, "Disabled module must not retain summary scans")
    Module.enabled = true
    Module:OnEnable()
    bus:Fire(source, Auctionator.FullScan.Events.ScanComplete, {row(exactLink, 1, 117500)})
  `, "default incremental scan populates the open window with labeled per-item prices");
  execute(`
    Module:Open()
    local template = assert(Module.results[1])
    Module.results = {}
    for i = 1, 16 do Module.results[i] = template end
    resizeGearWindow(2000)
    assert(findText(Module.list, "1-16 of 16 items"))
    local rowHeight = Module.list.children[#Module.list.children - 1].frame:GetHeight()
    local chromeHeight = Module.body.content:GetHeight() - rowHeight * 16
    local function fit(rows)
      resizeGearWindow(chromeHeight + rowHeight * rows + 2)
      assert(Module.body.content:GetHeight() <= Module.body.scrollframe:GetHeight())
    end
    fit(4)
    assert(findText(Module.list, "1-4 of 16 items"), "Shrink to the number that fits")
    resizeGearWindow(chromeHeight + rowHeight * 4 + 1)
    assert(findText(Module.list, "1-3 of 16 items"), "Respect the last row's exact fit threshold")
    fit(4)
    click(Module.list, "Next")
    assert(findText(Module.list, "5-8 of 16 items"))
    fit(8)
    assert(findText(Module.list, "5-12 of 16 items"), "Growing the window keeps the first visible result")
    click(Module.list, "Previous")
    assert(findText(Module.list, "1-4 of 16 items"), "Going back does not skip or repeat results")
    fit(0)
    assert(findText(Module.list, "Make the window taller") and not findText(Module.list, "Min price"),
      "Do not draw a row when there is no available space")
  `, "height-aware fills, pagination after resize, and no overflow in a short viewport");
  execute(`
    local function escape()
      for _, name in pairs(UISpecialFrames) do
        local special = _G[name]
        if special and special:IsShown() then special:Hide() end
      end
    end
    local alias = assert(UISpecialFrames[1])
    local window = Module.window
    function window.frame:IsShown() return true end
    local input = assert(findWidget(window, function(child) return child.kind == "EditBox" end))
    input.editbox:OnEscapePressed()
    assert(not Module.window and not _G[alias], "Focused filter Escape closes and releases the window")

    Module:Open()
    assert(Module.window.frame == window.frame, "Exercise the reused frame")
    input.frame.parent = {GetParent = function() end}
    input.editbox:OnEscapePressed()
    assert(Module.window, "A pooled edit box outside Gear Deals cannot close it")
    local otherClosed = false
    OtherSpecialWindow = {
      IsShown = function() return true end,
      Hide = function() otherClosed = true end,
    }
    table.insert(UISpecialFrames, "OtherSpecialWindow")
    escape()
    assert(not Module.window and not _G[alias], "Normal Escape closes the reopened window")
    assert(otherClosed, "Closing Gear Deals does not skip another registered window")
  `, "Escape closes Gear Deals through the normal lifecycle without leaking pooled widgets");
  execute(`
    local bus, source = Auctionator.EventBus, {}
    bus:RegisterSource(source, "BiS scan")
    local hat = item(10250, "Master's Hat", 4, "INVTYPE_HEAD", 60, 100)
    local gloves = item(10019, "Dreamweave Gloves", 4, "INVTYPE_HAND", 55, 100)
    local helm = item(12640, "Lionheart Helm", 4, "INVTYPE_HEAD", 60, 100)
    local magic = "|cff1eff00|Hitem:10250::::::1|h[Master's Hat of Magic]|h|r"
    local spirit = "|cff1eff00|Hitem:10250::::::2|h[Master's Hat of Spirit]|h|r"
    catalog[magic], catalog[spirit] = catalog[hat], catalog[hat]
    catalog[gloves].quality, catalog[helm].quality = 3, 4
    bus:Fire(source, "complete", {
      row(magic, 1, 150), row(spirit, 1, 110), row(gloves, 1, 200), row(helm, 1, 300),
    })
    Module:Open()
    local function bisMenu()
      return assert(findWidget(Module.body, function(widget) return widget.label == "Items in BiS list" end))
    end
    local function choose(key)
      local menu = bisMenu()
      assert(menu.values[key])
      menu:SetValue(key)
      menu.callbacks.OnValueChanged(menu, nil, key)
    end
    assert(#Module.results == 4, "The default filter includes gear outside every BiS guide")
    choose("druid-balance")
    assert(#Module.results == 2 and Module.results[1].link == magic and Module.results[2].link == gloves,
      "Match Wowhead and WoWTBC.gg picks, but not the wrong roll or gear for another spec")
    local rarity = assert(findWidget(Module.body, function(widget) return widget.label == "Item rarity" end))
    rarity.callbacks.OnValueChanged(rarity, nil, 3, true)
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].link == gloves, "BiS and rarity filters combine")
    rarity.callbacks.OnValueChanged(rarity, nil, 3, false)
    click(Module.window, "Search")
    click(Module.window, "Shopping list")
    click(Module.window, "Gear results")
    assert(bisMenu().value == "druid-balance" and #Module.results == 2, "Keep the selected spec when returning to Gear results")
    choose("paladin-retribution")
    assert(#Module.results == 1 and Module.results[1].link == helm, "Changing spec updates the displayed results")
    choose("all")
    assert(#Module.results == 4, "Clearing the BiS filter restores unlisted gear")

    local crown = item(252561, "Living Crown", 4, "INVTYPE_HEAD", 60, 100)
    local waistcord = item(279252, "Elderwild Waistcord", 4, "INVTYPE_WAIST", 60, 100)
    local staff = item(278664, "Gallowsbough", 4, "INVTYPE_2HWEAPON", 60, 100)
    bus:Fire(source, "complete", {row(crown, 1, 200), row(waistcord, 1, 300), row(staff, 1, 400)})
    choose("druid-restoration")
    assert(#Module.results == 2 and Module.results[1].link == crown and Module.results[2].link == waistcord,
      "The main list includes WoWTBC T1 alternatives but not gear exclusive to the separate Wowhead Phase 1 view")
    choose("all")
    assert(#Module.results == 3, "All gear still includes Phase 1 items")

    C_TooltipInfo = nil
    C_AuctionHouse.GetItemKeyInfo = function(key)
      if key.itemSuffix == 2 then return {itemName = "Master's Hat of Spirit"} end
    end
    local function summary(suffix, price)
      return {itemKey = {itemID = 10250, itemLevel = 60, itemSuffix = suffix}, minPrice = price}
    end
    choose("druid-balance")
    bus:Fire(source, "full_incremental_scan_complete", {summary(1, 150), summary(2, 110), summary(3, 105)})
    assert(#Module.results == 0, "Exclude unknown and nonmatching auction rolls even when they are cheaper")
    C_AuctionHouse.GetItemKeyInfo = function(key)
      if key.itemSuffix == 1 then return {itemName = "Master's Hat of Magic"} end
    end
    click(Module.window, "Search")
    assert(#Module.results == 1 and Module.results[1].itemKey.itemSuffix == 1 and Module.results[1].buyout == 150,
      "A summary key can confirm a recommended suffix without an exact listing link")
  `, "BiS class/spec selector, combined filters, and exact and summary auction rolls");
  execute(`
    local source, bus = {}, Auctionator.EventBus
    bus:RegisterSource(source, "expiry scan")
    Module.filters.bisList = "all"
    local link = item(99001, "Expiry Sword", 2, "INVTYPE_WEAPONMAINHAND", 35, 100, 4)
    bus:Fire(source, "complete", {row(link, 1, 150)})
    assert(#Module.results == 1 and Module.itemMetadata and Module.gearChoices and Module.statChoices)
    click(Module.list, "Add to list")
    advanceScanClock(599)
    assert(findText(Module.list, "Expiry Sword"))
    bus:Fire(source, "full_incremental_scan_complete", {{itemKey = {itemID = 99001}, minPrice = 140}})
    advanceScanClock(1)
    assert(Module.results[1].buyout == 140, "A new full scan restarts the timer")
    advanceScanClock(598)
    click(Module.window, "Search")
    bus:Fire(source, "prices_processed", {})
    assert(findText(Module.list, "Expiry Sword"))
    advanceScanClock(1)
    assert(not Module.snapshot and not Module.results and not Module.itemMetadata
      and not Module.gearChoices and not Module.statChoices and not Module.scanTimer,
      "Release scan data and search caches at ten minutes, even after a search or normal browse")
    assert(not findText(Module.list, "Expiry Sword") and findText(Module.list, "Run an Auctionator full scan"))
    click(Module.window, "Shopping list")
    assert(findText(Module.list, "Expiry Sword"), "Expiring a scan must not remove saved leads")
    bus:Fire(source, "complete", {row(link, 1, 160)})
    advanceScanClock(600)
    assert(not Module.snapshot and findText(Module.list, "Expiry Sword"), "Expire scans without changing the open shopping list")
    click(Module.window, "Gear results")
    assert(findText(Module.list, "Run an Auctionator full scan"))
  `, "ten-minute scan expiration, timer reset, and saved shopping list");
  console.log("PASS: Gear Deals scan formats, expiry, BiS and other filters, pricing, shopping list, Escape, and no auction actions");
} finally {
  lua.lua_close(state);
}
