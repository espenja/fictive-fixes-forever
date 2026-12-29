const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

function loadModule(name, folder = "Inventory") {
  const file = path.join(__dirname, "..", "Modules", folder, `${name}.lua`);
  return `assert(load(${JSON.stringify(fs.readFileSync(file, "utf8"))}, "@${name}.lua"))("FictiveFixesForever", addonTable)`;
}

const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
const script = `
  local module = {}
  local merchantPrices = {[13512] = 100, [7068] = 100}
  local addonTable = {Addon = {db = {char = {merchantPrices = merchantPrices}}, NewModule = function() return module end}}
  ${loadModule("Items", "../Core")}
  ${loadModule("Pricing", "Economy")}
  ${loadModule("AlchemyCatalog")}
  ${loadModule("PanelWidgets")}
  ${loadModule("AlchemyProfits")}

  local auctions = {
    [13512] = 500000, [13463] = 7720, [13465] = 1502, [13468] = 162500, [8925] = 900,
    [7077] = 3000, [7068] = 1200,
    [250341] = 5000, [8839] = 600, [8836] = 300,
    [250335] = 4000, [8838] = 700,
    [9036] = 2000, [3358] = 400, [8831] = 250,
    [13423] = 1500, [13422] = 1800, [3372] = 40,
  }
  local vendor = {[8925] = 500}
  local quotes, measures, reads = 0, 0, 0
  Auctionator = {API = {v1 = {
    GetAuctionPriceByItemID = function(_, id) quotes = quotes + 1; return auctions[id] end,
    GetVendorPriceByItemID = function(_, id) return vendor[id] end,
  }}}

  local timers, requested, loaded = {}, {}, {}
  C_Timer = {After = function(_, callback) timers[#timers + 1] = callback end}
  C_Item = {
    RequestLoadItemDataByID = function(id) requested[id] = true end,
    GetItemInfo = function(id)
      reads = reads + 1
      if loaded[id] then return "Item " .. id, nil, nil, nil, nil, nil, nil, nil, nil, id end
    end,
  }
  local function ignore() end
  local widget = {}
  local itemFrame
  function widget:RegisterEvent(event)
    assert(event == "GET_ITEM_INFO_RECEIVED")
    itemFrame = self
  end
  function widget:UnregisterEvent() itemFrame = nil end
  for name in ("EnableMouse RegisterForDrag SetAllPoints SetJustifyH SetJustifyV SetWordWrap SetTextColor " ..
    "SetAutoFocus SetFontObject SetTextInsets SetColorTexture SetVertexColor SetAlpha SetAtlas SetFrameLevel " ..
    "SetClampedToScreen SetFrameStrata SetMovable SetResizable SetResizeBounds SetBackdrop SetBackdropColor " ..
    "SetToplevel SetEnabled UpdateScrollChildRect"):gmatch("%S+") do widget[name] = ignore end
  function CreateFrame(kind, _, parent)
    return setmetatable({kind = kind, parent = parent, scripts = {}, points = {}, scroll = 0}, {__index = widget})
  end
  UIParent = CreateFrame("Frame")
  function widget:CreateFontString() return CreateFrame("FontString", nil, self) end
  function widget:CreateTexture() return CreateFrame("Texture", nil, self) end
  function widget:GetParent() return self.parent end
  function widget:GetFrameLevel() return 1 end
  function widget:SetTexture(value) self.texture = value end
  function widget:SetText(value) self.text = value end
  function widget:GetText() return self.text end
  function widget:HasFocus() return false end
  function widget:SetChecked(value) self.checked = value end
  function widget:GetChecked() return self.checked end
  function widget:SetScript(event, handler) self.scripts[event] = handler end
  widget.HookScript = widget.SetScript
  function widget:Fire(event, ...) if self.scripts[event] then self.scripts[event](self, ...) end end
  function widget:ClearAllPoints() self.points = {} end
  function widget:SetPoint(point, _, relative, x, y) self.points[point] = {relative, x, y} end
  function widget:SetScale(value) self.scale = value end
  function widget:SetWidth(w) self.width = w end
  function widget:SetHeight(h) self.height = h end
  function widget:SetSize(w, h) self.width, self.height = w, h; self:Fire("OnSizeChanged", w, h) end
  function widget:GetHeight() return self.height or self.parent.height - 68 end
  function widget:GetWidth()
    if self.width then return self.width end
    if self.kind == "ScrollFrame" then return self.parent.width - 26 end
    if self.kind == "FontString" then return self.parent.parent.width - 600 end
  end
  function widget:GetFont() return "test", 12 end
  function widget:GetStringHeight()
    measures = measures + 1
    local plain = self.text:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "")
    return #plain * 7 > self.width and 24 or 12
  end
  function widget:Hide() self.hidden = true end
  function widget:Show() self.hidden = false end
  function widget:IsShown() return not self.hidden end
  function widget:SetScrollChild(child) self.child = child end
  function widget:GetVerticalScroll() return self.scroll end
  function widget:GetVerticalScrollRange() return math.max(0, self.child.height - self:GetHeight()) end
  function widget:SetVerticalScroll(offset)
    self.scroll = offset
    self:Fire("OnVerticalScroll", offset)
  end
  local counts = {}
  addonTable.Perf = {
    Start = function() return 1 end,
    Finish = function(_, label) counts[label] = (counts[label] or 0) + 1 end,
    Count = function(_, label, n) counts[label] = (counts[label] or 0) + (n or 1) end,
  }
  addonTable.Addon.RegisterChatCommand = ignore
  module.RegisterEvent = ignore
  function module:IsEnabled() return true end
  module.db = {profile = {showPanel = false, panelSize = {width = 900, height = 260}}, RegisterCallback = ignore}
  module:OnEnable()
  module:OnAddonLoaded(nil, "Auctionator")
  module:OnProfileChanged()
  assert(not module.panel and quotes == 0, "A hidden window must not create frames or read prices")
  module:OpenPanel()
  local panel, scroll = module.panel, module.scrollFrame
  local function visible()
    local rows = {}
    for _, row in ipairs(module.rows) do
      if row:IsShown() then rows[#rows + 1] = row end
    end
    table.sort(rows, function(a, b) return a.points.TOPLEFT[3] > b.points.TOPLEFT[3] end)
    local y = -rows[1].points.TOPLEFT[3]
    assert(y <= scroll.scroll and y + rows[1].height > scroll.scroll, "Start with the first intersecting row")
    for _, row in ipairs(rows) do
      assert(y == -row.points.TOPLEFT[3] and y < scroll.scroll + scroll:GetHeight(), "No gaps or extra rows")
      y = y + row.height
    end
    assert(y >= math.min(scroll.child.height, scroll.scroll + scroll:GetHeight()), "Cover the viewport")
    return rows
  end
  local rows = visible()
  assert(#module.rows <= 9 and #rows >= 6, "Create only the rows needed for this viewport")
  local beforeQuotes, beforeMeasures = quotes, measures
  local beforeUpdates = counts["Alchemy.UpdateRow"]
  for _, row in ipairs(rows) do
    assert(requested[row.itemID], "Request missing icons")
    loaded[row.itemID] = true
    itemFrame:Fire("OnEvent", "GET_ITEM_INFO_RECEIVED", row.itemID, true)
  end
  assert(#timers == 1, "Coalesce item events into one update")
  local beforeReads = reads
  table.remove(timers, 1)()
  assert(reads - beforeReads == #rows, "Read each affected icon once")
  for _, row in ipairs(rows) do assert(row.icon.texture == row.itemID, "Replace fallback icons") end
  assert(beforeUpdates == counts["Alchemy.UpdateRow"], "Item events must not rebind the whole viewport")
  local narrowHeight = scroll.child.height
  local oldFirst = rows[1].recipe
  scroll:SetVerticalScroll(rows[1].height - 1)
  assert(visible()[1].recipe == oldFirst, "Keep a partially clipped first row")
  scroll:SetVerticalScroll(rows[1].height)
  assert(visible()[1].recipe ~= oldFirst, "Advance at the exact row boundary")
  scroll:SetVerticalScroll(scroll:GetVerticalScrollRange())
  rows = visible()
  assert(rows[#rows].height - rows[#rows].points.TOPLEFT[3] == narrowHeight, "Reach the last craft")
  local delayed = rows[#rows].itemID
  loaded[delayed] = true
  itemFrame:Fire("OnEvent", "GET_ITEM_INFO_RECEIVED", delayed, true)
  module.searchBox:SetText("noSuchCraftOrMaterial")
  module.searchBox:Fire("OnTextChanged")
  assert(scroll.scroll == 0 and scroll:GetVerticalScrollRange() == 0, "Clear the scroll range for no matches")
  beforeReads = reads
  table.remove(timers, 1)()
  assert(reads == beforeReads, "Ignore icons that scrolled out of view before the batch ran")
  module.searchBox:SetText("")
  module.searchBox:Fire("OnTextChanged")
  module:ToggleSort("profit")
  assert(scroll.scroll == 0 and measures == beforeMeasures, "Reuse cached heights after sorting and scrolling")
  scroll:SetSize(1400, 240)
  assert(scroll.child.height < narrowHeight and measures > beforeMeasures, "Reflow wrapped materials after widening")
  beforeMeasures = measures
  scroll:SetSize(1400, 192)
  visible()
  assert(measures == beforeMeasures, "Height-only resizing must not measure text again")
  scroll:SetVerticalScroll(scroll:GetVerticalScrollRange())
  module:ToggleHerbs()
  local function checkMarket(descending)
    module.saleHeader:Fire("OnClick")
    local previous, missing, seen = nil, nil, {}
    for offset = 0, scroll.child.height - 1, scroll:GetHeight() do
      scroll:SetVerticalScroll(math.min(offset, scroll:GetVerticalScrollRange()))
      for _, row in ipairs(visible()) do
        local id = row.favoriteID
        if not seen[id] then
          seen[id] = true
          local price = module.herbPrices[id]
          if price then
            assert(not missing and (not previous or (descending and previous >= price) or
              (not descending and previous <= price)), "Sort all known prices before missing prices")
            previous = price
          else
            assert(row.sale.text == "—", "Missing prices are not zero")
            missing = id
          end
        end
      end
    end
    assert(previous and missing, "Exercise priced and unpriced herbs")
    return missing
  end
  checkMarket(true)
  local missing = checkMarket(false)
  scroll:SetVerticalScroll(0)
  module.favoritesCheck:SetChecked(true)
  module.favoritesCheck:Fire("OnClick")
  module:SetFavorite("herbs", missing)
  rows = visible()
  assert(rows[1].favoriteID == missing and rows[1].sale.text == "—", "Favorites precede market sort")
  rows[1].favorite:Fire("OnClick")
  assert(visible()[1].favoriteID ~= missing, "A reused star removes the displayed favorite")
  assert(#module.rows <= 11 and counts["Alchemy.CreateRow"] == #module.rows, "Bound the pool across views")
  module:ToggleHerbs()
  assert(quotes == beforeQuotes, "Sorting, favorites, scrolling, resizing and view switches reuse prices")
  addonTable.Perf = nil
  local function checkCraft(spellID, cost, profit, name)
    local craft = module.economics[spellID]
    assert(craft and craft.totalCost == cost and craft.profitPerCraft == profit, name)
  end
  checkCraft(1250790, 2000, 2750, "Greater Mageblood Elixir uses two Blindweed and one Arthas' Tears")
  checkCraft(1250784, 2600, 1200, "Elixir of Greater Fortitude uses three Sungrass")
  checkCraft(11453, 1150, 750, "Magic Resistance Potion uses Khadgar's Whisker and Purple Lotus")
  checkCraft(17551, 1840, 1010, "Skill 250 Stonescale Oil sells two oils per craft")
  local flask = module.economics[17637]
  local cost = 20 * 7720 + 6 * 1502 + 162500 + 500
  assert(flask.totalCost == cost, "Use auction Black Lotus and vendor Crystal Vial in the same flask")
  assert(flask.profitPerCraft == 475000 - cost, "Deduct ingredients and the auction cut")
  assert(module.economics[25146].profitPerCraft == 420, "One transmute sells three Elemental Fire")

  assert(module.herbPrices[13468] == 162500 and module.herbSources[13468] == "Auctionator",
    "Use cheaper auction prices for herbs")
  auctions[13468] = 600000
  module:RefreshPrices()
  assert(module.herbPrices[13468] == 500000 and module.economics[17637].totalCost == cost - 162500 + 500000,
    "Cap Black Lotus for both herbs and crafts even without Auctionator vendor data")
  auctions[13468] = nil
  module:RefreshPrices()
  flask = module.economics[17637]
  assert(flask.totalCost == cost - 162500 + 500000 and flask.profitPerCraft < 0,
    "Use the vendor price after losing the auction quote")
  assert(module.herbPrices[13468] == 500000 and module.herbSources[13468] == "Vendor",
    "Identify confirmed vendor prices for herbs without an auction quote")

  auctions[13463] = nil
  auctions[7068] = nil
  module:RefreshPrices()
  flask = module.economics[17637]
  assert(not flask.totalCost and not flask.profitPerCraft and flask.salePrice == 500000,
    "An unpriced reagent must not count as free")
  local transmute = module.economics[25146]
  assert(transmute.totalCost == 3000 and not transmute.profitPerCraft,
    "Keep the known cost when the output has no sale price")

  Auctionator = nil
  module:RefreshPrices()
  assert(not module.economics[17637] and not module.herbPrices[13465], "Clear stale prices without Auctionator")
  assert(module.herbPrices[13468] == 500000, "Keep confirmed vendor prices when Auctionator is unavailable")

  local beforeHidden = quotes
  module.db.profile = {
    showPanel = false, panelScale = 0.8, panelSize = {width = 980, height = 440},
    position = {point = "TOPLEFT", relativePoint = "TOPLEFT", x = 14, y = -38},
  }
  module:OnProfileChanged()
  assert(quotes == beforeHidden, "Do not refresh prices for hidden profiles")
  assert(panel.hidden and not panel.points.CENTER and panel.points.TOPLEFT[2] == 14
    and panel.points.TOPLEFT[3] == -38 and panel.scale == 0.8 and panel.width == 980 and panel.height == 440,
    "Switching profiles while hidden must replace the previous position, scale and size")
  module.db.profile = {showPanel = false}
  module:OnProfileChanged()
  assert(not panel.points.TOPLEFT and panel.points.CENTER and panel.scale == 1,
    "Resetting the profile must clear the custom position and scale")
`;
if (lauxlib.luaL_dostring(state, to_luastring(script)) !== lua.LUA_OK) {
  throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
}
console.log("Alchemy profits pricing, panel and profile tests passed.");
