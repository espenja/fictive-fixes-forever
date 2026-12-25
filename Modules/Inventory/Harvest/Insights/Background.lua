-- Temporarily enable friendly nameplates and restore only settings the tracker changed.
local _, addonTable = ...
local H = addonTable.Harvest
local I = H.Insights
local settings = {"nameplateShowFriends", "nameplateShowFriendlyPlayers"}
local frame, requested, active, writing
local faded = {}

local function Available(object)
  return object and not (object.IsForbidden and object:IsForbidden())
    and not (object.IsProtected and object:IsProtected())
end

local function RestoreVisual(unit)
  local state = faded[unit]
  if not state then return end
  faded[unit] = nil
  -- Another addon may already have changed this frame's appearance.
  if not Available(state.visual) then return end
  local alpha = state.visual:GetAlpha()
  if (not issecretvalue or not issecretvalue(alpha)) and alpha == 0 then state.visual:SetAlpha(state.alpha) end
end

local function Fade(unit, plate)
  if not active or (issecretvalue and issecretvalue(unit)) or not unit then return end
  local player, friendly, self = UnitIsPlayer(unit), UnitIsFriend("player", unit), UnitIsUnit(unit, "player")
  if issecretvalue and (issecretvalue(player) or issecretvalue(friendly) or issecretvalue(self)) then return end
  if not player or not friendly or self then return end
  plate = plate or C_NamePlate.GetNamePlateForUnit(unit)
  if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
  -- Keep the nameplate and its token alive. Never hide the plate itself or
  -- touch the secure parent, custom addon children, or enemy and NPC frames.
  local visual = plate.UnitFrame
  if not Available(visual) then return end
  local alpha = visual:GetAlpha()
  if (issecretvalue and issecretvalue(alpha)) or alpha == 0 then return end
  faded[unit] = {visual = visual, alpha = alpha}
  visual:SetAlpha(0)
end

local function Release()
  active = false
  for unit in pairs(faded) do RestoreVisual(unit) end
end

local function Get(key)
  return (C_CVar and C_CVar.GetCVar or GetCVar)(key)
end

local function Set(key, value)
  local set = C_CVar and C_CVar.SetCVar or SetCVar
  writing = true
  set(key, value)
  writing = false
end

local function Sync()
  local char = addonTable.Addon.db.char
  if InCombatLockdown() then
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    return
  end
  frame:UnregisterAllEvents()
  local original = char.herbPlateRestore
  if not requested then
    Release()
    if original then
      for _, key in ipairs(settings) do
        if original[key] and Get(key) == "1" then Set(key, original[key]) end
      end
      char.herbPlateRestore = nil
    end
    return
  end
  if not original then
    original = {}
    for _, key in ipairs(settings) do
      if Get(key) == "0" then original[key] = "0" end
    end
    -- Visible friendly player plates were already the user's choice.
    if not next(original) then return end
    char.herbPlateRestore = original
  end
  active = true
  frame:RegisterEvent("CVAR_UPDATE")
  frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
  frame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
  frame:RegisterEvent("PLAYER_LOGOUT")
  for _, key in ipairs(settings) do
    if original[key] and Get(key) == "0" then Set(key, "1") end
  end
  for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
    if not plate.IsForbidden or not plate:IsForbidden() then Fade(plate.namePlateUnitToken, plate) end
  end
end

local function OnEvent(_, event, unit)
  if event == "PLAYER_REGEN_ENABLED" then Sync()
  elseif event == "PLAYER_LOGOUT" then I.Background(false)
  elseif event == "CVAR_UPDATE" then
    if writing or not active then return end
    for _, key in ipairs(settings) do
      if unit == key and Get(key) == "0" then
        -- Don't keep turning plates back on against a user or addon override.
        I.Background(false)
        return
      end
    end
  elseif not issecretvalue or not issecretvalue(unit) then
    -- Unit frames are pooled and can be reused for an enemy in the same tick.
    RestoreVisual(unit)
    if event == "NAME_PLATE_UNIT_ADDED" then Fade(unit) end
  end
end

function I.Background(enable)
  local pending = addonTable.Addon.db.char.herbPlateRestore
  if not enable and not pending and not requested then return end
  if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit or not C_NamePlate.GetNamePlates then return end
  if not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", OnEvent)
  end
  requested = enable
  Sync()
end
