local _, addonTable = ...
local Addon = addonTable.Addon
local Catalog = addonTable.BiS.Catalog
local packs, GetCatalog = Catalog.packs, Catalog.GetCatalog
local DEFAULT_GUIDES = {DRUID = "druid-balance", PALADIN = "paladin-retribution"}

local Module = Addon:NewModule("BiS")
Module.displayName = "Best in Slot"
Module.description = "Browse pre-raid gear guides by class and specialization."

function Module:IsAvailable()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

function Module:OnEnable()
  if not self:IsAvailable() then return end
  local playerClass = select(2, UnitClass("player"))
  local key = Addon.db.char.bisGuide
  local saved = addonTable.BiSGuides[key]
  if not saved or saved.class ~= playerClass then
    key = DEFAULT_GUIDES[playerClass]
    if not key then
      for _, candidate in ipairs(packs) do
        if addonTable.BiSGuides[candidate].class == playerClass then key = candidate; break end
      end
    end
  end
  self.trackedCatalog = key and GetCatalog(key)
  if self.playerClass ~= playerClass or not self.browseCatalog then
    self.browseCatalog = self.trackedCatalog or GetCatalog(packs[1])
  end
  self.playerClass = playerClass
  self.active = true
  self.merchantOpen = MerchantFrame and MerchantFrame:IsShown()
  self.showBadges = self.trackedCatalog ~= nil
  if self.showBadges then
    self:EnableBagTags()
    self:EnableQuestTracking()
  end
  Addon:RegisterChatCommand("fffbis", function(input)
    if not input or not input:find("%S") then self:Open(); return end
    if not input:match("^%s*[Tt][Ee][Ss][Tt]%s*$") then self:OpenSearch(input); return end
    self.previewBadges = not self.previewBadges
    if self.previewBadges then
      self:EnableBagTags()
      Addon:Print("BIS test badges on: Mageweave Cloth, Gothic Shield of Strength, and Heart of Fire.")
    else
      self:ClearBagTags()
      if self.showBadges then self:EnableBagTags() else self:UnregisterEvent("ADDON_LOADED") end
      Addon:Print("BiS test tags off.")
    end
  end)
  self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", "RefreshEquipped")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfo")
  self:RegisterEvent("MERCHANT_SHOW", "OnMerchantChanged")
  self:RegisterEvent("MERCHANT_CLOSED", "OnMerchantChanged")
  self:RegisterEvent("BAG_UPDATE_DELAYED", "RefreshVendorGuards")
end

function Module:OnDisable()
  if not self.active then return end
  self.active, self.showBadges, self.previewBadges = nil, nil, nil
  self.merchantOpen = nil
  self.pendingQuestNotices = nil
  self:ClearLootNotices()
  Addon:UnregisterChatCommand("fffbis")
  self:ClearBagTags()
  self:ClearQuestTags()
  if self.window then self.window:Hide() end
  if self.details then self.details:Hide() end
end

function Module:TrackGuide(key, catalog)
  if catalog.pack.class ~= self.playerClass then return end
  Addon.db.char.bisGuide = key
  if self.trackedCatalog == catalog then return end
  self.trackedCatalog = catalog
  wipe(self.pendingQuestNotices)
  self:ClearLootNotices()
  self:RefreshBagTags()
  self:RefreshQuestTags()
end

function Module:OnItemInfo(_, id, success)
  if not success then return end
  if self.showBadges and self.trackedCatalog.items[id] then self:RefreshQuestItemInfo() end
  self:RefreshItemInfo(id)
end

Module.options = {
  type = "group",
  name = "Window",
  args = {
    open = {
      type = "execute",
      name = "Open Best in Slot",
      func = function() Module:Open() end,
    },
  },
}
