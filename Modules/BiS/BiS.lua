-- Choose the tracked guide and manage BiS events, commands and badge settings.
local _, addonTable = ...
local Addon = addonTable.Addon
local Catalog = addonTable.BiS.Catalog
local packs, GetCatalog = Catalog.packs, Catalog.GetCatalog
local DEFAULT_GUIDES = {DRUID = "druid-balance", PALADIN = "paladin-retribution"}
local PROFILE_EVENTS = {"OnProfileChanged", "OnProfileCopied", "OnProfileReset"}
local EVENTS = {
  PLAYER_EQUIPMENT_CHANGED = "OnEquipmentChanged",
  PLAYER_LOGIN = "RefreshCharacterRanks",
  PLAYER_TALENT_UPDATE = "RefreshCharacterRanks",
  ACTIVE_TALENT_GROUP_CHANGED = "RefreshCharacterRanks",
  PLAYER_REGEN_ENABLED = "RefreshCharacterRanks",
  GET_ITEM_INFO_RECEIVED = "OnItemInfo",
  MERCHANT_SHOW = "OnMerchantChanged",
  MERCHANT_CLOSED = "OnMerchantChanged",
  MODIFIER_STATE_CHANGED = "OnRankModifierChanged",
  BAG_UPDATE_DELAYED = "OnBagsChanged",
  BANKFRAME_CLOSED = "OnBagsChanged",
}

local Module = Addon:NewModule("BiS")
Module.displayName = "Best in Slot"
Module.description = "Browse gear guides, inspect drops and track upgrades for your class."

function Module:IsAvailable()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

function Module:RefreshBadgeStyles()
  if self.showBadges or self.previewBadges then self:RefreshBagTags() end
  if self.showBadges then self:RefreshQuestTags() end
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
  for _, event in ipairs(PROFILE_EVENTS) do
    Addon.db.RegisterCallback(self, event, "RefreshBadgeStyles")
  end
  self.merchantOpen = MerchantFrame and MerchantFrame:IsShown()
  self.showBadges = self.trackedCatalog ~= nil
  if self.showBadges then
    self:EnableBagTags()
    self:EnableQuestTracking()
  end
  self:EnableAlerts()
  self:EnableQuickSearch()
  self:EnableJournal()
  self:RefreshCharacterRanks()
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
  for event, handler in pairs(EVENTS) do self:RegisterEvent(event, handler) end
end

function Module:OnDisable()
  if not self.active then return end
  for _, event in ipairs(PROFILE_EVENTS) do Addon.db.UnregisterCallback(self, event) end
  self.active, self.showBadges, self.previewBadges = nil, nil, nil
  self.merchantOpen = nil
  for event in pairs(EVENTS) do self:UnregisterEvent(event) end
  self:UnregisterEvent("ADDON_LOADED")
  self:DisableAlerts()
  self:DisableQuickSearch()
  self:DisableJournal()
  self:ClearCharacterRanks()
  self.ownedItems = nil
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
  self:RefreshCharacterRanks()
end

function Module:OnItemInfo(_, id, success)
  if not success then return end
  self:RefreshAlertItemInfo(id)
  if self.pendingBagLinks and self.pendingBagLinks[id] then self:RefreshBagTags() end
  if self.showBadges and Catalog.MatchClassItem(self.playerClass, id) ~= false then self:RefreshQuestItemInfo() end
  self:RefreshItemInfo(id)
end

Module.options = {
  type = "group",
  name = "Window and item badges",
  args = {
    open = {
      type = "execute",
      name = "Open Best in Slot",
      order = 1,
      func = function() Module:Open() end,
    },
    tooltipMode = {
      type = "select", name = "Tooltip rankings", order = 1.5,
      desc = "Choose which ranks to show for each spec. Hold Shift to see all tiers. The PRE summary shows the best listed pre-raid position.",
      values = {current = "Current tier only", summary = "Current tier + PRE summary", all = "All tiers"},
      sorting = {"current", "summary", "all"},
      get = function() return Addon.db.profile.bisTooltipMode or "summary" end,
      set = function(_, value) Addon.db.profile.bisTooltipMode = value end,
    },
    badgeStyle = {
      type = "select",
      name = "Item icon badge style",
      desc = "Choose where T1 (raid guides) or PRE (pre-raid only) appears on bag and quest reward icons.",
      order = 2,
      values = {center = "Center", topLeft = "Upper-left", bottomLeft = "Lower-left"},
      sorting = {"center", "topLeft", "bottomLeft"},
      get = function() return Addon.db.profile.bisBadgeStyle or "center" end,
      set = function(_, value)
        Addon.db.profile.bisBadgeStyle = value
        Module:RefreshBadgeStyles()
      end,
    },
    specIconPlacement = {
      type = "select",
      name = "Spec icon placement",
      desc = "Choose the corner for matching druid spec icons. Lower-corner layouts hide the Druid class icon to avoid overlap.",
      order = 3,
      values = {topLeft = "Upper-left", topRight = "Upper-right", bottomLeft = "Lower-left", bottomRight = "Lower-right"},
      sorting = {"topLeft", "topRight", "bottomLeft", "bottomRight"},
      get = function() return Addon.db.profile.bisSpecIconPlacement or "topRight" end,
      set = function(_, value)
        Addon.db.profile.bisSpecIconPlacement = value
        Module:RefreshBadgeStyles()
      end,
    },
    specIconSize = {
      type = "range",
      name = "Spec icon size",
      desc = "Size in pixels. Multiple spec icons shrink to fit one row.",
      order = 4,
      min = 6,
      max = 14,
      step = 1,
      get = function() return Addon.db.profile.bisSpecIconSize or 10 end,
      set = function(_, value)
        Addon.db.profile.bisSpecIconSize = value
        Module:RefreshBadgeStyles()
      end,
    },
  },
}
