-- Price bag contents and current session totals without changing historical quotes.
local _, addonTable = ...
local H, P = addonTable.Harvest, addonTable.Pricing

local function IsHerb(id)
  local _, _, _, _, icon, class, subclass = C_Item.GetItemInfoInstant(id)
  if not class or not subclass then return nil, icon end
  return class == 7 and subclass == 9, icon
end

H.IsHerb = IsHerb

function H.Price(id)
  local price = P.Quote(id)
  return price
end

local function LootPrice(id, link)
  local _, _, quality, _, _, _, _, _, _, _, vendor, class, _, bind = C_Item.GetItemInfo(id)
  local variant
  if link and (class == 2 or class == 4) then variant = link end
  if not quality then return false end
  if bind == 1 or bind == 4 or quality == 0 or class == 12 then return vendor or false end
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

function H.DisplayBagHerbs(frame, module)
  local counts, prices = module.bagCounts, module.prices
  local rows = {}
  for id, count in pairs(counts) do
    if count < 0 then
      addonTable.ValueDebug.Add(rows, id, nil, -count, nil, "Loading")
    elseif prices[id] ~= nil then
      addonTable.ValueDebug.Add(rows, id, nil, count, prices[id], nil, module.bagAuction[id], module.bagBuy[id], "Herbs")
    end
  end
  addonTable.ValueDebug.Display(frame, rows, "Live bags 0–" .. P.LastBag() .. "  ·  Market by ID  ·  " .. module.bagStamp)
end

local function CountStack(counts, item)
  if item.isBound then return end
  local id = item.itemID
  counts[id] = (counts[id] or 0) + item.stackCount
end

local function PriceBagHerbs(module, counts, prices)
  module.bagAuction = wipe(module.bagAuction or {})
  module.bagBuy = wipe(module.bagBuy or {})
  module.bagStamp = date("%H:%M:%S")
  local value, incomplete = 0, false
  for id, count in pairs(counts) do
    local herb = IsHerb(id)
    if herb == nil then
      -- A negative count preserves the pending quantity for the breakdown until item data arrives.
      counts[id] = -count
      incomplete = true
      C_Item.RequestLoadItemDataByID(id)
    elseif herb then
      local price, raw, buy = P.Quote(id)
      prices[id], module.bagAuction[id], module.bagBuy[id] = price, raw, buy
      if price then value = value + price * count else incomplete = true end
    else
      counts[id] = nil
    end
  end
  return value, incomplete
end

function H.RefreshValues(module, compact)
  local prices = module.prices or {}
  wipe(prices)
  module.prices = prices
  local all = module.allLoot
  local quote = all and LootPrice or H.Price
  local bags, unknown, free = 0, false, 0
  local counts = module.bagCounts
  if counts then wipe(counts) end
  local debugFrame = module.panel.valueDebug
  if debugFrame and not debugFrame:IsShown() then debugFrame = nil end
  local showBags = debugFrame or (not all and not compact)
  if showBags and not counts then
    counts = {}
    module.bagCounts = counts
  end
  for bag = 0, P.LastBag() do
    local slots, family = C_Container.GetContainerNumFreeSlots(bag)
    if family == 0 or (not all and family == 32) then free = free + slots end
  end
  if showBags then
    P.ScanBags(CountStack, counts)
    bags, unknown = PriceBagHerbs(module, counts, prices)
    if debugFrame then H.DisplayBagHerbs(debugFrame, module) end
    if all then
      wipe(prices)
      unknown = false
    end
  end

  module.value, module.missing = module.cash, false
  for id, count in pairs(module.counts) do
    local price
    if type(id) == "string" then
      price = LootPrice(tonumber(id:match("^item:(%d+)")), id)
      prices[id] = price
    else
      price = UnitPrice(prices, id, quote)
    end
    if price then module.value = module.value + count * price else module.missing = true end
  end
  return bags, unknown, free
end
