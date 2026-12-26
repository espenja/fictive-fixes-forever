-- Learn what this character pays for unlimited supplies, not what a merchant pays us.
local _, addonTable = ...
local P = addonTable.Pricing

local function PositiveInteger(value)
  return type(value) == "number" and value > 0 and value % 1 == 0
end

local function Offer(index)
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local info = C_MerchantFrame.GetItemInfo(index)
    if not info or info.isQuestStartItem then return end
    return info.price, info.stackCount, info.numAvailable, info.isPurchasable, info.isUsable,
      info.hasExtendedCost, info.currencyID, info.spellID
  end
  return select(3, GetMerchantItemInfo(index))
end

local function UnitPrice(index)
  local price, quantity, stock, purchasable, usable, extended, currency, spell = Offer(index)
  if stock ~= -1 or not purchasable or not usable or extended ~= false or currency or spell then return end
  if not PositiveInteger(price) or not PositiveInteger(quantity) then return end
  if GetMerchantItemCostInfo and (GetMerchantItemCostInfo(index) or 0) > 0 then return end
  -- Round up so the ceiling never assumes a fraction of a copper can buy an item.
  return math.ceil(price / quantity)
end

local function IsMaterial(id)
  local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
  local name, _, _, _, _, _, _, _, _, _, _, class, _, bind = getInfo(id)
  if not name then return nil end
  -- Reagents and trade goods must not bind to the buyer or their account.
  return (class == 5 or class == 7) and bind == 0
end

function P.InitializeMerchants(addon)
  local char = addon.db.char
  char.merchantPrices = char.merchantPrices or {}
  local prices, offers, pending = char.merchantPrices, {}, {}

  local function ItemLoaded(_, id, success)
    local price = pending[id]
    if not price then return end
    pending[id] = nil
    if success and IsMaterial(id) then prices[id] = price end
  end

  local function Scan()
    wipe(offers)
    wipe(pending)
    for index = 1, GetMerchantNumItems() do
      local id = GetMerchantItemID(index)
      if PositiveInteger(id) then
        local price = UnitPrice(index)
        -- A rejected row must not hide another valid offer for the same item.
        if price and (not offers[id] or price < offers[id]) then
          offers[id] = price
        elseif offers[id] == nil then
          offers[id] = false
        end
      end
    end
    -- Replace old quotes even when prices rise or stock becomes limited.
    for id, price in pairs(offers) do
      local material = price and IsMaterial(id)
      prices[id] = material and price or nil
      if material == nil then pending[id] = price end
    end
  end

  addon:RegisterEvent("MERCHANT_SHOW", function()
    addon:RegisterEvent("GET_ITEM_INFO_RECEIVED", ItemLoaded)
    addon:RegisterEvent("MERCHANT_UPDATE", Scan)
    Scan()
  end)
  addon:RegisterEvent("MERCHANT_CLOSED", function()
    addon:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
    addon:UnregisterEvent("MERCHANT_UPDATE")
    wipe(offers)
    wipe(pending)
  end)
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("Shared pricing and inventory") end
