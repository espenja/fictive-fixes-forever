const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const file = path.join(__dirname, "..", "Modules", "Economy", "MerchantPrices.lua");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
const script = `
  local addonTable = {Pricing = {}}
  assert(load(${JSON.stringify(fs.readFileSync(file, "utf8"))}, "@MerchantPrices.lua"))("FictiveFixesForever", addonTable)
  function wipe(t) for key in pairs(t) do t[key] = nil end end
  local function Character(char)
    local events = {}
    local addon = {db = {char = char}}
    function addon:RegisterEvent(event, handler) events[event] = handler end
    function addon:UnregisterEvent(event) events[event] = nil end
    addonTable.Pricing.InitializeMerchants(addon)
    return function(event, ...)
      if events[event] then events[event](event, ...) end
    end
  end

  local rows, classes, binds, loading = {}, {}, {}, {}
  function GetMerchantNumItems() return #rows end
  function GetMerchantItemID(index) return rows[index].id end
  function GetMerchantItemCostInfo(index) return rows[index].costs or 0 end
  C_MerchantFrame = {GetItemInfo = function(index) return rows[index] end}
  C_Item = {GetItemInfo = function(id)
    if loading[id] then return end
    return "Item", nil, 1, nil, nil, nil, nil, nil, nil, nil, 7, classes[id] or 7, 0, binds[id] or 0
  end}
  local function Offer(id, changes)
    local row = {id = id, price = 2500, stackCount = 5, numAvailable = -1,
      isPurchasable = true, isUsable = true, hasExtendedCost = false}
    for k, v in pairs(changes or {}) do row[k] = v end
    return row
  end

  local char = {merchantPrices = {[99] = 200, [8925] = 700}}
  local fire = Character(char)
  local prices = char.merchantPrices
  rows = {Offer(8925), Offer(8925, {price = 3000}), Offer(8925, {price = 10, numAvailable = 1})}
  fire("MERCHANT_SHOW")
  assert(prices[8925] == 500 and prices[99] == 200, "Learn the best unlimited unit price without losing unrelated quotes")
  rows = {Offer(8925, {price = 3001})}
  fire("MERCHANT_UPDATE")
  assert(prices[8925] == 601, "Replace a stale discount and round a partial copper up")
  rows[1].numAvailable = 2
  fire("MERCHANT_UPDATE")
  assert(not prices[8925], "Withdraw the old ceiling when stock becomes limited")

  rows = {}
  for i, changes in ipairs({
    {numAvailable = 0}, {numAvailable = 5}, {isPurchasable = false}, {isUsable = false},
    {hasExtendedCost = true}, {costs = 1}, {currencyID = 10}, {spellID = 22}, {isQuestStartItem = true},
    {price = 0}, {price = -1}, {price = 1.5}, {stackCount = 0}, {stackCount = -2}, {stackCount = 2.5},
    {id = 0}, {id = -1}, {id = 5.5}, {id = "10"},
  }) do rows[i] = Offer(i, changes) end
  for i, bind in ipairs({1, 4, 7, 8}) do
    binds[30 + i] = bind
    rows[#rows + 1] = Offer(30 + i)
  end
  classes[40], classes[41], classes[42] = 2, 4, 9
  for id = 40, 42 do rows[#rows + 1] = Offer(id) end
  fire("MERCHANT_UPDATE")
  for id in pairs(prices) do assert(id == 99, "Rejected offer set a ceiling for " .. id) end

  rows = {Offer(50), Offer(51), Offer(52)}
  loading[50], loading[51], loading[52] = true, true, true
  fire("MERCHANT_UPDATE")
  assert(not prices[50] and not prices[51] and not prices[52], "Wait for class and binding data")
  rows[2].hasExtendedCost = true
  fire("MERCHANT_UPDATE")
  loading = {}
  fire("GET_ITEM_INFO_RECEIVED", 50, true)
  fire("GET_ITEM_INFO_RECEIVED", 51, true)
  fire("MERCHANT_CLOSED")
  fire("GET_ITEM_INFO_RECEIVED", 52, true)
  assert(prices[50] == 500 and not prices[51] and not prices[52], "Only accept item data for current offers")

  GetItemInfo, C_Item, C_MerchantFrame = C_Item.GetItemInfo, nil, nil
  function GetMerchantItemInfo(index)
    local r = rows[index]
    return "Item", nil, r.price, r.stackCount, r.numAvailable, r.isPurchasable, r.isUsable, r.hasExtendedCost
  end
  local other = {}
  local visit = Character(other)
  classes[50] = 5
  rows = {Offer(50, {price = 2000}), Offer(51, {hasExtendedCost = true}), Offer(52, {numAvailable = 1})}
  visit("MERCHANT_SHOW")
  assert(other.merchantPrices[50] == 400 and not other.merchantPrices[51] and not other.merchantPrices[52],
    "Read Classic reagent bundles and reject extended costs and limited stock")
  assert(prices[50] == 500 and not other.merchantPrices[99], "Keep character discounts separate")
`;
if (lauxlib.luaL_dostring(state, to_luastring(script)) !== lua.LUA_OK) {
  throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
}
console.log("Merchant price discovery tests passed.");
