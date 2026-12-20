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
  ${loadModule("Pricing", "Economy")}
  ${loadModule("AlchemyCatalog")}
  ${loadModule("AlchemyProfits")}

  local auctions = {
    [13512] = 500000, [13463] = 7720, [13465] = 1502, [13468] = 162500, [8925] = 900,
    [7077] = 3000, [7068] = 1200,
  }
  local vendor = {[8925] = 500}
  Auctionator = {API = {v1 = {
    GetAuctionPriceByItemID = function(_, id) return auctions[id] end,
    GetVendorPriceByItemID = function(_, id) return vendor[id] end,
  }}}

  module:RefreshPrices()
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

  local panel = {points = {CENTER = true}}
  function panel:ClearAllPoints() self.points = {} end
  function panel:SetPoint(point, _, relative, x, y) self.points[point] = {relative, x, y} end
  function panel:SetScale(value) self.scale = value end
  function panel:SetSize(w, h) self.width, self.height = w, h end
  function panel:Hide() self.hidden = true end
  function module:IsEnabled() return true end
  module.panel = panel
  module.db = {profile = {
    showPanel = false, panelScale = 0.8, panelSize = {width = 980, height = 440},
    position = {point = "TOPLEFT", relativePoint = "TOPLEFT", x = 14, y = -38},
  }}
  module:OnProfileChanged()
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
console.log("Alchemy profits pricing and profile tests passed.");
