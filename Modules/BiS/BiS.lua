local _, addonTable = ...
local Addon = addonTable.Addon
local highlight = addonTable.BiSHighlight
local packs, catalogs = {}, {}
for key in pairs(addonTable.BiSGuides) do packs[#packs + 1] = key end
table.sort(packs)
local DEFAULT_GUIDES = {DRUID = "druid-balance", PALADIN = "paladin-retribution"}

local Module = Addon:NewModule("BiS")
Module.displayName = "Best in Slot"
Module.description = "Browse pre-raid gear guides by class and specialization."

local ESCAPE_FRAME = "FictiveFixesForeverBiSEscapeFrame"
local ITEM_URL = "https://www.wowhead.com/forever/item="
local RANK_COLOR = {BiS = "ffd064", ["Alternative BiS"] = "ffd064", Great = "8ee4ac", Good = "90c7ff", Option = "c4c8d1"}
local WINDOW_WIDTH, WINDOW_HEIGHT = 920, 600
local MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT = 900, 500
local DETAIL_WIDTH, DETAIL_HEIGHT, DETAIL_GAP = 300, 382, 10
local CONTENT_SCALE_MIN, CONTENT_SCALE_MAX, CONTENT_SCALE_STEP = 80, 120, 5
local NAV_TOP, NAV_BOTTOM = 63, 60
local CARD_HEIGHT, CARD_GAP = 80, 6
local CARD_RANK_LEFT, CARD_RANK_WIDTH = 10, 88
local CARD_ICON_LEFT, CARD_ICON_SIZE = CARD_RANK_LEFT + CARD_RANK_WIDTH + 10, 34
local CARD_ITEM_LEFT, CARD_RIGHT_PADDING = CARD_ICON_LEFT + CARD_ICON_SIZE + 12, 12
local CARD_ITEM_Y = 6 -- Leave room below the item line for secondary labels.
local CARD_BADGE_PADDING, CARD_BADGE_GAP = 5, 2
local GUIDE_BADGE_HEIGHT, GUIDE_BADGE_GAP = 13, 4
local TOOLTIP_GAP, COMPARE_GAP, COMPARE_HEADER = 8, 4, 24
local COLOR = {
  border = {0.22, 0.28, 0.35}, canvas = {0.045, 0.06, 0.08}, panel = {0.065, 0.085, 0.11},
  badgeBorder = {0.92, 0.26, 0.28},
  card = {0.085, 0.11, 0.15}, hover = {0.38, 0.63, 0.86, 0.14}, selected = {0.14, 0.20, 0.26},
  accent = {1, 0.68, 0.36}, title = {0.94, 0.96, 0.98}, text = {0.81, 0.86, 0.91},
  muted = {0.68, 0.74, 0.81}, equipped = {0.56, 0.89, 0.69},
}
local WOWTBC_COLOR = {0.50, 0.79, 1}
local GUIDE_BADGES = {
  {key = "wowhead", name = "Wowhead", color = {1, 0.59, 0.56}},
  {key = "wowtbcRank", name = "WoWTBC.gg Pre-Raid", short = "WoWTBC Pre-Raid", color = WOWTBC_COLOR},
  {key = "realisticRank", name = "WoWTBC.gg Realistic", short = "WoWTBC Realistic", color = WOWTBC_COLOR},
}
local GUIDE_VIEWS = {
  {key = "all", label = "All guides", width = 64},
  {key = "wowhead", label = "Wowhead", width = 64},
  {key = "wowtbcRank", label = "WoWTBC Pre-Raid", width = 105},
  {key = "realisticRank", label = "WoWTBC Realistic", width = 110},
}
local SPLIT_SLOTS = {Rings = "Ring", Trinkets = "Trinket"}
local INVENTORY_SLOTS = {
  Head = {"HeadSlot"}, Shoulders = {"ShoulderSlot"}, Back = {"BackSlot"}, Chest = {"ChestSlot"},
  Wrists = {"WristSlot"}, Hands = {"HandsSlot"}, Waist = {"WaistSlot"}, Legs = {"LegsSlot"},
  Feet = {"FeetSlot"}, Neck = {"NeckSlot"}, Rings = {"Finger0Slot", "Finger1Slot"},
  Trinkets = {"Trinket0Slot", "Trinket1Slot"}, ["1H Weapons"] = {"MainHandSlot"},
  Weapons = {"MainHandSlot"},
  ["2H Weapons"] = {"MainHandSlot"}, Offhands = {"SecondaryHandSlot"}, Idols = {"RangedSlot"},
  Ranged = {"RangedSlot"}, Relics = {"RangedSlot"},
}

table.insert(UISpecialFrames, ESCAPE_FRAME)

local function HasSuffix(name, suffix)
  if not name then return false end
  if type(suffix) == "string" then return name:find(suffix, -#suffix, true) ~= nil end
  for _, roll in ipairs(suffix) do
    if name:find(roll, -#roll, true) then return true end
  end
  return false
end

local function SuffixLabel(suffix)
  return (type(suffix) == "string" and suffix or table.concat(suffix, ",")):sub(2)
end

local function LinkName(link)
  return link:match("|h%[(.-)%]|h")
end

function Module:IsAvailable()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

local WOWTBC_SLOTS = {
  head = "Head", neck = "Neck", shoulder = "Shoulders", back = "Back", chest = "Chest",
  wrist = "Wrists", hands = "Hands", waist = "Waist", legs = "Legs", feet = "Feet",
  ["finger 1"] = "Rings", ["finger 2"] = "Rings", ["trinket 1"] = "Trinkets", ["trinket 2"] = "Trinkets",
  ["off hand"] = "Offhands",
}

local function BuildCatalog(pack)
  local data, wowtbc = pack.wowhead, pack.wowtbc
  local sets = data and data.sets
  local slots, bySlot, items, guideViews = {}, {}, {}, {all = true}
  local function GetSlot(label)
    local slot = bySlot[label]
    if not slot then
      slot = {label = label, all = {}, wowhead = {}, wowtbcRank = {{}, {}}, realisticRank = {{}, {}}, byItem = {}}
      if sets then slot.wowheadSets = {} end
      slots[#slots + 1], bySlot[label] = slot, slot
    end
    return slot
  end
  local function AddEntry(slot, item)
    local id = item[1]
    local entry = {slot = slot.label, item = item, suffix = item.suffix, order = {}}
    local list = slot.all
    list[#list + 1] = entry
    slot.byItem[id] = entry
    -- For items usable in multiple slots, badges use the first listed placement.
    if not items[id] then items[id] = entry end
    return entry
  end

  if data then
    guideViews.wowhead = true
    for _, source in ipairs(data.slots) do
      local slot = GetSlot(source.label)
      slot.note = source.note
      for position, row in ipairs(source.rows) do
        for _, item in ipairs(row[3]) do
          local primary = slot.byItem[item[1]]
          local entry
          if primary and primary.suffix == item.suffix then
            -- A guide can give one item several ranks. Keep each row in
            -- Wowhead, but only the first in All guides and tracking.
            entry = {slot = slot.label, item = item, suffix = item.suffix, order = {}, repeated = true}
            if not primary.wowheadRepeats then primary.wowheadRepeats = {} end
            primary.wowheadRepeats[#primary.wowheadRepeats + 1] = entry
          else
            entry = AddEntry(slot, item)
          end
          entry.wowhead, entry.companion = row[1], row.companion
          entry.order.wowhead = position
          slot.wowhead[#slot.wowhead + 1] = entry
          entry.wowheadSource = item.source or row[2]
        end
      end
    end
    if sets then
      for setIndex, set in ipairs(sets) do
        for _, pick in ipairs(set.picks) do
          local slot, item = GetSlot(pick[2]), pick[3]
          local entry = slot.byItem[item[1]] or AddEntry(slot, item)
          entry.wowheadSource = entry.wowheadSource or pick[4]
          entry.wowheadUnranked = entry.wowheadUnranked or set.contextLabel or "Set pick"
          local entries = slot.wowheadSets[setIndex]
          if not entries then entries = {}; slot.wowheadSets[setIndex] = entries end
          entries[#entries + 1] = {entry = entry, item = item, position = pick[1], source = pick[4], contextLabel = set.contextLabel}
        end
      end
    end
  end

  if wowtbc then
    for mode = 1, 2 do
      local list = wowtbc.lists[mode]
      local rankKey = mode == 1 and "wowtbcRank" or "realisticRank"
      if list then guideViews[rankKey] = true end
      for _, placement in ipairs(list or {}) do
        local position = placement[1]
        local lane = position:sub(-2) == " 2" and 2 or 1
        local label = position == "ranged" and (pack.rangedSlot or "Ranged") or WOWTBC_SLOTS[position]
        if position == "weapon" or position == "main hand" then label = pack.weaponSlot end
        if not label and position ~= "weapon" and position ~= "main hand" then
          error("Unknown WoWTBC.gg placement: " .. position)
        end
        for index = 2, #placement do
          local id = placement[index]
          local info = wowtbc.items[id]
          local slot = GetSlot(label or (info.twoHanded and "2H Weapons" or "1H Weapons"))
          if position == "weapon" and not label then slot[rankKey].combinedWeapon = true end
          local entry = slot.byItem[id] or AddEntry(slot, {id, info[1], faction = info.faction, suffix = info.suffix})
          entry.wowtbc = info
          local entries = slot[rankKey][lane]
          entries[#entries + 1] = entry
          local order = entry.order[rankKey]
          if not order then order = {}; entry.order[rankKey] = order end
          order[lane] = index - 1
          if index == 2 or not entry[rankKey] then entry[rankKey] = index == 2 and "BiS" or "Alternative" end
        end
      end
    end
  end

  local function CompleteEntry(entry)
    local guides = {}
    entry.badgeLabels = {}
    for index, guide in ipairs(GUIDE_BADGES) do
      local rank = entry[guide.key] or (guide.key == "wowhead" and entry.wowheadUnranked)
      if rank then
        guides[#guides + 1] = guide.name .. ": " .. rank
        local order = entry.order[guide.key]
        if SPLIT_SLOTS[entry.slot] and guide.key ~= "wowhead" then
          order = (order[1] or "–") .. "/" .. (order[2] or "–")
        elseif guide.key ~= "wowhead" then
          order = order[1]
        end
        local label = rank == "Alternative" and "Alt" or rank == "Alternative BiS" and "Alt BiS" or rank
        entry.badgeLabels[index] = (guide.short or guide.name) .. (order and (" #" .. order) or "") .. ": " .. label
      end
    end
    entry.guides = table.concat(guides, "  ·  ")
    entry.rank = entry.wowhead or entry.wowheadUnranked
      or ((entry.wowtbcRank == "BiS" or entry.realisticRank == "BiS") and "BiS" or "Alt")
    local id = entry.item[1]
    entry.price = data and data.reals and data.reals[id]
    entry.acquisition = data and data.acquisition and data.acquisition[id]
    if not entry.acquisition and entry.wowheadSource then
      local source = entry.wowheadSource
      entry.acquisition = {title = "Wowhead source", instructions = source, detail = highlight("key", source)}
    end
    local info = entry.wowtbc
    if info then
      local requirement = info.requirement and ("\nRequires " .. info.requirement .. ".") or ""
      entry.wowtbcSource = info[2] .. (info[3] and ("  ·  " .. info[3]) or "") .. requirement
      if not entry.acquisition then
        entry.acquisition = {
          title = info[3] or "Acquisition",
          instructions = info[2] .. requirement,
          detail = highlight(info[3] and info[3]:match("^Quest") and "quest" or "key", info[2]) .. requirement,
        }
      end
    end
  end
  for _, slot in ipairs(slots) do
    slot.byItem = nil
    for _, entry in ipairs(slot.all) do
      CompleteEntry(entry)
      if entry.wowheadRepeats then
        for _, repeated in ipairs(entry.wowheadRepeats) do
          repeated.wowtbc = entry.wowtbc
          repeated.wowtbcRank, repeated.realisticRank = entry.wowtbcRank, entry.realisticRank
          repeated.order.wowtbcRank, repeated.order.realisticRank = entry.order.wowtbcRank, entry.order.realisticRank
          CompleteEntry(repeated)
        end
      end
    end
  end
  return {slots = slots, items = items, guideViews = guideViews, pack = pack, name = pack.spec .. " " .. pack.className}
end

local function GetCatalog(key)
  if not catalogs[key] then catalogs[key] = BuildCatalog(addonTable.BiSGuides[key]) end
  return catalogs[key]
end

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

local function SizeSurface(surface, shell, percent)
  local scale = percent / 100
  surface:SetScale(scale)
  surface:SetSize(shell:GetWidth() / scale, shell:GetHeight() / scale)
end

local function CreateSurface(shell, percent)
  local surface = CreateFrame("Frame", nil, shell)
  surface:SetPoint("TOPLEFT", shell, "TOPLEFT")
  SizeSurface(surface, shell, percent)
  return surface
end

local function Text(frame, size, color, value)
  local text = frame:CreateFontString(nil, "OVERLAY")
  text:SetFont(STANDARD_TEXT_FONT, size)
  text:SetTextColor(unpack(color))
  text:SetJustifyH("LEFT")
  if value then text:SetText(value) end
  return text
end

local function CreateGuideBadgeStrip(parent, width)
  local strip = CreateFrame("Frame", nil, parent)
  if width then strip:SetWidth(width) end
  strip.badges = {}
  return strip
end

local function SetGuideBadges(strip, entry, stacked)
  local limit = not stacked and strip:GetWidth()
  local padding = stacked and CARD_BADGE_PADDING or 0
  local x, y, widest = padding, padding, 0
  for index, guide in ipairs(GUIDE_BADGES) do
    local label, badge = entry.badgeLabels[index], strip.badges[index]
    if label then
      if not badge then
        badge = CreateFrame("Frame", nil, strip)
        badge.label = Text(badge, 9, guide.color)
        if stacked then
          badge.label:SetPoint("LEFT")
        else
          Paint(badge, guide.color):SetAlpha(0.16)
          badge.label:SetPoint("CENTER")
        end
        strip.badges[index] = badge
      end
      badge.label:SetText(stacked and (label:gsub("%s*%-%s+.+$", "")) or label)
      local width = math.ceil(badge.label:GetStringWidth()) + (stacked and 0 or 8)
      if stacked then
        widest = math.max(widest, width)
      elseif x > 0 and x + width > limit then
        x, y = 0, y + GUIDE_BADGE_HEIGHT + GUIDE_BADGE_GAP
      end
      badge:SetSize(width, GUIDE_BADGE_HEIGHT)
      badge:ClearAllPoints()
      badge:SetPoint("TOPLEFT", strip, "TOPLEFT", x, -y)
      badge:Show()
      if stacked then
        y = y + GUIDE_BADGE_HEIGHT + CARD_BADGE_GAP
      else
        x = x + width + GUIDE_BADGE_GAP
      end
    elseif badge then
      badge:Hide()
    end
  end
  if stacked then
    strip:SetSize(widest + 2 * padding, y + padding - CARD_BADGE_GAP)
  else
    strip:SetHeight(y + GUIDE_BADGE_HEIGHT)
  end
end

local function CreateBadge(parent, width, height, fontSize)
  local tag = CreateFrame("Frame", nil, parent)
  tag:SetSize(width or 18, height or 10)
  tag:SetFrameLevel(parent:GetFrameLevel() + 4)
  Panel(tag, COLOR.canvas, COLOR.badgeBorder)
  tag.label = Text(tag, fontSize or 8, COLOR.title, "|cff" .. RANK_COLOR.BiS .. "BIS|r")
  tag.label:SetPoint("CENTER")
  return tag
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

local function MatchesItemRoll(badge, link)
  return not badge.suffix or (link and HasSuffix(LinkName(link), badge.suffix))
end

local function MatchQuestLogReward(items, id, kind, index, questID)
  if not id then return nil end
  local entry = items[id]
  if not entry then return false end
  if not entry.suffix then return entry end
  local link = GetQuestLogItemLink(kind, index, questID)
  if not link then return nil end
  return MatchesItemRoll(entry, link) and entry or false
end

local function MatchesQuestReward(items, button, questLog, position)
  if not button:IsShown() or button.objectType ~= "item" then return false end
  local kind = button.type
  if kind ~= "choice" and kind ~= "reward" then return false end
  local index = button:GetID()
  if questLog then
    -- The choice data includes currencies; tooltip/link indexes count only items.
    local query = kind == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
    local id = select(6, query(kind == "choice" and position or index, button.questID))
    return MatchQuestLogReward(items, id, kind, index, button.questID)
  end
  local _, _, _, _, _, id = GetQuestItemInfo(kind, index)
  local badge = items[id]
  return badge and (not badge.suffix or MatchesItemRoll(badge, GetQuestItemLink(kind, index)))
end

local function ClearQuestRewardTags(module)
  if not module.questRewardTags then return end
  for _, tag in pairs(module.questRewardTags) do tag:Hide() end
end

local function RefreshQuestRewardTags(module)
  if not module.showBadges then return end
  local rewards, questLog = QuestInfoFrame.rewardsFrame, QuestInfoFrame.questLog
  -- Log details render before their containing window is opened.
  if not rewards:IsShown() or (not questLog and not rewards:IsVisible()) then
    ClearQuestRewardTags(module)
    return
  end

  local tags, items = module.questRewardTags, module.trackedCatalog.items
  for position, button in ipairs(rewards.RewardButtons) do
    local matches = MatchesQuestReward(items, button, questLog, position)
    local tag = tags[button]
    if matches and not tag then
      tag = CreateBadge(button)
      tag:SetPoint("CENTER", button.Icon, "CENTER")
      tag:SetScale(button.smallItemButton and 1.4 or 1.6)
      tags[button] = tag
    end
    if tag then tag:SetShown(not not matches) end
  end
end

local function AttachQuestRewardTags(module)
  if not module.questRewardTags then
    module.questRewardTags = {}
    local function Refresh() RefreshQuestRewardTags(module) end
    -- Quest templates capture the renderer; item data updates call it by its global name.
    hooksecurefunc("QuestInfo_Display", function(template)
      if template ~= QUEST_TEMPLATE_MAP_DETAILS then Refresh() end
    end)
    hooksecurefunc("QuestInfo_ShowRewards", Refresh)
  end
  RefreshQuestRewardTags(module)
end

local function FindGuideQuestReward(module, questID)
  if not HaveQuestData(questID) then return nil end
  local items = module.trackedCatalog.items
  local itemIndex, pending = 0, false
  for index = 1, GetNumQuestLogChoices(questID, true) do
    if GetQuestLogChoiceInfoLootType(index, questID) == 0 then
      itemIndex = itemIndex + 1
      local id = select(6, GetQuestLogChoiceInfo(index, questID))
      local entry = MatchQuestLogReward(items, id, "choice", itemIndex, questID)
      if entry then return entry end
      pending = pending or entry == nil
    end
  end
  for index = 1, GetNumQuestLogRewards(questID) do
    local id = select(6, GetQuestLogRewardInfo(index, questID))
    local entry = MatchQuestLogReward(items, id, "reward", index, questID)
    if entry then return entry end
    pending = pending or entry == nil
  end
  if not pending then return false end
end

local function HasGuideReward(module, questID)
  local matches = module.questTitleMatches
  if matches[questID] == nil then matches[questID] = not not FindGuideQuestReward(module, questID) end
  return matches[questID]
end

local function SetMapBadgePadding(row, tag, padding)
  local oldPadding = tag.mapPadding or 0
  if oldPadding == padding then return end
  local bottomPadding = (row.bottomPadding or 0) - oldPadding + padding
  row.bottomPadding = bottomPadding ~= 0 and bottomPadding or nil
  tag.mapPadding = padding
  return true
end

local function RefreshQuestTitleTags(module)
  local tags = module.questTitleTags
  local contents = QuestScrollFrame.Contents
  local needsLayout

  local function Mark(row, title, marker, inMap)
    local tag = tags[row]
    if not tag then
      tag = CreateBadge(row, 22, 12, 10)
      tags[row] = tag
    end
    local anchor = marker or title
    if tag.anchor ~= anchor then
      tag:ClearAllPoints()
      if marker and inMap then
        tag:SetPoint("TOP", marker, "BOTTOM", 0, -1)
      elseif marker then
        tag:SetPoint("RIGHT", marker, "LEFT", -2, 0)
      else
        tag:SetPoint("TOPRIGHT", title, "TOPLEFT", -3, 0)
      end
      tag.anchor = anchor
    end
    tag.currentQuestRow = true
    tag:Show()
    return tag
  end

  if module.showBadges then
    for row in QuestScrollFrame.titleFramePool:EnumerateActive() do
      if HasGuideReward(module, row.questID) then
        local marker = contents:FindButtonByQuestID(row.questID)
        if marker and not marker:IsShown() then marker = nil end
        local tag = Mark(row, row.Text, marker, true)
        local rowBottom, badgeBottom = row:GetBottom(), tag:GetBottom()
        -- Native rows can overlap by up to 6 pixels. Reserve room in compact rows.
        local padding = marker and rowBottom and badgeBottom and math.max(0, rowBottom - badgeBottom + 6) or 0
        if SetMapBadgePadding(row, tag, padding) then needsLayout = true end
      end
    end
    -- Follow laid-out blocks only; the tracker's pool also contains auto-quest alerts.
    local block = QuestObjectiveTracker.firstBlock
    while block do
      if block.poiQuestID and HasGuideReward(module, block.poiQuestID) then
        Mark(block, block.HeaderText, block.poiButton)
      end
      block = block.nextBlock
    end
  end
  for row, tag in pairs(tags) do
    if not tag.currentQuestRow then
      tag:Hide()
      if SetMapBadgePadding(row, tag, 0) then needsLayout = true end
    end
    tag.currentQuestRow = nil
  end
  if needsLayout then contents:Layout() end
end

local QUESTIE_BIS_PREFIX = "|cffff696d[BIS]|r "

local function RefreshQuestieTitles(module)
  local refresh = module.refreshQuestieTitles
  if refresh then refresh() end
end

local function AttachQuestieTitleBadges(module)
  if not QuestieLoader then return end
  local builder = QuestieLoader:ImportModule("LineBuilder")
  local tracker = QuestieLoader:ImportModule("QuestieTracker")
  local lines = QuestieLoader:ImportModule("TrackerLinePool")
  if not (builder.AddTitle and tracker.Update and lines.ForEachQuestTitleLine) then return end

  local addTitle = builder.AddTitle
  -- Put the badge in the title before Questie measures and wraps it.
  builder.AddTitle = function(options)
    if module.showBadges and options.clickMode == "quest" and HasGuideReward(module, options.target.Id) then
      options.text = QUESTIE_BIS_PREFIX .. options.text
    end
    return addTitle(options)
  end

  local combatQueue = QuestieLoader:ImportModule("QuestieCombatQueue")
  local redrawQueued
  module.refreshQuestieTitles = function()
    local needsRedraw
    lines.ForEachQuestTitleLine(function(line)
      if needsRedraw then return end
      local tagged = line.label:GetText():sub(1, #QUESTIE_BIS_PREFIX) == QUESTIE_BIS_PREFIX
      needsRedraw = tagged ~= (module.showBadges and HasGuideReward(module, line.Quest.Id) or false)
    end)
    if not needsRedraw or redrawQueued then return end
    if InCombatLockdown() then
      redrawQueued = combatQueue:Queue(function()
        redrawQueued = nil
        tracker:Update()
      end)
    else
      tracker:Update()
    end
  end
end

local function AttachQuestTitleTags(module)
  if not module.questTitleTags then
    module.questTitleTags, module.questTitleMatches = {}, {}
    local function Refresh() RefreshQuestTitleTags(module) end
    hooksecurefunc("QuestLogQuests_Update", Refresh)
    hooksecurefunc(QuestObjectiveTracker, "EndLayout", Refresh)
    AttachQuestieTitleBadges(module)
  end
  RefreshQuestTitleTags(module)
  RefreshQuestieTitles(module)
end

local function ShowBiSNotice(module, text)
  local frame = module.noticeFrame
  if not frame then
    frame = CreateFrame("MessageFrame", nil, UIParent)
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 24, -96)
    frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -96)
    frame:SetHeight(120)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    frame:SetFont(STANDARD_TEXT_FONT, 34, "OUTLINE")
    frame:SetJustifyH("CENTER")
    frame:SetInsertMode("TOP")
    frame:SetFading(true)
    frame:SetTimeVisible(5)
    frame:SetFadeDuration(1)
    module.noticeFrame = frame
  end
  frame:AddMessage(text, 1, 0.82, 0.36)
  PlaySound(SOUNDKIT.UI_EPICLOOT_TOAST, "SFX")
end

local function NotifyAcceptedQuests(module)
  local quests = module.pendingQuestNotices
  for questID in pairs(quests) do
    local entry = FindGuideQuestReward(module, questID)
    if entry ~= nil then
      quests[questID] = nil
      if entry then
        local title = C_QuestLog.GetTitleForQuestID(questID) or ("Quest #" .. questID)
        ShowBiSNotice(module, "BIS quest: " .. title .. " — " .. entry.item[2])
      end
    end
  end
end

function Module:OnQuestAccepted(_, questID)
  self.pendingQuestNotices[questID] = true
  if not HaveQuestData(questID) then C_QuestLog.RequestLoadQuestByID(questID) end
  -- The accepted quest's rewards may not be ready until after the event.
  self:OnQuestTitleDataChanged()
end

function Module:OnQuestRemoved(_, questID)
  self.pendingQuestNotices[questID] = nil
end

function Module:OnQuestDataLoaded(_, questID, success)
  if not success then self.pendingQuestNotices[questID] = nil end
  self:OnQuestTitleDataChanged()
end

local function BuildSelfLootPatterns()
  local patterns = {}
  local fields = {s = "|Hitem:%d+[^|]*|h%[([^|]+)%]|h", d = "%d+"}
  for _, suffix in ipairs({"SELF", "SELF_MULTIPLE", "PUSHED_SELF", "PUSHED_SELF_MULTIPLE", "BONUS_ROLL_SELF", "BONUS_ROLL_SELF_MULTIPLE"}) do
    local template = _G["LOOT_ITEM_" .. suffix]
    if template then
      local escaped = template:gsub("%p", "%%%0")
      -- Escape locale punctuation before substituting %s/%d (including %1$s and %2$d).
      local ending = template:sub(-1) == "." and "$" or "%.?$"
      patterns[#patterns + 1] = "^" .. escaped:gsub("%%%%[%d%%$]*([sd])", fields) .. ending
    end
  end
  return patterns
end

local function QueueLootNotice(module, entry, name, questReward)
  local batch = module.lootNotices
  if batch then
    -- One acquisition can reach us as both quest loot and chat, in either order.
    for _, notice in ipairs(batch) do
      if notice.entry == entry and not notice.paired and notice.questReward ~= questReward then
        notice.paired, notice.questReward = true, true
        return
      end
    end
  else
    batch = {}
    module.lootNotices = batch
    C_Timer.After(0.25, function()
      if module.lootNotices ~= batch then return end
      module.lootNotices = nil
      for _, notice in ipairs(batch) do
        ShowBiSNotice(module, (notice.questReward and "BIS quest reward: " or "BIS loot: ") .. notice.name)
      end
    end)
  end
  batch[#batch + 1] = {entry = entry, name = name, questReward = questReward}
end

function Module:OnQuestLootReceived(_, _, link)
  if issecretvalue and issecretvalue(link) then return end
  local entry = self.trackedCatalog.items[tonumber(link:match("|Hitem:(%d+)"))]
  if entry and MatchesItemRoll(entry, link) then
    QueueLootNotice(self, entry, LinkName(link) or entry.item[2], true)
  end
end

function Module:OnLootMessage(_, text)
  if issecretvalue and issecretvalue(text) then return end
  local entry = self.trackedCatalog.items[tonumber(text:match("|Hitem:(%d+)"))]
  if not entry then return end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", "")
  for _, pattern in ipairs(self.selfLootPatterns) do
    local name = text:match(pattern)
    if name then
      if not entry.suffix or HasSuffix(name, entry.suffix) then QueueLootNotice(self, entry, name, false) end
      return
    end
  end
end

function Module:OnQuestTitleDataChanged()
  if self.questTitleRefreshPending then return end
  self.questTitleRefreshPending = true
  C_Timer.After(0, function()
    self.questTitleRefreshPending = nil
    if not self.showBadges then return end
    wipe(self.questTitleMatches)
    NotifyAcceptedQuests(self)
    RefreshQuestTitleTags(self)
    RefreshQuestieTitles(self)
  end)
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
    self.pendingQuestNotices = {}
    self.selfLootPatterns = self.selfLootPatterns or BuildSelfLootPatterns()
    EnableBagTags(self)
    AttachQuestRewardTags(self)
    AttachQuestTitleTags(self)
    self:RegisterEvent("QUEST_LOG_UPDATE", "OnQuestTitleDataChanged")
    self:RegisterEvent("QUEST_DATA_LOAD_RESULT", "OnQuestDataLoaded")
    self:RegisterEvent("QUEST_ACCEPTED", "OnQuestAccepted")
    self:RegisterEvent("QUEST_REMOVED", "OnQuestRemoved")
    self:RegisterEvent("QUEST_LOOT_RECEIVED", "OnQuestLootReceived")
    self:RegisterEvent("CHAT_MSG_LOOT", "OnLootMessage")
  end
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
  self.pendingQuestNotices = nil
  self.lootNotices = nil
  if self.noticeFrame then self.noticeFrame:Clear() end
  Addon:UnregisterChatCommand("fffbis")
  ClearBagTags(self)
  ClearQuestRewardTags(self)
  if self.questTitleTags then
    RefreshQuestTitleTags(self)
    wipe(self.questTitleMatches)
    RefreshQuestieTitles(self)
  end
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

local function AnchorItemTooltip(window, y)
  local scale = GameTooltip:GetEffectiveScale() / UIParent:GetEffectiveScale()
  GameTooltip:ClearAllPoints()
  GameTooltip:SetPoint("TOPRIGHT", window, "TOPLEFT", -TOOLTIP_GAP / scale, (y or 0) / scale)
end

local function SetComparisonScale(scales, tooltip, factor)
  local current = tooltip:GetScale()
  local original = scales[tooltip] or current
  scales[tooltip] = factor < 1 and original or nil
  local scale = original * factor
  if scale ~= current then tooltip:SetScale(scale) end
end

local function OriginalTooltipSize(frame, scales, uiScale)
  local scale = frame:GetEffectiveScale() / uiScale
  if scales[frame] then scale = scale * scales[frame] / frame:GetScale() end
  return frame:GetWidth() * scale, frame:GetHeight() * scale
end

local function AnchorComparison(frame, previous, layout, uiScale)
  local scale = frame:GetEffectiveScale() / uiScale
  frame:ClearAllPoints()
  if layout == "stacked" then
    frame:SetPoint("TOPRIGHT", previous, "BOTTOMRIGHT", 0, -(COMPARE_HEADER + COMPARE_GAP) / scale)
  elseif layout == "right" then
    frame:SetPoint("TOPLEFT", previous, "TOPRIGHT", COMPARE_GAP / scale, 0)
  else
    frame:SetPoint("TOPRIGHT", previous, "TOPLEFT", -COMPARE_GAP / scale, 0)
  end
end

local function AttachComparisonLayout(module)
  local manager = TooltipComparisonManager
  local tooltip = GameTooltip
  local first, second = unpack(tooltip.shoppingTooltips)
  local scales = {}

  local function Restore()
    for frame, scale in pairs(scales) do
      scales[frame] = nil
      frame:SetScale(scale)
    end
  end

  local function Layout()
    local owner = module.tooltipOwner
    if not owner or manager.tooltip ~= tooltip or not tooltip:IsOwned(owner) or not first:IsShown() then return end

    local window = module.window
    local uiScale = UIParent:GetEffectiveScale()

    local width, height = OriginalTooltipSize(tooltip, scales, uiScale)
    local firstWidth, firstHeight = OriginalTooltipSize(first, scales, uiScale)
    local dual = second:IsShown()
    local secondWidth, secondHeight = 0, 0
    if dual then secondWidth, secondHeight = OriginalTooltipSize(second, scales, uiScale) end
    local gaps = dual and 2 or 1
    local windowScale = window:GetEffectiveScale() / uiScale
    local room = window:GetLeft() * windowScale - 2 * TOOLTIP_GAP
    local verticalRoom = UIParent:GetHeight() - 2 * TOOLTIP_GAP - COMPARE_HEADER
    local totalWidth = width + firstWidth + secondWidth
    local totalHeight = math.max(height, firstHeight, secondHeight)
    local factor = math.min(1, (room - gaps * COMPARE_GAP) / totalWidth, verticalRoom / totalHeight)
    local layout = "left"
    if factor < 1 then
      local stackedHeight = height + firstHeight + secondHeight
      local stackedFactor = math.min(1, room / math.max(width, firstWidth, secondWidth),
        (verticalRoom - gaps * (COMPARE_HEADER + COMPARE_GAP)) / stackedHeight)
      if stackedFactor > factor then
        layout, factor, totalHeight = "stacked", stackedFactor, stackedHeight
      end
    end

    -- If the window is against the screen edge, stay readable instead of shrinking further.
    if factor < 0.5 then layout, factor, totalHeight = "right", 1, math.max(height, firstHeight, secondHeight) end
    SetComparisonScale(scales, tooltip, factor)
    SetComparisonScale(scales, first, factor)
    SetComparisonScale(scales, second, dual and factor or 1)
    local windowTop = window:GetTop() * windowScale
    local groupHeight = totalHeight * factor + (layout == "stacked" and gaps * (COMPARE_HEADER + COMPARE_GAP) or 0)
    local top = math.max(groupHeight + TOOLTIP_GAP,
      math.min(windowTop, UIParent:GetHeight() - COMPARE_HEADER - TOOLTIP_GAP))
    AnchorItemTooltip(window, top - windowTop)

    AnchorComparison(first, tooltip, layout, uiScale)
    if dual then AnchorComparison(second, first, layout, uiScale) end
  end

  -- The manager reanchors on modifier changes and when cycling equipped items.
  hooksecurefunc(manager, "AnchorShoppingTooltips", Layout)
  tooltip:HookScript("OnHide", Restore)
  first:HookScript("OnHide", function()
    Restore()
    if tooltip:IsShown() and module.tooltipOwner and tooltip:IsOwned(module.tooltipOwner) then AnchorItemTooltip(module.window) end
  end)
  hooksecurefunc(tooltip, "SetOwner", Restore)
  module.layoutComparison = Layout
end

function Module:HideItemTooltip()
  local owner = self.tooltipOwner
  self.tooltipOwner = nil
  if owner and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

function Module:ShowItemTooltip(frame, state)
  local item = state.item
  if not self.layoutComparison then AttachComparisonLayout(self) end
  self.tooltipOwner = nil
  GameTooltip:SetOwner(frame, "ANCHOR_NONE")
  AnchorItemTooltip(self.window)
  if state.equipped or state.link then
    GameTooltip:SetHyperlink(state.equipped or state.link)
    if state.suffix and not state.equipped then
      GameTooltip:AddLine("Base item preview. Guide rolls: " .. SuffixLabel(state.suffix) .. ".", 1, 0.78, 0.36, true)
    end
  else
    GameTooltip:SetText(item[2])
    GameTooltip:AddLine("Item " .. item[1] .. " · item details not cached yet.", 1, 1, 1)
  end
  GameTooltip:Show()
  self.tooltipOwner = frame
  self.layoutComparison()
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
  if self.showBadges and self.trackedCatalog.items[id] then
    self:OnQuestTitleDataChanged()
    if QuestInfoFrame.questLog and QuestInfoFrame.rewardsFrame:IsVisible() then RefreshQuestRewardTags(self) end
  end
  local card = self.window and self.window:IsShown() and self.rows[id]
  local details = self.details
  if details and (not details:IsShown() or details.itemID ~= id) then details = nil end
  while card do
    ResolveItem(id, card, details)
    details = nil
    if self.tooltipOwner == card and GameTooltip:IsOwned(card) then self:ShowItemTooltip(card, card) end
    card = card.nextMatch
  end
  if details then ResolveItem(id, nil, details) end
end

function Module:RefreshEquipped()
  if not self.window or not self.window:IsShown() then return end
  local slot = self.browseCatalog.slots[self.selected].label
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
    while card do
      card.equipped = link and MatchesItemRoll(card, link) and link or nil
      card.equippedLabel:SetShown(card.equipped ~= nil)
      card = card.nextMatch
    end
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

local function UpdateScroll(scroll, range, offset)
  scroll:SetMinMaxValues(0, math.max(1, range))
  scroll:SetValue(math.min(offset or 0, math.max(0, range)))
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
  local surface = CreateSurface(details, module.contentScale)
  details.surface = surface
  local routeWidth = surface:GetWidth() - 40

  local header = CreateFrame("Frame", nil, surface)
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
  local position = Addon.db.char.bisDetailsPosition
  if position then
    details.detached = true
    RestoreDetailsPosition(window, details, position)
  end
  dock:SetShown(details.detached == true)
  dock:SetScript("OnClick", function()
    details.detached = nil
    Addon.db.char.bisDetailsPosition = nil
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
    Addon.db.char.bisDetailsPosition = {
      x = left * scale,
      y = UIParent:GetHeight() - (bottom + height) * scale,
    }
  end)

  details.guideBadges = CreateGuideBadgeStrip(surface, routeWidth)
  details.guideBadges:SetPoint("TOPLEFT", 16, -80)
  details.source = Text(surface, 12, COLOR.accent)
  details.source:SetPoint("TOPLEFT", details.guideBadges, "BOTTOMLEFT", 0, -9)
  details.source:SetPoint("TOPRIGHT", details.guideBadges, "BOTTOMRIGHT", 0, -9)
  details.source:SetWordWrap(true)
  local view = CreateFrame("Frame", nil, surface)
  view:SetPoint("TOPLEFT", details.guideBadges, "BOTTOMLEFT", 0, -45)
  view:SetPoint("BOTTOMRIGHT", -24, 14)
  local content = CreateFrame("Frame", nil, view)
  content:SetPoint("TOPLEFT")
  content:SetSize(routeWidth, 1)
  local body = Text(content, 13, COLOR.text)
  body:SetPoint("TOPLEFT")
  body:SetWidth(routeWidth)
  body:SetWordWrap(true)
  body:SetSpacing(3)
  details.body, details.view, details.content = body, view, content
  details.scroll = CreateScroll(surface, view, content, 52)
  return details
end

local function LayoutRoute(details, offset)
  SetGuideBadges(details.guideBadges, details.entry)
  local height = math.ceil(details.body:GetStringHeight()) + 2
  details.content:SetHeight(height)
  UpdateScroll(details.scroll, height - details.view:GetHeight(), offset)
end

local function ShowDetails(module, card)
  local window = module.window
  if not module.details then module.details = BuildDetails(module) end
  local details = module.details
  local item = card.item
  local entry = card.entry
  local acquisition = entry.acquisition
  local instructions = acquisition.detail
  local price = entry.price
  if price then instructions = instructions .. "\n\nCost: " .. highlight("key", price .. " Undermine Reals") end
  if entry.companion then instructions = instructions .. "\n\nPair with " .. highlight("item", entry.companion[2]) .. "." end
  if card.suffix then
    instructions = instructions .. "\n\nCheck the suffix: " .. highlight("item", SuffixLabel(card.suffix)) .. "."
  end
  local pick = card.setPick
  if pick then
    if pick.source then instructions = instructions .. "\n\nWowhead list source: " .. pick.source end
    if pick.contextLabel then
      instructions = highlight("key", pick.contextLabel .. ": " .. pick.position) .. "\n\n" .. instructions
    end
  end
  if entry.repeated or entry.wowheadRepeats then
    instructions = instructions .. "\n\n" .. entry.badgeLabels[1] .. " — " .. entry.wowheadSource
    if entry.wowheadRepeats then
      for _, repeated in ipairs(entry.wowheadRepeats) do
        instructions = instructions .. "\n" .. repeated.badgeLabels[1] .. " — " .. repeated.wowheadSource
      end
    end
  end
  if entry.wowheadSource and entry.wowtbc then
    instructions = instructions .. "\n\nWoWTBC.gg source: " .. entry.wowtbcSource
  end
  details.itemID, details.entry = item[1], entry
  local faction = item.faction or entry.item.faction
  details.name:SetText(item[2] .. (faction and (" · " .. faction) or ""))
  details.name:SetTextColor(card.name:GetTextColor())
  details.source:SetText(acquisition.title)
  details.body:SetText(instructions)
  if not details.detached then PlaceDetails(window, details) end
  details:Show()
  LayoutRoute(details)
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
  icon:SetSize(CARD_ICON_SIZE, CARD_ICON_SIZE)
  icon:SetPoint("LEFT", CARD_ICON_LEFT, CARD_ITEM_Y)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  card.icon = icon
  local divider = card:CreateTexture(nil, "BORDER")
  divider:SetPoint("TOP", 0, -8)
  divider:SetPoint("BOTTOM", 0, 8)
  divider:SetWidth(1)
  divider:SetColorTexture(unpack(COLOR.border))

  card.rank = Text(card, 10, COLOR.text)
  card.rank:SetPoint("LEFT", CARD_RANK_LEFT, CARD_ITEM_Y)
  card.rank:SetSize(CARD_RANK_WIDTH, 44)
  card.rank:SetJustifyV("MIDDLE")
  card.rank:SetWordWrap(true)
  card.equippedLabel = Text(card, 10, COLOR.equipped, "Equipped")
  card.equippedLabel:SetPoint("BOTTOMLEFT", CARD_RANK_LEFT, 8)
  card.name = Text(card, 15, COLOR.title)
  card.name:SetPoint("LEFT", CARD_ITEM_LEFT, CARD_ITEM_Y)
  card.name:SetPoint("RIGHT", divider, "LEFT", -12, CARD_ITEM_Y)
  card.name:SetHeight(49)
  card.name:SetJustifyV("MIDDLE")
  card.name:SetWordWrap(true)
  card.faction = Text(card, 11, COLOR.muted)
  card.faction:SetPoint("BOTTOMLEFT", CARD_ITEM_LEFT, 8)
  card.faction:SetHeight(13)
  card.guideBadges = CreateGuideBadgeStrip(card)
  card.guideBadges:SetPoint("TOPRIGHT", -CARD_RIGHT_PADDING, -8)
  Paint(card.guideBadges, COLOR.panel)
  card.sourceTitle = Text(card, 12, COLOR.accent)
  card.sourceTitle:SetPoint("TOPLEFT", divider, "TOPRIGHT", 12, 0)
  card.sourceTitle:SetPoint("TOPRIGHT", card.guideBadges, "TOPLEFT", -8, 0)
  card.sourceTitle:SetWordWrap(true)
  card.sourceTitle:SetMaxLines(2)
  card.source = Text(card, 11, COLOR.text)
  card.source:SetPoint("TOPLEFT", card.sourceTitle, "BOTTOMLEFT", 0, -3)
  card.source:SetPoint("TOPRIGHT", card.sourceTitle, "BOTTOMRIGHT", 0, -3)
  card.source:SetPoint("BOTTOMLEFT", divider, "BOTTOMRIGHT", 12, 0)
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
      local item = self.item
      local bonus = item.bonus or (self.suffix == self.entry.suffix and self.entry.item.bonus)
      module.url:SetText(ITEM_URL .. item[1] .. (bonus and ("?bonus=" .. bonus) or ""))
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
  if self.selected ~= index then self.placement = 1 end
  self.selected = index
  SetSelected(self.slotButtons[index], true)

  local slot = self.browseCatalog.slots[index]
  self.heading:SetText(slot.label)
  local view = self.guideView
  local wowtbc = view == "wowtbcRank" or view == "realisticRank"
  local sets = view == "wowhead" and self.browseCatalog.pack.wowhead.sets
  local setIndex = sets and self.wowheadSet
  self.wowheadSetButton:SetShown(not not sets)
  if setIndex and sets[setIndex].contextLabel and not slot.wowheadSets[setIndex] then
    self.wowheadSet, setIndex = nil, nil
  end
  if sets then self.wowheadSetLabel:SetText(setIndex and sets[setIndex].name or "Slot rankings") end
  self.note:SetPoint("TOPRIGHT", sets and -138 or 0, -25)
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
    end
  end
  self.note:SetText(note or "")
  wipe(self.rows)
  self.content:SetWidth(self.list:GetWidth())
  local entries = slot[view]
  if setIndex then entries = slot.wowheadSets[setIndex]
  elseif wowtbc then entries = entries[self.placement] end
  local count = entries and #entries or 0
  self.empty:SetShown(count == 0)
  for position = 1, count do
    local pick = setIndex and entries[position]
    local entry = pick and pick.entry or entries[position]
    local card = self.cards[position]
    if not card then
      card = CreateCard(self, position)
      self.cards[position] = card
    end
    local item, acquisition = pick and pick.item or entry.item, entry.acquisition
    local id = item[1]
    local instructions = acquisition.instructions
    local price = entry.price
    if price then instructions = instructions .. ("\nCost: %d Undermine Reals"):format(price) end
    if entry.companion then instructions = instructions .. "\nPair with " .. entry.companion[2] end
    if pick and pick.contextLabel then instructions = pick.contextLabel .. ": " .. pick.position .. "\n" .. instructions end
    card.item, card.entry, card.setPick = item, entry, pick
    card.suffix = item.suffix or entry.suffix
    card.name:SetText(item[2])
    card.faction:SetText(item.faction or entry.item.faction or "")
    card.sourceTitle:SetText(acquisition.title)
    card.source:SetText(instructions)
    SetGuideBadges(card.guideBadges, entry, true)
    local rank = entry.rank
    if pick then rank = pick.contextLabel or (SPLIT_SLOTS[slot.label] and pick.position) or "Set pick"
    elseif wowtbc then rank = entry.order[view][self.placement] == 1 and "BiS" or "Alt" end
    local tier, qualifier = rank:match("^([%a ]-)%s*%-%s*(.+)$")
    tier = tier or (rank == "BIS" and "BiS" or rank)
    if not RANK_COLOR[tier] then
      local first, rest = rank:match("^(%a+) (.+)$")
      if first == "BIS" then first = "BiS" end
      if rest == "BIS" then rest = "BiS" end
      if RANK_COLOR[first] then tier, qualifier = first, rest
      elseif RANK_COLOR[rest] then tier, qualifier = rest, first end
    end
    local label = tier == "Alternative BiS" and "Alt BiS" or tier == "Optional" and "Option" or tier
    if qualifier then label = label .. "\n" .. qualifier end
    card.rank:SetText("|cff" .. (RANK_COLOR[tier] or RANK_COLOR.Option) .. label .. "|r")
    card.nextMatch, self.rows[id] = self.rows[id], card
    ResolveItem(id, card)
    card:Show()
  end
  for position = count + 1, #self.cards do self.cards[position]:Hide() end
  self:RefreshEquipped()

  local height = math.max(1, count * (CARD_HEIGHT + CARD_GAP) - CARD_GAP)
  self.content:SetHeight(height)
  UpdateScroll(self.scroll, height - self.list:GetHeight())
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

local function CreateSelectionButton(parent, onClick)
  local button = CreateFrame("Button", nil, parent)
  button.selection = Paint(button, COLOR.selected)
  button.marker = button:CreateTexture(nil, "BORDER")
  button.marker:SetPoint("TOPLEFT")
  button.marker:SetPoint("BOTTOMLEFT")
  button.marker:SetWidth(3)
  button.marker:SetColorTexture(unpack(COLOR.accent))
  Paint(button, COLOR.hover, "HIGHLIGHT")
  button.label = Text(button, 12, COLOR.muted)
  button.label:SetPoint("LEFT", 10, 0)
  button:SetScript("OnClick", onClick)
  return button
end

local function UpdateSlotButtons(module)
  local buttons, slots = module.slotButtons, module.browseCatalog.slots
  for index, slot in ipairs(slots) do
    local button = buttons[index]
    if not button then
      button = CreateSelectionButton(module.nav, function()
        if module.selected ~= index then module:ShowSlot(index) end
      end)
      buttons[index] = button
    end
    button.label:SetText(slot.label)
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
        local set = module.browseCatalog.pack.wowhead.sets[index]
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
      menu:CreateRadio("Slot rankings", IsSetSelected, ChooseSet, 0)
      for index, set in ipairs(module.browseCatalog.pack.wowhead.sets) do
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

local function CreateItemList(module, surface, nav)
  local body = CreateFrame("Frame", nil, surface)
  body:SetPoint("TOPLEFT", nav, "TOPRIGHT", 18, -11)
  body:SetPoint("BOTTOMRIGHT", -18, 70)
  module.heading = Text(body, 18, COLOR.title)
  module.heading:SetPoint("TOPLEFT")
  module.note = Text(body, 11, COLOR.text)
  module.note:SetPoint("TOPLEFT", 0, -25)
  module.note:SetPoint("TOPRIGHT", 0, -25)
  CreateGuideViews(module, body)
  module.equipped = Text(body, 11, COLOR.muted)
  module.equipped:SetPoint("TOPLEFT", 0, -58)
  module.equipped:SetPoint("TOPRIGHT", 0, -58)

  local list = CreateFrame("Frame", nil, body)
  list:SetPoint("TOPLEFT", 0, -88)
  list:SetPoint("BOTTOMRIGHT", -14, 0)
  module.empty = Text(list, 13, COLOR.muted, "No picks for this slot in this guide.")
  module.empty:SetPoint("TOPLEFT", 10, -12)
  local content = CreateFrame("Frame", nil, list)
  content:SetPoint("TOPLEFT")
  content:SetSize(1, 1)
  local scroll = CreateScroll(body, list, content, CARD_HEIGHT + CARD_GAP)

  module.list, module.content, module.scroll = list, content, scroll
  module.cards, module.rows = {}, {}
end

local function LayoutSlotList(module)
  local height = module.surface:GetHeight() - NAV_TOP - NAV_BOTTOM
  module.nav:SetHeight(height)
  local count = #module.browseCatalog.slots
  local step = math.min(26, math.floor((height - 38) / count))
  for index = 1, count do
    local button = module.slotButtons[index]
    local y = -32 - (index - 1) * step
    button:SetPoint("TOPLEFT", 10, y)
    button:SetPoint("TOPRIGHT", -10, y)
    button:SetHeight(step - 2)
  end
end

local function LayoutWindowContents(module)
  SizeSurface(module.surface, module.window, module.contentScale)
  LayoutSlotList(module)

  local list, content = module.list, module.content
  content:SetWidth(list:GetWidth())
  UpdateScroll(module.scroll, content:GetHeight() - list:GetHeight(), module.scroll:GetValue())
end

local function ApplyContentScale(module, percent)
  module:HideItemTooltip()
  module.contentScale = percent
  Addon.db.char.bisContentScale = percent
  LayoutWindowContents(module)

  local details = module.details
  if details then
    SizeSurface(details.surface, details, percent)
    local routeWidth = details.surface:GetWidth() - 40
    details.guideBadges:SetWidth(routeWidth)
    details.content:SetWidth(routeWidth)
    details.body:SetWidth(routeWidth)
    if details:IsShown() then LayoutRoute(details, details.scroll:GetValue()) end
  end
end

local function CreateScaleControls(module, footer)
  local increase = Action(footer, "+", 20, 17, 12)
  increase:SetPoint("TOPRIGHT", -19, -3)
  local reset, label = Action(footer, nil, 44, 17, 10)
  reset:SetPoint("RIGHT", increase, "LEFT", -3, 0)
  local decrease = Action(footer, "−", 20, 17, 12)
  decrease:SetPoint("RIGHT", reset, "LEFT", -3, 0)
  Text(footer, 10, COLOR.muted, "Content scale"):SetPoint("RIGHT", decrease, "LEFT", -7, 0)

  local function Refresh()
    local percent = module.contentScale
    label:SetText(percent .. "%")
    decrease:SetEnabled(percent > CONTENT_SCALE_MIN)
    decrease:SetAlpha(percent > CONTENT_SCALE_MIN and 1 or 0.45)
    increase:SetEnabled(percent < CONTENT_SCALE_MAX)
    increase:SetAlpha(percent < CONTENT_SCALE_MAX and 1 or 0.45)
  end
  local function Change(percent)
    if percent == module.contentScale then return end
    ApplyContentScale(module, percent)
    Refresh()
  end
  decrease:SetScript("OnClick", function() Change(module.contentScale - CONTENT_SCALE_STEP) end)
  reset:SetScript("OnClick", function() Change(100) end)
  increase:SetScript("OnClick", function() Change(module.contentScale + CONTENT_SCALE_STEP) end)
  Refresh()
end

local function UpdateCatalogView(module)
  local catalog = module.browseCatalog
  local data, wowtbc = catalog.pack.wowhead, catalog.pack.wowtbc
  if module.exportPopup then module.exportPopup:Hide() end
  module.renderedCatalog = catalog
  module.selected, module.guideView, module.wowheadSet = nil, "all", nil
  module.title:SetText(catalog.name .. " · Pre-raid BiS")
  local credits = {"WoW Forever"}
  if data then
    credits[#credits + 1] = data.author and ("Wowhead / " .. data.author) or "Wowhead"
    if data.patch then credits[#credits + 1] = "Patch " .. data.patch end
    if data.updated then credits[#credits + 1] = "Updated " .. data.updated end
  else
    credits[#credits + 1] = "WoWTBC.gg"
  end
  module.credits:SetText(table.concat(credits, "  ·  "))
  module.tracking:SetText(module.trackedCatalog and ("Tracking: " .. module.trackedCatalog.name) or "No guide tracked for this class")
  module.wowheadLink:SetShown(data ~= nil)
  module.wowtbcLink:SetShown(wowtbc ~= nil)
  module.wowheadLink:ClearAllPoints()
  module.wowheadLink:SetPoint("RIGHT", wowtbc and module.wowtbcLink or module.guidePicker, "LEFT", -6, 0)
  local firstAction = data and module.wowheadLink or wowtbc and module.wowtbcLink or module.guidePicker
  module.title:ClearAllPoints()
  module.title:SetPoint("TOPLEFT", 20, -9)
  module.title:SetPoint("TOPRIGHT", firstAction, "TOPLEFT", -10, -1)
  module.url:SetText((data or wowtbc).guide)

  UpdateSlotButtons(module)
  LayoutSlotList(module)
  local x = 0
  for index = #GUIDE_VIEWS, 1, -1 do
    local view = GUIDE_VIEWS[index]
    local button = module.viewButtons[view.key]
    local available = catalog.guideViews[view.key] == true
    button:SetShown(available)
    if available then
      button:ClearAllPoints()
      button:SetPoint("TOPRIGHT", -x, 0)
      SetSelected(button, view.key == module.guideView)
      x = x + view.width + 4
    end
  end
end

local function SelectGuide(module, key)
  local catalog = GetCatalog(key)
  if catalog == module.browseCatalog then return end
  module.browseCatalog = catalog
  if catalog.pack.class == module.playerClass then
    Addon.db.char.bisGuide = key
    if module.trackedCatalog ~= catalog then
      module.trackedCatalog = catalog
      wipe(module.pendingQuestNotices)
      module.lootNotices = nil
      if module.noticeFrame then module.noticeFrame:Clear() end
      ClearBagTags(module)
      AttachBlizzardBags(module)
      ConnectBaganator(module)
      RefreshQuestRewardTags(module)
      module:OnQuestTitleDataChanged()
    end
  end
  if module.details then module.details:Hide() end
  UpdateCatalogView(module)
  module:ShowSlot(1)
end

local function CreateGuideMenu(module, owner)
  local menu = CreateFrame("Frame", nil, owner)
  menu:Hide()
  menu:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -4)
  menu:SetFrameLevel(module.window:GetFrameLevel() + 16)
  menu:EnableMouse(true)
  Panel(menu, COLOR.panel)

  local view = CreateFrame("Frame", nil, menu)
  view:SetPoint("TOPLEFT", 6, -6)
  local content = CreateFrame("Frame", nil, view)
  content:SetPoint("TOPLEFT")
  local buttons, class, y = {}, nil, 0
  for _, key in ipairs(packs) do
    local pack = addonTable.BiSGuides[key]
    if class ~= pack.class then
      if class then y = y + 4 end
      class = pack.class
      Text(content, 10, COLOR.accent, pack.className):SetPoint("TOPLEFT", 10, -y - 5)
      y = y + 20
    end
    local button = CreateSelectionButton(content, function()
      menu:Hide()
      SelectGuide(module, key)
    end)
    button:SetPoint("TOPLEFT", 0, -y)
    button:SetPoint("TOPRIGHT", 0, -y)
    button:SetHeight(22)
    button.label:SetText(pack.spec)
    buttons[key] = button
    y = y + 22
  end

  local width, height = 172, math.min(y, 340)
  local scrolling = y > height
  local right = scrolling and 18 or 6
  menu:SetSize(width, height + 12)
  view:SetPoint("BOTTOMRIGHT", -right, 6)
  content:SetSize(width - 6 - right, y)
  if scrolling then UpdateScroll(CreateScroll(menu, view, content, 66), y - height) end

  menu.buttons = buttons
  menu:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnEvent", function(self)
    if not self:IsMouseOver() and not owner:IsMouseOver() then self:Hide() end
  end)
  return menu
end

local function ToggleGuideMenu(module, owner)
  local menu = module.guideMenu
  if not menu then
    menu = CreateGuideMenu(module, owner)
    module.guideMenu = menu
  elseif menu:IsShown() then
    menu:Hide()
    return
  end
  local current = module.browseCatalog.pack
  for key, button in pairs(menu.buttons) do
    SetSelected(button, addonTable.BiSGuides[key] == current)
  end
  menu:Show()
end

local function FitWindow(window)
  local width, height = UIParent:GetSize()
  width, height = width - 24, height - 24
  local scale = math.min(1, width / WINDOW_WIDTH, height / WINDOW_HEIGHT)
  local maxWidth, maxHeight = width / scale, height / scale
  local size = Addon.db.char.bisWindowSize
  window:SetScale(scale)
  window:SetResizeBounds(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT, maxWidth, maxHeight)
  window:SetSize(math.min(size and size.width or WINDOW_WIDTH, maxWidth),
    math.min(size and size.height or WINDOW_HEIGHT, maxHeight))
end

local function CreateResizeHandle(module, window)
  local handle = CreateFrame("Frame", nil, window)
  handle:SetPoint("BOTTOMRIGHT", -2, 2)
  handle:SetSize(13, 13)
  handle:SetFrameLevel(window:GetFrameLevel() + 6)
  handle:EnableMouse(true)
  local grip = handle:CreateTexture(nil, "ARTWORK")
  grip:SetAllPoints()
  grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  handle:SetScript("OnEnter", function() grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight") end)
  handle:SetScript("OnLeave", function() grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up") end)

  local width, height
  handle:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    module:HideItemTooltip()
    width, height = window:GetSize()
    window:StartSizing("BOTTOMRIGHT")
  end)
  local function StopResize()
    if not width then return end
    window:StopMovingOrSizing()
    local newWidth, newHeight = window:GetSize()
    if newWidth ~= width or newHeight ~= height then
      Addon.db.char.bisWindowSize = {width = newWidth, height = newHeight}
      local details = module.details
      if window:IsShown() and details and details:IsShown() and not details.detached then PlaceDetails(window, details) end
    end
    width, height = nil, nil
  end
  handle:SetScript("OnMouseUp", function(_, button)
    if button == "LeftButton" then StopResize() end
  end)
  return StopResize
end

local function CreateExportPopup(module)
  local popup = CreateFrame("Frame", nil, module.surface)
  popup:Hide()
  popup:SetPoint("CENTER")
  popup:SetSize(448, 108)
  popup:SetFrameLevel(module.window:GetFrameLevel() + 20)
  popup:EnableMouse(true)
  Panel(popup, COLOR.panel)

  popup.title = Text(popup, 16, COLOR.title)
  popup.title:SetPoint("TOPLEFT", 14, -12)
  Action(popup, "Close", 52, 22, 11, function() popup:Hide() end):SetPoint("TOPRIGHT", -12, -9)
  Text(popup, 11, COLOR.muted, "Ctrl+C to copy. Paste beside Add IDs in Baganator."):SetPoint("TOPLEFT", 14, -39)

  local box = CreateFrame("EditBox", nil, popup)
  box:SetPoint("TOPLEFT", 14, -62)
  box:SetPoint("TOPRIGHT", -14, -62)
  box:SetHeight(28)
  Panel(box, COLOR.canvas)
  box:SetFont(STANDARD_TEXT_FONT, 11, "")
  box:SetTextColor(unpack(COLOR.text))
  box:SetTextInsets(9, 9, 0, 0)
  box:SetAutoFocus(false)
  box:SetMaxLetters(0)
  box:SetScript("OnEscapePressed", function() popup:Hide() end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(popup.ids)
      self:HighlightText()
    end
  end)
  popup:SetScript("OnHide", function() box:ClearFocus() end)
  popup.box = box
  return popup
end

local function ShowItemExport(module)
  if module.guideMenu then module.guideMenu:Hide() end
  module:HideItemTooltip()
  local popup = module.exportPopup
  if not popup then
    popup = CreateExportPopup(module)
    module.exportPopup = popup
  end
  local catalog = module.browseCatalog
  local ids = {}
  for id in pairs(catalog.items) do ids[#ids + 1] = id end
  table.sort(ids)
  popup.ids = table.concat(ids, ",")
  popup.title:SetText(catalog.name .. " · " .. #ids .. " item IDs")
  popup.box:SetText(popup.ids)
  popup:Show()
  popup.box:SetFocus()
  popup.box:HighlightText()
end

local function BuildWindow(module)
  local window = CreateFrame("Frame", ESCAPE_FRAME, UIParent)
  window:Hide()
  window:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetMovable(true)
  window:SetResizable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  Panel(window, COLOR.canvas)
  module.contentScale = Addon.db.char.bisContentScale or 100
  local surface = CreateSurface(window, module.contentScale)
  module.surface = surface

  local header = CreateFrame("Frame", nil, surface)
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
  module.title = Text(header, 21, COLOR.title)
  module.title:SetMaxLines(1)
  module.credits = Text(header, 11, COLOR.muted)
  module.credits:SetPoint("TOPLEFT", 21, -39)
  module.credits:SetMaxLines(1)
  module.tracking = Text(header, 10, COLOR.muted)
  local export = Action(header, "Export IDs", 76, 22, 11, function() ShowItemExport(module) end)
  export:SetPoint("TOPRIGHT", -16, -35)
  module.tracking:SetPoint("TOPRIGHT", export, "TOPLEFT", -10, -4)
  module.credits:SetPoint("TOPRIGHT", module.tracking, "TOPLEFT", -12, 0)
  local close = Action(header, "×", 28, 28, 17, function() window:Hide() end)
  close:SetPoint("TOPRIGHT", -16, -6)
  local choose, chooseLabel = Action(header, "Class / Spec", 98, 24, 11, function(owner) ToggleGuideMenu(module, owner) end)
  choose:SetPoint("RIGHT", close, "LEFT", -8, 0)
  chooseLabel:SetPoint("CENTER", -6, 0)
  Text(choose, 10, COLOR.muted, "▾"):SetPoint("RIGHT", -8, 0)
  module.guidePicker = choose
  module.wowheadLink = Action(header, "Wowhead link", 86, 24, 11, function()
    module.url:SetText(module.browseCatalog.pack.wowhead.guide)
  end)
  module.wowtbcLink = Action(header, "WoWTBC.gg link", 98, 24, 11, function()
    module.url:SetText(module.browseCatalog.pack.wowtbc.guide)
  end)
  module.wowtbcLink:SetPoint("RIGHT", choose, "LEFT", -6, 0)

  local footer = CreateFrame("Frame", nil, surface)
  footer:SetPoint("BOTTOMLEFT", 1, 1)
  footer:SetPoint("BOTTOMRIGHT", -1, 1)
  footer:SetHeight(58)
  Paint(footer, COLOR.panel)
  Text(footer, 10, COLOR.accent, "ITEM / GUIDE URL"):SetPoint("TOPLEFT", 19, -7)
  Text(footer, 10, COLOR.muted, "# = guide order · Shift-click: chat link"):SetPoint("TOP", 0, -7)
  CreateScaleControls(module, footer)
  local url = CreateFrame("EditBox", nil, footer)
  url:SetPoint("TOPLEFT", 19, -23)
  url:SetPoint("TOPRIGHT", -19, -23)
  url:SetHeight(25)
  Panel(url, COLOR.canvas)
  url:SetFont(STANDARD_TEXT_FONT, 11, "")
  url:SetTextColor(unpack(COLOR.text))
  url:SetTextInsets(9, 9, 0, 0)
  url:SetAutoFocus(false)
  url:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  url:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  url:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local stopResize = CreateResizeHandle(module, window)
  window:SetScript("OnHide", function()
    stopResize()
    if module.guideMenu then module.guideMenu:Hide() end
    if module.exportPopup then module.exportPopup:Hide() end
    module:HideItemTooltip()
    if module.details and not module.details.pinned then module.details:Hide() end
    url:ClearFocus()
  end)

  module.window, module.url = window, url
  CreateSlotList(module, surface)
  CreateItemList(module, surface, module.nav)
  window:SetScript("OnSizeChanged", function()
    if window:IsShown() then LayoutWindowContents(module) end
  end)
end

function Module:Open()
  if not self:IsAvailable() then
    Addon:Print("Best in Slot is available only on WoW Forever.")
    return
  end
  if not self.active then
    Addon:Print("Enable Best in Slot under /fff > Modules first.")
    return
  end
  if not self.window then BuildWindow(self) end
  if self.window:IsShown() then return end
  FitWindow(self.window)
  SizeSurface(self.surface, self.window, self.contentScale)
  if self.renderedCatalog ~= self.browseCatalog then
    UpdateCatalogView(self)
  else
    LayoutSlotList(self)
  end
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
      name = "Open Best in Slot",
      func = function() Module:Open() end,
    },
  },
}
