-- Render guide slots and paged search results, including ranks and ownership.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local SPLIT_SLOTS = BiS.Catalog.SPLIT_SLOTS
local FindItems = BiS.Catalog.FindItems
local Widgets = BiS.Widgets
local COLOR, RANK_COLOR = Widgets.COLOR, Widgets.RANK_COLOR
local EquippedRankColor = Widgets.EquippedRankColor
local CHECK_MEANINGS = {"Green: Best in slot", "Purple: Rank #2", "Blue: Rank #3", "Amber: Rank #4", "Red: Other listed pick"}
local OWNED_BORDER_COLOR = {0.38, 0.70, 1}
local CARD_BORDER_WIDTH = 2
local Paint, Text, Action = Widgets.Paint, Widgets.Text, Widgets.Action
local CreateScroll, UpdateScroll = Widgets.CreateScroll, Widgets.UpdateScroll
local CreateSelectionButton, SetSelected = Widgets.CreateSelectionButton, Widgets.SetSelected

local ITEM_URL = "https://www.wowhead.com/forever/item="
local NAV_TOP, NAV_BOTTOM = 101, 60
local CARD_HEIGHT, CARD_GAP = 60, 3
local SEARCH_CARD_HEIGHT, SEARCH_PAGE_SIZE = 76, 24
local CARD_ICON_LEFT, CARD_ICON_SIZE, CARD_ITEM_LEFT = 12, 34, 58
local GUIDE_VIEWS = {
  {key = "all", label = "All guides", width = 64},
  {key = "wowhead", label = "Wowhead", width = 64},
  {key = "wowtbcRank", label = "WoWTBC Pre-Raid", width = 105},
  {key = "realisticRank", label = "WoWTBC Realistic", width = 110},
  {key = "t1Rank", label = "WoWTBC T1", width = 78},
}
local INVENTORY_SLOTS = {
  Head = {"HeadSlot"}, Shoulders = {"ShoulderSlot"}, Back = {"BackSlot"}, Chest = {"ChestSlot"},
  Wrists = {"WristSlot"}, Hands = {"HandsSlot"}, Waist = {"WaistSlot"}, Legs = {"LegsSlot"},
  Feet = {"FeetSlot"}, Neck = {"NeckSlot"}, Rings = {"Finger0Slot", "Finger1Slot"},
  Trinkets = {"Trinket0Slot", "Trinket1Slot"}, ["1H Weapons"] = {"MainHandSlot"},
  Weapons = {"MainHandSlot"},
  ["2H Weapons"] = {"MainHandSlot"}, Offhands = {"SecondaryHandSlot"}, Idols = {"RangedSlot"},
  Ranged = {"RangedSlot"}, Relics = {"RangedSlot"},
}
BiS.inventorySlots = INVENTORY_SLOTS

function Module:RefreshItemInfo(id)
  local card = self.window and self.window:IsShown() and self.rows[id]
  local details = self.details
  if details and (not details:IsShown() or details.itemID ~= id) then details = nil end
  while card do
    card.link = Widgets.SetItemAppearance(id, card.name, card.icon, card.glow)
    if details then
      details.name:SetTextColor(card.name:GetTextColor())
      details = nil
    end
    if self.tooltipOwner == card and GameTooltip:IsOwned(card) then self:ShowItemTooltip(card, card) end
    card = card.nextMatch
  end
  if details then Widgets.SetItemAppearance(id, details.name) end
end

function Module:RefreshEquipped()
  self:UpdateDetailActions()
  self:RefreshJournal()
  if not self.window or not self.window:IsShown() then return end
  if not self.searchQuery then
    local label = self.browseCatalog.slots[self.selected].label
    local links
    for lane = 1, #INVENTORY_SLOTS[label] do
      local link = BiS.Equipped(label, lane)
      if link then links = links and (links .. "  /  " .. link) or link end
    end
    self.equipped:SetText("Equipped: " .. (links or "None in this slot"))
  end
  local catalog = self.browseCatalog
  for index, slot in ipairs(self.browseCatalog.slots) do
    local check = self.slotButtons[index].check
    local rank = self:SlotRank(catalog, slot.label, self.guideView)
    local color = EquippedRankColor(rank)
    check:SetShown(color ~= nil)
    self.slotButtons[index].checkHover:SetShown(color ~= nil)
    if color then check:SetVertexColor(unpack(color)) end
  end
  for _, card in pairs(self.rows) do
    while card do
      local owned, link = self:IsOwned(card.entry, card)
      card.equipped = link
      card.equippedLabel:SetText(owned or "")
      card.equippedLabel:SetShown(not not owned)
      local color = link and COLOR.accent or owned and OWNED_BORDER_COLOR or COLOR.card
      if card.borderColor ~= color then
        card.border:SetColorTexture(unpack(color))
        card.borderColor = color
      end
      card = card.nextMatch
    end
  end
