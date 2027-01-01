-- Match quest rewards, mark quest titles and pair loot messages with quest events.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local Catalog = BiS.Catalog
local SetBadgeTier = BiS.Widgets.SetBadgeTier
local CreateBadge, SetBadgeLabel = BiS.Widgets.CreateBadge, BiS.Widgets.SetBadgeLabel
local StyleItemBadge, SetBadgeShown = BiS.Widgets.StyleItemBadge, BiS.Widgets.SetBadgeShown

local function QuestRewardSpecs(classToken, button, questLog, position)
  if not button:IsShown() or button.objectType ~= "item" then return false end
  local kind = button.type
  if kind ~= "choice" and kind ~= "reward" then return false end
  local index = button:GetID()
  local id, link
  if questLog then
    -- The choice data includes currencies; tooltip/link indexes count only items.
    local query = kind == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
    id = select(6, query(kind == "choice" and position or index, button.questID))
    if id then link = GetQuestLogItemLink(kind, index, button.questID) end
  else
    id = select(6, GetQuestItemInfo(kind, index))
    if id then link = GetQuestItemLink(kind, index) end
  end
  return id and Catalog.GetClassItemSpecs(classToken, id, link)
end

local function ClearQuestRewardTags(module)
  if not module.questRewardTags then return end
  for _, tag in pairs(module.questRewardTags) do SetBadgeShown(tag, false) end
end

local function RefreshQuestRewardTags(module)
  if not module.showBadges then return end
  local rewards, questLog = QuestInfoFrame.rewardsFrame, QuestInfoFrame.questLog
  -- Log details render before their containing window is opened.
  if not rewards:IsShown() or (not questLog and not rewards:IsVisible()) then
    ClearQuestRewardTags(module)
    return
  end

  local tags = module.questRewardTags
  for position, button in ipairs(rewards.RewardButtons) do
    local specs = QuestRewardSpecs(module.playerClass, button, questLog, position)
    local tag = tags[button]
    if specs then
      if not tag then
        tag = CreateBadge(button)
        tags[button] = tag
      end
      local iconWidth, iconHeight = button.Icon:GetSize()
      StyleItemBadge(tag, button, module.playerClass, specs, iconWidth * 0.9, iconHeight * 0.45)
      tag.outline:SetColorTexture(unpack(BiS.Widgets.RankColor(specs.position)))
    end
    if tag then SetBadgeShown(tag, specs) end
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

-- A missing ID or roll is still pending. Only a definite miss can be cached as false.
local function MatchReward(module, questID, forAlert, id, kind, index)
  if not id then return nil end
  local link = GetQuestLogItemLink(kind, index, questID)
  if not forAlert then return Catalog.GetClassItemSpecs(module.playerClass, id, link) end
  local matches, waiting = module:AlertMatches(link, id)
  if matches then return matches, link end
  if not waiting then return false end
end

local function FindGuideQuestReward(module, questID, forAlert)
  if not HaveQuestData(questID) then return nil end
  local itemIndex, pending = 0, false
  -- A later choice or guaranteed reward can outrank a pre-raid item.
  local best, bestLink
  for index = 1, GetNumQuestLogChoices(questID, true) do
    if GetQuestLogChoiceInfoLootType(index, questID) == 0 then
      itemIndex = itemIndex + 1
      local id = select(6, GetQuestLogChoiceInfo(index, questID))
      local entry, link = MatchReward(module, questID, forAlert, id, "choice", itemIndex)
      if entry and entry.tier == "T1" then return entry, link end
      if entry and not best then best, bestLink = entry, link end
      pending = pending or entry == nil
    end
  end
  for index = 1, GetNumQuestLogRewards(questID) do
    local id = select(6, GetQuestLogRewardInfo(index, questID))
    local entry, link = MatchReward(module, questID, forAlert, id, "reward", index)
    if entry and entry.tier == "T1" then return entry, link end
    if entry and not best then best, bestLink = entry, link end
    pending = pending or entry == nil
  end
  if best then return best, bestLink end
  if not pending then return false end
end

local function QuestTier(module, questID)
  local matches = module.questTitleMatches
  if matches[questID] == nil then
    local match = FindGuideQuestReward(module, questID)
    matches[questID] = match and match.tier
  end
  return matches[questID]
end

