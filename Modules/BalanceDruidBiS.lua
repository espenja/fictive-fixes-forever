local _, addonTable = ...
local Addon = addonTable.Addon
local Data = addonTable.BalanceDruidBiSData
local Module = Addon:NewModule("BalanceDruidBiS")
Module.displayName = "Balance Druid BiS"
Module.description = "Show Wowhead's WoW Forever pre-raid targets and alternatives by gear slot."

local ESCAPE_FRAME = "FictiveFixesForeverBalanceDruidBiSEscapeFrame"
local ITEM_URL = "https://www.wowhead.com/forever/item="
local RANK_COLOR = {BiS = "ffd064", Great = "8ee4ac", Good = "90c7ff", Option = "c4c8d1"}
local WINDOW_WIDTH, WINDOW_HEIGHT = 864, 600
local DETAIL_WIDTH, DETAIL_HEIGHT, DETAIL_GAP = 300, 382, 10
local CARD_HEIGHT, CARD_GAP = 68, 6
local COLOR = {
  border = {0.22, 0.28, 0.35}, canvas = {0.045, 0.06, 0.08}, panel = {0.065, 0.085, 0.11},
  badgeBorder = {0.92, 0.26, 0.28},
  card = {0.085, 0.11, 0.15}, hover = {0.38, 0.63, 0.86, 0.14}, selected = {0.14, 0.20, 0.26},
  accent = {1, 0.68, 0.36}, title = {0.94, 0.96, 0.98}, text = {0.81, 0.86, 0.91},
  muted = {0.68, 0.74, 0.81}, equipped = {0.56, 0.89, 0.69},
}
local INVENTORY_SLOTS = {
  Head = {"HeadSlot"}, Shoulders = {"ShoulderSlot"}, Back = {"BackSlot"}, Chest = {"ChestSlot"},
  Wrists = {"WristSlot"}, Hands = {"HandsSlot"}, Waist = {"WaistSlot"}, Legs = {"LegsSlot"},
  Feet = {"FeetSlot"}, Neck = {"NeckSlot"}, Rings = {"Finger0Slot", "Finger1Slot"},
  Trinkets = {"Trinket0Slot", "Trinket1Slot"}, ["1H Weapons"] = {"MainHandSlot"},
  ["2H Weapons"] = {"MainHandSlot"}, Offhands = {"SecondaryHandSlot"}, Idols = {"RangedSlot"},
}

table.insert(UISpecialFrames, ESCAPE_FRAME)

local function HasSuffix(name, suffix)
  return name and name:sub(-#suffix) == suffix
end

local function IsMagicRoll(name)
  return HasSuffix(name, " of Magic")
end

local function Matches(item, name)
  return not IsMagicRoll(item[2]) or IsMagicRoll(name)
end

local function LinkName(link)
  return link:match("|h%[(.-)%]|h")
end

function Module:IsAvailable()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

local TEST_BADGES = {
  [4338] = {},                         -- Mageweave Cloth
  [7537] = {suffix = " of Strength"},  -- Gothic Shield
  [7077] = {},                         -- Heart of Fire
}

local function GetBadge(module, id)
  return (module.showBadges and module.badges[id]) or (module.previewBadges and TEST_BADGES[id])
end

function Module:AttachTooltipBadges()
  if self.badges then return end
  local badges = {}
  for _, slot in ipairs(Data.slots) do
    for _, row in ipairs(slot.rows) do
      for _, item in ipairs(row[3]) do
        local rank = row[1]
        badges[item[1]] = {
          suffix = IsMagicRoll(item[2]) and " of Magic" or nil,
          text = ("Balance Druid pre-raid: %s (%s)"):format(rank, slot.label),
        }
      end
    end
  end
  self.badges = badges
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
    if badge.text then
      tooltip:AddLine(badge.text, 1, 0.78, 0.36)
      tooltip:AddLine("Do not sell: keep this for Balance Druid.", 1, 0.42, 0.35)
    else
      tooltip:AddLine("TEST ONLY — Do not sell warning preview (not a guide item).", 1, 0.42, 0.35, true)
    end
  end)
end

local function Paint(frame, color, layer)
  local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
  texture:SetAllPoints()
  texture:SetColorTexture(unpack(color))
  return texture
