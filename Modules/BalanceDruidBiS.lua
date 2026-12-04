local _, addonTable = ...
local Addon = addonTable.Addon
local Data = addonTable.BalanceDruidBiSData
local Module = Addon:NewModule("BalanceDruidBiS")
Module.displayName = "Balance Druid BiS"
Module.description = "Show Wowhead's WoW Forever pre-raid targets and alternatives by gear slot."

local ESCAPE_FRAME = "FictiveFixesForeverBalanceDruidBiSEscapeFrame"
local ITEM_URL = "https://www.wowhead.com/forever/item="
local RANK_COLOR = {BiS = "ffd064", Great = "8ee4ac", Good = "90c7ff", Option = "c4c8d1"}
local WINDOW_WIDTH, WINDOW_HEIGHT = 900, 656
local CARD_HEIGHT, CARD_GAP = 76, 8
local COLOR = {
  border = {0.22, 0.28, 0.35}, canvas = {0.045, 0.06, 0.08}, panel = {0.065, 0.085, 0.11},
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

local function IsMagicRoll(name)
  return name and name:sub(-9) == " of Magic"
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

function Module:AttachTooltipBadges()
  if self.badges then return end
  local badges = {}
  for _, slot in ipairs(Data.slots) do
    for _, row in ipairs(slot.rows) do
      for _, item in ipairs(row[3]) do
        badges[item[1]] = {item = item, text = ("Balance Druid pre-raid: %s (%s)"):format(row[1], slot.label)}
      end
    end
  end
  self.badges = badges
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    if not self.showBadges or (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip)
      or tooltip:IsForbidden() or tooltip:GetPrimaryTooltipData() ~= data then return end
    local id = data.id
    if issecretvalue and issecretvalue(id) then return end
    local badge = badges[id]
    if not badge then return end
    if IsMagicRoll(badge.item[2]) then
      local name = tooltip:GetItem()
      if (issecretvalue and issecretvalue(name)) or not Matches(badge.item, name) then return end
    end
    tooltip:AddLine(badge.text, 1, 0.78, 0.36)
  end)
end

function Module:OnEnable()
  if not self:IsAvailable() then return end
  self.active = true
  self.showBadges = select(2, UnitClass("player")) == "DRUID"
  if self.showBadges then self:AttachTooltipBadges() end
  Addon:RegisterChatCommand("fffbis", function() self:Open() end)
  self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", "RefreshEquipped")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfo")
end

function Module:OnDisable()
  if not self.active then return end
  self.active, self.showBadges = nil, nil
  Addon:UnregisterChatCommand("fffbis")
  if self.window then self.window:Hide() end
end

local function Paint(frame, color, layer)
  local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
  texture:SetAllPoints()
  texture:SetColorTexture(unpack(color))
  return texture
end

local function Panel(frame, color)
  Paint(frame, COLOR.border)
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