local function RefreshQuestTitleTags(module)
  local tags = module.questTitleTags
  local contents = QuestScrollFrame.Contents

  local function Mark(row, title, marker, inMap, tier)
    local tag = tags[row]
    if not tag then
      tag = CreateBadge(row, 22, 12, 10)
      tags[row] = tag
    end
    local anchor = marker or title
    local compactOffset
    if marker and inMap then
      local rowBottom, markerBottom = row:GetBottom(), marker:GetBottom()
      -- Native quest rows can overlap by 6 pixels. Leave their layout untouched.
      local limit = rowBottom and rowBottom + 6
      if not limit or not markerBottom or markerBottom - 15 < limit then
        compactOffset = limit and markerBottom and math.max(0, limit - markerBottom) or 0
      end
    end
    if tag.anchor ~= anchor or tag.compactOffset ~= compactOffset then
      tag:ClearAllPoints()
      if compactOffset then
        tag:SetPoint("BOTTOM", marker, "BOTTOM", 0, compactOffset)
      elseif marker and inMap then
        tag:SetPoint("TOP", marker, "BOTTOM", 0, -1)
      elseif marker then
        tag:SetPoint("RIGHT", marker, "LEFT", -2, 0)
      else
        tag:SetPoint("TOPRIGHT", title, "TOPLEFT", -3, 0)
      end
      tag.anchor = anchor
      tag.compactOffset = compactOffset
    end
    if compactOffset then
      SetBadgeLabel(tag, 22, 10, 8)
    else
      SetBadgeLabel(tag, 30, 14)
    end
    SetBadgeTier(tag, tier)
    tag.currentQuestRow = true
    tag:Show()
  end

  if module.showBadges then
    for row in QuestScrollFrame.titleFramePool:EnumerateActive() do
      local tier = QuestTier(module, row.questID)
      if tier then
        local marker = contents:FindButtonByQuestID(row.questID)
        if marker and not marker:IsShown() then marker = nil end
        Mark(row, row.Text, marker, true, tier)
      end
    end
    -- Follow laid-out blocks only; the tracker's pool also contains auto-quest alerts.
    local block = QuestObjectiveTracker.firstBlock
    while block do
      local tier = block.poiQuestID and QuestTier(module, block.poiQuestID)
      if tier then
        Mark(block, block.HeaderText, block.poiButton, false, tier)
      end
      block = block.nextBlock
    end
  end
  for _, tag in pairs(tags) do
    if not tag.currentQuestRow then
      tag:Hide()
    end
    tag.currentQuestRow = nil
  end
end

local QUESTIE_PREFIX = {T1 = "|cffcc8fff[T1]|r ", PRE = "|cff8ee4ac[PRE]|r "}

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
    if module.showBadges and options.clickMode == "quest" then
      local prefix = QUESTIE_PREFIX[QuestTier(module, options.target.Id)]
      if prefix then options.text = prefix .. options.text end
    end
    return addTitle(options)
  end

  local combatQueue = QuestieLoader:ImportModule("QuestieCombatQueue")
  local redrawQueued
  module.refreshQuestieTitles = function()
    if redrawQueued then return end
    local needsRedraw
    lines.ForEachQuestTitleLine(function(line)
      if needsRedraw or not line.Quest or not line.Quest.Id then return end
      local text = line.label:GetText() or ""
      local current = text:match("^|cff%x%x%x%x%x%x%[(%w+)%]|r ")
      local expected = module.showBadges and QuestTier(module, line.Quest.Id)
      needsRedraw = QUESTIE_PREFIX[current] ~= QUESTIE_PREFIX[expected]
    end)
    if not needsRedraw then return end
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
    -- Secure hooks stay installed after the module is disabled.
    local function Refresh() if module.showBadges then RefreshQuestTitleTags(module) end end
    hooksecurefunc("QuestLogQuests_Update", Refresh)
    hooksecurefunc(QuestObjectiveTracker, "EndLayout", Refresh)
    AttachQuestieTitleBadges(module)
  end
  RefreshQuestTitleTags(module)
  RefreshQuestieTitles(module)
end

local function NotifyAcceptedQuests(module)
  local quests = module.pendingQuestNotices
  for questID in pairs(quests) do
    local matches, link = FindGuideQuestReward(module, questID, true)
    if matches ~= nil then
      quests[questID] = nil
      if matches then
        local title = C_QuestLog.GetTitleForQuestID(questID) or ("Quest #" .. questID)
        module:ShowLootAlert(matches.tier .. " quest: " .. title .. " — " .. matches[1].entry.item[2], link, matches)
      end
    end
  end
end

function Module:OnQuestAccepted(_, questID)
  if not self:AlertSetting("quests") then return end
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

local ITEM_LINK = "|Hitem:%d+[^|]*|h%[[^|]+%]|h"

