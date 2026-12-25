-- Price bag contents and current session totals without changing historical quotes.
local _, addonTable = ...
local H, P, Resources = addonTable.Harvest, addonTable.Pricing, addonTable.Resources

H.IsHerb = Resources.IsHerb

function H.Price(id)
  local price = P.Quote(id)
  return price
end

local function VendorOnly(link, quality, class, bind)
  if quality == 0 or class == 12 or (bind and bind ~= 0 and bind ~= 2 and bind ~= 3) then return true end
  return link and C_Item.IsItemBindToAccountUntilEquip and C_Item.IsItemBindToAccountUntilEquip(link)
end

local function LootPrice(id, link)
  local _, baseLink, quality, _, _, _, _, _, _, _, vendor, class, _, bind = C_Item.GetItemInfo(id)
  local variant
  if link and (class == 2 or class == 4) then variant = link end
  if not quality then return false end
  if VendorOnly(link or baseLink, quality, class, bind) then return vendor or false end
  local price = P.Quote(id, variant)
  if price then return price, nil, variant end
  if vendor and vendor > 0 then return vendor, true, variant end
  return false, nil, variant
end

H.LootPrice = LootPrice

-- A missing price is false, so each item needs at most one lookup per refresh.
local function UnitPrice(prices, id, quote)
  if prices[id] == nil then prices[id] = quote(id) end
  return prices[id]
end

local titles = {
  herbs = "Herbs in bags", mining = "Minerals in bags", both = "Materials in bags",
  all = "All loot  ·  Gathering materials in bags",
}

function H.DisplayBagResources(frame, module)
  local counts, prices = module.bagCounts, module.prices
  local debug = addonTable.ValueDebug
  local rows = {}
  frame.title:SetText("Harvest  ·  " .. titles[module.mode or "herbs"])
  for id, count in pairs(counts) do
    if count < 0 then
      debug.Add(rows, id, nil, -count, nil, "Loading")
    elseif prices[id] ~= nil then
      local herb = Resources.Matches(id, "herbs")
      local mineral = Resources.Matches(id, "mining")
      debug.Add(rows, id, nil, count, prices[id], nil, module.bagAuction[id], module.bagBuy[id],
        debug.ResourceCategory(herb, mineral))
    end
  end
  if module.bagBinding then
    for id, count in pairs(module.bagBinding) do
      debug.Add(rows, id, nil, count, nil, "Binding unknown")
    end
  end
  debug.Display(frame, rows, "Live bags 0–" .. P.LastBag() .. "  ·  Market by ID  ·  " .. module.bagStamp)
end

local function CountStack(module, item)
  if item.isBound then return end
  local id, counts = item.itemID, module.bagCounts
  if item.isBound == nil then
    module.bagBinding = module.bagBinding or {}
    counts = module.bagBinding
  end
  counts[id] = (counts[id] or 0) + item.stackCount
end

local function TradeableResource(id, mode)
  local matches = Resources.Matches(id, mode)
  if not matches then return matches end
  local _, link, quality, _, _, _, _, _, _, _, _, class, _, bind = C_Item.GetItemInfo(id)
  if not quality then return nil end
  return not VendorOnly(link, quality, class, bind)
end

local function PriceBagResources(module, counts, prices, mode)
  module.bagAuction = wipe(module.bagAuction or {})
  module.bagBuy = wipe(module.bagBuy or {})
  module.bagStamp = date("%H:%M:%S")
  local value, incomplete = 0, false
  for id, count in pairs(counts) do
    -- A price event can revisit a pending stack without a new bag scan.
    if count < 0 then count = -count; counts[id] = count end
    local matches = TradeableResource(id, mode)
    if matches == nil then
      -- A negative count preserves the pending quantity for the breakdown until item data arrives.
      counts[id] = -count
      incomplete = true
      C_Item.RequestLoadItemDataByID(id)
    elseif matches then
      local price, raw, buy = P.Quote(id)
      prices[id], module.bagAuction[id], module.bagBuy[id] = price, raw, buy
      if price then value = value + price * count else incomplete = true end
    else
      counts[id] = nil
    end
  end
  if module.bagBinding then
    for id in pairs(module.bagBinding) do
      if TradeableResource(id, mode) == false then module.bagBinding[id] = nil
      else incomplete = true end
    end
  end
  return value, incomplete
