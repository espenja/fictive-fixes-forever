-- Mark guide items in bags and tooltips, and guard them while a vendor is open.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local Catalog = BiS.Catalog
local HasSuffix, MatchesItemRoll = Catalog.HasSuffix, Catalog.MatchesItemRoll
local CreateBadge, StyleItemBadge, SetBadgeShown = BiS.Widgets.CreateBadge, BiS.Widgets.StyleItemBadge, BiS.Widgets.SetBadgeShown

local TEST_BADGES = {
  [4338] = {},                         -- Mageweave Cloth
  [7537] = {suffix = " of Strength"},  -- Gothic Shield
  [7077] = {},                         -- Heart of Fire
}

local expandable = {}

function Module:OnRankModifierChanged(_, key)
  if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
  for tooltip, data in pairs(expandable) do
    if not tooltip:IsForbidden() and tooltip:IsShown() and tooltip:GetPrimaryTooltipData() == data then
      tooltip:Rebuild()
    end
  end
end

function Module:AttachTooltipBadges()
  if self.tooltipBadgesAttached then return end
  self.tooltipBadgesAttached = true
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    if not (self.showBadges or self.previewBadges) then return end
    if (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip)
      or tooltip:IsForbidden() or tooltip:GetPrimaryTooltipData() ~= data then return end
    expandable[tooltip] = nil
    if tooltip == GameTooltip then self.rankedTooltipData = nil end
    local id = data.id
    if issecretvalue and issecretvalue(id) then return end
    local name = tooltip:GetItem()
    if issecretvalue and issecretvalue(name) then return end
    local lines, earlier
    local expanded = IsShiftKeyDown()
    if self.showBadges then lines, earlier = Catalog.GetClassItemRanks(self.playerClass, id, name, expanded) end
    if lines then
      if tooltip == GameTooltip then self.rankedTooltipData = data end
      BiS.Widgets.AddRankHeader(tooltip)
      for _, line in ipairs(lines) do tooltip:AddLine(line, 1, 0.78, 0.36, true) end
      if earlier then
        expandable[tooltip] = data
        if not expanded then tooltip:AddLine("Hold Shift for pre-raid ranks", 0.68, 0.74, 0.81) end
      end
      tooltip:AddLine("Do not sell: keep this for a BiS guide for your class.", 1, 0.42, 0.35)
    elseif self.previewBadges and TEST_BADGES[id] then
      local badge = TEST_BADGES[id]
      if badge.suffix and not HasSuffix(name, badge.suffix) then return end
      BiS.Widgets.AddRankHeader(tooltip)
      tooltip:AddLine("TEST ONLY — Do not sell warning preview (not a guide item).", 1, 0.42, 0.35, true)
    end
  end)
end

local function SetBagTag(module, button, visible, protect, classToken, specs)
  local tag = module.bagTags[button]
  if visible then
    if not tag then
      tag = CreateBadge(button.widgetContainer or button)
      module.bagTags[button] = tag
    end
    StyleItemBadge(tag, button, classToken, specs, specs and specs.tier == "PRE" and 24 or 20, 12)
    if protect and not tag.vendorGuard then
      -- Consume clicks on our own frame without changing the secure bag button.
      local guard = CreateFrame("Button", nil, tag)
      guard:SetAllPoints(button)
      guard:SetMouseClickEnabled(true)
      guard:SetMouseMotionEnabled(false)
      guard:SetScript("OnMouseDown", function()
        Addon:Print("BIS vendor protection: Close the vendor window to use this item.")
      end)
      tag.vendorGuard = guard
    end
    if tag.vendorGuard then tag.vendorGuard:SetShown(protect == true) end
    SetBadgeShown(tag, true)
  elseif tag then
    SetBadgeShown(tag, false)
  end
end

local function MatchBagItem(module, id, link)
  local specs = module.showBadges and Catalog.GetClassItemSpecs(module.playerClass, id, link)
  if specs then return true, module.playerClass, specs end
  local previewBadge = module.previewBadges and TEST_BADGES[id]
  -- A random roll cannot be checked until the client supplies its item link.
  if not link and ((module.showBadges and specs == nil) or (previewBadge and previewBadge.suffix)) then
    module.pendingBagLinks = module.pendingBagLinks or {}
    module.pendingBagLinks[id] = true
  end
  if previewBadge and MatchesItemRoll(previewBadge, link) then return true end
  return false