end

function Module:SelectCard(card)
  local item = card.item
  local bonus = item.bonus or (card.suffix == card.entry.suffix and card.entry.item.bonus)
  self.url:SetText(ITEM_URL .. item[1] .. (bonus and ("?bonus=" .. bonus) or ""))
  self:HideItemTooltip()
  self:ShowDetails(card)
  self:HighlightSelection()
end

function Module:HighlightSelection()
  local selected = self.details and self.details:IsShown() and self.details.entry
  for _, card in ipairs(self.cards) do card.selected:SetShown(card.entry == selected) end
end

local function InsetCardTexture(texture)
  texture:ClearAllPoints()
  texture:SetPoint("TOPLEFT", CARD_BORDER_WIDTH, -CARD_BORDER_WIDTH)
  texture:SetPoint("BOTTOMRIGHT", -CARD_BORDER_WIDTH, CARD_BORDER_WIDTH)
end

local function CreateCard(module)
  local card = CreateFrame("Button", nil, module.content)
  card.border = Paint(card, COLOR.card)
  card.borderColor = COLOR.card
  local fill = card:CreateTexture(nil, "BACKGROUND", nil, 1)
  fill:SetColorTexture(unpack(COLOR.card))
  InsetCardTexture(fill)
  InsetCardTexture(Paint(card, COLOR.hover, "HIGHLIGHT"))
  card.selected = Widgets.Art(card, "Fade", "BORDER")
  InsetCardTexture(card.selected)
  card.selected:SetVertexColor(1, 0.65, 0.24, 0.26)
  card.glow = Widgets.Art(card, "Glow", "BORDER")
  card.glow:SetSize(58, 58)
  card.glow:SetPoint("LEFT", 0, 0)
  card.star = Widgets.Art(card, "Star", "OVERLAY")
  card.star:SetSize(16, 16)
  card.star:SetVertexColor(1, 0.8, 0.25)
  card.star:SetPoint("LEFT", 35, -15)

  local icon = card:CreateTexture(nil, "ARTWORK")
  icon:SetSize(CARD_ICON_SIZE, CARD_ICON_SIZE)
  icon:SetPoint("LEFT", CARD_ICON_LEFT, 0)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  card.icon = icon
  card.rank = Text(card, 11, COLOR.text)
  card.rank:SetPoint("RIGHT", -10, 7)
  card.rank:SetSize(116, 36)
  card.rank:SetJustifyH("RIGHT")
  card.rank:SetJustifyV("MIDDLE")
  card.rank:SetMaxLines(3)
  card.equippedLabel = Text(card, 11, COLOR.equipped)
  card.equippedLabel:SetPoint("BOTTOMRIGHT", -10, 6)
  card.name = Text(card, 15, COLOR.title)
  card.name:SetPoint("TOPLEFT", CARD_ITEM_LEFT, -10)
  card.name:SetPoint("TOPRIGHT", -222, -10)
  card.name:SetHeight(18)
  card.name:SetWordWrap(false)
  card.faction = Text(card, 11, COLOR.muted)
  card.faction:SetPoint("TOPRIGHT", -134, -13)
  card.faction:SetSize(86, 14)
  card.faction:SetJustifyH("RIGHT")
  card.faction:SetWordWrap(false)
  card.guideLabel = Text(card, 12, COLOR.accent)
  card.guideLabel:SetPoint("BOTTOMLEFT", CARD_ITEM_LEFT, 8)
  card.guideLabel:SetPoint("BOTTOMRIGHT", -130, 8)
  card.guideLabel:SetHeight(14)
  card.source = Text(card, 12, COLOR.muted)
  card.source:SetPoint("TOPLEFT", CARD_ITEM_LEFT, -33)
  card.source:SetPoint("TOPRIGHT", -130, -33)
  card.source:SetHeight(16)
  card.source:SetWordWrap(false)

  card:SetScript("OnEnter", function(self) module:ShowItemTooltip(self, self) end)
  card:SetScript("OnLeave", function() module:HideItemTooltip() end)
  card:SetScript("OnClick", function(self)
    if IsModifiedClick("CHATLINK") then
      Widgets.InsertChatLink(self.equipped or self.link)
    else
      module:SelectCard(self)
    end
  end)
  return card
