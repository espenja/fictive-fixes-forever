local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("WellRestedQuestGuard")
Module.displayName = "Well Rested quest turn-ins"
Module.description = "Require Well Rested at NPC turn-ins below level 60 on WoW Forever. Hold Shift for two seconds in a blocked quest dialog to unlock just that turn-in."

local XP_LEVEL_CAP = 60
local WELL_RESTED = 429959
local SHIFT_HOLD_SECONDS = 2
local disabledButtons = {}
local warningFrame

local function GetOpenNPCQuestID()
  if UnitExists("npc") and (QuestFrameProgressPanel:IsVisible() or QuestFrameRewardPanel:IsVisible()) then
    local questID = GetQuestID()
    if questID and questID > 0 then return questID end
  end
end

local function ShouldBlockTurnIn()
  if Module.reachedXPLevelCap or UnitLevel("player") >= XP_LEVEL_CAP then return false end
  if Module.overrideQuestID and not Module.shiftTimer and Module.overrideQuestID == GetOpenNPCQuestID() then
    return false
  end
  -- Treat an unavailable aura (including in combat) as not confirmed.
  return UnitExists("npc") and not C_UnitAuras.GetPlayerAuraBySpellID(WELL_RESTED)
end

local function CreateWarningFrame()
  local frame = CreateFrame("Frame", nil, QuestFrame)
  frame:SetPoint("TOPLEFT", QuestFrame, "BOTTOMLEFT", 0, -6)
  frame:SetPoint("TOPRIGHT", QuestFrame, "BOTTOMRIGHT", 0, -6)
  frame:SetHeight(56)
  frame:EnableMouse(false)

  local background = frame:CreateTexture(nil, "BACKGROUND")
  background:SetAllPoints()
  background:SetColorTexture(0, 0, 0, 0.82)

  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -9)
  title:SetText("Well Rested required")
  title:SetTextColor(1, 0.2, 0.2)

  local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  hint:SetPoint("BOTTOM", 0, 9)
  hint:SetText("Hold Shift for 2 seconds to unlock.")
  return frame
end

local function UpdateButton(button, visible, blocked)
  -- The default quest buttons aren't protected. Don't touch replacements that are.
  if button:IsProtected() then return end
  if visible and blocked then
    if button:IsEnabled() then
      disabledButtons[button] = true
      button:Disable()
    end
  elseif disabledButtons[button] then
    disabledButtons[button] = nil
    if button ~= QuestFrameCompleteButton or not visible or IsQuestCompletable() then
      button:Enable()
    end
  end

  return disabledButtons[button] and (button ~= QuestFrameCompleteButton or IsQuestCompletable())
end

function Module:UpdateButtons()
  if self.overrideQuestID and self.overrideQuestID ~= GetOpenNPCQuestID() then
    self:ClearOverride()
  end
  local progressVisible = QuestFrameProgressPanel:IsVisible()
  local rewardVisible = QuestFrameRewardPanel:IsVisible()
  local blocked = self.rewardGuard and (progressVisible or rewardVisible) and ShouldBlockTurnIn()
  local progressBlocked = UpdateButton(QuestFrameCompleteButton, progressVisible, blocked)
  local rewardBlocked = UpdateButton(QuestFrameCompleteQuestButton, rewardVisible, blocked)
  local showWarning = progressBlocked or rewardBlocked or false
  if showWarning and not warningFrame then warningFrame = CreateWarningFrame() end
  if warningFrame then warningFrame:SetShown(showWarning) end
end

function Module:OnUnitAura(_, unit)
  if unit == "player" then self:UpdateButtons() end
end

function Module:OnPlayerLevelUp(_, level)
  if level < XP_LEVEL_CAP then return end
  self.reachedXPLevelCap = true
  self:ClearOverride()
  self:UpdateButtons()
end

function Module:ClearOverride()
  if self.shiftTimer then self:CancelTimer(self.shiftTimer) end
  self.shiftTimer, self.overrideQuestID = nil, nil
end

function Module:OnShiftChanged(_, key, down)
  if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
  if not IsShiftKeyDown() then
    if self.shiftTimer then self:ClearOverride() end
    return
  end
  if down ~= 1 or self.overrideQuestID then return end

  local questID = GetOpenNPCQuestID()
  if questID and ShouldBlockTurnIn() then
    self.overrideQuestID = questID
    self.shiftTimer = self:ScheduleTimer("FinishShiftHold", SHIFT_HOLD_SECONDS)
  end
end

function Module:FinishShiftHold()
  self.shiftTimer = nil
  if not IsShiftKeyDown() or self.overrideQuestID ~= GetOpenNPCQuestID() then
    self:ClearOverride()
    return
  end
  self:UpdateButtons()
  UIErrorsFrame:AddMessage("Well Rested guard unlocked for this quest.", 1, 0.82, 0)
end

function Module:OnQuestTurnedIn(_, questID)
  if self.overrideQuestID == questID then
    self:ClearOverride()
    self:UpdateButtons()
  end
end

function Module:OnEnable()
  if not WOW_PROJECT_CAMELOT or WOW_PROJECT_ID ~= WOW_PROJECT_CAMELOT
    or not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID and QuestFrame and GetQuestReward) then
    Addon:Print("Well Rested quest turn-ins are unavailable on this client.")
    return
  end

  -- Automation can call this before the reward panel is shown. A secure post-hook
  -- cannot prevent the claim. CompleteQuest only advances to the reward panel.
  local original = GetQuestReward
  local function GuardedGetQuestReward(...)
    if self.rewardGuard == GuardedGetQuestReward and ShouldBlockTurnIn() then
      UIErrorsFrame:AddMessage("Well Rested required. Hold Shift for two seconds to unlock this turn-in.", 1, 0.2, 0.2)
      return
    end
    return original(...)
  end
  self.originalGetQuestReward = original
  self.rewardGuard = GuardedGetQuestReward
  _G.GetQuestReward = GuardedGetQuestReward

  if not self.hooked then
    -- Run after Blizzard updates button eligibility, regardless of event registration order.
    QuestFrame:HookScript("OnEvent", function(_, event)
      if self.rewardGuard and (event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE"
        or event == "QUEST_ITEM_UPDATE" or event == "QUEST_FINISHED"
        or event == "QUEST_GREETING" or event == "QUEST_DETAIL") then
        self:UpdateButtons()
      end
    end)
    QuestFrame:HookScript("OnHide", function()
      if self.overrideQuestID then self:ClearOverride() end
      if warningFrame then warningFrame:Hide() end
    end)
    self.hooked = true
  end

  self:RegisterEvent("UNIT_AURA", "OnUnitAura")
  self:RegisterEvent("PLAYER_LEVEL_UP", "OnPlayerLevelUp")
  self:RegisterEvent("MODIFIER_STATE_CHANGED", "OnShiftChanged")
  self:RegisterEvent("QUEST_TURNED_IN", "OnQuestTurnedIn")
  self:RegisterEvent("PLAYER_REGEN_DISABLED", "UpdateButtons")
  self:RegisterEvent("PLAYER_REGEN_ENABLED", "UpdateButtons")
  self:UpdateButtons()
end

function Module:OnDisable()
  if not self.rewardGuard then return end
  if GetQuestReward == self.rewardGuard then
    _G.GetQuestReward = self.originalGetQuestReward
  end
  self.rewardGuard, self.originalGetQuestReward = nil, nil
  self:ClearOverride()
  self:UpdateButtons()
end