end

-- Read the client's own family bits from unprocessed, single-profession materials.
local function Family(module, id)
  local getFamily = C_Item.GetItemFamily or GetItemFamily
  -- Older clients only have a confirmed herb bag mask.
  if not getFamily then return id == 2447 and 32 or 0 end
  local mask = getFamily(id)
  if mask and mask ~= 0 then
    if module.pendingBagFamily then module.pendingBagFamily[id] = nil end
    return mask
  end
  module.pendingBagFamily = module.pendingBagFamily or {}
  if not module.pendingBagFamily[id] then
    module.pendingBagFamily[id] = true
    C_Item.RequestLoadItemDataByID(id)
  end
  return 0
end

local function Accepts(family, mask)
  return mask ~= 0 and (family == mask or bit.band(family, mask) ~= 0)
end

local function FreeSlots(module, mode)
  local free, herbs, minerals = 0
  for bag = 0, P.LastBag() do
    local slots, family = C_Container.GetContainerNumFreeSlots(bag)
    if family == 0 then
      free = free + slots
    elseif family and slots > 0 and mode ~= "all" then
      herbs = herbs or (mode ~= "mining" and Family(module, 2447) or 0)
      minerals = minerals or (mode ~= "herbs" and Family(module, 2770) or 0)
      if Accepts(family, herbs) or Accepts(family, minerals) then free = free + slots end
    end
  end
  return free
end

function H.SessionValue(module, prices)
  local quote = module.mode == "all" and LootPrice or H.Price
  local value, missing = module.cash, false
  for id, count in pairs(module.counts) do
    local price
    if type(id) == "string" then
      price = LootPrice(tonumber(id:match("^item:(%d+)")), id)
      if prices then prices[id] = price end
    elseif prices then
      price = UnitPrice(prices, id, quote)
    else
      price = quote(id)
    end
    if price then value = value + count * price else missing = true end
  end
  return value, missing
end

-- Pickups already have a quote. Keep the displayed price until the next market refresh.
function H.AddPickupValue(module, entry)
  local price = entry.price
  if entry.id ~= 0 then
    local key = entry.variant or entry.id
    if module.prices[key] == nil then module.prices[key] = price or false end
    price = module.prices[key]
  end
  if price then module.value = module.value + entry.count * price else module.missing = true end
end

function H.RefreshValues(module, compact, pricesOnly)
  local prices = module.prices or {}
  wipe(prices)
  module.prices = prices
  local mode = module.mode or "herbs"
  local all = mode == "all"
  local bags, unknown = 0, false
  local counts = module.bagCounts
  local debugFrame = module.panel.valueDebug
  if debugFrame and not debugFrame:IsShown() then debugFrame = nil end
  local showBags = debugFrame or (not all and not compact)
  if not pricesOnly then module.freeSlots = FreeSlots(module, mode) end
  if showBags then
    if not pricesOnly or module.bagValue == nil then
      counts = wipe(counts or {})
      module.bagCounts = counts
      if module.bagBinding then wipe(module.bagBinding) end
      local perf = addonTable.Perf
      local start = perf and perf:Start()
      P.ScanBags(CountStack, module)
      if perf then perf:Finish("Harvest bag scans", start) end
    end
    bags, unknown = PriceBagResources(module, counts, prices, mode)
    if debugFrame then H.DisplayBagResources(debugFrame, module) end
    if all then
      wipe(prices)
      unknown = false
    end
  elseif counts then
    -- Old pending stacks must not trigger item-info refreshes in compact or All loot mode.
    wipe(counts)
    if module.bagBinding then wipe(module.bagBinding) end
  end

  module.bagValue, module.bagMissing = showBags and bags or nil, unknown
  module.value, module.missing = H.SessionValue(module, prices)
  return bags, unknown, module.freeSlots
end
