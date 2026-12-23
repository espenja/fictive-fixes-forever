-- Compare Auctionator's vendor and auction prices for the same tooltip and stack.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("TooltipPriceDifference")
Module.displayName = "Tooltip price difference"
Module.description = "Show the auction price minus the vendor price below Auctionator's Auction line."
Module.options = {
  type = "group",
  name = "Details",
  args = {
    description = {
      type = "description",
      name = "Requires Auctionator and its Auction tooltip option. Uses the same prices and stack size as Auctionator. Green means auctioning pays more; red means vendoring pays more. Auction cuts, deposits, and the chance of selling are not included.",
    },
  },
}

function Module:OnEnable()
  self.vendorPrices = self.vendorPrices or setmetatable({}, {__mode = "k"})
  if not self:HookAuctionator() then
    self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
    if not Auctionator then
      Addon:Print("Tooltip price difference is inactive: enable Auctionator to use it.")
    end
  end
end

function Module:OnDisable()
  wipe(self.vendorPrices)
end

function Module:OnAddonLoaded(_, name)
  if name == "Auctionator" and self:HookAuctionator() then
    self:UnregisterEvent("ADDON_LOADED")
  end
end

local function SupportsPriceTips(tooltip, config, utilities)
  return tooltip and type(tooltip.AddVendorTip) == "function" and type(tooltip.AddAuctionTip) == "function"
    and config and type(config.Get) == "function" and config.Options and config.Options.AUCTION_TOOLTIPS
    and utilities and type(utilities.CreatePaddedMoneyString) == "function"
end

function Module:HookAuctionator()
  if self.hooked then return true end
  if not Auctionator then return false end

  local tooltip = Auctionator.Tooltip
  if not SupportsPriceTips(tooltip, Auctionator.Config, Auctionator.Utilities) then
    Addon:Print("Tooltip price difference is inactive: this Auctionator version is not supported.")
    return false
  end

  -- Auctionator passes already-scaled vendor and auction prices in consecutive calls.
  hooksecurefunc(tooltip, "AddVendorTip", function(frame, price, countString)
    if not self:IsEnabled() then return end
    local vendor = self.vendorPrices[frame]
    if not vendor then
      vendor = {}
      self.vendorPrices[frame] = vendor
    end
    vendor.price, vendor.countString = price, countString
  end)
  hooksecurefunc(tooltip, "AddAuctionTip", function(...)
    self:OnAuctionTip(...)
  end)
  self.hooked = true
  return true
end

local function FormatDifference(difference)
  local prefix = "|cffffff00"
  if difference > 0 then
    prefix = "|cff00ff00+"
  elseif difference < 0 then
    prefix = "|cffff0000-"
  end
  return prefix .. Auctionator.Utilities.CreatePaddedMoneyString(math.abs(difference)) .. "|r"
end

function Module:OnAuctionTip(tooltip, auctionPrice, countString, cannotAuction)
  if not self:IsEnabled() then return end
  local vendor = self.vendorPrices[tooltip]
  if not vendor then return end

  -- Reuse the frame's record, but consume its price even if this comparison fails.
  local vendorPrice, vendorCount = vendor.price, vendor.countString
  vendor.price, vendor.countString = nil, nil
  if cannotAuction or vendorCount ~= countString
      or type(vendorPrice) ~= "number" or vendorPrice <= 0
      or type(auctionPrice) ~= "number" or auctionPrice < 0 then
    return
  end
  if not Auctionator.Config.Get(Auctionator.Config.Options.AUCTION_TOOLTIPS) then
    return
  end

  local difference = math.floor(auctionPrice) - math.floor(vendorPrice)
  tooltip:AddDoubleLine("Auction - vendor" .. countString, FormatDifference(difference))
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("TooltipPriceDifference") end
