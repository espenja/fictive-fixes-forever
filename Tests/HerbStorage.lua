local H,I,R,m,addon,options=...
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
assert(dashboard.pageText.text=='1 / 2' and dashboard.rows[1].left.text=='Estimated saved data')
dashboard.scripts.OnMouseWheel(dashboard,-1)
assert(dashboard.rows[1].left.text=='Pickups and herb coordinates')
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
m.allLoot=false
assert(H.FarmName(saved)=='Field' and S.Summary(saved).value==65*350 and S.Summary(saved).total==65)
assert(S.Count(route,'points')==2 and S.Has(saved,'route') and reads==0)
local filtered=H.View(saved)
assert(filtered.pickups[65].name=='Dreamfoil' and filtered.nodes==65 and reads==2)
assert(saved.route[65].t==130 and reads==3)
assert(S.UniqueCount()==65)
assert(route.points[2].x==0.43 and not rawget(route,'points'))
S.Unpack=unpackRows
S.Release()
assert(not rawget(saved,'route') and not rawget(saved,'pickups'))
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
S.ClearObservations()
run(S.Optimize())
assert(S.UniqueCount()==0 and not saved.pickups[1].location and saved.pickups[1].name=='Dreamfoil')
assert(not saved.archive.catalog and route.trashed and #route.points==2)
S.Stop()
InCombatLockdown=combat