end

local function LayoutCard(card, content, position, height, searching)
  if card.searchLayout == searching then return end
  card.searchLayout = searching
  local offset = -(position - 1) * (height + CARD_GAP)
  card:SetPoint("TOPLEFT", content, "TOPLEFT", 0, offset)
  card:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, offset)
  card:SetHeight(height)
  card.guideLabel:SetShown(searching)
end

local SOURCE_COLORS = {
  raid = {0.96, 0.58, 0.76}, raidQuest = {1, 0.72, 0.38},
  dungeon = {0.48, 0.72, 1}, dungeonQuest = {1, 0.82, 0.38},
  quest = {1, 0.82, 0.38}, pvp = {0.92, 0.55, 0.58},
  reputation = {0.55, 0.84, 0.66}, vendor = {1, 0.70, 0.40},
  craft = {0.48, 0.82, 0.77}, world = {0.76, 0.78, 0.84},
}

local function SourceKind(entry, source)
  local title = entry.acquisition and entry.acquisition.title or ""
  local text = (title .. " " .. source):lower()
  if text:find("raid token", 1, true) then return "raidQuest" end
  -- Several dungeon bosses fight in an arena. Their drops aren't PvP rewards.
  if text:find("dungeon drop", 1, true) then return "dungeon" end
  if text:find("pvp", 1, true) or text:find("honor vendor", 1, true)
      or text:find("arena", 1, true) then return "pvp" end
  if text:find("reputation", 1, true) or text:find("exalted", 1, true)
      or text:find("revered", 1, true) or text:find("honored", 1, true) then return "reputation" end
  if text:find("quest", 1, true) then
    if text:find("dungeon", 1, true) then return "dungeonQuest" end
    return "quest"
  end
  if text:find("raid drop", 1, true) or text:find("hyjal summit", 1, true)
      or text:find("barrow deeps", 1, true) or text:find("onyxia's lair", 1, true) then return "raid" end
  if text:find("upper blackrock spire", 1, true)
      or text:find("lower blackrock spire", 1, true) or text:find("blackrock depths", 1, true)
      or text:find("scholomance", 1, true) or text:find("stratholme", 1, true)
      or text:find("dire maul", 1, true) then return "dungeon" end
  if text:find("vendor", 1, true) or text:find("pix xizzix", 1, true)
      or text:find("undermine real", 1, true) then return "vendor" end
  if text:find("craft", 1, true) or text:find("tailoring", 1, true)
      or text:find("leatherworking", 1, true) or text:find("enchanting", 1, true) then return "craft" end
  if text:find("world drop", 1, true) or text:find("boe", 1, true) then return "world" end
end

local SOURCE_LABELS = {
  raid = "Raid drop", dungeon = "Dungeon drop", dungeonQuest = "Dungeon quest",
  quest = "Quest", pvp = "PvP vendor", reputation = "Reputation", vendor = "Vendor", craft = "Crafting", world = "World drop",
}

local function PresentSource(entry, source)
  local acquisition = entry.acquisition
  if acquisition and acquisition.title == "Wowhead source" then
    local raw = acquisition.instructions
    local lower = raw:lower()
    if lower == "tbc" or lower == "unknown" or lower == "source not listed" then
      return "Source not confirmed · " .. raw
    end
    local kind = SourceKind(entry, raw)
    if SOURCE_LABELS[kind] then return SOURCE_LABELS[kind] .. " · " .. raw, kind end
  end
  return source
end

