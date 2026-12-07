local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local HasSuffix, MatchesItemRoll = BiS.Catalog.HasSuffix, BiS.Catalog.MatchesItemRoll
local CreateBadge = BiS.Widgets.CreateBadge

local TEST_BADGES = {
  [4338] = {},                         -- Mageweave Cloth
  [7537] = {suffix = " of Strength"},  -- Gothic Shield
  [7077] = {},                         -- Heart of Fire
}

local function GetBadge(module, id)
  return (module.showBadges and module.trackedCatalog.items[id]) or (module.previewBadges and TEST_BADGES[id])
end

function Module:AttachTooltipBadges()
  if self.tooltipBadgesAttached then return end
  self.tooltipBadgesAttached = true
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    if (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip)
      or tooltip:IsForbidden() or tooltip:GetPrimaryTooltipData() ~= data then return end
    local id = data.id
    if issecretvalue and issecretvalue(id) then return end
    local badge = GetBadge(self, id)
    if not badge then return end
    if badge.suffix then
      local name = tooltip:GetItem()
      if (issecretvalue and issecretvalue(name)) or not HasSuffix(name, badge.suffix) then return end
    end
    if badge.guides then
      tooltip:AddLine(badge.slot .. " · " .. badge.guides, 1, 0.78, 0.36, true)
      tooltip:AddLine("Do not sell: keep this for " .. self.trackedCatalog.name .. ".", 1, 0.42, 0.35)
    else
      tooltip:AddLine("TEST ONLY — Do not sell warning preview (not a guide item).", 1, 0.42, 0.35, true)
    end
  end)
end

local function SetBagTag(module, button, visible, protect)
  local tag = module.bagTags[button]
  if visible then
    if not tag then
      tag = CreateBadge(button.widgetContainer or button)
      tag:SetPoint("CENTER", button, "CENTER")
      module.bagTags[button] = tag
    end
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
    tag:Show()
  elseif tag then
    tag:Hide()
  end
end

local function MatchesLiveBagSlot(module, bagID, slot)
  local badge = GetBadge(module, C_Container.GetContainerItemID(bagID, slot))
  return badge and (not badge.suffix or MatchesItemRoll(badge, C_Container.GetContainerItemLink(bagID, slot)))
end

local function RefreshBlizzardBag(module, bag)
  if not (module.showBadges or module.previewBadges) or not bag:IsShown() then return end
  for _, button in bag:EnumerateValidItems() do
    local matches = MatchesLiveBagSlot(module, button:GetBagID(), button:GetID())
    SetBagTag(module, button, matches, matches and module.merchantOpen)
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
          local matches = MatchesLiveBagSlot(module, bagID, slot)
          SetBagTag(module, button, matches, matches)
          return
        end
      end
      local info = button.BGR
      local badge = info and GetBadge(module, info.itemID)
      SetBagTag(module, button, badge and MatchesItemRoll(badge, info.itemLink))
    end
    local function Watch(details)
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
  if self.bagTags then for _, tag in pairs(self.bagTags) do tag:Hide() end end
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
