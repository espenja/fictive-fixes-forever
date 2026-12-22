do
  local enabled, bucket, clock = false, {}, 100
  local oldFrame = m.encounterFrame
  local units = {nameplate1 = 'a', nameplate2 = 'b', nameplate3 = 'self', nameplate4 = 'party',
    nameplate5 = 'raid', nameplate6 = 'npc', nameplate7 = 'hidden', nameplate8 = 'unknown'}
  local secret, grouped, outOfSight = {}, false, false
  local api = {
    GetTime = function() return clock end,
    issecretvalue = function(value) return value == secret end,
    UnitIsPlayer = function(unit) return units[unit] and units[unit] ~= 'npc' end,
    UnitIsVisible = function(unit) return not outOfSight end,
    UnitIsUnit = function(unit, other) return other == 'player' and units[unit] == 'self' end,
    UnitInParty = function(unit) return units[unit] == 'party' or (grouped and units[unit] == 'a') end,
    UnitInRaid = function(unit) if units[unit] == 'raid' then return 3 end end,
    UnitGUID = function(unit)
      if units[unit] == 'hidden' then return secret end
      if units[unit] ~= 'unknown' then return units[unit] end
    end,
    UnitFactionGroup = function(unit) return units[unit] == 'b' and 'Horde' or 'Alliance' end,
    C_NamePlate = {GetNamePlates = function()
      return {{namePlateUnitToken = 'nameplate1', IsForbidden = function() return false end}}
    end},
  }
  local saved, oldEnabled, oldBucket = {}, I.Enabled, I.Bucket
  for k, fn in pairs(api) do saved[k], _G[k] = _G[k], fn end
  I.Enabled = function(key) return key == 'players' and enabled end
  I.Bucket = function() return bucket end
  I.StartEncounters()
  assert(I.Nearby() == nil)
  enabled = true
  I.LoadEncounterTotals({observations={{watched=100,encounters=2},{watched=198,encounters=1}}})
  I.StartEncounters()
  local frame = m.encounterFrame
  local function emit(...) frame.scripts.OnEvent(frame, ...) end
  local function add(unit) emit('NAME_PLATE_UNIT_ADDED', unit) end
  local function remove(unit) emit('NAME_PLATE_UNIT_REMOVED', unit) end
  for n = 3, 8 do add('nameplate' .. n) end
  add(secret)
  add('nameplate1')
  units.target, units.mouseover = 'a', 'a'
  emit('PLAYER_TARGET_CHANGED')
  emit('UPDATE_MOUSEOVER_UNIT')
  assert(I.Nearby() == 1 and bucket.encounters == 1 and bucket.friendly == 1 and not bucket.repeatPlayers)
  clock = 100.5
  add('nameplate2')
  emit('UNIT_SPELLCAST_START', 'nameplate2', nil, secret)
  emit('UNIT_SPELLCAST_SUCCEEDED', 'target', nil, 42)
  assert(not bucket.gatherers)
  emit('UNIT_SPELLCAST_START', 'nameplate2', nil, 2575)
  emit('UNIT_SPELLCAST_SUCCEEDED', 'nameplate2', nil, 2575)
  emit('UNIT_SPELLCAST_SUCCEEDED', 'nameplate2', nil, 2366)
  emit('UNIT_SPELLCAST_SUCCEEDED', 'mouseover', nil, 11993)
  assert(bucket.gatherers == 2 and bucket.hostile == 1 and bucket.encounters == 2 and bucket.peak == 2)
  clock = 101.5
  remove('nameplate2')
  remove('nameplate1')
  assert(I.Nearby() == 1, 'Other unit tokens still refer to the same player')
  clock = 102
  units.mouseover, outOfSight = nil, true
  I.TickEncounters(bucket, 2)
  assert(bucket.visibleSeconds == 3 and I.Nearby() == 0, 'Include brief sightings and drop stale mouseovers and targets')
  local count, seconds=I.EncounterTotals()
  assert(count==5 and seconds==300, 'Include previous observations and count each new player once')
  for k, v in pairs(bucket) do
    assert(type(v) == 'number' and k ~= 'a' and k ~= 'b', 'Save only anonymous counts and exposure')
  end
  bucket = {}
  add('nameplate1')
  emit('UNIT_SPELLCAST_SUCCEEDED', 'nameplate1', nil, 2366)
  assert(bucket.repeatPlayers == 1 and not bucket.encounters and not bucket.gatherers and I.Nearby() == 1)
  assert(I.EncounterTotals()==5,'Brief repeat sightings must not raise the session total')
  grouped = true
  emit('GROUP_ROSTER_UPDATE')
  assert(I.Nearby() == 0)
  clock = 163
  I.TickEncounters(bucket, 2)
  grouped = false
  add('nameplate1')
  assert(bucket.encounters == 1 and bucket.friendly == 1 and I.Nearby() == 1, 'A long absence starts a new encounter')
  units.nameplate1 = 'b'
  add('nameplate1')
  assert(bucket.encounters == 2 and bucket.hostile == 1 and I.Nearby() == 1, 'A reused plate replaces its old occupant')
  bucket = {}
  clock = 165
  I.TickEncounters(bucket, 2)
  assert(bucket.visibleSeconds == 2 and bucket.peak == 1 and not bucket.encounters, 'Carry exposure, not sightings, across buckets')
  I.StopEncounters()
  add('nameplate1')
  assert(I.Nearby() == nil and not bucket.encounters)
  I.StartEncounters()
  assert(bucket.encounters == 1 and not bucket.repeatPlayers, 'Stopping clears all temporary identities')
  I.StopEncounters()
  m.encounterFrame = oldFrame
  I.Enabled, I.Bucket = oldEnabled, oldBucket
  for k in pairs(api) do _G[k] = saved[k] end
end
