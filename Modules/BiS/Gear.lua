-- Track item preferences and ownership, and compare equipped gear with guide ranks.
local _, addonTable = ...
local Addon, BiS = addonTable.Addon, addonTable.BiS
local Module = Addon:GetModule("BiS")
local Catalog = BiS.Catalog
local slots = BiS.inventorySlots

local function ItemKey(entry)
  if not entry.personalKey then
    entry.personalKey = entry.catalog.name .. ":" .. entry.item[1] .. (entry.suffix and (":" .. Catalog.SuffixLabel(entry.suffix)) or "")
  end
  return entry.personalKey
end

local function Preference(entry)
  local prefs = Addon.db.char.bisPreferences
  return prefs and prefs[ItemKey(entry)]
end

function Module:IsWanted(entry) return Preference(entry) == "want" end
function Module:IsExcluded(entry) return Preference(entry) == "hide" end

local function Toggle(entry, value)
  local char = Addon.db.char
  char.bisPreferences = char.bisPreferences or {}
  local key = ItemKey(entry)
  local previous = char.bisPreferences[key]
  if previous == value then value = nil end
  char.bisPreferences[key] = value
  if (previous == "hide" or value == "hide") and Module.lootRolls and next(Module.lootRolls) then
    Module:RefreshRollBadges()
  end
  if Module.window and Module.window:IsShown() then
    local offset = Module.scroll:GetValue()
    Module:ShowSlot(Module.selected)
    Module.scroll:SetValue(offset)
  else
    -- ShowSlot already refreshes the details and journal when the guide is open.
    Module:UpdateDetailActions()
    Module:RefreshJournal()
  end
end

function Module:ToggleWanted(entry) Toggle(entry, "want") end
function Module:ToggleExcluded(entry) Toggle(entry, "hide") end

local function AddItem(items, id, link, location)
  if (issecretvalue and (issecretvalue(id) or issecretvalue(link))) or not id then return end
  local copies = items[id]
  if not copies then copies = {}; items[id] = copies end
  copies[link or false] = location
end

local function ReadInventory()
  local items = {}
  local api = Syndicator and Syndicator.API
  if api and api.IsReady and api.IsReady() then
    local character = api.GetCurrentCharacter()
    local data = character and api.GetCharacter(character)
    local tabs = Syndicator.Constants.CharacterBankTabsActive
    local bank = data and (tabs and data.bankTabs or data.bank)
    for _, bag in pairs(bank or {}) do
      for _, item in pairs(tabs and bag.slots or bag) do
        AddItem(items, item.itemID, item.itemLink, "Bank")
      end
    end
  end
  if C_Container and C_Container.GetContainerNumSlots then
    for bag = 0, NUM_BAG_SLOTS do
      for index = 1, C_Container.GetContainerNumSlots(bag) do
        local id = C_Container.GetContainerItemID(bag, index)
        if id then AddItem(items, id, C_Container.GetContainerItemLink(bag, index), "Bags") end
      end
    end
  end
  return items
end

local function Equipped(slot, lane)
  local name = slots[slot][lane]
  if not name then return end
  local link = GetInventoryItemLink("player", (GetInventorySlotInfo(name)))
  if (issecretvalue and issecretvalue(link)) or not link then return end
  if slot == "1H Weapons" or slot == "2H Weapons" then
    local twoHanded = select(4, C_Item.GetItemInfoInstant(link)) == "INVTYPE_2HWEAPON"
    if twoHanded ~= (slot == "2H Weapons") then return end
  end
  return link, tonumber(link:match("|Hitem:(%d+)"))
end
BiS.Equipped = Equipped

local function EquippedLink(entry, card)
  local id = entry.item[1]
  for lane = 1, #slots[entry.slot] do
    local link, equipped = Equipped(entry.slot, lane)
    if id == equipped and Catalog.MatchesItemRoll(card or entry, link) then return link end
  end
end
BiS.EquippedLink = EquippedLink

function Module:IsOwned(entry, card)
  local equipped = EquippedLink(entry, card)
  if equipped then return "Equipped", equipped end
  local id = entry.item[1]
  if not self.ownedItems then self.ownedItems = ReadInventory() end
  local copies = self.ownedItems[id]
  if copies then
    for link, location in pairs(copies) do
      if Catalog.MatchesItemRoll(card or entry, link) then return location end
    end
  end
end

function Module:OnBagsChanged()
  self:RefreshVendorGuards()
  self.ownedItems = nil
  self:RefreshEquipped()
