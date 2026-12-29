local sessions, db, items, busy = m.sessions, R.db, R.items, H.Storage.busy
local function herb(x, id)
  return {gathered=true, node=true, id=id or 13463, name=id and 'Icecap' or 'Dreamfoil', at=1000,
    count=2, location={x=x,y=0.4,map=17}}
end
local first = {start=1000, pickups={herb(0.1),herb(0.3),herb(0.6,13467)}}
local second = {start=1000, pickups={herb(0.8)}}
m.sessions = {first}
R.db = {items={},serial=0}
R.items = R.db.items
local master=R.Save(assert(R.Generate(17,{[first]=true},nil,1,false,'Exact',0)))
local child=R.LinkedCopy(master)
local separate=R.Duplicate(child)
assert(child.parentID==master.id and not separate.parentID and not child.enabled)
assert(not child.sources and child.allSources)
child.herbs={[13463]=true}
local tools=R.ShowTools(child)
assert(tools.source.text:find('Master:') and tools.herbs.text:find('Dreamfoil') and not tools.herbs.text:find('Icecap'))
tools.close.scripts.OnClick()
local plans=R.ReviewPlans(master,true)
assert(#plans==1 and #plans[1].draft.points==2 and #child.points==3)
assert(R.ApplyProposals(plans)==1 and #child.points==2 and #master.points==3)
assert(R.ApplyProposals(plans)==0, 'Stale previews must not replace a newer revision')
R.KeepKnowledge(first); table.remove(m.sessions,1)
local source=R.Sources(17)[1]
assert(source.knowledge and #source.pickups==3 and source.pickups[1].at==1000 and not source.route)
assert(#R.Propose(child).points==2 and R.SourceID(second)~=source.routeSourceID)
local p=source.pickups[1].location
local e=R.EditExclusion(child,p)
e.apply.scripts.OnClick()
assert(R.IsExcluded(child,p) and not R.IsExcluded(master,p) and not R.Propose(child))
assert(#child.points==2 and #child.versions==2)
e=R.EditExclusion(child); e.apply.scripts.OnClick()
assert(not R.IsExcluded(child,p))
assert(R.Exclude(child,'Family',p,'Dangerous'))
assert(R.IsExcluded(master,p) and R.IsExcluded(child,p) and not R.IsExcluded(separate,p))
assert(R.Exclude(master,'Family',p,nil))
assert(R.Exclude(master,'Zone',p,'Cave'))
assert(R.IsExcluded(separate,p) and R.IsExcluded(nil,p) and not R.IsExcluded(nil,{map=18,x=p.x,y=p.y}))
assert(R.Exclude(master,'Zone',p,nil))
R.ResetDiscoveryIndex()
local discovery=herb(0.95)
m.sessions[1]=second
second.pickups[2]=discovery
master.sources={[source.routeSourceID]=true} -- A route saved with a session filter.
assert(#R.Propose(child).spawns==4 and #master.points==3, 'Include the whole zone without changing saved paths')
R.Discover(second,discovery)
while stepDiscovery() do end
assert(child.pendingUpdate and #child.points==2 and #master.points==3)
R.ReviewDiscoveries()
local updates=R.ReviewPlans(master,true,true)
assert(#updates==2 and #updates[1].draft.points==5 and #updates[2].draft.points==4)
assert(R.ApplyProposals(updates)==2 and #separate.points==3 and not child.pendingUpdate)
assert(not master.sources and #child.points==4 and #master.points==5)
R.Trash(master); R.Delete(master)
assert(not child.parentID and #child.points==4 and not child.trashed)

do
  local savedItems, savedDB, savedSessions, settings = R.items, R.db, m.sessions, H.settings
  local live = {start=2000,pickups={herb(0.1),herb(0.3)}}
  R.ResetDiscoveryIndex()
  R.items, m.sessions = {}, {live}
  R.db = {items=R.items,serial=0}
  H.settings = function() return {calm=true} end
  local base=R.Save(assert(R.Generate(17,nil,nil,1,false,'Exact',0,false,{base=true,profession='both'})))
  local filtered=R.Duplicate(base)
  filtered.herbs={[13463]=true}
  local bend={map=17,x=0.2,y=0.3}
  table.insert(base.points,2,bend)
  base.closed=true
  local function gather(x,map,kind)
    local row=herb(x)
    row.location.map=map or 17
    row.profession=kind
    live.pickups[#live.pickups+1]=row
    R.Discover(live,row)
  end
  local function finish()
    drainWork(R,'discovery')
    drainWork(base,'baseSites')
  end
  gather(0.5); gather(0.50001); gather(0.7,18)
  assert(#base.spawns==2,'Do not plan on the loot event')
  finish()
  assert(#base.spawns==3 and #base.points==4 and not base.pendingUpdate and base.revision==2)
  assert(filtered.pendingUpdate and #filtered.spawns==2 and filtered.revision==1)
  assert(R.SpawnLookup(17,base.points)(bend) and R.SpawnLookup(17,base.points)(herb(0.5).location))
  gather(0.5); finish()
  assert(base.revision==2,'Revisits must not create revisions')
  R.Preview(base,true)
  gather(0.6); finish()
  assert(#base.spawns==3,'Keep point edits stable')
  R.ClosePreview(); finish()
  assert(#base.spawns==4)
  assert(R.MergeKnowledge(17,{{site=1,id=10620,profession='mining',x=0.1,y=0.4}}))
  finish()
  assert(#base.spawns==4 and R.SpawnLookup(17,base.spawns)(herb(0.1).location,'mining'))
  local wall={}
  for y=0,R.gridHeight-1 do wall[y*R.gridWidth+math.floor(R.gridWidth*0.73)]=true end
  R.SaveBlocks(17,nil,false,wall)
  local original=base.points
  gather(0.9); finish()
  assert(base.points==original and base.pendingUpdate and #base.spawns==4,'Never cross an impassable zone')
  R.ResetDiscoveryIndex()
  R.items, R.db, m.sessions, H.settings = savedItems, savedDB, savedSessions, settings
end

-- One evening, two professions, one co-located herb and vein. The old route
-- has no item pins; it must not acquire the mineral sites during a rebuild.
local mixed = {name='Mixed farm', start=4000, filtered=true, allLoot=true, pickups={herb(0.1),herb(0.3)}}
local function mineral(x, visit, action, id, first)
  local e=herb(x)
  e.profession,e.visit,e.action,e.node='mining',visit,action,first
  e.id,e.name,e.firstAction=id or 10620,id and 'Arcane Crystal' or 'Thorium Ore',true
  mixed.pickups[#mixed.pickups+1]=e
end
mineral(0.1,3,3,nil,true)
mineral(0.1,3,4)
mineral(0.1,3,5,12363)
mineral(0.6,4,6,nil,true)
mineral(0.6,4,7,12363)
local drop=herb(0.9)
drop.id,drop.gathered,drop.node=12363,nil,nil
mixed.pickups[#mixed.pickups+1]=drop
m.sessions={mixed}
R.db={items={},serial=0}
R.items=R.db.items
local chosen={[mixed]=true}
mixed.route={}
for i,e in ipairs(mixed.pickups) do mixed.route[i],e.point=e.location,i end
local trail=assert(R.Generate(17,chosen,nil,1,true))
assert(#trail.trailSites==3 and trail.trailSites[1].profession=='both' and not trail.spawns)
local loop=R.LoopDrafts(mixed,'mining')[17]
assert(loop.profession=='mining' and #loop.spawns==2 and loop.spawns[1].profession=='mining')
local combined=R.Save(assert(R.Generate(17,chosen,nil,1,false,'Exact',0)))
assert(combined.profession=='both' and #combined.spawns==3 and combined.spawns[1].profession=='both')
assert(not combined.points[1].profession, 'A waypoint is not a resource site')
local minerals=R.LinkedCopy(combined)
local old=R.Duplicate(combined)
old.profession=nil
local oldDraft=assert(R.Propose(old))
assert(oldDraft.profession=='herbs' and #oldDraft.spawns==2 and oldDraft.spawns[1].profession=='herbs')
local mine=assert(R.Generate(17,chosen,{[12363]=true},1,false,'Exact',0,false,minerals,nil,'mining'))
assert(#mine.spawns==2 and mine.spawns[1].profession=='mining')
assert(R.ApplyFilters(minerals,mine) and minerals.profession=='mining' and combined.profession=='both')
assert(not R.Generate(17,chosen,nil,2,false,'Exact',0,false,minerals), 'Repeated casts are not visits')
local detached=R.KeepKnowledge(mixed)
m.sessions={}
local retained=R.Sources(17)[1]
assert(retained.routeSourceID==detached and retained.pickups[5].profession=='mining')
assert(retained.pickups[5].visit==3 and retained.pickups[5].action==5 and retained.pickups[5].firstAction)
assert(#R.Propose(minerals).spawns==2 and #R.Propose(combined).spawns==3 and #R.Propose(old).spawns==2)
R.ResetDiscoveryIndex()
R.CloseTools()
if not busy then H.Storage.Stop() end
m.sessions, R.db, R.items = sessions, db, items

do
  local S, current, origin, settings = H.Storage, m.log, H.Origin, H.settings
  local unpackPage = S.Unpack
  local data = assert(S.Pack('catalog', {{map=17, x=0.1, y=0.4, profession='mining', id=10620,
    ids={[10620]=true,[12363]=true}}}))
  local unrelated = assert(S.Pack('catalog', {{map=18, x=0.5, y=0.4, id=13463}}))
  H.settings = function() return {calm=true} end
  for _, size in ipairs({8, 512}) do
    local reads, visits = 0, 0
    S.Unpack = function(key, bytes)
      reads = reads + 1
      assert(key=='catalog', 'A catalog must not require opening the pickup archive')
      return unpackPage(key, bytes)
    end
    H.Origin = function(e, log)
      visits = visits + 1
      return origin(e, log)
    end
    local old = {pickups={}}
    for i=1,size do old.pickups[i]=herb(0.4) end
    local live = {pickups={}}
    local known = {map=17, profession='mining', herbs={[12363]=true}}
    local fresh = {map=17, profession='mining', herbs={[7909]=true}}
    R.items = {known, fresh}
    R.db = {items=R.items}
    m.log, m.sessions = live, {old, {catalogVersion=1,archive={catalog={data=unrelated,count=1}}},
      {catalogVersion=1,archive={catalog={data=data,count=1}}}, live}
    R.ResetDiscoveryIndex()
    local function gather(x, id, first)
      local e=herb(x,id)
      e.profession, e.visit, e.node = 'mining', 1, first
      live.pickups[#live.pickups+1]=e
      R.Discover(live,e)
    end
    R.SiteZone(17,true)
    gather(0.1,10620,true)
    gather(0.9,12363)
    assert(reads==0 and visits==2 and not known.pendingUpdate, 'Loot and first zone access must not inspect history')
    local clockStep = select(7,...)
    clockStep(1)
    assert(stepDiscovery() and visits<=4 and reads==0, 'Stop at the frame deadline before the row cap')
    clockStep(0)
    assert(stepDiscovery() and visits<=68 and reads<=1, 'One worker step must bound rows and archive reads')
    local before = reads
    gather(0.9,7909)
    assert(reads==before and not fresh.pendingUpdate, 'Keep discoveries queued while older sources load')
    R.ReviewDiscoveries()
    local steps=1
    while stepDiscovery() do steps=steps+1; assert(steps<30) end
    assert(reads==2 and steps>=size/64 and fresh.pendingUpdate and not known.pendingUpdate,
      'Finish queued discoveries after session end, using catalog yields and the first visit position')
    fresh.pendingUpdate=nil
    gather(0.1,7909,true)
    assert(not fresh.pendingUpdate and reads==2, 'Keep the warm site index across sessions')
    R.ResetDiscoveryIndex()
  end
  S.Unpack, H.Origin = unpackPage, origin
  local problem = S.db.problem
  local old = herb(0.2)
  old.location, old.point = nil, 2
  local archive = {
    catalog={data=unrelated,count=1},
    pickups={data=assert(S.Pack('pickups',{herb(0.7)}))..':'..assert(S.Pack('pickups',{old})),count=2},
    route={data=assert(S.Pack('route',{{map=17,x=0.8,y=0.4}}))..':'..
      assert(S.Pack('route',{{map=17,x=0.2,y=0.4}})),count=2}}
  local route, live = {map=17}, {pickups={}}
  m.log, m.sessions, R.items, R.db = live, {{archive=archive},live}, {route}, {}
  local function discover(x)
    local e = herb(x)
    live.pickups[#live.pickups+1] = e
    R.Discover(live,e)
  end
  discover(0.2)
  discover(0.7)
  drainWork(R,'discovery')
  assert(not route.pendingUpdate, 'An old partial catalog must not hide direct or trail-only sites')
  local original, notifications, offers = addon.Print, 0, R.OfferUpdates
  H.settings = function() return {} end
  addon.Print = function() notifications=notifications+1 end
  local offered
  R.OfferUpdates = function(_,new,revisited) offered={new,revisited} end
  for _, key in ipairs({'route','pickups','catalog','detached'}) do
    R.ResetDiscoveryIndex()
    live.pickups, route.pendingUpdate, S.db.problem, offered = {}, nil, nil, nil
    local damaged = {data='!',count=1}
    local source = {archive={pickups=archive.pickups,route=archive.route}}
    m.sessions, R.db = {source,live}, {}
    if key=='detached' then R.db.knowledge={[1]=damaged}
    else
      source.archive[key] = damaged
      if key=='catalog' then source.catalogVersion=1 end
    end
    discover(0.3)
    drainWork(R,'discovery')
    discover(0.6)
    R.ReviewDiscoveries()
    assert(S.db.problem and route.pendingUpdate and notifications==0 and offered and offered[1]==0 and offered[2]==0,
      'Unreadable '..key..' must allow review without claiming new sites or revisits')
  end
  addon.Print, R.OfferUpdates = original, offers
  local rows = {}
  for i=1,65 do rows[i]=herb(0.3) end
  local block = {data=assert(S.Pack('pickups', rows)),count=#rows}
  local originalData = block.data
  R.db.knowledge, m.sessions = {[1]=block}, {}
  R.ResetDiscoveryIndex()
  R.SiteZone(17,true)
  assert(stepDiscovery() and block.data==originalData)
  R.ResetDiscoveryIndex()
  assert(block.data==originalData, 'Cancelling migration must leave the original readable')
  local pack = S.Pack
  S.Pack = function() return pack('pickups',{herb(0.1)}) end
  R.SiteZone(17,true)
  drainWork(R,'discovery')
  assert(block.data==originalData and S.db.problem:find('Cannot split'), 'Reject mismatched replacement pages')
  S.Pack = pack
  R.ResetDiscoveryIndex()
  R.SiteZone(17,true)
  drainWork(R,'discovery')
  local pages = R.SitePages('pickups',block)
  assert(#pages()==64 and #pages()==1 and not pages(), 'Split a readable legacy block once')
  R.ResetDiscoveryIndex()
  S.db.problem = problem
  H.settings, H.Origin, S.Unpack = settings, origin, unpackPage
  m.sessions, m.log, R.db, R.items = sessions, current, db, items
end