end

local function Panel(frame, color, border)
  Paint(frame, border or COLOR.border)
  local surface = Paint(frame, color, "BORDER")
  surface:ClearAllPoints()
  surface:SetPoint("TOPLEFT", 1, -1)
  surface:SetPoint("BOTTOMRIGHT", -1, 1)
end

local function Text(frame, size, color, value)
  local text = frame:CreateFontString(nil, "OVERLAY")
  text:SetFont(STANDARD_TEXT_FONT, size)
  text:SetTextColor(unpack(color))
  text:SetJustifyH("LEFT")
  if value then text:SetText(value) end
  return text
end

local function SetBagTag(module, button, visible, protect)
  local tag = module.bagTags[button]
  if visible then
    if not tag then
      local parent = button.widgetContainer or button
      tag = CreateFrame("Frame", nil, parent)
      tag:SetSize(18, 10)
      tag:SetPoint("CENTER", button, "CENTER")
      tag:SetFrameLevel(parent:GetFrameLevel() + 4)
      Panel(tag, COLOR.canvas, COLOR.badgeBorder)
      tag.label = Text(tag, 8, COLOR.title, "|cff" .. RANK_COLOR.BiS .. "BIS|r")
      tag.label:SetPoint("CENTER")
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

local function MatchesBagRoll(badge, link)
  return not badge.suffix or (link and HasSuffix(LinkName(link), badge.suffix))
end

local function MatchesLiveBagSlot(module, bagID, slot)
  local badge = GetBadge(module, C_Container.GetContainerItemID(bagID, slot))
  return badge and (not badge.suffix or MatchesBagRoll(badge, C_Container.GetContainerItemLink(bagID, slot)))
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
      SetBagTag(module, button, badge and MatchesBagRoll(badge, info.itemLink))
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

local function ClearBagTags(module)
  if module.bagTags then for _, tag in pairs(module.bagTags) do tag:Hide() end end
end

local function EnableBagTags(module)
  module.bagTags = module.bagTags or {}
  module:AttachTooltipBadges()
  AttachBlizzardBags(module)
  if not ConnectBaganator(module) then module:RegisterEvent("ADDON_LOADED", "OnBagAddonLoaded") end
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