local function BuildLootPatterns(selfLoot)
  local patterns = {}
  local suffixes = selfLoot and {"_SELF", "_SELF_MULTIPLE", "_PUSHED_SELF", "_PUSHED_SELF_MULTIPLE", "_BONUS_ROLL_SELF", "_BONUS_ROLL_SELF_MULTIPLE"}
    or {"", "_MULTIPLE", "_PUSHED", "_PUSHED_MULTIPLE", "_BONUS_ROLL", "_BONUS_ROLL_MULTIPLE"}
  for _, suffix in ipairs(suffixes) do
    local template = _G["LOOT_ITEM" .. suffix]
    if template then
      local escaped = template:gsub("%p", "%%%0")
      -- Escape locale punctuation before substituting %s/%d (including %1$s and %2$d).
      local ending = template:sub(-1) == "." and "$" or "%.?$"
      local index = 0
      local pattern = escaped:gsub("%%%%([%d%%$]*)([sd])", function(position, kind)
        index = index + 1
        if kind == "d" then return "%d+" end
        local field = tonumber(position:match("%d+")) or index
        return (selfLoot or field == 2) and ITEM_LINK or ".-"
      end)
      patterns[#patterns + 1] = "^" .. pattern .. ending
    end
  end
  return patterns
end

local function QueueLootNotice(module, link, questReward)
  local name = Catalog.LinkName(link)
  local id = link:match("|Hitem:(%d+)")
  local batch = module.lootNotices
  if batch then
    -- One acquisition can reach us as both quest loot and chat, in either order.
    for _, notice in ipairs(batch) do
      if notice.id == id and notice.name == name and not notice.paired and notice.questReward ~= questReward then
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
      local silentThrough = batch.silentThrough or 0
      for index, notice in ipairs(batch) do
        local source = notice.questReward and "Quest reward" or "Loot"
        if index <= silentThrough then
          module:RecordLoot(notice.link, "Received", source)
        else
          module:ObserveLoot(notice.link, "Received", source)
        end
      end
    end)
  end
  batch[#batch + 1] = {id = id, name = name, link = link, questReward = questReward}
end

function Module:OnQuestLootReceived(_, _, link)
  if (issecretvalue and issecretvalue(link)) or not link then return end
  local item = link:match(ITEM_LINK)
  if item then QueueLootNotice(self, item, true) end
end

function Module:OnLootMessage(_, text)
  if issecretvalue and issecretvalue(text) then return end
  local link = text:match(ITEM_LINK)
  if not link then return end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", "")
  for _, pattern in ipairs(self.selfLootPatterns) do
    if text:match(pattern) then
      QueueLootNotice(self, link, false)
      return
    end
  end
  for _, pattern in ipairs(self.otherLootPatterns) do
    if text:match(pattern) then
      self:ObserveLoot(link, "Awarded", "Other player")
      return
    end
  end
end

function Module:OnLinkedItem(_, text)
  if (issecretvalue and issecretvalue(text)) or not self:AlertSetting("linked") then return end
  for link in text:gmatch(ITEM_LINK) do
    self:ObserveLoot(link, "Linked", "Chat")
  end
end

function Module:OnQuestTitleDataChanged()
  local quests = self.pendingQuestNotices
  if self.questTitleRefreshPending or not quests or (not self.showBadges and not next(quests)) then return end
  -- A disable and re-enable can replace the queue before the next frame.
  self.questTitleRefreshPending = quests
  C_Timer.After(0, function()
    if self.questTitleRefreshPending ~= quests then return end
    self.questTitleRefreshPending = nil
    NotifyAcceptedQuests(self)
    if not self.showBadges then return end
    wipe(self.questTitleMatches)
    RefreshQuestTitleTags(self)
    RefreshQuestieTitles(self)
  end)
end

function Module:EnableQuestTracking()
  AttachQuestRewardTags(self)
  AttachQuestTitleTags(self)
end

function Module:EnableQuestNotices()
  self.pendingQuestNotices = {}
  self.selfLootPatterns = self.selfLootPatterns or BuildLootPatterns(true)
  self.otherLootPatterns = self.otherLootPatterns or BuildLootPatterns(false)
  self:RegisterAlertEvent("QUEST_LOG_UPDATE", "OnQuestTitleDataChanged")
  self:RegisterAlertEvent("QUEST_DATA_LOAD_RESULT", "OnQuestDataLoaded")
  self:RegisterAlertEvent("QUEST_ACCEPTED", "OnQuestAccepted")
  self:RegisterAlertEvent("QUEST_REMOVED", "OnQuestRemoved")
  self:RegisterAlertEvent("QUEST_LOOT_RECEIVED", "OnQuestLootReceived")
  self:RegisterAlertEvent("CHAT_MSG_LOOT", "OnLootMessage")
end

function Module:ClearQuestTags()
  ClearQuestRewardTags(self)
  if self.questTitleTags then
    RefreshQuestTitleTags(self)
    wipe(self.questTitleMatches)
    RefreshQuestieTitles(self)
  end
end

function Module:RefreshQuestTags()
  RefreshQuestRewardTags(self)
  self:OnQuestTitleDataChanged()
end

function Module:RefreshQuestItemInfo()
  self:OnQuestTitleDataChanged()
  if QuestInfoFrame.rewardsFrame:IsVisible() then RefreshQuestRewardTags(self) end
end
