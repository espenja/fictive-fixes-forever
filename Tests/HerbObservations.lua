do
  local epoch = 1800000000
  local now = GetTime()
  GetTime = function() return now end
  local hour = 16
  local tracked = true
  C_DateAndTime = {GetCurrentCalendarTime=function() return {year=2026,month=12,monthDay=20,weekday=1,hour=hour} end}
  GetServerTime = function() return epoch end
  time = GetServerTime
  GetSubZoneText = function() return 'North' end
  IsMounted = function() return true end
  GetUnitSpeed = function() return 14 end
  UnitAffectingCombat = function() return true end
  GetProfessions = function() return 1 end
  GetProfessionInfo = function() return 'Herbs',nil,285,nil,nil,nil,182 end
  C_Minimap.GetNumTrackingTypes=function() return 1 end
  C_Minimap.GetTrackingInfo=function() return {active=tracked,spellID=2383} end
  H.Price=function() return 5000 end
  local x=0.2
  H.PlayerPosition=function() return x,0.3,17 end
  local clock={}
  function m:ScheduleRepeatingTimer(fn,dt) clock[dt]=fn; return dt end
  function m:CancelTimer(dt) clock[dt]=nil end
  local function advance(dt)
    now=now+dt; epoch=epoch+dt; clock[2]()
  end
  local function gather()
    m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player',nil,2366)
    m:OnLootOpened()
    m:OnLoot(nil,'You receive loot: |Hitem:13463|h[Dreamfoil]|h.')
  end
  local old={start=epoch-1800,seconds=15,route={{x=0.4,y=0.3,map=17,t=0}},pickups={{gathered=true,node=true,at=epoch-1800,point=1,id=13463,count=1,name='Dreamfoil'}}}
  addon.db.char={herbSessions={old}}
  m:OnEnable()
  options.recordRoute.set(nil,false)
  assert(old.pickups[1].location.x==0.4)
  H.DropRoute(old)
  assert(old.pickups[1].location.x==0.4 and not old.pickups[1].point)
  assert(I.Enabled('players') and not I.Enabled('alerts'))
  local zoneText=GetRealZoneText
  GetRealZoneText=function() return 'Thunder Bluff' end
  m:OnWorld(); m:StartSession(); gather()
  assert(not m.log and not clock[2] and not I.Bucket() and not m.pendingHerbs)
  GetRealZoneText=zoneText
  m:OnWorld()
  assert(not m.log and not clock[2])
  do
    local pause=m.options.args.pauses.args
    local afk,taxi,inn,speed=false,false,false,0
    local speedFn, schedule, cancel=GetUnitSpeed,m.ScheduleRepeatingTimer,m.CancelTimer
    UnitIsAFK=function() return afk end
    UnitOnTaxi=function() return taxi end
    IsResting=function() return inn end
    GetUnitSpeed=function() return speed end
    local check
    function m:ScheduleRepeatingTimer(fn,dt)
      if dt==1 and type(fn)=='function' then check=fn; return 'idle' end
      return schedule(self,fn,dt)
    end
    function m:CancelTimer(id)
      if id=='idle' then check=nil else cancel(self,id) end
    end
    local function advance(dt) now=now+dt; epoch=epoch+dt end
    local savedNow,savedEpoch=now,epoch
    assert(not pause.autoResume.get() and pause.idleMinutes.disabled())
    m:StartSession()
    advance(600); afk=true; m:CheckPause(); assert(not m.paused)
    pause.pauseAFK.set(nil,true); assert(m.paused and m.panel.clock.text=='Paused: AFK' and not clock[2])
    advance(7200); afk=false; m:CheckPause()
    assert(m.paused and m:Seconds()==600 and m.panel.pause.shown)
    m:Pause(); assert(not m.paused and m:Seconds()==600)
    pause.autoResume.set(nil,true); pause.pauseTaxi.set(nil,true); pause.pauseInn.set(nil,true)
    taxi=true; check(); assert(m.paused and m.log.autoPause=='Taxi')
    inn=true; taxi=false; check(); assert(m.paused and m.log.autoPause=='Inn')
    afk=true; m:CheckPause('PLAYER_FLAGS_CHANGED','player'); inn=false
    advance(120); m:OnDisable(); m:OnEnable()
    assert(m.paused and m:Seconds()==600 and m.log.autoPause=='AFK')
    afk=false; m:CheckPause(); assert(not m.paused and clock[2])
    m:Pause(); afk=true; m:CheckPause(); afk=false; m:CheckPause()
    assert(m.paused and m.log.paused); m:Pause()
    pause.pauseIdle.set(nil,true); pause.idleMinutes.set(nil,1)
    advance(59); check(); assert(not m.paused)
    speed=7; advance(2); check(); assert(not m.paused)
    speed=0; advance(60); check(); assert(m.paused and m.log.autoPause=='Idle')
    advance(7200); H.Activity(); assert(not m.paused and m:Seconds()==721)
    taxi=true; check(); advance(120); taxi=false; check(); assert(not m.paused)
    GetRealZoneText=function() return 'Thunder Bluff' end
    inn=true; m:OnWorld(); advance(3600); assert(m.paused)
    GetRealZoneText=zoneText; m:OnWorld(); assert(m.paused and m.log.autoPause=='Inn')
    inn=false; m:CheckPause(); assert(not m.paused and m:Seconds()==721)
    m:Reset(); assert(not check)
    m.sessions[#m.sessions]=nil
    for _,key in ipairs({'autoResume','pauseAFK','pauseTaxi','pauseInn','pauseIdle'}) do pause[key].set(nil,false) end
    pause.idleMinutes.set(nil,5)
    GetUnitSpeed,m.ScheduleRepeatingTimer,m.CancelTimer=speedFn,schedule,cancel
    now,epoch=savedNow,savedEpoch
  end
  m:StartSession()
  gather()
  local log=m.log
  local first=log.pickups[1]
  assert(first.location.x==0.2 and first.serverDay==1 and first.serverHour==16 and first.subzone=='North')
  assert(first.tracking and first.skill==285 and not log.route)
  local b=I.Bucket()
  I.Cast('UNIT_SPELLCAST_START','player','attempt',2366)
  I.Cast('UNIT_SPELLCAST_INTERRUPTED','player','attempt',2366)
  I.Cast('UNIT_SPELLCAST_FAILED','player','attempt',2366)
  I.Death()
  advance(2)
  assert(b.seconds==2 and b.yards==28 and b.combat==2 and b.mounted==2 and b.watched==2)
  local encounters=m.panel.encounters
  m:Tick()
  assert(encounters.shown and encounters.total.text=='Player encounters: 0' and encounters.rate.text=='0.0 encounters/hr')
  assert(b.deaths==1 and b.failed==1 and b.attempts==2 and b.nodes==1)
  local function mine(id, count, action, node)
    local e = {id=id, count=count, price=5000, visit=99, profession='mining', gathered=true,
      firstAction=action, node=node}
    I.Pickup(e)
    return e
  end
  I.Cast('UNIT_SPELLCAST_START','player','mine',2575)
  local ore = mine(10620,2,true,true)
  assert(not ore.tracking and not ore.skill, 'Find Herbs and Herbalism rank cannot describe a vein')
  mine(10620,1,true); mine(12365,1); mine(10620,2,true)
  local gem = mine(12363,1)
  local mining = I.Metrics(b, 'mining')
  assert(gem.location.x == ore.location.x and mining.nodes == 1 and mining.actions == 3 and mining.attempts == 3)
  assert(mining.herbs[10620] == 5 and mining.herbs[12365] == 1 and mining.herbs[12363] == 1 and mining.value == 35000)
  assert(I.Metrics(b, 'herbs').nodes == 1 and b.nodes == 2 and b.actions == 4 and b.watched == 2)
  do
    local player, guid, self, party, raid = UnitIsPlayer, UnitGUID, UnitIsUnit, UnitInParty, UnitInRaid
    UnitIsPlayer = function(unit) return unit == 'nameplate1' end
    UnitGUID = function() return 'nearby' end
    UnitIsUnit = function() return false end
    UnitInParty, UnitInRaid = UnitIsUnit, UnitIsUnit
    local frame = m.encounterFrame
    frame.scripts.OnEvent(frame, 'NAME_PLATE_UNIT_ADDED', 'nameplate1')
    advance(12)
    frame.scripts.OnEvent(frame, 'NAME_PLATE_UNIT_REMOVED', 'nameplate1')
    advance(2)
    assert((I.Bucket().visibleSeconds or 0) == 0, 'Discard player time from unsampled gaps')
    UnitIsPlayer, UnitGUID, UnitIsUnit, UnitInParty, UnitInRaid = player, guid, self, party, raid
  end
  x=0.6; hour=17; advance(2)
  assert(I.Bucket()~=b and I.Bucket().hour==17)
  for i=1,900 do advance(2) end
  assert(log.quotes[1].prices[13463]==5000 and log.quotes[1].hour==17)
  assert(log.quotes[1].origins[10620]=='mining' and log.quotes[1].origins[13463]=='herbs')
  assert(#I.Report('Prices', {mode='mining'}, {}) == 3 and #I.Report('Prices', {mode='herbs'}, {}) == 1)
  assert(I.Bucket().dry>0 and #log.observations<12)
  local seconds,entries=m:Seconds(),#log.pickups
  GetRealZoneText=function() return 'Thunder Bluff' end
  m:OnWorld(); m:OnWorld(); m:Pause(); gather()
  assert(m.paused and not clock[2] and not I.Bucket() and not log.zones['Thunder Bluff'])
  now=now+120; epoch=epoch+120
  assert(m:Seconds()==seconds and #log.pickups==entries)
  m.cityPrompt.keep.scripts.OnClick()
  m:OnDisable(); m:OnEnable()
  assert(m.paused and not clock[2] and not I.Bucket() and m.cityPrompt.shown)
  assert(m.cityPrompt.detail.text:find('resumes when you leave'))
  m.cityPrompt.keep.scripts.OnClick()
  GetRealZoneText=zoneText
  m:OnWorld()
  assert(not m.paused and clock[2] and m:Seconds()==seconds and m.log==log)
  m:Pause(); assert(not clock[2]); now=now+120; epoch=epoch+120
  local originalMap=C_Map.GetBestMapForUnit
  C_Map.GetBestMapForUnit=function() return 1456 end
  m:CheckCity(); assert(m.inCity)
  C_Map.GetBestMapForUnit=originalMap
  m:CheckCity(); assert(not m.inCity and m.paused and not clock[2])
  m:Pause()
  gather()
  local view=I.Open()
  for _,tab in ipairs({'Schedule','Activity','Competition','Live','Prices','Sites','Data'}) do
    view.tabs[tab].scripts.OnClick()
    if tab=='Data' then assert(not view.results and view.empty.text:find('Estimating storage')) end
    drainWork(view,'report')
    assert(view.rows[1].shown,tab)
  end
  view.tabs.Schedule.scripts.OnClick()
  view.filters.hour.button.scripts.OnClick()
  drainWork(view,'report')
  assert(view.filter.hour==0 and view.empty.shown)
  view.reset.scripts.OnClick()
  drainWork(view,'report')
  assert(view.rows[1].shown)
  options.insights_players.set(nil,false)
  advance(2)
  assert(not I.Bucket().watched and I.Nearby()==nil)
  m:Tick(); assert(encounters.total.text=='Player encounters: Off' and encounters.rate.text=='— encounters/hr')
  options.insights_players.set(nil,true)
  advance(2)
  assert(I.Bucket().watched==2 and I.Nearby()==0)
  options.insights_players.set(nil,false)
  options.insights_positions.set(nil,false)
  gather(); assert(not log.pickups[#log.pickups].location and not I.Bucket().x)
  options.insights_record.set(nil,false)
  assert(not clock[2] and not I.Bucket())
  gather(); assert(not log.pickups[#log.pickups].serverAt)
  local n=#log.pickups
  view.tabs.Data.scripts.OnClick(); view.clear.scripts.OnClick()
  assert(log.observations and view.confirm)
  view.clear.scripts.OnClick()
  assert(log.observations and first.location and view.empty.text:find('Clearing observations'), 'No partial clear before commit')
  I.Close()
  runWork()
  assert(not view.results, 'Finishing a confirmed clear must not reopen a closed report')
  assert(not first.location and not old.pickups[1].location and not log.observations and not log.quotes and not log.sites)
  assert(#log.pickups==n and first.name=='Dreamfoil')
  m:Pause()
  GetRealZoneText=function() return 'Thunder Bluff' end
  m:OnDisable(); m:OnEnable()
  assert(m.cityPrompt.shown and m.cityPrompt.detail.text:find('until you click Resume'))
  m.cityPrompt.stop.scripts.OnClick()
  assert(not m.cityPrompt.shown and not m.log and not addon.db.char.herbSessionActive)
  assert(m.sessions[#m.sessions]==log and #log.pickups==n and not clock[2])
  GetRealZoneText=zoneText
  m:OnWorld(); assert(not m.log and not clock[2])
  m:OnDisable()
end
