-- Show tracking and leveling reminders using bag scans and current player buffs.
local _, addonTable = ...
local Addon = addonTable.Addon
local Items = addonTable.Items
-- Keep the existing module key so profile enable settings carry over.
local Module = Addon:NewModule("FindHerbsWarning")
Module.displayName = "Reminders"
Module.description = "Show warnings for missing gathering tracking, Well Rested, and bonus XP food."

local XP_LEVEL_CAP = 60
local COZY_SLEEPING_BAG = 211527
local WELL_RESTED = 429959
local WELL_FED_XP_BOOST = 1243969
local XP_FOOD_TOOLTIP = "FictiveFixesForeverXPFoodTooltip"
local spellIDs = {
  herbs = 2383,
  mining = 2580,
}

local function RefreshWarning()
  if Module:IsEnabled() and Module.frame then
    Module:UpdateWarning()
  end
end

Module.options = {
  type = "group",
  name = "Reminder settings",
  inline = true,
  args = {
    tracking = {
      type = "select",
      style = "radio",
      order = 1,
      name = "Warn when tracking is off",
      desc = "Choose one tracking type for this character.",
      values = {herbs = "Find Herbs", mining = "Find Minerals", off = "Off"},
      sorting = {"herbs", "mining", "off"},
      get = function() return Addon.db.char.gatherTracking end,
      set = function(_, value)
        Addon.db.char.gatherTracking = value
        RefreshWarning()
      end,
    },
    wellRested = {
      type = "toggle",
      order = 2,
      name = "Remind me about Well Rested",
      desc = "Warn outside combat below level 60 when you carry a Cozy Sleeping Bag but lack Well Rested.",
      get = function() return Addon.db.char.remindWellRested end,
      set = function(_, value)
        Addon.db.char.remindWellRested = value
        RefreshWarning()
      end,
    },
    xpFood = {
      type = "toggle",
      order = 3,
      name = "Remind me about bonus XP food",
      desc = "Below level 60, warn when you have food that grants the Well Fed XP Boost. Reads English item tooltips.",
      get = function() return Addon.db.char.remindXPFood end,
      set = function(_, value)
        Addon.db.char.remindXPFood = value
        if Module:IsEnabled() and Module.frame then
          Module:RefreshXPFood()
        end
      end,
    },
  },
}

local updateEvents = {
  "MINIMAP_UPDATE_TRACKING",
  "PLAYER_DEAD",
  "PLAYER_ALIVE",
  "PLAYER_UNGHOST",
  "SPELLS_CHANGED",
}

local buffEvents = {
  PLAYER_REGEN_DISABLED = "UpdateWarning",
  PLAYER_REGEN_ENABLED = "UpdateWarning",
  PLAYER_LEVEL_UP = "RefreshXPFood",
  UNIT_AURA = "OnUnitAura",
  BAG_UPDATE_DELAYED = "RefreshXPFood",
}