end

local function MatchesLiveBagSlot(module, bagID, slot)
  local id = C_Container.GetContainerItemID(bagID, slot)
  if not id then return false end
  return MatchBagItem(module, id, C_Container.GetContainerItemLink(bagID, slot))
end

local function RefreshBlizzardBag(module, bag)
  if not (module.showBadges or module.previewBadges) or not bag:IsShown() then return end
  for _, button in bag:EnumerateValidItems() do
    local matches, classToken, specs = MatchesLiveBagSlot(module, button:GetBagID(), button:GetID())
    SetBagTag(module, button, matches, matches and module.merchantOpen, classToken, specs)
  end
end

local function AttachBlizzardBags(module)
  if not module.blizzardBags then
    local bags = {ContainerFrameCombinedBags, unpack(ContainerFrameContainer.ContainerFrames)}
    module.blizzardBags = bags
    for _, bag in ipairs(bags) do
      hooksecurefunc(bag, "UpdateItems", function(frame) RefreshBlizzardBag(module, frame) end)
    end
  end
  for _, bag in ipairs(module.blizzardBags) do RefreshBlizzardBag(module, bag) end
end

local function ConnectBaganator(module)
  local skins = Baganator and Baganator.API and Baganator.API.Skins
  if not (skins and skins.GetAllFrames and skins.RegisterListener) then return false end
  if not module.watchBaganatorItem then
    local watched = {}
    local function Update(button)
      if not (module.showBadges or module.previewBadges) then return end
      if module.merchantOpen and button.GetBagID then
        local bagID, slot = button:GetBagID(), button:GetID()
        if bagID and bagID >= 0 and bagID <= NUM_TOTAL_EQUIPPED_BAG_SLOTS and slot > 0 then
          local matches, classToken, specs = MatchesLiveBagSlot(module, bagID, slot)
          SetBagTag(module, button, matches, matches, classToken, specs)
          return
        end
      end
      local info = button.BGR
      local matches, classToken, specs
      if info then matches, classToken, specs = MatchBagItem(module, info.itemID, info.itemLink) end
      SetBagTag(module, button, matches, false, classToken, specs)
    end
    local function Watch(details)
      if not (module.showBadges or module.previewBadges) then return end
      local button = details.region
      if details.regionType ~= "ItemButton" or not button.SetItemDetails then return end
      if not watched[button] then
        watched[button] = true
        -- Corner widgets compete with item level; update the centered overlay separately.
        hooksecurefunc(button, "SetItemDetails", Update)
      end
      Update(button)
    end
    module.watchBaganatorItem = Watch
    skins.RegisterListener(Watch)
  end
  for _, details in ipairs(skins.GetAllFrames()) do module.watchBaganatorItem(details) end
  return true
end

function Module:OnBagAddonLoaded(_, name)
  if name == "Baganator" and ConnectBaganator(self) then self:UnregisterEvent("ADDON_LOADED") end
end

function Module:ClearBagTags()
  if self.pendingBagLinks then wipe(self.pendingBagLinks) end
  if self.bagTags then for _, tag in pairs(self.bagTags) do SetBadgeShown(tag, false) end end
end

function Module:EnableBagTags()
  self.bagTags = self.bagTags or {}
  self:AttachTooltipBadges()
  AttachBlizzardBags(self)
  if not ConnectBaganator(self) then self:RegisterEvent("ADDON_LOADED", "OnBagAddonLoaded") end
end

function Module:RefreshBagTags()
  self:ClearBagTags()
  AttachBlizzardBags(self)
  ConnectBaganator(self)
end

function Module:RefreshVendorGuards()
  if not (self.merchantOpen and (self.showBadges or self.previewBadges)) then return end
  AttachBlizzardBags(self)
  ConnectBaganator(self)
end

function Module:OnMerchantChanged(event)
  self.merchantOpen = event == "MERCHANT_SHOW"
  if self.merchantOpen then
    self:RefreshVendorGuards()
  elseif self.bagTags then
    for _, tag in pairs(self.bagTags) do
      if tag.vendorGuard then tag.vendorGuard:Hide() end
    end
  end
end