function Module:OnEnable()
  if not self:IsAvailable() then return end
  self.active = true
  self.merchantOpen = MerchantFrame and MerchantFrame:IsShown()
  self.showBadges = select(2, UnitClass("player")) == "DRUID"
  if self.showBadges then EnableBagTags(self) end
  Addon:RegisterChatCommand("fffbis", function(input)
    if not input or not input:match("^%s*[Tt][Ee][Ss][Tt]%s*$") then self:Open(); return end
    self.previewBadges = not self.previewBadges
    if self.previewBadges then
      EnableBagTags(self)
      Addon:Print("BIS test badges on: Mageweave Cloth, Gothic Shield of Strength, and Heart of Fire.")
    else
      ClearBagTags(self)
      if self.showBadges then EnableBagTags(self) else self:UnregisterEvent("ADDON_LOADED") end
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
  Addon:UnregisterChatCommand("fffbis")
  ClearBagTags(self)
  if self.window then self.window:Hide() end
  if self.details then self.details:Hide() end
end

local function Action(parent, label, width, height, fontSize, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  Panel(button, COLOR.card)
  Paint(button, COLOR.hover, "HIGHLIGHT")
  local text = Text(button, fontSize, COLOR.title, label)
  text:SetPoint("CENTER")
  button:SetScript("OnClick", onClick)
  return button, text
end

function Module:HideItemTooltip()
  if self.tooltipOwner then
    if GameTooltip:IsOwned(self.tooltipOwner) then GameTooltip:Hide() end
    self.tooltipOwner = nil
  end
end

function Module:ShowItemTooltip(frame, state)
  local item = state.item
  self.tooltipOwner = frame
  GameTooltip:SetOwner(frame, "ANCHOR_NONE")
  GameTooltip:ClearAllPoints()
  GameTooltip:SetPoint("TOPRIGHT", self.window, "TOPLEFT", -8, 0)
  if state.equipped or state.link then
    GameTooltip:SetHyperlink(state.equipped or state.link)
    if IsMagicRoll(item[2]) and not state.equipped then
      GameTooltip:AddLine("Base item preview. The guide requires the 'of Magic' roll.", 1, 0.78, 0.36, true)
    end
  else
    GameTooltip:SetText(item[2])
    GameTooltip:AddLine("Item " .. item[1] .. " · item details not cached yet.", 1, 1, 1)
  end
  GameTooltip:Show()
end

local function ResolveItem(id, card, details)
  local _, link, quality = C_Item.GetItemInfo(id)
  local color = quality and ITEM_QUALITY_COLORS[quality]
  local r, g, b = unpack(COLOR.title)
  if color then r, g, b = color.r, color.g, color.b end
  if card then
    card.link = link
    card.name:SetTextColor(r, g, b)
    card.icon:SetTexture(select(5, C_Item.GetItemInfoInstant(id)) or 134400)
  end
  if details then details.name:SetTextColor(r, g, b) end
end

function Module:OnItemInfo(_, id, success)
  if not success then return end
  local card = self.window and self.window:IsShown() and self.rows[id]
  local details = self.details
  if details and (not details:IsShown() or details.itemID ~= id) then details = nil end
  if card or details then ResolveItem(id, card, details) end
  if card and self.tooltipOwner == card and GameTooltip:IsOwned(card) then self:ShowItemTooltip(card, card) end
end

function Module:RefreshEquipped()
  if not self.window or not self.window:IsShown() then return end
  local slot = Data.slots[self.selected].label
  local links, byID = {}, {}
  for _, slotName in ipairs(INVENTORY_SLOTS[slot]) do
    local slotID = GetInventorySlotInfo(slotName)
    local link = GetInventoryItemLink("player", slotID)
    if link then
      local show = true
      if slot == "1H Weapons" or slot == "2H Weapons" then
        local equipLoc = select(4, C_Item.GetItemInfoInstant(link))
        show = (equipLoc == "INVTYPE_2HWEAPON") == (slot == "2H Weapons")
      end
      if show then
        links[#links + 1] = link
        local id = tonumber(link:match("|Hitem:(%d+)"))
        if id then byID[id] = link end
      end
    end
  end
  self.equipped:SetText("Equipped: " .. (#links > 0 and table.concat(links, "  /  ") or "None in this slot"))
  for id, card in pairs(self.rows) do
    local link = byID[id]
    card.equipped = link and Matches(card.item, LinkName(link)) and link or nil
    card.equippedLabel:SetShown(card.equipped ~= nil)
  end
end

local function CreateScroll(parent, view, content, step)
  view:SetClipsChildren(true)
  view:EnableMouseWheel(true)
  local scroll = CreateFrame("Slider", nil, parent)
  scroll:SetOrientation("VERTICAL")
  scroll:EnableMouse(true)
  scroll:SetPoint("TOPLEFT", view, "TOPRIGHT", 6, 0)
  scroll:SetPoint("BOTTOMLEFT", view, "BOTTOMRIGHT", 6, 0)
  scroll:SetWidth(6)
  Paint(scroll, COLOR.panel)
  local thumb = scroll:CreateTexture(nil, "ARTWORK")
  thumb:SetSize(6, 34)
  thumb:SetColorTexture(unpack(COLOR.muted))
  scroll:SetThumbTexture(thumb)
  scroll:SetScript("OnValueChanged", function(_, value) content:SetPoint("TOPLEFT", 0, value) end)
  view:SetScript("OnMouseWheel", function(_, delta)
    if scroll:IsShown() then scroll:SetValue(scroll:GetValue() - delta * step) end
  end)
  return scroll
end

local function ResetScroll(scroll, range)
  scroll:SetMinMaxValues(0, math.max(1, range))
  scroll:SetValue(0)
  scroll:SetShown(range > 0)
end

local function PlaceDetails(window, details)
  local scale = window:GetScale()
  local left, bottom, width = window:GetRect()
  local screenWidth = UIParent:GetWidth() / scale
  local needed = DETAIL_WIDTH + DETAIL_GAP + 12 / scale
  details:SetScale(scale)
  details:ClearAllPoints()
  if screenWidth - left - width >= needed then
    details:SetPoint("TOPLEFT", window, "TOPRIGHT", DETAIL_GAP, 0)
  elseif left >= needed then
    details:SetPoint("TOPRIGHT", window, "TOPLEFT", -DETAIL_GAP, 0)
  elseif screenWidth >= width + needed + 12 / scale then
    -- Keep the two windows side by side without shrinking their text.
    window:ClearAllPoints()
    window:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -needed, bottom)
    details:SetPoint("TOPLEFT", window, "TOPRIGHT", DETAIL_GAP, 0)
  else
    details:SetPoint("TOPRIGHT", window, "TOPRIGHT", -10, -70)
  end
end

local function RestoreDetailsPosition(window, details, position)
  local scale = window:GetScale()
  local screenWidth, screenHeight = UIParent:GetSize()
  -- Saved offsets are in UIParent units, independent of how BiS was scaled.
  local x = math.max(0, math.min(position.x, screenWidth - DETAIL_WIDTH * scale))
  local y = math.max(0, math.min(position.y, screenHeight - DETAIL_HEIGHT * scale))
  details:SetScale(scale)
  details:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / scale, -y / scale)
end

local function BuildDetails(module)
  local window = module.window
  local details = CreateFrame("Frame", nil, UIParent)
  details:Hide()
  details:SetSize(DETAIL_WIDTH, DETAIL_HEIGHT)
  details:SetFrameStrata("DIALOG")
  details:SetFrameLevel(window:GetFrameLevel() + 8)
  details:SetMovable(true)
  details:SetClampedToScreen(true)
  details:EnableMouse(true)
  Panel(details, COLOR.canvas)

  local header = CreateFrame("Frame", nil, details)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(72)
  Paint(header, COLOR.panel)
  Text(header, 10, COLOR.accent, "HOW TO GET IT"):SetPoint("TOPLEFT", 15, -13)
  local name = Text(header, 16, COLOR.title)
  name:SetPoint("TOPLEFT", 15, -33)
  name:SetPoint("BOTTOMRIGHT", -15, 3)
  name:SetJustifyV("TOP")
  name:SetWordWrap(true)
  details.name = name
  Action(header, "×", 24, 22, 15, function() details:Hide() end):SetPoint("TOPRIGHT", -10, -6)
  local pin, pinLabel = Action(header, "Pin", 56, 22, 11)
  pin:SetScript("OnClick", function()
    details.pinned = not details.pinned
    pinLabel:SetText(details.pinned and "Unpin" or "Pin")
    if not details.pinned and not window:IsShown() then details:Hide() end
  end)
  pin:SetPoint("TOPRIGHT", -40, -6)
  details:SetScript("OnHide", function()
    details:StopMovingOrSizing()
    details.pinned = nil
    pinLabel:SetText("Pin")
  end)

  local dock = Action(header, "Dock", 54, 22, 11)
  dock:SetPoint("TOPRIGHT", -102, -6)
  local position = Addon.db.char.balanceDruidBiSDetailsPosition
  if position then
    details.detached = true
    RestoreDetailsPosition(window, details, position)
  end
  dock:SetShown(details.detached == true)
  dock:SetScript("OnClick", function()
    details.detached = nil
    Addon.db.char.balanceDruidBiSDetailsPosition = nil
    dock:Hide()
    if window:IsShown() then
      PlaceDetails(window, details)
    else
      module:Open()
    end
  end)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function()
    details.detached = true
    details:StartMoving()
    dock:Show()
  end)
  header:SetScript("OnDragStop", function()
    details:StopMovingOrSizing()
    local left, bottom, _, height = details:GetRect()
    local scale = details:GetScale()
    Addon.db.char.balanceDruidBiSDetailsPosition = {
      x = left * scale,
      y = UIParent:GetHeight() - (bottom + height) * scale,
    }
  end)

  details.source = Text(details, 12, COLOR.accent)
  details.source:SetPoint("TOPLEFT", 16, -83)
  details.source:SetPoint("TOPRIGHT", -16, -83)
  details.source:SetWordWrap(true)
  local view = CreateFrame("Frame", nil, details)
  view:SetPoint("TOPLEFT", 16, -119)
  view:SetPoint("BOTTOMRIGHT", -24, 14)
  local content = CreateFrame("Frame", nil, view)
  content:SetPoint("TOPLEFT")
  content:SetSize(DETAIL_WIDTH - 40, 1)
  local body = Text(content, 13, COLOR.text)
  body:SetPoint("TOPLEFT")
  body:SetWidth(content:GetWidth())
  body:SetWordWrap(true)
  body:SetSpacing(3)
  details.body, details.view, details.content = body, view, content
  details.scroll = CreateScroll(details, view, content, 52)
  return details
end

local function ShowDetails(module, card)
  local window = module.window
  if not module.details then module.details = BuildDetails(module) end
  local details = module.details
  local item = card.item
  local acquisition = Data.acquisition[item[1]]
  local highlight = Data.highlight
  local instructions = acquisition.detail
  local price = Data.reals[item[1]]
  if price then instructions = instructions .. "\n\nCost: " .. highlight("key", price .. " Undermine Reals") end
  if card.companion then instructions = instructions .. "\n\nPair with " .. highlight("item", card.companion[2]) .. "." end
  if IsMagicRoll(item[2]) then
    instructions = instructions .. "\n\nCheck the suffix: the guide wants the " .. highlight("item", "of Magic") .. " roll."
  end
  details.itemID = item[1]
  details.name:SetText(item[2] .. (item.faction and (" · " .. item.faction) or ""))
  details.name:SetTextColor(card.name:GetTextColor())
  details.source:SetText(acquisition.title)
  details.body:SetText(instructions)
  if not details.detached then PlaceDetails(window, details) end
  details:Show()
  local height = math.ceil(details.body:GetStringHeight()) + 2
  details.content:SetHeight(height)
  ResetScroll(details.scroll, height - details.view:GetHeight())
end

local function CreateCard(module, index)
  local content = module.content
  local card = CreateFrame("Button", nil, content)
  local offset = -(index - 1) * (CARD_HEIGHT + CARD_GAP)
  card:SetPoint("TOPLEFT", content, "TOPLEFT", 0, offset)
  card:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, offset)
  card:SetHeight(CARD_HEIGHT)
  Paint(card, COLOR.card)
  Paint(card, COLOR.hover, "HIGHLIGHT")

  local icon = card:CreateTexture(nil, "ARTWORK")
  icon:SetSize(34, 34)
  icon:SetPoint("LEFT", 55, 0)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  card.icon = icon
  local divider = card:CreateTexture(nil, "BORDER")
  divider:SetPoint("TOPLEFT", 309, -8)
  divider:SetPoint("BOTTOMLEFT", 309, 8)
  divider:SetWidth(1)
  divider:SetColorTexture(unpack(COLOR.border))

  card.rank = Text(card, 11, COLOR.text)
  card.rank:SetPoint("TOPLEFT", 10, -13)
  card.equippedLabel = Text(card, 10, COLOR.equipped, "Equipped")
  card.equippedLabel:SetPoint("BOTTOMLEFT", 9, 11)
  card.name = Text(card, 15, COLOR.title)
  card.name:SetPoint("TOPLEFT", 101, -9)
  card.name:SetPoint("TOPRIGHT", divider, "TOPLEFT", -12, -1)
  card.name:SetHeight(34)
  card.name:SetJustifyV("TOP")
  card.name:SetWordWrap(true)
  card.detail = Text(card, 11, COLOR.muted)
  card.detail:SetPoint("BOTTOMLEFT", 101, 9)
  card.sourceTitle = Text(card, 12, COLOR.accent)
  card.sourceTitle:SetPoint("TOPLEFT", divider, "TOPRIGHT", 12, 0)
  card.sourceTitle:SetPoint("TOPRIGHT", -12, -8)
  card.sourceTitle:SetWordWrap(false)
  card.source = Text(card, 11, COLOR.text)
  card.source:SetPoint("TOPLEFT", divider, "TOPRIGHT", 12, -16)
  card.source:SetPoint("TOPRIGHT", -12, -24)
  card.source:SetHeight(CARD_HEIGHT - 29)
  card.source:SetJustifyV("TOP")
  card.source:SetWordWrap(true)

  card:SetScript("OnEnter", function(self) module:ShowItemTooltip(self, self) end)
  card:SetScript("OnLeave", function() module:HideItemTooltip() end)
  card:SetScript("OnClick", function(self)
    if IsModifiedClick("CHATLINK") then
      local link = self.equipped or self.link
      if link then
        local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
        insert(link)
      end
    else
      module.url:SetText(ITEM_URL .. self.item[1])
      module:HideItemTooltip()
      ShowDetails(module, self)
    end
  end)
  return card
end

local function SetSelected(button, selected)
  button.selection:SetShown(selected)
  button.marker:SetShown(selected)
  button.label:SetTextColor(unpack(selected and COLOR.title or COLOR.muted))
end

function Module:ShowSlot(index)
  self:HideItemTooltip()
  if self.selected then SetSelected(self.slotButtons[self.selected], false) end
  self.selected = index
  SetSelected(self.slotButtons[index], true)

  local slot = Data.slots[index]
  self.heading:SetText(slot.label)
  self.note:SetText(slot.note)
  wipe(self.rows)
  self.content:SetWidth(self.list:GetWidth())
  local count = 0
  for _, row in ipairs(slot.rows) do
    for _, item in ipairs(row[3]) do
      count = count + 1
      local card = self.cards[count]
      if not card then
        card = CreateCard(self, count)
        self.cards[count] = card
      end
      local id = item[1]
      local acquisition = Data.acquisition[id]
      local instructions = acquisition.instructions
      local price = Data.reals[id]
      if price then instructions = instructions .. ("\nCost: %d Undermine Reals"):format(price) end
      if row.companion then instructions = instructions .. "\nPair with " .. row.companion[2] end
      card.item, card.companion = item, row.companion
      card.name:SetText(item[2])
      card.detail:SetText("Item " .. id .. (item.faction and ("  ·  " .. item.faction) or ""))
      card.sourceTitle:SetText(acquisition.title)
      card.source:SetText(instructions)
      card.rank:SetText("|cff" .. RANK_COLOR[row[1]] .. row[1] .. "|r")
      self.rows[id] = card
      ResolveItem(id, card)
      card:Show()
    end
  end
  for index = count + 1, #self.cards do self.cards[index]:Hide() end
  self:RefreshEquipped()

  local height = count * (CARD_HEIGHT + CARD_GAP) - CARD_GAP
  self.content:SetHeight(height)
  ResetScroll(self.scroll, height - self.list:GetHeight())
end

local function CreateSlotList(module, window)
  local nav = CreateFrame("Frame", nil, window)
  nav:SetPoint("TOPLEFT", 1, -63)
  nav:SetPoint("BOTTOMLEFT", 1, 60)
  nav:SetWidth(145)
  Paint(nav, COLOR.panel)
  Text(nav, 10, COLOR.accent, "GEAR SLOTS"):SetPoint("TOPLEFT", 18, -13)
  module.slotButtons = {}
  for index, slot in ipairs(Data.slots) do
    local button = CreateFrame("Button", nil, nav)
    local offset = -32 - (index - 1) * 26
    button:SetPoint("TOPLEFT", 10, offset)
    button:SetPoint("TOPRIGHT", -10, offset)
    button:SetHeight(24)
    button.selection = Paint(button, COLOR.selected)
    button.marker = button:CreateTexture(nil, "BORDER")
    button.marker:SetPoint("TOPLEFT")
    button.marker:SetPoint("BOTTOMLEFT")
    button.marker:SetWidth(3)
    button.marker:SetColorTexture(unpack(COLOR.accent))
    Paint(button, COLOR.hover, "HIGHLIGHT")
    button.label = Text(button, 12, COLOR.muted, slot.label)
    button.label:SetPoint("LEFT", 10, 0)
    SetSelected(button, false)
    button:SetScript("OnClick", function()
      if module.selected ~= index then module:ShowSlot(index) end
    end)
    module.slotButtons[index] = button
  end
  return nav
end

local function CreateItemList(module, window, nav)
  local body = CreateFrame("Frame", nil, window)
  body:SetPoint("TOPLEFT", nav, "TOPRIGHT", 18, -11)
  body:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -18, 70)
  module.heading = Text(body, 18, COLOR.title)
  module.heading:SetPoint("TOPLEFT")
  module.note = Text(body, 11, COLOR.text)
  module.note:SetPoint("TOPLEFT", 0, -25)
  module.note:SetPoint("TOPRIGHT", 0, -25)
  module.equipped = Text(body, 11, COLOR.muted)
  module.equipped:SetPoint("TOPLEFT", 0, -58)
  module.equipped:SetPoint("TOPRIGHT", 0, -58)

  local list = CreateFrame("Frame", nil, body)
  list:SetPoint("TOPLEFT", 0, -88)
  list:SetPoint("BOTTOMRIGHT", -14, 0)
  local content = CreateFrame("Frame", nil, list)
  content:SetPoint("TOPLEFT")
  content:SetSize(1, 1)
  local scroll = CreateScroll(body, list, content, CARD_HEIGHT + CARD_GAP)

  module.list, module.content, module.scroll = list, content, scroll
  module.cards, module.rows = {}, {}