end

local function Position(entry, key, lane)
  local rank = entry.order[key]
  if key == "wowhead" then return rank end
  return rank and rank[lane]
end

local function FindWorn(catalog, slot, lane)
  local link, id = Equipped(slot, lane)
  local pick = catalog.items[id]
  while pick do
    if pick.slot == slot and Catalog.MatchesItemRoll(pick, link) then return pick, link end
    pick = pick.nextItemPick
  end
  return nil, link
end

local function Compare(entry, key, lane, worn)
  local target = Position(entry, key, lane)
  if not target then return end
  local current = worn and Position(worn, key, lane)
  if not current then return "Unranked gear → #" .. target end
  if worn.item[1] == entry.item[1] then return "Equipped · #" .. current end
  local color = current > target and "8ee4ac" or current == target and "c4c8d1" or "ff938c"
  local direction = current > target and "higher" or current == target and "same tier" or "lower"
  return ("|cff%s#%d → #%d (%s)|r"):format(color, current, target, direction)
end

function Module:Comparison(entry)
  local lane = Catalog.SPLIT_SLOTS[entry.slot] and self.placement or 1
  local key = self.guideView
  local worn = FindWorn(entry.catalog, entry.slot, lane)
  for _, guide in ipairs(Catalog.GUIDE_BADGES) do
    if not key or key == "all" or not entry.order[key] or key == guide.key then
      local text = Compare(entry, guide.key, lane, worn)
      if text then return (guide.short or guide.name) .. ": " .. text end
    end
  end
  return "No comparable guide rank"
end

function Module:ComparisonDetails(entry)
  local lines = {"|cffffc270Guide order vs. equipped|r"}
  for lane = 1, #slots[entry.slot] do
    local worn, link = FindWorn(entry.catalog, entry.slot, lane)
    lines[#lines + 1] = link or "Nothing equipped in this slot"
    for _, guide in ipairs(Catalog.GUIDE_BADGES) do
      local text = Compare(entry, guide.key, lane, worn)
      if text then lines[#lines + 1] = (guide.short or guide.name) .. ": " .. text end
    end
  end
  lines[#lines + 1] = "Guide positions are not a DPS estimate."
  return table.concat(lines, "\n")
end

-- A pick can be best both before and after raiding. Situational labels don't count.
local WOWHEAD_BIS = {BiS = true, BIS = true, ["BiS / Pre-BiS"] = true}

local function EquippedRank(entry, lane, view)
  if not entry then return end
  if view == "all" then view = nil end
  local rank
  for _, guide in ipairs(Catalog.GUIDE_BADGES) do
    if not view or view == guide.key then
      local position = Position(entry, guide.key, lane)
      if guide.key == "wowhead" then
        if WOWHEAD_BIS[entry.wowhead] then return 1 end
        -- Show listed picks without treating a qualified first row or set pick as BiS.
        if position == 1 or (not position and entry.wowheadUnranked) then position = math.huge end
      elseif not position and entry.order[guide.key] then
        -- Ring and trinket picks can be listed only for the other position.
        position = math.huge
      end
      if position and (not rank or position < rank) then rank = position end
    end
  end
  return rank
end

function Module:EquippedSlotRank(catalog, label, lane, view)
  local entry, link = FindWorn(catalog, label, lane)
  local rank = EquippedRank(entry, lane, view)
  local raidBiS = entry and (WOWHEAD_BIS[entry.wowhead] or entry.order.t1Rank ~= nil) or false
  return rank, link, raidBiS
end

function Module:SlotRank(catalog, label, view)
  local rank = 1
  for lane = 1, #slots[label] do
    local position = self:EquippedSlotRank(catalog, label, lane, view)
    if not position then return end
    rank = math.max(rank, position)
  end
  return rank
end

function Module:Progress(catalog)
  local completed, total, bySlot = 0, 0, {}
  local usingStaff = Equipped("2H Weapons", 1) ~= nil
  for _, slot in ipairs(catalog.slots) do
    local label = slot.label
    -- A two-hander replaces both one-handed weapon slots.
    if not ((usingStaff and (label == "1H Weapons" or label == "Offhands"))
      or (not usingStaff and label == "2H Weapons")) then
      local complete = self:SlotRank(catalog, label) == 1
      bySlot[label] = complete
      total = total + 1
      if complete then completed = completed + 1 end
    end
  end
  return completed, total, bySlot
end
