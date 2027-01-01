-- Filter guide matches and manage loot alerts, roll badges and their timers.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local Catalog, Widgets = BiS.Catalog, BiS.Widgets
local COLOR = Widgets.COLOR
local DEFAULTS = {
  available = true, received = true, quests = true, rollBadges = true, linked = false, awarded = false,
  scope = "class", minimum = 1, sound = 1, duration = 6, scale = 100,
}
local PRIORITIES = {"Any guide pick", "Good or better", "Great or better", "BiS only"}
local CARD_WIDTH, MAX_CARDS = 408, 4
local cards, pool = {}, {}
Module.alertCards = cards

function Module:AlertSetting(key)
  local options = Addon.db.char.bisAlerts
  if options and options[key] ~= nil then return options[key] end
  return DEFAULTS[key]
end

local function Settings()
  local char = Addon.db.char
  if not char.bisAlerts then char.bisAlerts = {} end
  return char.bisAlerts
end

local function RankPriority(rank)
  local label = rank:lower()
  if label == "alternative bis" or label == "near bis" or label == "pre-bis" then return 3 end
  if label:find("^bis") or label:find(" bis$") then return 4 end
  if label:find("great", 1, true) then return 3 end
  if label:find("good", 1, true) then return 2 end
  return 1
end

-- The browser's primary label may hide a higher rank from another guide or row.
local function BestRank(entry)
  if entry.t1Rank == "BiS" or (entry.tier == "PRE" and (entry.wowtbcRank == "BiS" or entry.realisticRank == "BiS")) then
    return "BiS", 4
  end
  if Catalog.RankTier(entry, "wowhead") ~= entry.tier then return "Alternative", 1 end
  local rank = entry.wowhead or entry.wowheadUnranked or "Alternative"
  local priority = entry.wowhead and RankPriority(rank) or 1
  if entry.wowheadRepeats then
    for _, other in ipairs(entry.wowheadRepeats) do
      local score = RankPriority(other.wowhead)
      if score > priority then rank, priority = other.wowhead, score end
    end
  end
  return rank, priority
end

