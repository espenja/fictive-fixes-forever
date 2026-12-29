-- Label player equipment without changing the slot buttons or their scripts.
local _, addonTable = ...
local Module = addonTable.Addon:GetModule("BiS")
local BiS = addonTable.BiS
local Catalog, Widgets = BiS.Catalog, BiS.Widgets
local LABEL_FONT_SIZE, LABEL_MARGIN = 13, 8
local LABEL_MAX_WIDTH, STAR_SIZE, STAR_GAP = 25, 24, 1
local TREES = {
  DRUID = {"druid-balance", "druid-feral-dps", "druid-restoration"},
  PALADIN = {"paladin-holy", "paladin-protection", "paladin-retribution"},
}
local LEFT_SLOTS = {
  HeadSlot = true, NeckSlot = true, ShoulderSlot = true, BackSlot = true,
  ChestSlot = true, WristSlot = true,
}
local BOTTOM_SLOTS = {MainHandSlot = true, SecondaryHandSlot = true, RangedSlot = true}
local labels = {}
local character, paperDoll

local function ActiveCatalog(module)
  local trees = TREES[module.playerClass]
  local spec = C_SpecializationInfo
  if not (trees and spec) then return end
  local group = spec.GetActiveSpecGroup and spec.GetActiveSpecGroup()
  local index = spec.GetSpecialization and spec.GetSpecialization(false, false, group)
  local key = index and trees[index]
  if not key and spec.GetSpecializationInfo then
    local highest = 0
    for tree, guide in ipairs(trees) do
      local points = select(7, spec.GetSpecializationInfo(tree, false, false, nil, nil, group)) or 0
      if points > highest then key, highest = guide, points
      elseif points == highest then key = nil end
    end
  end
  -- Feral DPS and tank share a talent tree. Use the player's tracked Feral role.
  if key == "druid-feral-dps" and addonTable.Addon.db.char.bisGuide == "druid-feral-tank" then
    key = "druid-feral-tank"
  end
  return key and Catalog.GetCatalog(key)
end

local function SetLabel(name, rank, link, raidBiS)
  local label = labels[name]
  if not link then
    if label then
      label:Hide()
      if label.raidBiSStar then label.raidBiSStar:Hide() end
    end
    return
  end
  if not label then
    local button = _G["Character" .. name]
    if not button then return end
    label = button:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, LABEL_FONT_SIZE, "OUTLINE")
    label.button = button
    if BOTTOM_SLOTS[name] then label:SetPoint("BOTTOM", button, "TOP", 0, LABEL_MARGIN)
    elseif LEFT_SLOTS[name] then label:SetPoint("LEFT", button, "RIGHT", LABEL_MARGIN, 0)
    else label:SetPoint("RIGHT", button, "LEFT", -LABEL_MARGIN, 0) end
    labels[name] = label
  end
  local text = rank == 1 and "BiS" or rank == math.huge and "Listed" or rank and ("#" .. rank) or "Unlisted"
  label:SetText(text)
  label:SetTextColor(unpack(Widgets.EquippedRankColor(rank) or Widgets.COLOR.muted))
  if raidBiS then
    if not label.raidBiSStar then
      label.raidBiSStar = label.button:CreateTexture(nil, "OVERLAY")
      label.raidBiSStar:SetAtlas("PetJournal-FavoritesIcon")
      label.raidBiSStar:SetSize(STAR_SIZE, STAR_SIZE)
      if BOTTOM_SLOTS[name] then
        label.raidBiSStar:SetPoint("BOTTOM", label, "TOP", 0, STAR_GAP)
      elseif LEFT_SLOTS[name] then
        label.raidBiSStar:SetPoint("LEFT", label.button, "RIGHT", LABEL_MARGIN + LABEL_MAX_WIDTH + STAR_GAP, 0)
      else
        label.raidBiSStar:SetPoint("RIGHT", label.button, "LEFT", -(LABEL_MARGIN + LABEL_MAX_WIDTH + STAR_GAP), 0)
      end
      label.raidBiSStar:SetVertexColor(1, 0.94, 0.42)
    end
    label.raidBiSStar:Show()
  elseif label.raidBiSStar then
    label.raidBiSStar:Hide()
  end
  label:Show()
end

function Module:ClearCharacterRanks()
  for _, label in pairs(labels) do
    label:Hide()
    if label.raidBiSStar then label.raidBiSStar:Hide() end
  end
end

local function RefreshOnShow()
  Module:RefreshCharacterRanks()
end

function Module:RefreshCharacterRanks()
  if not self.active then return end
  if not character and CharacterFrame then
    character = CharacterFrame
    character:HookScript("OnShow", RefreshOnShow)
  end
  if not paperDoll and PaperDollFrame then
    paperDoll = PaperDollFrame
    paperDoll:HookScript("OnShow", RefreshOnShow)
  end
  if not character or not paperDoll or not character:IsShown() or not paperDoll:IsShown() then return end
  if InCombatLockdown() then return end
  local catalog = ActiveCatalog(self)
  if not catalog then return self:ClearCharacterRanks() end
  for slot, names in pairs(BiS.inventorySlots) do
    -- The guide can group both weapon types, and class relics use the ranged button.
    local mainHand = names[1] == "MainHandSlot"
    local ranged = names[1] == "RangedSlot"
    if (not mainHand or slot == (catalog.pack.weaponSlot or "1H Weapons"))
      and (not ranged or slot == (catalog.pack.rangedSlot or "Ranged")) then
      local guideSlot = slot
      if slot == "1H Weapons" and BiS.Equipped("2H Weapons", 1) then guideSlot = "2H Weapons" end
      for lane, name in ipairs(names) do
        local rank, link, raidBiS = self:EquippedSlotRank(catalog, guideSlot, lane)
        SetLabel(name, rank, link, raidBiS)
      end
    end
  end
end

function Module:OnEquipmentChanged()
  self:RefreshCharacterRanks()
  self:RefreshEquipped()
end
