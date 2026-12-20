do
  local original = {CreateFrame, InCombatLockdown, C_NamePlate, C_CVar, UnitIsFriend, UnitIsPlayer, UnitIsUnit}
  local combat, events, writes = false, nil, 0
  local values = {nameplateShowFriends='0', nameplateShowFriendlyPlayers='0'}
  local friend, enemy, protected, npc, own = 'nameplate1','nameplate2','nameplate3','nameplate4','nameplate5'
  local plates = {}
  local function plate(unit)
    local visual = {alpha=0.75}
    function visual:GetAlpha() return self.alpha end
    function visual:SetAlpha(v) self.alpha=v end
    function visual:IsProtected() return unit==protected end
    local p={namePlateUnitToken=unit,UnitFrame=visual}
    plates[unit]=p
    return p
  end
  local list = {plate(friend),plate(enemy),plate(protected),plate(npc),plate(own)}
  CreateFrame=function(...) events=original[1](...); return events end
  InCombatLockdown=function() return combat end
  C_CVar={GetCVar=function(key) return values[key] end, SetCVar=function(key,value)
    assert(not combat); writes=writes+1; values[key]=value
  end}
  C_NamePlate={GetNamePlates=function() return list end,GetNamePlateForUnit=function(unit) return plates[unit] end}
  UnitIsFriend=function(_,unit) return unit~=enemy end
  UnitIsPlayer=function(unit) return unit~=npc end
  UnitIsUnit=function(unit) return unit==own end
  local function emit(event,unit) events.scripts.OnEvent(events,event,unit) end
  local visual=plates[friend].UnitFrame
  assert(not options.insights_background.get())
  combat=true; I.Background(true)
  assert(writes==0 and visual.alpha==0.75)
  combat=false; emit('PLAYER_REGEN_ENABLED')
  assert(values.nameplateShowFriends=='1' and values.nameplateShowFriendlyPlayers=='1' and visual.alpha==0)
  for i=2,5 do assert(list[i].UnitFrame.alpha==0.75) end
  emit('NAME_PLATE_UNIT_REMOVED',friend)
  assert(visual.alpha==0.75)
  emit('NAME_PLATE_UNIT_ADDED',friend)
  assert(visual.alpha==0)
  combat=true; I.Background(false)
  assert(writes==2)
  combat=false; emit('PLAYER_REGEN_ENABLED')
  assert(visual.alpha==0.75 and values.nameplateShowFriends=='0' and values.nameplateShowFriendlyPlayers=='0')
  values.nameplateShowFriends='1'; values.nameplateShowFriendlyPlayers='1'
  I.Background(true); I.Background(false)
  assert(writes==4 and visual.alpha==0.75)
  values.nameplateShowFriends='0'
  I.Background(true); visual.alpha=0.4; I.Background(false)
  assert(visual.alpha==0.4 and values.nameplateShowFriends=='0' and values.nameplateShowFriendlyPlayers=='1')
  I.Background(true); values.nameplateShowFriends='0'; emit('CVAR_UPDATE','nameplateShowFriends')
  assert(visual.alpha==0.4 and not addon.db.char.herbPlateRestore)
  I.Background(true); emit('PLAYER_LOGOUT')
  assert(values.nameplateShowFriends=='0' and visual.alpha==0.4)
  addon.db.char.herbPlateRestore={nameplateShowFriends='0'}; values.nameplateShowFriends='1'
  I.Background(false)
  assert(values.nameplateShowFriends=='0' and not addon.db.char.herbPlateRestore)
  CreateFrame,InCombatLockdown,C_NamePlate,C_CVar,UnitIsFriend,UnitIsPlayer,UnitIsUnit=unpack(original,1,7)
end