end

local function BuildWindow(module)
  local window = CreateFrame("Frame", ESCAPE_FRAME, UIParent)
  window:Hide()
  window:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  Panel(window, COLOR.canvas)

  local header = CreateFrame("Frame", nil, window)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(61)
  Paint(header, COLOR.panel)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function() window:StartMoving() end)
  header:SetScript("OnDragStop", function()
    window:StopMovingOrSizing()
    local details = module.details
    if details and details:IsShown() and not details.detached then PlaceDetails(window, details) end
  end)
  Text(header, 21, COLOR.title, "Balance Druid · Pre-raid BiS"):SetPoint("TOPLEFT", 20, -10)
  Text(header, 11, COLOR.muted,
    ("WoW Forever  ·  Wowhead / %s  ·  Patch %s  ·  Updated %s"):format(Data.author, Data.patch, Data.updated)
  ):SetPoint("TOPLEFT", 21, -39)
  Action(header, "×", 28, 28, 17, function() window:Hide() end):SetPoint("RIGHT", -16, 0)
  Action(header, "Guide URL", 92, 28, 12, function() module.url:SetText(Data.guide) end):SetPoint("RIGHT", -52, 0)

  local footer = CreateFrame("Frame", nil, window)
  footer:SetPoint("BOTTOMLEFT", 1, 1)
  footer:SetPoint("BOTTOMRIGHT", -1, 1)
  footer:SetHeight(58)
  Paint(footer, COLOR.panel)
  Text(footer, 10, COLOR.accent, "WOWHEAD URL"):SetPoint("TOPLEFT", 19, -7)
  Text(footer, 10, COLOR.muted, "Click a card for its route and URL · Shift-click to link in chat"):SetPoint("TOPRIGHT", -19, -7)
  local url = CreateFrame("EditBox", nil, footer)
  url:SetPoint("TOPLEFT", 19, -23)
  url:SetPoint("TOPRIGHT", -19, -23)
  url:SetHeight(25)
  Panel(url, COLOR.canvas)
  url:SetFont(STANDARD_TEXT_FONT, 11, "")
  url:SetTextColor(unpack(COLOR.text))
  url:SetTextInsets(9, 9, 0, 0)
  url:SetAutoFocus(false)
  url:SetText(Data.guide)
  url:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  url:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  url:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  window:SetScript("OnHide", function()
    module:HideItemTooltip()
    if module.details and not module.details.pinned then module.details:Hide() end
    url:ClearFocus()
  end)

  module.window, module.url = window, url
  CreateItemList(module, window, CreateSlotList(module, window))
end

function Module:Open()
  if not self:IsAvailable() then
    Addon:Print("Balance Druid BiS is available only on WoW Forever.")
    return
  end
  if not self.active then
    Addon:Print("Enable Balance Druid BiS under /fff > Modules first.")
    return
  end
  if not self.window then BuildWindow(self) end
  if self.window:IsShown() then return end
  self.window:SetScale(math.min(1, (UIParent:GetWidth() - 24) / WINDOW_WIDTH, (UIParent:GetHeight() - 24) / WINDOW_HEIGHT))
  self.window:Show()
  if self.details and self.details:IsShown() and not self.details.detached then PlaceDetails(self.window, self.details) end
  self:ShowSlot(self.selected or 1)
end

Module.options = {
  type = "group",
  name = "Window",
  args = {
    open = {
      type = "execute",
      name = "Open Balance Druid BiS",
      func = function() Module:Open() end,
    },
  },
}