local function RankLabel(entry, pick, wowtbcView, placement)
  local order = wowtbcView and entry.order[wowtbcView][placement] or entry.order.wowhead
  local rank = entry.rank
  if pick then rank = pick.contextLabel or (SPLIT_SLOTS[entry.slot] and pick.position) or "Set pick"
  elseif wowtbcView then rank = order == 1 and entry[wowtbcView] == "BiS" and "BiS" or "Alt" end
  local tier, qualifier
  if RANK_COLOR[rank] then
    tier = rank
  else
    -- Keep hyphenated conditions such as "Pre-Expertise Soft Cap BIS" intact.
    qualifier = rank:match("^(.+) B[iI]S$")
    if qualifier then tier = "BiS" else tier, qualifier = rank:match("^([%a ]-)%s*%-%s+(.+)$") end
    tier = tier or (rank == "BIS" and "BiS" or rank)
    if not RANK_COLOR[tier] then
      local first, rest = rank:match("^(%a+) (.+)$")
      if first == "BIS" then first = "BiS" end
      if RANK_COLOR[first] then tier, qualifier = first, rest
      elseif RANK_COLOR[rest] then tier, qualifier = rest, first end
    end
  end
  local label = tier == "Alternative BiS" and "Alt BiS" or tier == "Optional" and "Option" or tier
  if qualifier then label = label .. "\n" .. qualifier end
  local prefix = not pick and order and ("#" .. order .. "  ") or ""
  return prefix .. "|cff" .. (RANK_COLOR[tier] or RANK_COLOR.Option) .. label .. "|r"
end

local function RenderCards(module, entries, fromSet, wowtbcView)
  wipe(module.rows)
  module.content:SetWidth(module.list:GetWidth())
  local searching = module.searchQuery ~= nil
  local rowHeight = searching and SEARCH_CARD_HEIGHT or CARD_HEIGHT
  local first = searching and (module.searchPage - 1) * SEARCH_PAGE_SIZE + 1 or 1
  local count = entries and #entries - first + 1 or 0
  if searching then count = math.min(count, SEARCH_PAGE_SIZE) end
  module.empty:SetShown(count == 0)
  for position = 1, count do
    local result = entries[first + position - 1]
    local pick = fromSet and result
    local entry = pick and pick.entry or result
    local card = module.cards[position]
    if not card then
      card = CreateCard(module)
      module.cards[position] = card
    end
    LayoutCard(card, module.content, position, rowHeight, searching)
    local item, acquisition = pick and pick.item or entry.item, entry.acquisition
    local id = item[1]
    local source = searching and module.searchSources[entry] or (acquisition.title .. " · " .. acquisition.instructions)
    local kind
    source, kind = PresentSource(entry, source)
    if entry.price then source = entry.price .. " Undermine Reals · " .. source end
    if pick and pick.contextLabel then source = pick.contextLabel .. ": " .. pick.position .. " · " .. source end
    card.item, card.entry, card.setPick = item, entry, pick
    card.suffix = item.suffix or entry.suffix
    card.name:SetText(item[2])
    local faction = item.faction or entry.item.faction
    card.faction:SetText(searching and (entry.slot .. (faction and (" · " .. faction) or "")) or faction or "")
    if searching then card.guideLabel:SetText(entry.guideName) end
    card.source:SetText((source:gsub("\n", " ")))
    card.source:SetTextColor(unpack(SOURCE_COLORS[kind or SourceKind(entry, source)] or COLOR.muted))
    card.star:SetShown(module:IsWanted(entry))
    card.rank:SetText(RankLabel(entry, pick, wowtbcView, module.placement))
    card.nextMatch, module.rows[id] = module.rows[id], card
    card.link = Widgets.SetItemAppearance(id, card.name, card.icon, card.glow)
    card:Show()
  end
  for position = count + 1, #module.cards do module.cards[position]:Hide() end
  module:RefreshEquipped()
  module:HighlightSelection()

  local height = math.max(1, count * (rowHeight + CARD_GAP) - CARD_GAP)
  module.content:SetHeight(height)
  UpdateScroll(module.scroll, height - module.list:GetHeight())
end

