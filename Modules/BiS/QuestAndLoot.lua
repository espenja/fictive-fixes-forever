local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local Catalog = BiS.Catalog
local LinkName, MatchClassItem = Catalog.LinkName, Catalog.MatchClassItem
local CreateBadge, SetBadgeLabel, SetItemBadge, SetSpecBadgeIcons, SetBadgeShown =
  BiS.Widgets.CreateBadge, BiS.Widgets.SetBadgeLabel, BiS.Widgets.SetItemBadge, BiS.Widgets.SetSpecBadgeIcons, BiS.Widgets.SetBadgeShown

local function MatchQuestLogReward(classToken, id, kind, index, questID)
  if not id then return nil end
  local link = GetQuestLogItemLink(kind, index, questID)
  local match = MatchClassItem(classToken, id, link)
  return match, link, match and Catalog.GetClassItemSpecs(classToken, id, link) or nil
end

local function MatchesQuestReward(classToken, button, questLog, position)
  if not button:IsShown() or button.objectType ~= "item" then return false end
  local kind = button.type
  if kind ~= "choice" and kind ~= "reward" then return false end
  local index = button:GetID()
  if questLog then
    -- The choice data includes currencies; tooltip/link indexes count only items.
    local query = kind == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
    local id = select(6, query(kind == "choice" and position or index, button.questID))
    return MatchQuestLogReward(classToken, id, kind, index, button.questID)
  end
  local _, _, _, _, _, id = GetQuestItemInfo(kind, index)
  if not id then return nil end
  local link = GetQuestItemLink(kind, index)
  local match = MatchClassItem(classToken, id, link)
  return match, link, match and Catalog.GetClassItemSpecs(classToken, id, link) or nil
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
    local matches, _, specs = MatchesQuestReward(module.playerClass, button, questLog, position)
    local tag = tags[button]
    local iconWidth, iconHeight = button.Icon:GetSize()
    if matches and not tag then
      tag = CreateBadge(button)
      tags[button] = tag
    end
    if matches then
      SetItemBadge(tag, button, module.playerClass, Addon.db.profile.bisBadgeStyle,
        iconWidth * 0.9, iconHeight * 0.45)
      SetSpecBadgeIcons(tag, button, specs, Addon.db.profile.bisSpecIconPlacement, Addon.db.profile.bisSpecIconSize)
    end
    if tag then SetBadgeShown(tag, matches) end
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
  local itemIndex, pending = 0, false
  local function AddReward(id, kind, index)
    local entry = MatchQuestLogReward(module.playerClass, id, kind, index, questID)
    if entry then return entry end
    pending = pending or entry == nil
  end
  for index = 1, GetNumQuestLogChoices(questID, true) do
    if GetQuestLogChoiceInfoLootType(index, questID) == 0 then
      itemIndex = itemIndex + 1
      local id = select(6, GetQuestLogChoiceInfo(index, questID))
      local entry = AddReward(id, "choice", itemIndex)
      if entry then return entry end
    end
  end
  for index = 1, GetNumQuestLogRewards(questID) do
    local id = select(6, GetQuestLogRewardInfo(index, questID))
    local entry = AddReward(id, "reward", index)
    if entry then return entry end
  end
  if not pending then return false end
end

local function HasGuideReward(module, questID)
  local matches = module.questTitleMatches
  local match = matches[questID]
  if match == nil then
    match = FindGuideQuestReward(module, questID)
    if match ~= nil then matches[questID] = match end
  end
  return not not match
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
    SetBadgeLabel(tag, 30, 14)
    tag.currentQuestRow = true
    tag:Show()
    return tag
  end

  if module.showBadges then
    for row in QuestScrollFrame.titleFramePool:EnumerateActive() do
      local hasReward = HasGuideReward(module, row.questID)
      if hasReward then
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
      local hasReward
      if block.poiQuestID then hasReward = HasGuideReward(module, block.poiQuestID) end
      if hasReward then
        Mark(block, block.HeaderText, block.poiButton, false)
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
    if module.showBadges and options.clickMode == "quest" then
      local hasReward = HasGuideReward(module, options.target.Id)
      if hasReward then options.text = QUESTIE_BIS_PREFIX .. options.text end
    end
    return addTitle(options)
  end

  local combatQueue = QuestieLoader:ImportModule("QuestieCombatQueue")
  local redrawQueued
  module.refreshQuestieTitles = function()
    local needsRedraw
    lines.ForEachQuestTitleLine(function(line)
      if needsRedraw or not line.Quest or not line.Quest.Id then return end
      local text = line.label:GetText() or ""
      local tagged = text:find("^|cffff696d%[BIS")
      local ending = tagged and text:find("%]|r ", 1)
      local currentPrefix = ending and text:sub(1, ending + 3)
      local expected
      if module.showBadges then
        local hasReward = HasGuideReward(module, line.Quest.Id)
        if hasReward then expected = QUESTIE_BIS_PREFIX end
      end
      needsRedraw = currentPrefix ~= expected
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
  local id = tonumber(link:match("|Hitem:(%d+)"))
  local entry = MatchClassItem(self.playerClass, id, link)
  if entry then QueueLootNotice(self, entry, LinkName(link) or entry.item[2], true) end
end

function Module:OnLootMessage(_, text)
  if issecretvalue and issecretvalue(text) then return end
  local link = text:match("(|Hitem:%d+[^|]*|h%[[^|]+%]|h)")
  if not link then return end
  local id = tonumber(link:match("|Hitem:(%d+)"))
  local entry = MatchClassItem(self.playerClass, id, link)
  if not entry then return end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", "")
  for _, pattern in ipairs(self.selfLootPatterns) do
    local name = text:match(pattern)
    if name then
      QueueLootNotice(self, entry, name, false)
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

function Module:EnableQuestTracking()
  self.pendingQuestNotices = {}
  self.selfLootPatterns = self.selfLootPatterns or BuildSelfLootPatterns()
  AttachQuestRewardTags(self)
  AttachQuestTitleTags(self)
  self:RegisterEvent("QUEST_LOG_UPDATE", "OnQuestTitleDataChanged")
  self:RegisterEvent("QUEST_DATA_LOAD_RESULT", "OnQuestDataLoaded")
  self:RegisterEvent("QUEST_ACCEPTED", "OnQuestAccepted")
  self:RegisterEvent("QUEST_REMOVED", "OnQuestRemoved")
  self:RegisterEvent("QUEST_LOOT_RECEIVED", "OnQuestLootReceived")
  self:RegisterEvent("CHAT_MSG_LOOT", "OnLootMessage")
end

function Module:ClearLootNotices()
  self.lootNotices = nil
  if self.noticeFrame then self.noticeFrame:Clear() end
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
  if QuestInfoFrame.questLog and QuestInfoFrame.rewardsFrame:IsVisible() then RefreshQuestRewardTags(self) end
end