local function ReadTooltipText(tooltip, populate, ...)
  tooltip:SetOwner(UIParent, "ANCHOR_NONE")
  tooltip:ClearLines()
  populate(tooltip, ...)
  local lines = {}
  for index = 1, tooltip:NumLines() do
    local line = _G[XP_FOOD_TOOLTIP .. "TextLeft" .. index]
    local text = line and line:GetText()
    if text then lines[#lines + 1] = text end
  end
  tooltip:Hide()

  return table.concat(lines, " "):lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
end

local KILL_XP_TEXT = "experience%s+gained%s+from%s+kills%s+"
local KILL_XP_AMOUNT = "increased%s+by%s+(%d+)%%"
local XP_EFFECT = KILL_XP_TEXT .. KILL_XP_AMOUNT
local XP_EFFECT_WITH_IS = KILL_XP_TEXT .. "is%s+" .. KILL_XP_AMOUNT
local FOOD_EFFECT = "^(.-)" .. XP_EFFECT_WITH_IS

local function ReadXPFoodTooltip(tooltip, bag, slot)
  local text = ReadTooltipText(tooltip, tooltip.SetBagItem, bag, slot)
  local foodText, percent = text:match(FOOD_EFFECT)
  if not foodText then
    if text == "" or (RETRIEVING_ITEM_INFO and text:find(RETRIEVING_ITEM_INFO:lower(), 1, true)) then return end
    return false
  end
  local minutes, unit = foodText:match("well%s+fed.-%sfor%s+(%d+)%s+(%a+)")
  if unit == "min" or unit == "minute" or unit == "minutes" then
    return tonumber(percent), tonumber(minutes)
  end
  return false
end

local function HasXPFoodBuff(tooltip)
  if C_UnitAuras.GetPlayerAuraBySpellID(WELL_FED_XP_BOOST) then return true end

  -- Forever can include the XP effect in the Well Fed aura rather than applying a separate aura.
  local index = 1
  while true do
    local aura = C_UnitAuras.GetAuraDataByIndex("player", index, "HELPFUL")
    if not aura then return false end
    if aura.name == "Well Fed" then
      local text = ReadTooltipText(tooltip, tooltip.SetUnitAura, "player", index, "HELPFUL")
      if text:find(XP_EFFECT) or text:find(XP_EFFECT_WITH_IS) then
        return true
      end
    end
    index = index + 1
  end
end

local seen, foods = {}, {}
local scanningFood

local function ClearEntries(entries)
  for id in pairs(entries) do entries[id] = nil end
end

local function StopFoodScan()
  if not scanningFood then return end
  scanningFood = false
  Items:Cancel(Module)
  ClearEntries(seen)
  ClearEntries(foods)
end

local function OnItemsLoaded(module, results)
  for id, success in pairs(results) do
    if success and seen[id] then return module:RefreshXPFood() end
  end
end

local function CheckXPFood(tooltip, bag, slot, itemID, level, best)
  local food = foods[itemID]
  if food == false then return best end
  if not food then
    local classID = select(6, C_Item.GetItemInfoInstant(itemID))
    if not classID then Items:Get(itemID, Module, OnItemsLoaded) end
    if classID ~= Enum.ItemClass.Consumable then return best end
    local name, _, minLevel = Items:Get(itemID, Module, OnItemsLoaded)
    if not name or (minLevel and minLevel > level) or not C_Item.IsUsableItem(itemID) then return best end
    local percent, minutes = ReadXPFoodTooltip(tooltip, bag, slot)
    if not percent then
      foods[itemID] = percent
      return best
    end
    food = {name = name, percent = percent, minutes = minutes, minLevel = minLevel}
    foods[itemID] = food
  elseif (food.minLevel and food.minLevel > level) or not C_Item.IsUsableItem(itemID) then
    return best
  end
  -- Prefer the largest XP bonus, then the longest duration. Keep the first exact tie.
  if not best or food.percent > best.percent or (food.percent == best.percent and food.minutes > best.minutes) then
    return food
  end
  return best
end

local function ScanXPFood(tooltip, level)
  scanningFood = true
  ClearEntries(seen)
  local best
  for bag = 0, NUM_BAG_SLOTS do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local itemID = C_Container.GetContainerItemID(bag, slot)
      if itemID and not seen[itemID] then
        seen[itemID] = true
        best = CheckXPFood(tooltip, bag, slot, itemID, level, best)
      end
    end
  end
  -- Keep parsed tooltips only while the item remains in the bags.
  for id in pairs(foods) do
    if not seen[id] then foods[id] = nil end
  end
  return best
end

function Module:RefreshXPFood(event, newLevel)
  local level = event == "PLAYER_LEVEL_UP" and newLevel or UnitLevel("player")
  -- The level-up payload can reach the cap before UnitLevel and other events catch up.
  if event == "PLAYER_LEVEL_UP" and newLevel >= XP_LEVEL_CAP then
    self.reachedXPLevelCap = true
    for name in pairs(buffEvents) do self:UnregisterEvent(name) end
    if self.shouldAurasBeSecret then self:UnregisterEvent("ADDON_RESTRICTION_STATE_CHANGED") end
  end
  local best
  if not self.reachedXPLevelCap and level > 0 and level < XP_LEVEL_CAP
    and self.hasAuraAPI and Addon.db.char.remindXPFood then
    if not self.xpFoodTooltip then
      self.xpFoodTooltip = CreateFrame("GameTooltip", XP_FOOD_TOOLTIP, nil, "GameTooltipTemplate")
    end
    if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LEVEL_UP" then
      ClearEntries(foods)
    end
    best = ScanXPFood(self.xpFoodTooltip, level)
  else
    StopFoodScan()
  end
  self.xpFood = best
  self:UpdateWarning(event, newLevel)
end

function Module:OnEnable()
  self.hasTrackingAPI = C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo
  self.hasAuraAPI = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  self.shouldAurasBeSecret = C_Secrets and C_Secrets.ShouldAurasBeSecret
  if not self.hasTrackingAPI then
    Addon:Print("Gather tracking reminders are unavailable: this client does not expose minimap tracking.")
  end
  if not self.hasAuraAPI then
    Addon:Print("Buff reminders are unavailable: this client does not expose player auras by spell ID.")
  end

  if not self.frame then
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -150)
    frame:SetSize(480, 50)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    frame:Hide()

    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    text:SetPoint("TOP", frame, "TOP", 0, -7)
    text:SetFont(STANDARD_TEXT_FONT, 36, "THICKOUTLINE")
    text:SetTextColor(1, 0.2, 0.15)
    self.frame, self.text = frame, text
  end

  for _, event in ipairs(updateEvents) do
    self:RegisterEvent(event, "UpdateWarning")
  end
  self:RegisterEvent("PLAYER_ENTERING_WORLD", "RefreshXPFood")
  if self.hasAuraAPI and not self.reachedXPLevelCap and UnitLevel("player") < XP_LEVEL_CAP then
    for event, method in pairs(buffEvents) do self:RegisterEvent(event, method) end
    if self.shouldAurasBeSecret then
      self:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", "OnAuraRestrictionsChanged")
    end
  end
  self:RefreshXPFood()