function Module:ShowSlot(index)
  self:HideItemTooltip()
  if self.selected then SetSelected(self.slotButtons[self.selected], false) end
  if self.selected ~= index then self.placement = 1 end
  self.selected = index
  local searching = self.searchQuery ~= nil
  SetSelected(self.slotButtons[index], not searching)
  if self.showingSearch ~= searching then
    self.showingSearch = searching
    for key, button in pairs(self.viewButtons) do
      button:SetShown(not searching and self.browseCatalog.guideViews[key] == true)
    end
    self.equipped:SetShown(not searching)
    self.empty:SetText(searching and "No matching items in any installed guide." or "No picks for this slot in this guide.")
  end
  if searching then
    self.wowheadSetButton:Hide()
    for _, button in ipairs(self.placementButtons) do button:Hide() end
    self.heading:SetText("Search results")
    self.note:SetPoint("TOPRIGHT", 0, -25)
    if self.searchResultsQuery ~= self.searchQuery then
      self.searchResults = self.searchResults or {}
      self.searchSources = self.searchSources or {}
      FindItems(self.searchQuery, self.searchResults, self.searchSources)
      self.searchResultsQuery, self.searchPage = self.searchQuery, 1
    end
    local count = #self.searchResults
    self.note:SetText(("%d %s across all installed classes and specs."):format(count, count == 1 and "match" or "matches"))
    local pages, paging = math.ceil(count / SEARCH_PAGE_SIZE), self.searchPaging
    paging:SetShown(pages > 1)
    if pages > 1 then
      local page = self.searchPage
      paging.label:SetText(("Page %d / %d"):format(page, pages))
      paging.previous:SetEnabled(page > 1)
      paging.next:SetEnabled(page < pages)
      paging.previous:SetAlpha(page > 1 and 1 or 0.45)
      paging.next:SetAlpha(page < pages and 1 or 0.45)
    end
    RenderCards(self, self.searchResults)
    return
  end
  self.searchPaging:Hide()
  self.searchResultsQuery = nil

  local slot = self.browseCatalog.slots[index]
  self.heading:SetText(slot.label)
  local view = self.guideView
  local wowtbc = view == "wowtbcRank" or view == "realisticRank" or view == "t1Rank"
  local sets = view == "wowhead" and self.browseCatalog.wowhead.sets
  local setIndex = sets and self.wowheadSet
  self.wowheadSetButton:SetShown(not not sets)
  if setIndex and sets[setIndex].contextLabel and not slot.wowheadSets[setIndex] then
    self.wowheadSet, setIndex = nil, nil
  end
  if sets then self.wowheadSetLabel:SetText(setIndex and sets[setIndex].name or "Slot rankings") end
  self.note:SetPoint("TOPRIGHT", sets and -(self.wowheadSetButton:GetWidth() + 8) or 0, -25)
  local split = wowtbc and SPLIT_SLOTS[slot.label]
  for lane, button in ipairs(self.placementButtons) do
    button:SetShown(not not split)
    if split then
      button.label:SetText(split .. " " .. lane)
      SetSelected(button, lane == self.placement)
    end
  end
  local note = setIndex and sets[setIndex].note or slot.note
  if wowtbc then
    note = "# = guide order, not a DPS rank."
    if slot[view].combinedWeapon then
      note = "# = position in WoWTBC's combined weapon list."
    elseif slot[view].alternativesOnly then
      note = "Off-hand alternatives for a one-handed weapon."
    end
  end
  self.note:SetText(note or "")
  local entries = slot[view]
  if setIndex then entries = slot.wowheadSets[setIndex]
  elseif wowtbc then entries = entries[self.placement] end
  if entries and Addon.db.char.bisPreferences then
    self.filteredEntries = self.filteredEntries or {}
    local filtered = self.filteredEntries
    wipe(filtered)
    for _, result in ipairs(entries) do
      if not self:IsExcluded(result.entry or result) then filtered[#filtered + 1] = result end
    end
    entries = filtered
  end
  RenderCards(self, entries, setIndex, wowtbc and view)
end

local function CreateSlotList(module, surface)
  local nav = CreateFrame("Frame", nil, surface)
  nav:SetPoint("TOPLEFT", 1, -NAV_TOP)
  nav:SetWidth(145)
  Paint(nav, COLOR.panel)
  Text(nav, 10, COLOR.accent, "GEAR SLOTS"):SetPoint("TOPLEFT", 18, -13)
  module.slotButtons = {}
  module.nav = nav
end

local function ShowCheckTooltip(frame)
  GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
  GameTooltip:SetText("Equipped gear rank")
  for rank, meaning in ipairs(CHECK_MEANINGS) do
    GameTooltip:AddLine(meaning, unpack(EquippedRankColor(rank)))
  end
  GameTooltip:Show()
end

local function HideCheckTooltip(frame)
  if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
end

local function UpdateSlotButtons(module)
  local buttons, slots = module.slotButtons, module.browseCatalog.slots
  for index, slot in ipairs(slots) do
    local button = buttons[index]
    if not button then
      button = CreateSelectionButton(module.nav, function()
        if module.searchQuery then
          module:SetSearchText("")
          module.searchBox:ClearFocus()
          module:ShowSlot(index)
        elseif module.selected ~= index then
          module:ShowSlot(index)
        end
      end)
      button.icon = button:CreateTexture(nil, "ARTWORK")
      button.icon:SetPoint("LEFT", 6, 0)
      button.label:SetPoint("LEFT", 25, 0)
      button.check = Widgets.Art(button, "Check")
      button.check:SetSize(13, 13)
      button.check:SetPoint("RIGHT", -2, 0)
      local hover = CreateFrame("Frame", nil, button)
      hover:SetAllPoints(button.check)
      hover:SetMouseMotionEnabled(true)
      hover:SetMouseClickEnabled(false)
      hover:SetScript("OnEnter", ShowCheckTooltip)
      hover:SetScript("OnLeave", HideCheckTooltip)
      hover:SetScript("OnHide", HideCheckTooltip)
      button.checkHover = hover
      buttons[index] = button
    end
    button.label:SetText(slot.label)
    local _, texture = GetInventorySlotInfo(INVENTORY_SLOTS[slot.label][1])
    button.icon:SetTexture(texture)
    SetSelected(button, false)
    button:Show()
  end
  for index = #slots + 1, #buttons do buttons[index]:Hide() end
end

local function ViewButton(parent, text, width, onClick)
  local button, label = Action(parent, text, width, 20, 10, onClick)
  button.label = label
  button.selection = Paint(button, COLOR.selected, "ARTWORK")
  local marker = button:CreateTexture(nil, "ARTWORK")
  marker:SetPoint("BOTTOMLEFT", 1, 1)
  marker:SetPoint("BOTTOMRIGHT", -1, 1)
  marker:SetHeight(2)
  marker:SetColorTexture(unpack(COLOR.accent))
  button.marker = marker
  return button
end

local function CreateGuideViews(module, body)
  local views = {}
  for _, view in ipairs(GUIDE_VIEWS) do
    local button = ViewButton(body, view.label, view.width, function()
      local previous = module.guideView
      if previous == view.key then return end
      SetSelected(views[previous], false)
      module.guideView = view.key
      SetSelected(views[view.key], true)
      module:ShowSlot(module.selected)
    end)
    views[view.key] = button
  end
  module.viewButtons = views

  local button, label = Action(body, "Slot rankings", 130, 20, 10, function(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
      local function ChooseSet(index)
        module.wowheadSet = index ~= 0 and index or nil
        local set = module.browseCatalog.wowhead.sets[index]
        if set and set.contextLabel then
          local label = set.picks[1][2]
          for slotIndex, slot in ipairs(module.browseCatalog.slots) do
            if slot.label == label then
              module:ShowSlot(slotIndex)
              return
            end
          end
        end
        module:ShowSlot(module.selected)
      end
      local function IsSetSelected(index) return (module.wowheadSet or 0) == index end
      local guide = module.browseCatalog.wowhead
      if #guide.slots > 0 then menu:CreateRadio("Slot rankings", IsSetSelected, ChooseSet, 0) end
      for index, set in ipairs(guide.sets) do
        menu:CreateRadio(set.name, IsSetSelected, ChooseSet, index)
      end
    end)
  end)
  button:SetPoint("TOPRIGHT", 0, -26)
  module.wowheadSetButton, module.wowheadSetLabel = button, label

  module.placementButtons = {}
  for lane = 1, 2 do
    local placement = lane
    local button = ViewButton(body, nil, 58, function()
      if module.placement == placement then return end
      module.placement = placement
      module:ShowSlot(module.selected)
    end)
    button:SetPoint("TOPRIGHT", (lane - 2) * 62, -26)
    button:Hide()
    module.placementButtons[lane] = button
  end
end

local function CreateSearchPaging(module, body)
  local paging = CreateFrame("Frame", nil, body)
  paging:SetSize(188, 20)
  paging:SetPoint("TOPRIGHT")
  local function Move(step)
    module.searchPage = module.searchPage + step
    module:ShowSlot(module.selected)
  end
  paging.previous = Action(paging, "Previous", 58, 20, 10, function() Move(-1) end)
  paging.previous:SetPoint("LEFT")
  paging.next = Action(paging, "Next", 46, 20, 10, function() Move(1) end)
  paging.next:SetPoint("RIGHT")
  paging.label = Text(paging, 11, COLOR.muted)
  paging.label:SetPoint("CENTER", 6, 0)
  paging:Hide()
  module.searchPaging = paging
end

local function CreateItemList(module, surface, nav)
  local body = CreateFrame("Frame", nil, surface)
  module.itemBody = body
  body:SetPoint("TOPLEFT", nav, "TOPRIGHT", 18, -11)
  body:SetPoint("BOTTOMRIGHT", -18, 70)
  module.heading = Text(body, 18, COLOR.title)
  module.heading:SetPoint("TOPLEFT")
  module.note = Text(body, 11, COLOR.text)
  module.note:SetPoint("TOPLEFT", 0, -25)
  module.note:SetPoint("TOPRIGHT", 0, -25)
  CreateGuideViews(module, body)
  CreateSearchPaging(module, body)
  module.equipped = Text(body, 11, COLOR.muted)
  module.equipped:SetPoint("TOPLEFT", 0, -58)
  module.equipped:SetPoint("TOPRIGHT", 0, -58)

  local list = CreateFrame("Frame", nil, body)
  list:SetPoint("TOPLEFT", 0, -88)
  list:SetPoint("BOTTOMRIGHT", -14, 0)
  module.empty = Text(list, 13, COLOR.muted)
  module.empty:SetPoint("TOPLEFT", 10, -12)
  local content = CreateFrame("Frame", nil, list)
  content:SetPoint("TOPLEFT")
  content:SetSize(1, 1)
  local scroll = CreateScroll(body, list, content, CARD_HEIGHT + CARD_GAP)

  module.list, module.content, module.scroll = list, content, scroll
  module.cards, module.rows = {}, {}
end

function Module:LayoutSlotList()
  local height = self.surface:GetHeight() - NAV_TOP - NAV_BOTTOM
  self.nav:SetHeight(height)
  local count = #self.browseCatalog.slots
  local step = math.min(32, math.floor((height - 32) / count))
  for index = 1, count do
    local button = self.slotButtons[index]
    local y = -32 - (index - 1) * step
    button:SetPoint("TOPLEFT", 10, y)
    button:SetPoint("TOPRIGHT", -10, y)
    button:SetHeight(step - 2)
    local iconSize = math.min(16, step - 3)
    button.icon:SetSize(iconSize, iconSize)
  end
end

function Module:BuildItemList()
  CreateSlotList(self, self.surface)
  CreateItemList(self, self.surface, self.nav)
end

function Module:LayoutItemList()
  self:LayoutSlotList()

  local list, content = self.list, self.content
  content:SetWidth(list:GetWidth())
  UpdateScroll(self.scroll, content:GetHeight() - list:GetHeight(), self.scroll:GetValue())
end

function Module:UpdateItemList()
  local catalog = self.browseCatalog
  self.wowheadSetButton:SetWidth(catalog.phase and 172 or 130)
  UpdateSlotButtons(self)
  self:LayoutSlotList()
  local x = 0
  for index = #GUIDE_VIEWS, 1, -1 do
    local view = GUIDE_VIEWS[index]
    local button = self.viewButtons[view.key]
    local available = catalog.guideViews[view.key] == true
    button:SetShown(available and not self.showingSearch)
    if available then
      button:ClearAllPoints()
      button:SetPoint("TOPRIGHT", -x, 0)
      SetSelected(button, view.key == self.guideView)
      x = x + view.width + 4
    end
  end
end
