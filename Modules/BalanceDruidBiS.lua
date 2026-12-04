local _, addonTable = ...
local Addon = addonTable.Addon
local Data = addonTable.BalanceDruidBiSData
local Module = Addon:NewModule("BalanceDruidBiS")
Module.displayName = "Balance Druid BiS"
Module.description = "Show Wowhead's WoW Forever pre-raid targets and alternatives by gear slot."

local AceGUI = LibStub("AceGUI-3.0")
local ESCAPE_FRAME = "FictiveFixesForeverBalanceDruidBiSEscapeFrame"
local ITEM_URL = "https://www.wowhead.com/forever/item="
local RANK_COLOR = {BiS = "ffd064", Great = "8ee4ac", Good = "90c7ff", Option = "c4c8d1"}
local INVENTORY_SLOTS = {
  Head = {"HeadSlot"}, Shoulders = {"ShoulderSlot"}, Back = {"BackSlot"}, Chest = {"ChestSlot"},
  Wrists = {"WristSlot"}, Hands = {"HandsSlot"}, Waist = {"WaistSlot"}, Legs = {"LegsSlot"},
  Feet = {"FeetSlot"}, Neck = {"NeckSlot"}, Rings = {"Finger0Slot", "Finger1Slot"},
  Trinkets = {"Trinket0Slot", "Trinket1Slot"}, ["1H Weapons"] = {"MainHandSlot"},
  ["2H Weapons"] = {"MainHandSlot"}, Offhands = {"SecondaryHandSlot"}, Idols = {"RangedSlot"},
}
local slotLabels = {}
for index, slot in ipairs(Data.slots) do slotLabels[index] = slot.label end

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

local function Create(parent, kind, fullWidth)
  local widget = AceGUI:Create(kind)
  if fullWidth then widget:SetFullWidth(true) end
  parent:AddChild(widget)
  return widget
end

local function UpdateRow(state)
  local item = state.item
  local faction = item.faction and (" (" .. item.faction .. ")") or ""
  local equipped = state.equipped and "  |cff8ee4ac[Equipped]|r" or ""
  state.widget:SetText("|cff" .. RANK_COLOR[state.rank] .. state.rank .. "|r  " .. item[2] .. faction .. equipped
    .. "\n" .. state.source .. "  |cffb9c2cd(Item " .. item[1] .. ")|r")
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
  state.link = select(2, C_Item.GetItemInfo(id))
  local icon = select(5, C_Item.GetItemInfoInstant(id))
  if icon then state.widget:SetImage(icon) end
end

function Module:OnItemInfo(_, id, success)
  local state = success and self.rows and self.rows[id]
  if not state then return end
  ResolveItem(state)
  if self.tooltipOwner == state.widget.frame then self:ShowItemTooltip(self.tooltipOwner, state) end
end

function Module:RefreshEquipped()
  if not self.rows then return end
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
  for id, state in pairs(self.rows) do
    local link = byID[id]
    state.equipped = link and Matches(state.item, LinkName(link)) and link or nil
    UpdateRow(state)
  end
  self.list:DoLayout()
end

function Module:ShowSlot(index)
  self:HideItemTooltip()
  self.selected = index
  local slot = Data.slots[index]
  self.note:SetText(slot.note)
  self.list:ReleaseChildren()
  self.list:SetScroll(0)
  self.rows = {}
  self.list:PauseLayout()
  for _, row in ipairs(slot.rows) do
    for _, item in ipairs(row[3]) do
      local id = item[1]
      local source = item.source or row[2]
      local price = Data.reals[id]
      if price then source = source .. (" · %d Undermine Reals"):format(price) end
      if row.companion then source = source .. " · Pair with " .. row.companion[2] end
      local widget = Create(self.list, "InteractiveLabel", true)
      widget:SetImageSize(26, 26)
      widget:SetFontObject(GameFontHighlight)
      widget:SetHighlight("Interface\\QuestFrame\\UI-QuestTitleHighlight")
      local state = {item = item, widget = widget, rank = row[1], source = source}
      self.rows[id] = state
      ResolveItem(state)
      widget:SetCallback("OnEnter", function(label) self:ShowItemTooltip(label.frame, state) end)
      widget:SetCallback("OnLeave", function() self:HideItemTooltip() end)
      widget:SetCallback("OnClick", function(_, _, button)
        if button ~= "LeftButton" then return end
        if IsModifiedClick("CHATLINK") then
          local link = state.equipped or state.link
          if link then
            local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
            insert(link)
          end
        else
          self.url:SetText(ITEM_URL .. id)
        end
      end)
    end
  end
  self.list:ResumeLayout()
  self:RefreshEquipped()
  self.window:DoLayout()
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
  if self.window then return end

  local window = AceGUI:Create("Frame")
  window:SetTitle("Balance Druid · Pre-raid BiS")
  window:SetStatusText(("Wowhead · %s · Patch %s · Guide updated %s"):format(Data.author, Data.patch, Data.updated))
  window:SetWidth(690)
  window:SetHeight(590)
  window:EnableResize(false)
  window:SetLayout("List")
  self.window = window
  _G[ESCAPE_FRAME] = window.frame
  window:SetCallback("OnClose", function(widget)
    self:HideItemTooltip()
    _G[ESCAPE_FRAME] = nil
    self.window, self.url, self.note, self.equipped, self.list, self.rows = nil, nil, nil, nil, nil, nil
    AceGUI:Release(widget)
  end)

  window:PauseLayout()
  local nav = Create(window, "SimpleGroup", true)
  nav:SetLayout("Flow")
  local dropdown = Create(nav, "Dropdown")
  dropdown:SetLabel("Gear slot")
  dropdown:SetWidth(240)
  dropdown:SetList(slotLabels)
  dropdown:SetValue(self.selected or 1)
  dropdown:SetCallback("OnValueChanged", function(_, _, index) self:ShowSlot(index) end)
  local guide = Create(nav, "Button")
  guide:SetWidth(145)
  guide:SetText("Show guide URL")
  guide:SetCallback("OnClick", function() self.url:SetText(Data.guide) end)

  self.url = Create(window, "EditBox", true)
  self.url:SetLabel("Click an item for its Wowhead URL or Shift-click to link it in chat. Ctrl+A, Ctrl+C to copy.")
  self.url:DisableButton(true)
  self.url:SetText(Data.guide)
  self.note = Create(window, "Label", true)
  self.equipped = Create(window, "Label", true)
  self.list = Create(window, "ScrollFrame", true)
  self.list:SetHeight(365)
  self.list:SetLayout("List")
  window:ResumeLayout()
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
