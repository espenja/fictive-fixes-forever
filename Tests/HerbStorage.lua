local H,I,R,m,addon,options=...
local setProfileStep=select(7,...)
local S=H.Storage
local stamp=time()
local function session(n)
  local s={start=stamp-3600,seconds=3600,count=n,value=n*350,nodes=n,filtered=true,allLoot=true,
    zones={Field={seconds=3600,count=n,nodes=n,value=n*350}},pickups={},route={},favorite=true,insightImported=true}
  for i=1,n do
    local point={map=17,x=0.3+i*0.001,y=0.4,t=i*2}
    s.route[i]=point
    s.pickups[i]={name='Dreamfoil',id=13463,icon=1,price=350,count=1,at=s.start+i*2,elapsed=i*2,
      point=i,gathered=true,node=true,zone='Field',location={map=17,x=point.x,y=point.y}}
  end
  s.best=1
  return s
end
local saved,active=session(65),session(1)
active.favorite=nil
active.observations={{zone='Thunder Bluff',watched=360,encounters=100},{zone='Field',watched=12,encounters=2}}
active.sites={{map=1456,zone='City'}}
active.quotes={{zone='Thunder Bluff',prices={[13463]=1}},{zone='Field',prices={[13463]=350}}}
local route={id=1,name='North',recorded=true,map=17,color={1,0.78,0.18},world=true,mini=true,
  visibility='zone',enabled=true,thickness=2,opacity=0.9,points={{map=17,x=0.2,y=0.42},{map=17,x=0.43,y=0.49}},trashed=true}
