-- Count visible players without storing their identities in session history.
local _, addonTable = ...
local H = addonTable.Harvest
local M, I = H.module, H.Insights

-- These two tables live only while watching. Never put a unit token or GUID in a bucket.
local units, seen = {}, {}
local visible, peak, since, changed, exposure, pruneAt
local repeatWindow = 60
-- Keep session totals in memory so tracker updates don't scan every observation bucket.
local encounters, watched = 0, 0
function I.LoadEncounterTotals(log)
  encounters, watched = 0, 0
  if not log or not log.observations then return end
  for _, b in ipairs(log.observations) do
    if b.watched then
      encounters = encounters + (b.encounters or 0)
      watched = watched + b.watched
    end
  end
end

function I.EncounterTotals()
  return encounters, watched
end

local mining = {[2575] = true, [2576] = true, [3564] = true, [10248] = true}

local function Secret(value)
  return issecretvalue and issecretvalue(value)
end

local function OtherPlayer(unit)
  local player = UnitIsPlayer and UnitIsPlayer(unit)
  if Secret(player) or not player then return end
  if unit == "target" or unit == "mouseover" then
    local inSight = UnitIsVisible and UnitIsVisible(unit)
    if Secret(inSight) or not inSight then return end
  end
  local self, party, raid = UnitIsUnit(unit, "player"), UnitInParty(unit), UnitInRaid(unit)
  if Secret(self) or Secret(party) or Secret(raid) or self or party or raid then return end
  local guid = UnitGUID(unit)
  if not Secret(guid) and type(guid) == "string" and guid ~= "" then return guid end
end

local function CountFaction(b, unit)
  local ours = UnitFactionGroup and UnitFactionGroup("player")
  local theirs = UnitFactionGroup and UnitFactionGroup(unit)
  if Secret(ours) or Secret(theirs) then return end
  if (ours == "Alliance" or ours == "Horde") and (theirs == "Alliance" or theirs == "Horde") then
    if ours == theirs then b.friendly = (b.friendly or 0) + 1
    else b.hostile = (b.hostile or 0) + 1 end
  end
end

-- Integrate between events so a player who passes between ticks still contributes time.
local function Change(delta, now)
  exposure = exposure + visible * (now - changed)
  visible, changed = visible + delta, now
  peak = math.max(peak, visible)
end

local function Remove(unit, now)
  local guid = units[unit]
  if not guid then return end
  units[unit] = nil
  local entry = seen[guid]
  entry.refs = entry.refs - 1
  if entry.refs == 0 then
    entry.left = now
    Change(-1, now)
  end
end

local function Observe(b, unit, now)
  local guid = OtherPlayer(unit)
  if units[unit] == guid then return seen[guid] end
  Remove(unit, now)
  if not guid then return end
  units[unit] = guid
  local entry = seen[guid]
  if entry and entry.refs > 0 then
    -- A nameplate, target and mouseover can all refer to the same player.
    entry.refs = entry.refs + 1
    return entry
  end
  if entry and now - entry.left < repeatWindow then
    b.repeatPlayers = (b.repeatPlayers or 0) + 1
    entry.refs, entry.left = 1, nil
  else
    entry = {refs = 1}
    seen[guid] = entry
    b.encounters = (b.encounters or 0) + 1
    encounters = encounters + 1
    CountFaction(b, unit)
  end
  Change(1, now)
  b.peak = math.max(b.peak or 0, visible)
  return entry
end

local function Refresh(b, now)
  for unit in pairs(units) do Observe(b, unit, now) end
  local plates = C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates()
  if plates then
    for _, plate in ipairs(plates) do
      if not plate.IsForbidden or not plate:IsForbidden() then
        local unit = plate.namePlateUnitToken
        if not Secret(unit) and unit and not units[unit] then Observe(b, unit, now) end
      end
    end
  end
  if not units.target then Observe(b, "target", now) end
  if not units.mouseover then Observe(b, "mouseover", now) end
end

local function OnEvent(_, event, unit, _, spellID)
  if not visible or not I.Enabled("players") then return end
  if event == "PLAYER_TARGET_CHANGED" then unit = "target"
  elseif event == "UPDATE_MOUSEOVER_UNIT" then unit = "mouseover"
  elseif event == "GROUP_ROSTER_UPDATE" then
    local b = I.Bucket()
    if b then Refresh(b, GetTime()) end
    return
  end
  if Secret(unit) or not unit then return end
  if event == "NAME_PLATE_UNIT_REMOVED" then
    Remove(unit, GetTime())
    return
  end
  local cast = event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_SUCCEEDED"
  if cast and (not units[unit] or Secret(spellID) or not (mining[spellID] or H.GatherSpell(spellID))) then return end
  local b = I.Bucket()
  if not b then return end
  local entry = Observe(b, unit, GetTime())
  if cast and entry and not entry.gathered then
    entry.gathered = true
    b.gatherers = (b.gatherers or 0) + 1
  end
end

function I.StartEncounters()
  if visible or not I.Enabled("players") then return end
  local now = GetTime()
  visible, peak, since, changed, exposure, pruneAt = 0, 0, now, now, 0, now + repeatWindow
  if not M.encounterFrame then
    M.encounterFrame = CreateFrame("Frame")
    M.encounterFrame:SetScript("OnEvent", OnEvent)
  end
  local frame = M.encounterFrame
  I.Background(I.Enabled("background"))
  frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
  frame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
  frame:RegisterEvent("PLAYER_TARGET_CHANGED")
  frame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
  frame:RegisterEvent("GROUP_ROSTER_UPDATE")
  frame:RegisterEvent("UNIT_SPELLCAST_START")
  frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
  local b = I.Bucket()
  if b then Refresh(b, now) end
end

function I.StopEncounters()
  if not visible then return end
  M.encounterFrame:UnregisterAllEvents()
  I.Background(false)
  wipe(units)
  wipe(seen)
  visible = nil
end

function I.TickEncounters(b, dt)
  if not visible or not b or not I.Enabled("players") then return end
  watched = watched + dt
  local now = GetTime()
  -- Mouseover has no reliable leave event. Targets can also move out of sight.
  if units.mouseover then Observe(b, "mouseover", now) end
  if units.target then Observe(b, "target", now) end
  if dt > 0 and peak > 0 then
    local seconds = exposure + visible * (now - changed)
    -- Use the watched interval if the session clock capped a long gap.
    seconds = now > since and seconds * dt / (now - since) or visible * dt
    b.visibleSeconds = (b.visibleSeconds or 0) + seconds
    b.peak = math.max(b.peak or 0, peak)
  end
  peak, since, changed, exposure = visible, now, now, 0
  if now >= pruneAt then
    for guid, entry in pairs(seen) do
      if entry.left and now - entry.left >= repeatWindow then seen[guid] = nil end
    end
    pruneAt = now + repeatWindow
  end
end

function I.Nearby()
  if I.Enabled("players") then return visible end
end
