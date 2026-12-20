-- Market estimates are replacement costs, not guaranteed sale proceeds.
local addonName, addonTable = ...
local P = {}
addonTable.Pricing = P

local ceilings = {
  [13468] = 50 * 10000, -- Black Lotus, sold on Forever.
}

local function Copper(price)
  return type(price) == "number" and price >= 1 and price < math.huge and math.floor(price) or false
end

local function Lower(a, b)
  if not a then return b end
  if not b then return a end
  return math.min(a, b)
end

local function VendorBuy(id)
  local db = addonTable.Addon.db
  local learned = db and db.char and db.char.merchantPrices
  return Lower(ceilings[id], learned and learned[id]) or false
end

local function Raw(api, id, link)
  if not api then return false end
  if link then
    return Copper(api.GetAuctionPriceByItemLink and api.GetAuctionPriceByItemLink(addonName, link))
  end
  return Copper(api.GetAuctionPriceByItemID and api.GetAuctionPriceByItemID(addonName, id))
end

local function Market(auction, buy)
  if buy and (not auction or buy <= auction) then return buy, "Vendor" end
  if auction then return auction, "Auctionator" end
  return false, "Missing"
end

-- Links are for distinct variants only. A material ceiling must not cap a different variant.
function P.Quote(id, link)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  local auction = Raw(api, id, link)
  local buy = not link and VendorBuy(id)
  local price, source = Market(auction, buy)
  return price, auction, buy, source
end

-- Auctionator's vendor list is a shopping hint, not evidence of unlimited stock.
-- Keep it out of inventory valuations and keep raw sale quotes separate from costs.
function P.CraftLookup(api)
  local auctions, materials, sources = {}, {}, {}
  local function Auction(id)
    if auctions[id] == nil then auctions[id] = Raw(api, id) end
    return auctions[id] or nil
  end
  local function Current(id)
    local price, source = Market(Auction(id), VendorBuy(id))
    return price or nil, source
  end
  local function Material(id)
    if materials[id] == nil then
      local buy = VendorBuy(id)
      if api and api.GetVendorPriceByItemID then
        buy = Lower(buy, Copper(api.GetVendorPriceByItemID(addonName, id)))
      end
      materials[id], sources[id] = Market(Auction(id), buy)
    end
    if materials[id] then return materials[id], sources[id] end
  end
  return Current, Material, Auction
end