addon.db.char={herbSessions={saved,active},herbSessionActive=true,herbRoutes={items={route},serial=1,hidden=true}}
H.LoadLog(); R.Load()
assert(m.log==active and m.paused and m:Seconds()==3600, 'Keep pre-Start sessions paused until the player opts in')
assert(#active.observations==1 and active.observations[1].encounters==2 and not active.sites)
assert(#active.quotes==1 and active.quotes[1].prices[13463]==350 and #active.pickups==1)
local function run(frame)
  for i=1,300 do
    if not S.busy then return end
    frame.scripts.OnUpdate(frame)
  end
  error('Storage work failed to complete')
end
do
  local enabled=m.IsEnabled
  m.IsEnabled=function() return false end
  assert(options.optimizeStorage.disabled() and not S.Optimize())
  options.optimizeStorage.func()
  assert(not S.busy and not active.archive)
  m.IsEnabled=enabled
end
local combat=InCombatLockdown
InCombatLockdown=function() return true end
local worker=S.Optimize()
worker.scripts.OnUpdate(worker)
assert(S.busy and not saved.archive and not route.archive)
InCombatLockdown=function() return false end
-- A failure while validating a page must leave its source untouched.
local unpackRows=S.Unpack
S.Unpack=function() return {{bad=true}} end
run(worker)
assert(S.db.problem and #rawget(saved,'pickups')==65 and not saved.archive)
S.Unpack=unpackRows
local before=S.Estimate()
local dashboard=I.Open('Data')
dashboard.optimize.scripts.OnClick()
assert(S.busy and dashboard.optimize.shown)
run(worker)
drainWork(dashboard,'report')
assert(dashboard.pageText.text=='1 / 2' and dashboard.rows[1].left.text=='Estimated saved data')
dashboard.scripts.OnMouseWheel(dashboard,-1)
assert(dashboard.rows[1].left.text=='Pickups and gathering coordinates')
I.Close()
assert(not S.db.problem,S.db.problem)
assert(S.db.lastOptimized==stamp and not active.archive and rawget(active,'route'))
assert(not rawget(saved,'pickups') and saved.archive.pickups.count==65 and saved.archive.pickups.data:find(':'))
assert(saved.archive.route.count==65 and saved.favorite and route.trashed and route.archive.points.count==2)
assert(S.Estimate()<before)
print('Storage fixture (65 gathers and movement samples; estimated bytes):',before,S.Estimate())
-- Simulate WoW dropping all metatables on reload. Header reads must not decode any streams.
setmetatable(saved,nil);setmetatable(route,nil); S.Release()
local reads=0
S.Unpack=function(...) reads=reads+1; return unpackRows(...) end
H.LoadLog(); R.Load(); H.TrimRoutes()
m.mode,m.allLoot='herbs',false
assert(H.FarmName(saved)=='Field' and S.Summary(saved).value==65*350 and S.Summary(saved).total==65)
assert(S.Count(route,'points')==2 and S.Has(saved,'route') and reads==0)
local farms=H.Report({tab='Farms',farms='Names'})
assert(farms[1].left=='Field' and farms[1].detail:find('2 sessions') and reads==0,
  'Farm names and totals should not unpack archived pickups')
local function pages(block)
  local _,separators=block.data:gsub(':','')
  return separators+1
end
local filtered=H.View(saved)
assert(filtered.pickups[65].name=='Dreamfoil' and filtered.nodes==65 and reads==pages(saved.archive.pickups))
assert(saved.route[65].t==130 and reads==pages(saved.archive.pickups)+pages(saved.archive.route))
assert(S.UniqueCount()==65)
assert(route.points[2].x==0.43 and not rawget(route,'points'))
S.Unpack=unpackRows
S.Release()
assert(not rawget(saved,'route') and not rawget(saved,'pickups'))
-- A broken second page must not publish or cache the first page alone.
local block=saved.archive.pickups
local complete=block.data
block.data=complete:sub(1,complete:find(':'))..'!'
assert(not pcall(function() return saved.pickups end) and S.db.problem and not rawget(saved,'pickups'))
block.data=complete
assert(saved.pickups[65].id==13463)
local catalog=saved.archive.catalog
local intact=catalog.data
catalog.data='!'
assert(S.UniqueCount()==nil and S.db.problem and not rawget(saved,'catalog'))
catalog.data=intact
-- Simulate an older archive with a city and a real farming area in the same session.
local function archived(key, rows)
  local data,raw=S.Pack(key,rows)
  assert(data,raw)
  return {data=data,raw=raw,count=#rows}
end
do
  local char=addon.db.char
  local resumed=session(1)
  local original=resumed.pickups[1]
  resumed.archive={pickups=archived('pickups',resumed.pickups),route=archived('route',resumed.route),
    observations=archived('observations',{{zone='Field',watched=1}})}
  resumed.pickups,resumed.route=nil,nil
  resumed.herbSummary={total=1}
  addon.db.char={herbSessions={resumed},herbSessionActive=true,herbStorage={version=999}}
  assert(not H.LoadLog() and not rawget(resumed,'pickups') and addon.db.char.herbStorage.version==999)
  addon.db.char.herbStorage=nil
  local data=resumed.archive.observations.data
  resumed.archive.observations.data='!'
  assert(not H.LoadLog() and not rawget(resumed,'pickups') and resumed.archive.route and not addon.db.char.herbStorage)
  resumed.archive.observations.data=data
  assert(H.LoadLog())
  R.Load()
  assert(not resumed.archive and not resumed.herbSummary and rawget(resumed,'pickups')[1].id==original.id)
  resumed.pickups[2]=original
  resumed.route[2]={map=17,x=0.3,y=0.4,t=7}
  resumed.observations[1].watched=3
  m.log=nil
  run(S.Optimize())
  S.Release()
  assert(not resumed.archive and H.LoadLog() and #resumed.pickups==2 and resumed.route[2].t==7 and resumed.observations[1].watched==3)
  addon.db.char.herbSessions={}
  assert(not H.LoadLog())
  addon.db.char=char
  assert(H.LoadLog()); R.Load()
end
saved.archive.observations=archived('observations',{
  {zone='Thunder Bluff',watched=60,encounters=90}, {zone='Field',watched=20,encounters=3},
  {map=1456,zone='Localized city',watched=23,encounters=11}})
saved.archive.sites=archived('sites',{{map=1456,zone='City'},{map=17,zone='Field'}})
saved.archive.quotes=archived('quotes',{{zone='Thunder Bluff',prices={[13463]=99}}})
saved.choices={{zone='Thunder Bluff'},{zone='Field'}}
saved.encounters=3
saved.cityChecked=nil
local pickupsBlock,routeBlock=saved.archive.pickups,saved.archive.route
H.LoadLog()
assert(saved.archive.observations.count==3,'Leave the archived session for the storage worker')
run(S.Optimize())
assert(not S.db.problem,S.db.problem)
assert(saved.archive.observations.count==1 and saved.observations[1].encounters==3)
assert(saved.encounters==1 and #saved.choices==1 and saved.choices[1].zone=='Field')
assert(not S.Has(saved,'quotes') and #saved.sites==1 and saved.sites[1].map==17)
assert(saved.archive.pickups==pickupsBlock and saved.archive.route==routeBlock)
S.Release(); H.LoadLog()
S.EachChoice(function(row) assert(row.zone=='Field') end)
assert(#saved.observations==1 and saved.observations[1].watched==20)
-- Force a budget too small even for the session headers. Keep protected data.
local settings=H.settings()
local oldBudget=settings.storageMiB
settings.storageMiB=0.0001
run(S.Optimize())
assert(not S.db.problem,S.db.problem)
assert(S.db.overBudget and saved.archive.route.deep and saved.route[65].x==0.365)
assert(route.trashed and #route.points==2 and active.pickups[1].location)
settings.storageMiB=oldBudget
local copy=R.Duplicate(route)
assert(not copy.archive and copy.points[1].x==0.2)
copy.points[1].x=0.7
assert(route.points[1].x==0.2)
H.DropRoute(saved)
run(S.Optimize())
assert(not S.Has(saved,'route') and saved.pickups[1].point==nil and saved.pickups[1].location)
assert(S.UniqueCount()==65 and route.points[1].x==0.2)
do
  local oldProblem=S.db.problem
  local data=route.archive.points.data
  route.archive.points.data='!'
  local old=active.observations
  local ok,reason
  route.versions={{settings=S.Pack('catalog',{{pointsCount=2,spawnsCount=0}}),points=data..':'}}
  R.db.knowledge={[99]={data='!',count=1}}
  assert(#S.Validate()==3 and S.db.problem==oldProblem and route.versions[1].points==data..':')
  R.db.knowledge,route.versions=nil,nil
  run(S.ClearObservations(function(success,message) ok,reason=success,message end))
  assert(not ok and reason and active.observations==old and saved.pickups[1].location and route.archive.points.data=='!')
  route.archive.points.data=data
  setProfileStep(2)
  S.ClearObservations()
  worker.scripts.OnUpdate(worker)
  S.Stop()
  assert(active.observations==old and saved.pickups[1].location)
  local extra=session(1).pickups[1]
  S.ClearObservations()
  worker.scripts.OnUpdate(worker)
  active.pickups[2]=extra
  setProfileStep(0)
  run(worker)
  assert(active.observations==old and saved.pickups[1].location and extra.location,
    'Loot arriving during the clear must abort the whole change')
  active.pickups[2]=nil
end
run(S.ClearObservations())
assert(S.UniqueCount()==1 and not saved.pickups[1].location and saved.pickups[1].name=='Dreamfoil',
  'Clear coordinates but keep the live gathering point from the recorded trail')
assert(not saved.archive.catalog and route.trashed and #route.points==2)

do
  local delayed=session(3)
  for _, e in ipairs(delayed.pickups) do e.location=nil end
  delayed.pickups[1].point=nil
  delayed.pickups[1].visit=1
  delayed.pickups[2].node,delayed.pickups[2].visit,delayed.pickups[2].id=nil,1,13467
  delayed.herbSummary,delayed.catalog={total=0},{}
  addon.db.char.herbSessions={delayed,active}
  assert(H.LoadLog())
  run(S.Optimize())
  local sites=S.Catalog(delayed)
  assert(S.CatalogComplete(delayed) and #sites==2 and sites[1].ids[13463] and sites[1].ids[13467]
    and sites[1].visits==1 and sites[1].x==delayed.route[2].x and delayed.locations==0)
  local original=delayed.archive.pickups
  delayed.herbSummary.total=0
  local rebuilt
  run(S.RebuildIndexes(function(ok) rebuilt=ok end))
  assert(rebuilt and delayed.herbSummary.total==3 and delayed.archive.pickups==original and not active.herbSummary)
  local intact=original.data
  original.data='!'
  delayed.herbSummary.total=9
  run(S.RebuildIndexes(function(ok) rebuilt=ok end))
  assert(not rebuilt and delayed.herbSummary.total==9 and original.data=='!')
  original.data=intact
end

-- Load an old herb-only archive alongside a paused mixed session. Neither the
-- ordinary gem nor a vendor-only fallback belongs in the mining market value.
local legacy=session(1)
legacy.filtered,legacy.allLoot,legacy.pickups[1].gathered=nil,nil,nil
legacy.archive={pickups=archived('pickups',legacy.pickups)}
legacy.pickups,legacy.herbSummary,legacy.herbNames=nil,{total=0,nodes=0,count=0,value=0},{}
local mixed=session(1)
mixed.count,mixed.value,mixed.nodes,mixed.actions=9,900,2,4
local location=mixed.pickups[1].location
local function yield(id,qty,price,action,first,visitStart)
  local i=#mixed.pickups+1
  mixed.pickups[i]={id=id,name='Material '..id,count=qty,price=price,zone='Field',at=mixed.start+i,elapsed=i,
    gathered=true,profession='mining',visit=2,action=action,firstAction=first,node=visitStart,location=location}
end
yield(10620,2,10,2,true,true)
yield(10620,1,10,3,true)
yield(12365,1,20,3)
mixed.pickups[4].vendorOnly=true
yield(10620,2,10,4,true)
yield(12363,1,240,4)
mixed.pickups[7]={id=12363,name='Ordinary gem',count=1,price=240,zone='Field',at=mixed.start+7,elapsed=7}
addon.db.char.herbSessions={legacy,mixed}
H.LoadLog()
assert(m.log==mixed and m.paused and H.View(mixed,'mining').actions==3)
assert(S.Summary(legacy,'both').value==350 and S.Summary(legacy,'mining').count==0)
run(S.Optimize())
assert(not mixed.archive and mixed.pickups[5].action==4)
table.insert(m.sessions,active)
H.LoadLog()
run(S.Optimize())
assert(not S.db.problem,S.db.problem)
setmetatable(mixed,nil); setmetatable(legacy,nil); S.Release()
reads=0
S.Unpack=function(...) reads=reads+1; return unpackRows(...) end
H.LoadLog()
local mining,both=S.Summary(mixed,'mining'),S.Summary(mixed,'both')
assert(mining.count==7 and mining.total==5 and mining.nodes==1 and mining.actions==3 and mining.seconds==3600)
assert(mining.value==290 and mining.missing and both.value==640 and both.count==8 and both.actions==4 and both.nodes==2)
assert(S.Summary(mixed,'herbs').value==350 and S.Summary(mixed,'all').value==900)
assert(not S.HerbNames(mixed,'herbs')[12363] and S.HerbNames(mixed,'mining')[12363]=='Material 12363')
assert(S.Summary(legacy,'herbs').count==1 and S.Summary(legacy,'mining').total==0 and reads==0)
S.Unpack=unpackRows
local sites=S.Catalog(mixed)
assert(#sites==2 and sites[2].profession=='mining' and sites[2].visits==1 and sites[2].ids[12363] and sites[2].ids[12365])
assert(mixed.pickups[5].visit==2 and mixed.pickups[5].action==4 and mixed.pickups[6].price==240)
assert(mixed.pickups[6].at==mixed.start+6 and mixed.pickups[6].location.x==location.x)
assert(H.View(mixed,'mining').value==290 and H.View(legacy,'both').count==1)
assert(S.HerbNames(legacy,'herbs')[13463]=='Dreamfoil' and not S.HerbNames(legacy,'mining')[13463])
do
  -- A clock step larger than one slice exposes each checkpoint as a separate frame.
  local large=session(256)
  local live=session(192)
  addon.db.char.herbSessions={large,live}
  H.LoadLog()
  setProfileStep(2)
  local function frame()
    worker.scripts.OnUpdate(worker)
    assert(not S.db.problem,S.db.problem)
  end
  S.Optimize()
  for i=1,5 do frame() end
  assert(S.busy and not large.herbSummary and not large.catalog and not large.archive,
    'Do not publish partial summaries or catalogs while indexing a large session')
  S.Stop()
  assert(#large.pickups==256 and not large.herbSummary)

  -- Reuse a legacy page to exercise multi-page reads without writing a large fixture.
  local rows={}
  for i=1,16 do
    rows[i]={zone='Field',date=20230101,day=1,hour=1,at=stamp-365*86400,seconds=1,nodes=1}
  end
  local block=archived('observations',rows)
  block.data=block.data..(':'..block.data):rep(7)
  block.count,block.raw=128,block.raw*8
  local old=session(1)
  old.archive,old.cityChecked,old.herbSummary={observations=block},true,{total=1}
  addon.db.char.herbSessions={old,live}
  H.LoadLog()
  reads=0
  S.Unpack=function(...) reads=reads+1; return unpackRows(...) end
  S.Optimize()
  for i=1,12 do
    local beforeReads=reads
    frame()
    assert(reads-beforeReads<=1,'Never decode a whole archived stream after the deadline')
    if reads==3 then
      InCombatLockdown=function() return true end
      frame()
      assert(reads==3 and S.busy)
      InCombatLockdown=function() return false end
    end
    if reads==8 then break end
  end
  assert(reads==8 and old.archive.observations==block)
  S.Unpack=unpackRows
  for i=1,3 do frame() end
  local original=old.observations
  assert(#original==128 and original[1].seconds==1 and old.archive.observations==block,
    'An unfinished rollup must not change archived rows in the read cache')
  S.Stop()
  assert(#old.observations==128 and old.observations[1].seconds==1)
  run(S.Optimize())
  assert(not S.db.problem,S.db.problem)
  assert(#old.observations==1 and old.observations[1].seconds==128 and old.observations[1].nodes==128)
  assert(not live.archive and #live.pickups==192)

  -- All finished streams are now archived. Measuring the live session still needs slices.
  S.Optimize()
  for i=1,10 do frame() end
  assert(S.busy,'The final budget check must yield while measuring a large active session')
  S.Stop()

  -- Replace a route after validation starts but before its last page commits.
  local editing={points={{map=17,x=0.25,y=0.3}}}
  R.items[#R.items+1]=editing
  local decoded=false
  S.Unpack=function(key,...)
    if key=='points' then decoded=true end
    return unpackRows(key,...)
  end
  S.Optimize()
  for i=1,20 do
    frame()
    if decoded then break end
  end
  S.Unpack=unpackRows
  assert(decoded and not editing.archive)
  local replacement={{map=17,x=0.65,y=0.3}}
  editing.points=replacement
  setProfileStep(0)
  run(worker)
  assert(editing.points==replacement and not editing.archive,'Do not overwrite edits during validation')
  R.items[#R.items]=nil
  assert(not S.db.problem and not live.archive,S.db.problem)
end
addon.db.char.herbSessions={saved,active}
H.LoadLog()
S.Stop()
InCombatLockdown=combat