local abbreviations = {"WH", "PR", "R", "T1"}
local function RankSummary(match)
  local parts = {}
  for index, guide in ipairs(Catalog.GUIDE_BADGES) do
    local rank = match.entry.order[guide.key]
    if rank and Catalog.RankTier(match.entry, guide.key) == match.tier then
      local split = guide.key ~= "wowhead" and Catalog.SPLIT_SLOTS[match.entry.slot]
      parts[#parts + 1] = "|cffffffff" .. abbreviations[index] .. "|r " .. Widgets.RankText(rank, nil, split)
    end
  end
  return table.concat(parts, "   ")
end

local function Selected(key, scope, specs)
  if scope == "all" then return true end
  if scope == "custom" then return specs and specs[key] end
  local pack = addonTable.BiSGuides[key]
  if scope == "tracked" then return Module.trackedCatalog and Module.trackedCatalog.pack == pack end
  return pack.class == Module.playerClass
end

local function CheckCatalog(catalog, id, link, best, preview)
  local entry, waiting = catalog.items[id]
  while entry do
    if preview or not Module:IsExcluded(entry) then
      if entry.suffix and not link and not preview then
        waiting = true
      elseif preview or Catalog.MatchesItemRoll(entry, link) then
        local rank, priority = BestRank(entry)
        if not best or (entry.tier == "T1" and best.tier == "PRE") or (entry.tier == best.tier and priority > best.priority) then
          best = {entry = entry, rank = rank, priority = priority, tier = entry.tier}
        end
      end
    end
    entry = entry.nextItemPick
  end
  return best, waiting
end

function Module:AlertMatches(link, id, preview)
  id = id or tonumber(link:match("|Hitem:(%d+)"))
  local scope, specs = self:AlertSetting("scope"), self:AlertSetting("specs")
  local matches, pending
  for _, key in ipairs(Catalog.packs) do
    if preview or Selected(key, scope, specs) then
      local catalog = Catalog.GetCatalog(key)
      local best, waiting = CheckCatalog(catalog, id, link, nil, preview)
      pending = pending or waiting
      local phase = Catalog.GetPhaseCatalog(catalog)
      if phase then
        best, waiting = CheckCatalog(phase, id, link, best, preview)
        pending = pending or waiting
        if phase.alternate then
          best, waiting = CheckCatalog(phase.alternate, id, link, best, preview)
          pending = pending or waiting
        end
      end
      if best and (preview or best.priority >= self:AlertSetting("minimum")) then
        best.position = Catalog.TierPosition(best.entry, best.tier)
        matches = matches or {tier = best.tier}
        if best.tier == "T1" then matches.tier = "T1" end
        local first = matches[1]
        if not first or (best.tier == "T1" and first.tier == "PRE") or (best.tier == first.tier and
            (best.priority > first.priority or (best.priority == first.priority and catalog == self.trackedCatalog))) then
          table.insert(matches, 1, best)
        else
          matches[#matches + 1] = best
        end
      end
    end
  end
  if matches then return matches end
  return nil, pending
end

local function LayoutCards()
  local stack = Module.alertStack
  if not stack then return end
  if #cards == 0 then stack:Hide(); return end
  local scale = Module:AlertSetting("scale") / 100
  local position = Module:AlertSetting("position")
  stack:SetScale(scale)
  stack:ClearAllPoints()
  if position then
    stack:SetPoint("TOPLEFT", UIParent, "TOPLEFT", position.x / scale, -position.y / scale)
  else
    stack:SetPoint("TOP", UIParent, "TOP", 0, -96 / scale)
  end
  local height = 0
  for _, card in ipairs(cards) do
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", stack, "TOPLEFT", 0, -height)
    height = height + card:GetHeight() + 5
  end
  stack:SetSize(CARD_WIDTH, height - 5)
  stack:Show()
end

local function HideTooltip(card)
  if GameTooltip:IsOwned(card) then GameTooltip:Hide() end
end

local function StopCountdown(card)
  if card.timer then card.timer:Cancel(); card.timer = nil end
  card:SetScript("OnUpdate", nil)
end

local function ReleaseCard(card)
  StopCountdown(card)
  HideTooltip(card)
  card:Hide()
  card.entry, card.matches, card.link, card.message = nil, nil, nil, nil
  for i, active in ipairs(cards) do
    if active == card then table.remove(cards, i); break end
  end
  pool[#pool + 1] = card
end

local function Dismiss(card)
  ReleaseCard(card)
  LayoutCards()
end

local function Countdown(card, elapsed)
  card.remaining = card.remaining - elapsed
  if card.remaining > card.nextTick then return end
  card.nextTick = card.remaining - 0.08
  card.bar:SetWidth(math.max(1, (CARD_WIDTH - 4) * card.remaining / card.duration))
  local seconds = math.max(0, math.ceil(card.remaining))
  if seconds ~= card.displayedSeconds then
    card.displayedSeconds = seconds
    card.seconds:SetText(seconds .. "s")
  end
end

local function SetLifetime(card)
  if card.timer then card.timer:Cancel(); card.timer = nil end
  local duration = Module:AlertSetting("duration")
  card:SetScript("OnUpdate", duration > 0 and Countdown or nil)
  card.bar:SetShown(duration > 0)
  card.seconds:SetShown(duration > 0)
  if duration > 0 then
    card.remaining, card.nextTick, card.duration = duration, duration, duration
    Countdown(card, 0)
    card.timer = C_Timer.NewTimer(duration, function()
      card.timer = nil
      Dismiss(card)
    end)
  end
end

local function ShowTooltip(card)
  GameTooltip:SetOwner(card, "ANCHOR_RIGHT")
  if card.link then GameTooltip:SetHyperlink(card.link) else GameTooltip:SetText(card.message) end
  local hasHeader
  for _, match in ipairs(card.matches) do
    hasHeader = Widgets.AddGuideRanks(GameTooltip, match.entry, hasHeader)
  end
  GameTooltip:AddLine("Click for details. Drag to move. Right-click to dismiss.", 1, 1, 1, true)
  GameTooltip:Show()
  if card.link and GameTooltip_ShowCompareItem and IsModifiedClick("COMPAREITEMS") then
    GameTooltip_ShowCompareItem(GameTooltip)
  end
end

local function CreateCard()
  local stack = Module.alertStack
  if not stack then
    stack = CreateFrame("Frame", nil, UIParent)
    stack:SetFrameStrata("DIALOG")
    stack:SetMovable(true)
    stack:SetClampedToScreen(true)
    Module.alertStack = stack
  end
  local card = CreateFrame("Button", nil, stack)
  Widgets.Panel(card, COLOR.canvas)
  card.fade = Widgets.Art(card, "Fade", "BORDER")
  card.fade:SetAllPoints()
  card.stripe = Widgets.Paint(card, COLOR.accent, "ARTWORK")
  card.stripe:ClearAllPoints()
  card.stripe:SetPoint("TOPLEFT", 1, -1)
  card.stripe:SetPoint("BOTTOMLEFT", 1, 1)
  card.stripe:SetWidth(3)
  card.icon = card:CreateTexture(nil, "ARTWORK")
  card.icon:SetSize(40, 40)
  card.icon:SetPoint("TOPLEFT", 12, -9)
  card.context = Widgets.Text(card, 11, COLOR.accent)
  card.context:SetPoint("TOPLEFT", 62, -11)
  card.context:SetSize(CARD_WIDTH - 112, 13)
  card.seconds = Widgets.Text(card, 11, COLOR.muted)
  card.seconds:SetPoint("TOPRIGHT", -10, -11)
  card.bar = card:CreateTexture(nil, "ARTWORK")
  card.bar:SetPoint("BOTTOMLEFT", 2, 1)
  card.bar:SetHeight(2)
  card.context:SetWordWrap(false)
  card.title = Widgets.Text(card, 16, COLOR.title)
  card.title:SetPoint("TOPLEFT", 62, -28)
  card.title:SetSize(CARD_WIDTH - 72, 19)
  card.title:SetWordWrap(false)
  card.ranks = {}
  card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  card:RegisterForDrag("LeftButton")
  card:SetScript("OnEnter", ShowTooltip)
  card:SetScript("OnLeave", HideTooltip)
  card:SetScript("OnClick", function(button, mouse)
    if mouse == "RightButton" then Dismiss(button) else Module:InspectEntry(button.entry) end
  end)
  card:SetScript("OnDragStart", function(button)
    StopCountdown(button)
    HideTooltip(button)
    stack:StartMoving()
  end)
  card:SetScript("OnDragStop", function(button)
    stack:StopMovingOrSizing()
    local scale = stack:GetScale()
    Settings().position = {x = stack:GetLeft() * scale, y = UIParent:GetHeight() - stack:GetTop() * scale}
    SetLifetime(button)
    LayoutCards()
  end)
  return card
end

local function UpdateItem(card)
  local link = Widgets.SetItemAppearance(card.entry.item[1], card.title, card.icon)
  card.link = card.link or link
end

local function RenderRanks(card, matches)
  for i, match in ipairs(matches) do
    local row = card.ranks[i]
    if not row then
      row = Widgets.Text(card, 11, COLOR.text)
      row:SetSize(365, 18)
      row:SetWordWrap(false)
      row.icon = card:CreateTexture(nil, "ARTWORK")
      row.icon:SetSize(16, 16)
      row.icon:SetPoint("TOPLEFT", 12, -56 - (i - 1) * 20)
      row:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
      card.ranks[i] = row
    end
    local spec = match.entry.spec
    row.icon:SetTexture(Widgets.SPEC_ICON_TEXTURES[spec])
    row:SetText("|cffffd064" .. spec .. "|r · " .. Widgets.TIER_TEXT[match.tier] .. " " .. match.rank .. "    " .. RankSummary(match))
    row:SetTextColor(unpack(Widgets.RankColor(match.position)))
    row.icon:Show()
    row:Show()
  end
  for i = #matches + 1, #card.ranks do
    card.ranks[i].icon:Hide()
    card.ranks[i]:Hide()
  end
  card:SetSize(CARD_WIDTH, 62 + #matches * 20)
end

local function PlayAlertSound(module, matches)
  local threshold = module:AlertSetting("sound")
  if threshold <= 0 then return end

  local priority = matches[1].priority
  if module:AlertSetting("trackedSound") then
    local tracked = module.trackedCatalog
    if not tracked then return end
    -- Phase and pre-raid picks share a pack, not a catalog.
    priority = nil
    for _, match in ipairs(matches) do
      if match.entry.catalog.pack == tracked.pack then
        priority = match.priority
        break
      end
    end
  end
  if not priority or priority < threshold then return end
  local sound = priority == 4 and SOUNDKIT.UI_LEGENDARY_LOOT_TOAST or SOUNDKIT.UI_EPICLOOT_TOAST
  PlaySound(sound, "SFX")
end

function Module:ShowLootAlert(message, link, matches)
  if #cards == MAX_CARDS then ReleaseCard(cards[MAX_CARDS]) end
  local card = table.remove(pool) or CreateCard()
  local first = matches[1]
  card.message, card.link, card.matches = message, link, matches
  card.entry, card.priority = first.entry, first.priority
  local color = Widgets.RankColor(first.position)
  card.fade:SetVertexColor(color[1], color[2], color[3], 0.16)
  card.stripe:SetColorTexture(unpack(color))
  card.bar:SetColorTexture(unpack(color))
  card.context:SetTextColor(unpack(color))
  local context = message:match("^(.*) — ") or message:match("^(.-): ") or message
  card.context:SetText(context .. "  ·  " .. first.entry.slot)
  card.title:SetText(link and Catalog.LinkName(link) or first.entry.item[2])
  UpdateItem(card)
  RenderRanks(card, matches)
  table.insert(cards, 1, card)
  LayoutCards()
  card:Show()
  SetLifetime(card)
  PlayAlertSound(self, matches)
end

function Module:PreviewAlert()
  local catalog = self.trackedCatalog or self.browseCatalog
  local item = catalog.slots[1].all[1].item
  self:ShowLootAlert("BIS preview: " .. item[2], nil, self:AlertMatches(nil, item[1], true))
end

-- Pair a roll with its loot slot in either order. Two identical slots are two drops.
local function Duplicate(module, link, status, source)
  local seen = module.recentDrops
  local now = GetTime()
  for key, mark in pairs(seen) do
    if now - mark.time > 4 then seen[key] = nil end
  end
  local key = status .. link:match("|Hitem:(%d+)") .. ":" .. Catalog.LinkName(link)
  local mark = seen[key]
  if not mark then
    seen[key] = {time = now, source = source, count = 1}
    return
  end
  if status == "Linked" then return true end
  if mark.source == source then
    mark.count = mark.count + 1
    return
  end
  -- The other source has now reported one of the outstanding drops.
  mark.count = mark.count - 1
  if mark.count == 0 then seen[key] = nil end
  return true
end

local PREFIX = {Available = " available: ", Received = " loot: ", Awarded = " awarded: ", Linked = " linked: "}
function Module:ObserveLoot(link, status, source)
  if (status == "Available" or status == "Linked") and Duplicate(self, link, status, source) then return end
  self:RecordLoot(link, status, source)
  if not self:AlertSetting(status:lower()) then return end
  local matches = self:AlertMatches(link)
  if not matches then return end
  local prefix = source == "Quest reward" and " quest reward: " or PREFIX[status]
  self:ShowLootAlert(matches.tier .. prefix .. Catalog.LinkName(link), link, matches)
end

local function ItemLink(link)
  if (issecretvalue and issecretvalue(link)) or not link then return end
  return link:match("|Hitem:%d+[^|]*|h%[[^|]+%]|h")
end

function Module:OnLootOpened()
  self.lootSlots = self.lootSlots or {}
  self.waitingForLoot = nil
  for slot = 1, GetNumLootItems() do
    local link = ItemLink(GetLootSlotLink(slot))
    if link and self.lootSlots[slot] ~= link then
      self.lootSlots[slot] = link
      self:ObserveLoot(link, "Available", "Loot window")
    elseif not link and GetLootSlotType and GetLootSlotType(slot) == LOOT_SLOT_ITEM then
      self.waitingForLoot = true
    end
  end
end

function Module:OnLootClosed()
  self.lootSlots, self.waitingForLoot = nil, nil
end

local function UpdateRollBadge(frame)
  local badge = Module.rollBadges[frame]
  local roll = Module.lootRolls and Module.lootRolls[frame.rollID]
  local matches = roll and roll.link and Module:AlertSetting("rollBadges") and Module:AlertMatches(roll.link)
  if not matches then
    if badge then badge:Hide() end
    return
  end
  if not badge then
    if frame:IsProtected() then return end
    badge = Widgets.CreateBadge(frame, 132, 32, 11)
    badge:SetPoint("RIGHT", frame, "LEFT", -3, 0)
    Module.rollBadges[frame] = badge
    frame:HookScript("OnHide", function() badge:Hide() end)
    frame:HookScript("OnShow", UpdateRollBadge)
  end
  local match = matches[1]
  badge.label:SetText(match.entry.spec .. "\n" .. Widgets.TIER_TEXT[match.tier] .. " " .. match.rank)
  badge.label:SetTextColor(unpack(Widgets.RankColor(match.position)))
  badge:Show()
end

function Module:RefreshRollBadges()
  -- Blizzard may create or assign the roll frames later in the same event.
  local i = 1
  while _G["GroupLootFrame" .. i] do
    local frame = _G["GroupLootFrame" .. i]
    if frame:IsShown() then UpdateRollBadge(frame) end
    i = i + 1
  end
end

local function ResolveRoll(module, rollID, roll)
  if roll.link then return end
  roll.link = ItemLink(GetLootRollItemLink(rollID))
  if roll.link then module:ObserveLoot(roll.link, "Available", "Group roll") end
end

function Module:OnLootRoll(_, rollID, duration)
  local rolls = self.lootRolls
  if rolls[rollID] then return end
  local roll = {}
  rolls[rollID] = roll
  ResolveRoll(self, rollID, roll)
  C_Timer.After(0, function()
    if rolls[rollID] ~= roll then return end
    ResolveRoll(self, rollID, roll)
    self:RefreshRollBadges()
  end)
  if duration and duration > 0 then
    roll.timer = C_Timer.NewTimer(duration / 1000 + 1, function()
      roll.timer = nil
      self:OnLootRollEnded(nil, rollID)
    end)
  end
end

function Module:OnLootRollEnded(_, rollID)
  for id, roll in pairs(self.lootRolls) do
    if not rollID or id == rollID then
      if roll.timer then roll.timer:Cancel() end
      self.lootRolls[id] = nil
    end
  end
  for frame, badge in pairs(self.rollBadges) do
    if not rollID or frame.rollID == rollID then badge:Hide() end
  end
end

function Module:RefreshAlertItemInfo(id)
  for _, card in ipairs(cards) do
    if card.entry.item[1] == id then UpdateItem(card) end
  end
  if self.waitingForLoot then self:OnLootOpened() end
  if next(self.pendingQuestNotices) then self:OnQuestTitleDataChanged() end
  local resolved
  for rollID, roll in pairs(self.lootRolls) do
    if not roll.link then
      ResolveRoll(self, rollID, roll)
      if roll.link then resolved = true end
    end
  end
  if resolved then self:RefreshRollBadges() end
end

local CHAT_EVENTS = {"SAY", "YELL", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "GUILD", "OFFICER",
  "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "WHISPER", "WHISPER_INFORM", "CHANNEL"}

function Module:RegisterAlertEvent(event, handler)
  if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(event) then return end
  self:RegisterEvent(event, handler)
  self.alertEvents[event] = true
end

local function UpdateChatEvents()
  local linked = Module:AlertSetting("linked")
  for _, kind in ipairs(CHAT_EVENTS) do
    local event = "CHAT_MSG_" .. kind
    if linked then
      Module:RegisterAlertEvent(event, "OnLinkedItem")
    elseif Module.alertEvents[event] then
      Module:UnregisterEvent(event)
      Module.alertEvents[event] = nil
    end
  end
end

function Module:EnableAlerts()
  self.alertEvents, self.recentDrops, self.lootRolls = {}, {}, {}
  self.rollBadges = self.rollBadges or {}
  self:EnableQuestNotices()
  if GetNumLootItems and GetLootSlotLink then
    self:RegisterAlertEvent("LOOT_READY", "OnLootOpened")
    self:RegisterAlertEvent("LOOT_OPENED", "OnLootOpened")
    self:RegisterAlertEvent("LOOT_CLOSED", "OnLootClosed")
  end
  if GetLootRollItemLink then
    self:RegisterAlertEvent("START_LOOT_ROLL", "OnLootRoll")
    self:RegisterAlertEvent("CANCEL_LOOT_ROLL", "OnLootRollEnded")
    self:RegisterAlertEvent("LOOT_ROLLS_COMPLETE", "OnLootRollEnded")
  end
  UpdateChatEvents()
end

function Module:ClearLootNotices()
  -- Keep pending acquisitions for history, but don't announce them under a new guide.
  if self.lootNotices then self.lootNotices.silentThrough = #self.lootNotices end
  if self.alertStack then self.alertStack:StopMovingOrSizing() end
  while #cards > 0 do ReleaseCard(cards[#cards]) end
  LayoutCards()
  self:RefreshRollBadges()
end

function Module:DisableAlerts()
  self.lootNotices = nil
  for event in pairs(self.alertEvents) do self:UnregisterEvent(event) end
  self:OnLootClosed()
  self:OnLootRollEnded()
  self:ClearLootNotices()
  self.pendingQuestNotices, self.questTitleRefreshPending = nil, nil
  self.alertEvents, self.recentDrops, self.lootRolls = nil, nil, nil
end

local specs = {}
for _, key in ipairs(Catalog.packs) do
  local pack = addonTable.BiSGuides[key]
  specs[key] = pack.spec .. " " .. pack.className
end

local function SetOption(info, value)
  local key = info[#info]
  Settings()[key] = value
  if not Module.active then return end
  if key == "linked" then UpdateChatEvents()
  elseif key == "scale" then LayoutCards()
  elseif key == "duration" then for _, card in ipairs(cards) do SetLifetime(card) end
  elseif key == "quests" and not value then wipe(Module.pendingQuestNotices)
  elseif key == "rollBadges" or key == "scope" or key == "minimum" then Module:RefreshRollBadges() end
end

Module.options.args.alerts = {
  type = "group", name = "Loot and quest alerts", order = 10,
  get = function(info) return Module:AlertSetting(info[#info]) end,
  set = SetOption,
  args = {
    available = {type = "toggle", name = "Available drops and rolls", order = 1},
    rollBadges = {type = "toggle", name = "Mark group roll frames", order = 2},
    received = {type = "toggle", name = "Loot and quest rewards", order = 3},
    quests = {type = "toggle", name = "Accepted quests", order = 4},
    awarded = {type = "toggle", name = "Other players' loot", order = 5},
    linked = {type = "toggle", name = "Item links in chat", order = 6},
    scope = {type = "select", name = "Show items for", order = 7,
      values = {class = "My class", tracked = "Tracked spec", all = "All classes", custom = "Selected specs"}},
    specs = {type = "multiselect", name = "Selected specs", order = 8, values = specs,
      hidden = function() return Module:AlertSetting("scope") ~= "custom" end,
      get = function(_, key) local selected = Module:AlertSetting("specs"); return selected and selected[key] or false end,
      set = function(_, key, value)
        local options = Settings()
        options.specs = options.specs or {}
        options.specs[key] = value or nil
        if Module.active then Module:RefreshRollBadges() end
      end},
    minimum = {type = "select", name = "Show alerts for", order = 9, values = PRIORITIES},
    sound = {type = "select", name = "Play a sound for", order = 10,
      values = {[0] = "Muted", unpack(PRIORITIES)}},
    trackedSound = {type = "toggle", name = "Sound only for tracked spec", order = 10.5},
    duration = {type = "range", name = "Duration (seconds)", order = 11, min = 0, max = 60, step = 1,
      desc = "Set to 0 to keep the latest four alerts until dismissed. Right-click an alert to dismiss it."},
    scale = {type = "range", name = "Alert scale (%)", order = 12, min = 60, max = 160, step = 5},
    preview = {type = "execute", name = "Preview alert", order = 13,
      desc = "Drag the preview to move the stack. Click to open details, or right-click to dismiss.",
      disabled = function() return not Module.active end,
      func = function() Module:PreviewAlert() end},
    reset = {type = "execute", name = "Reset position", order = 14,
      func = function() Settings().position = nil; LayoutCards() end},
  },
}