local function Action(parent, label, width, height, fontSize, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  Panel(button, COLOR.card)
  Paint(button, COLOR.hover, "HIGHLIGHT")
  Text(button, fontSize, COLOR.title, label):SetPoint("CENTER")
  button:SetScript("OnClick", onClick)
  return button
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
  GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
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

local function ResolveItem(state)
  local id = state.item[1]
  local _, link, quality = C_Item.GetItemInfo(id)
  state.link = link
  local color = quality and ITEM_QUALITY_COLORS[quality]
  if color then
    state.name:SetTextColor(color.r, color.g, color.b)
  else
    state.name:SetTextColor(unpack(COLOR.title))
  end
  state.icon:SetTexture(select(5, C_Item.GetItemInfoInstant(id)) or 134400)
end

function Module:OnItemInfo(_, id, success)
  local state = success and self.window and self.window:IsShown() and self.rows[id]
  if not state then return end
  ResolveItem(state)
  if self.tooltipOwner == state and GameTooltip:IsOwned(state) then self:ShowItemTooltip(state, state) end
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
  icon:SetSize(40, 40)
  icon:SetPoint("LEFT", 14, 0)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  card.icon = icon
  card.name = Text(card, 17, COLOR.title)
  card.name:SetPoint("TOPLEFT", 68, -13)
  card.name:SetPoint("TOPRIGHT", -100, -13)
  card.name:SetWordWrap(false)
  card.detail = Text(card, 13, COLOR.muted)
  card.detail:SetPoint("TOPLEFT", 68, -39)
  card.detail:SetPoint("TOPRIGHT", -100, -39)
  card.rank = Text(card, 13, COLOR.text)
  card.rank:SetPoint("TOPRIGHT", -16, -14)
  card.equippedLabel = Text(card, 12, COLOR.equipped, "Equipped")
  card.equippedLabel:SetPoint("TOPRIGHT", -16, -40)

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
      local source = item.source or row[2]
      local price = Data.reals[id]
      if price then source = source .. (" · %d Undermine Reals"):format(price) end
      if row.companion then source = source .. " · Pair with " .. row.companion[2] end
      card.item = item
      card.name:SetText(item.faction and (item[2] .. " (" .. item.faction .. ")") or item[2])
      card.detail:SetText(source .. "  ·  Item " .. id)
      card.rank:SetText("|cff" .. RANK_COLOR[row[1]] .. row[1] .. "|r")
      self.rows[id] = card
      ResolveItem(card)
      card:Show()
    end
  end
  for index = count + 1, #self.cards do self.cards[index]:Hide() end
  self:RefreshEquipped()

  local height = count * (CARD_HEIGHT + CARD_GAP) - CARD_GAP
  self.content:SetHeight(height)
  local range = math.max(0, height - self.list:GetHeight())
  self.scroll:SetMinMaxValues(0, math.max(1, range))
  self.scroll:SetValue(0)
  self.scroll:SetShown(range > 0)
end

local function CreateSlotList(module, window)
  local nav = CreateFrame("Frame", nil, window)
  nav:SetPoint("TOPLEFT", 1, -73)
  nav:SetPoint("BOTTOMLEFT", 1, 68)
  nav:SetWidth(174)
  Paint(nav, COLOR.panel)
  Text(nav, 11, COLOR.accent, "GEAR SLOTS"):SetPoint("TOPLEFT", 20, -14)
  module.slotButtons = {}
  for index, slot in ipairs(Data.slots) do
    local button = CreateFrame("Button", nil, nav)
    local offset = -36 - (index - 1) * 29
    button:SetPoint("TOPLEFT", 10, offset)
    button:SetPoint("TOPRIGHT", -10, offset)
    button:SetHeight(26)
    button.selection = Paint(button, COLOR.selected)
    button.marker = button:CreateTexture(nil, "BORDER")
    button.marker:SetPoint("TOPLEFT")
    button.marker:SetPoint("BOTTOMLEFT")
    button.marker:SetWidth(3)
    button.marker:SetColorTexture(unpack(COLOR.accent))
    Paint(button, COLOR.hover, "HIGHLIGHT")
    button.label = Text(button, 13, COLOR.muted, slot.label)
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
  body:SetPoint("TOPLEFT", nav, "TOPRIGHT", 22, -13)
  body:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -22, 80)
  module.heading = Text(body, 20, COLOR.title)
  module.heading:SetPoint("TOPLEFT")
  module.note = Text(body, 12, COLOR.text)
  module.note:SetPoint("TOPLEFT", 0, -29)
  module.note:SetPoint("TOPRIGHT", 0, -29)
  module.equipped = Text(body, 12, COLOR.muted)
  module.equipped:SetPoint("TOPLEFT", 0, -66)
  module.equipped:SetPoint("TOPRIGHT", 0, -66)

  local list = CreateFrame("Frame", nil, body)
  list:SetPoint("TOPLEFT", 0, -102)
  list:SetPoint("BOTTOMRIGHT", -14, 0)
  list:SetClipsChildren(true)
  local content = CreateFrame("Frame", nil, list)
  content:SetPoint("TOPLEFT")
  content:SetSize(1, 1)
  list:EnableMouseWheel(true)

  local scroll = CreateFrame("Slider", nil, body)
  scroll:SetOrientation("VERTICAL")
  scroll:EnableMouse(true)
  scroll:SetPoint("TOPLEFT", list, "TOPRIGHT", 6, 0)
  scroll:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 6, 0)
  scroll:SetWidth(6)
  Paint(scroll, COLOR.panel)
  local thumb = scroll:CreateTexture(nil, "ARTWORK")
  thumb:SetSize(6, 34)
  thumb:SetColorTexture(unpack(COLOR.muted))
  scroll:SetThumbTexture(thumb)
  scroll:SetScript("OnValueChanged", function(_, value) content:SetPoint("TOPLEFT", 0, value) end)
  list:SetScript("OnMouseWheel", function(_, delta)
    if scroll:IsShown() then scroll:SetValue(scroll:GetValue() - delta * (CARD_HEIGHT + CARD_GAP)) end
  end)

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
  header:SetHeight(71)
  Paint(header, COLOR.panel)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function() window:StartMoving() end)
  header:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
  Text(header, 23, COLOR.title, "Balance Druid · Pre-raid BiS"):SetPoint("TOPLEFT", 22, -14)
  Text(header, 12, COLOR.muted,
    ("WoW Forever  ·  Wowhead / %s  ·  Patch %s  ·  Updated %s"):format(Data.author, Data.patch, Data.updated)
  ):SetPoint("TOPLEFT", 23, -47)
  Action(header, "×", 32, 32, 19, function() window:Hide() end):SetPoint("RIGHT", -18, 0)
  Action(header, "Guide URL", 100, 32, 13, function() module.url:SetText(Data.guide) end):SetPoint("RIGHT", -60, 0)

  local footer = CreateFrame("Frame", nil, window)
  footer:SetPoint("BOTTOMLEFT", 1, 1)
  footer:SetPoint("BOTTOMRIGHT", -1, 1)
  footer:SetHeight(66)
  Paint(footer, COLOR.panel)
  Text(footer, 11, COLOR.accent, "WOWHEAD URL"):SetPoint("TOPLEFT", 22, -8)
  Text(footer, 11, COLOR.muted, "Click a card for its URL · Shift-click to link in chat"):SetPoint("TOPRIGHT", -22, -8)
  local url = CreateFrame("EditBox", nil, footer)
  url:SetPoint("TOPLEFT", 22, -26)
  url:SetPoint("TOPRIGHT", -22, -26)
  url:SetHeight(28)
  Panel(url, COLOR.canvas)
  url:SetFont(STANDARD_TEXT_FONT, 12, "")
  url:SetTextColor(unpack(COLOR.text))
  url:SetTextInsets(9, 9, 0, 0)
  url:SetAutoFocus(false)
  url:SetText(Data.guide)
  url:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  url:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  url:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  window:SetScript("OnHide", function()
    module:HideItemTooltip()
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