end

function Module:OnUnitAura(_, unit)
  if unit == "player" and (Addon.db.char.remindWellRested or self.xpFood) then
    self:UpdateWarning()
  end
end

function Module:OnAuraRestrictionsChanged()
  -- The activation event fires before the new restrictions take effect.
  self:ScheduleTimer("UpdateWarning", 0)
end

local function GetTrackingWarning(spellID)
  local name, warning
  for index = 1, C_Minimap.GetNumTrackingTypes() do
    local tracking = C_Minimap.GetTrackingInfo(index)
    if tracking and not tracking.spellID and not name and C_Spell and C_Spell.GetSpellName then
      name = C_Spell.GetSpellName(spellID)
    end
    if tracking and (tracking.spellID == spellID or (not tracking.spellID and name and tracking.name == name)) then
      if tracking.active then return end
      warning = tracking.name .. " is OFF"
    end
  end
  return warning
end

local function ShowWarnings(self, tracking, wellRested, food)
  -- A bag scan can return a new record for the same food.
  local previous = self.shownFood
  if tracking == self.shownTracking and wellRested == self.shownWellRested then
    if food == previous or (food and previous and food.name == previous.name
        and food.percent == previous.percent and food.minutes == previous.minutes) then return end
  end
  self.shownTracking, self.shownWellRested, self.shownFood = tracking, wellRested, food
  local message = tracking
  if wellRested then
    message = message and message .. "\n" .. wellRested or wellRested
  end
  if food then
    local line = ("Eat %s (+%d%% kill XP, %d min)"):format(food.name, food.percent, food.minutes)
    message = message and message .. "\n" .. line or line
  end
  if message then self.text:SetText(message) end
  self.frame:SetShown(not not message)
end

function Module:UpdateWarning(event, newLevel)
  if UnitIsDeadOrGhost("player") then return ShowWarnings(self) end

  local settings = Addon.db.char
  local spellID = spellIDs[settings.gatherTracking]
  local tracking = self.hasTrackingAPI and spellID and GetTrackingWarning(spellID)
  local level = event == "PLAYER_LEVEL_UP" and newLevel or UnitLevel("player")
  local food = self.xpFood
  local canCheckBuffs = not self.reachedXPLevelCap and self.hasAuraAPI and level > 0 and level < XP_LEVEL_CAP
    and (settings.remindWellRested or food)
    and not (self.shouldAurasBeSecret and self.shouldAurasBeSecret())
  -- The aura lookup can return nil in combat even when the buff is active.
  local wellRested = canCheckBuffs and settings.remindWellRested
    and not InCombatLockdown()
    and C_Item.GetItemCount(COZY_SLEEPING_BAG, false) > 0
    and not C_UnitAuras.GetPlayerAuraBySpellID(WELL_RESTED)
    and "Well Rested is missing (Sleeping Bag)"
  local missingFood = food and canCheckBuffs and not HasXPFoodBuff(self.xpFoodTooltip) and food
  ShowWarnings(self, tracking, wellRested, missingFood)
end

function Module:OnDisable()
  self:UnregisterAllEvents()
  StopFoodScan()
  self.xpFood = nil
  if self.frame then ShowWarnings(self) end
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("FindHerbsWarning") end
