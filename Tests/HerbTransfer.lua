local H, I, R, m, addon = ...
local T, S = H.Transfer, H.Storage
local previous, active, busy = addon.db.char, m.log, S.busy
local profile = addon.db.profile
m.log, S.busy = nil, false
local function rejected(fn, ...)
  local ok, err = pcall(fn, ...)
  assert(not ok and type(err) == 'string', 'Invalid transfer reached the preview')
end
local function check() coroutine.yield() end
local function sliced(fn, ...)
  local co = coroutine.create(fn)
  local ok, result = coroutine.resume(co, ..., check)
  assert(ok, result)
  assert(coroutine.status(co) ~= 'dead', 'Large transfers must allow other jobs to run')
  while coroutine.status(co) ~= 'dead' do
    ok, result = coroutine.resume(co)
    assert(ok, result)
  end
  return result
end

-- Exercise the common settings/list transport, including a string split across chunks.
local settings = {kind='settings', text=('abc:\n{}|'):rep(1000), nested={[true]=false, [2.5]=-0.25}}
local text = sliced(T.Encode, settings)
local first, second = text:match('^([^\n]+)\n([^\n]+)$')
assert(first and second and #first <= 8192 and #second <= 8192)
local copy = sliced(T.Decode, first..'\r\n'..second)
assert(copy.text == settings.text and copy.nested[true] == false and copy.nested[2.5] == -0.25)
assert(T.Decode(first..second).text == settings.text)
rejected(T.Decode, second..first)
rejected(T.Decode, first)
rejected(T.Decode, text..second)
rejected(T.Decode, 'FFF2'..text:sub(5))
rejected(T.Decode, text:sub(1, -4)..(text:sub(-3, -3)=='a' and 'b' or 'a')..text:sub(-2))
rejected(T.Decode, 'return {}')
rejected(T.Encode, {kind='settings', text=('x'):rep(8193)})
rejected(T.Preview, text)

local stamp, map = 1700000000, 17
local a = {map=map,x=0.2,y=0.3}
local b = {map=map,x=0.4,y=0.7}
local trail = {{map=map,x=a.x,y=a.y,t=1,stop=2,zone='Field'}, {map=map,x=b.x,y=b.y,t=5,gap=true,ended=6}}
local rows = {
  {id=13463,name='Dreamfoil',count=2,gathered=true,profession='herbs',point=1,elapsed=1,
    at=stamp+1,zone='Field',node=true,visit=1,action=1,price=100,playerGUID='private'},
  {id=2770,name='Copper Ore',count=3,gathered=true,profession='mining',location=b,elapsed=5,
    at=stamp+5,zone='Field',node=true,visit=2,action=2,firstAction=true},
  {id=2835,name='Rough Stone',count=1,gathered=true,profession='mining',location=b,elapsed=5,
    at=stamp+5,zone='Field',visit=2,action=2}}
local observation = {at=stamp, day=4, hour=18, zone='Field', seconds=6, nodes=2, value=200,
  byProfession={mining={nodes=1, value=0, herbs={[2770]=3}, herbValues={[2770]=false}}}, playerName='private'}
local log = {name='Evening', start=stamp, seconds=6, count=6, nodes=2, value=200, allLoot=true, best=1,
  zones={Field={seconds=6,count=6,nodes=2,value=200}}, routeSourceID=7, favorite=true,
  archive={route={data=assert(S.Pack('route', trail)),count=2}, pickups={data=assert(S.Pack('pickups', rows)),count=3}},
  observations={observation}, sites={{map=map,x=b.x,y=b.y,at=stamp,hit=stamp+5,id=2770,profession='mining'}},
  quotes={{at=stamp,zone='Field',prices={[13463]=100},origins={[13463]='herbs'}}}}
local master = {id=1, map=map, name='Hill', points={a,b}, spawns={a,b}, profession='both', color={1,0.8,0.3},
  thickness=2, opacity=0.9, sources={[7]=true,[8]=true}, mode='Exact', radius=0, revision=1,
  rule={minUnit=3}, familyExclusions={{map=map,x=b.x,y=b.y,reason='Cave'}}}
assert(R.Remember(master,'Change filters'))
master.revision, master.sources = 2, {[7]=true}
local child = {id=2, parentID=1, map=map, name='Path', points={a,b}, recorded=true,
  color={1,0.8,0.3}, thickness=2, opacity=0.9, trailSites={{map=map,x=b.x,y=b.y,profession='mining'}}, trashed=true}
local saved = {start=stamp-20, rows={{id=2770, name='Copper Ore', profession='mining', gathered=true,
  node=true, count=4, location=a, at=stamp-19}}}
local stats = {runs=2,seconds=90,nodes=4,count=10,value=1000,missing=0,dry=0,laps=1,lapSeconds=45}
addon.db.char = {herbSessions={log}, herbStorage={version=1}, private='private',
  herbRoutes={items={child,master},serial=2,sourceSerial=8,knowledge={[8]=saved},performance={[1]={[2]=stats}},
    recoveredSites={[map]={{map=map,x=b.x,y=b.y,profession='mining'}}},
    excludedZones={[map]={{map=map,x=a.x,y=a.y,reason='Water'}}}}}
local exported = T.Export()
assert(not rawget(log,'pickups') and not rawget(log,'route'), 'Export must not expand a saved archive')
local value = T.Decode(exported)
assert(not value.private and not value.sessions[1].observations[1].playerName and not value.sessions[1].pickups[1].playerGUID)
local target = {herbStorage={version=1},herbSessions={},herbRoutes={items={},serial=2,sourceSerial=8,world=false}}
addon.db.char = target
local plan = sliced(T.Preview, exported)
assert(#target.herbSessions==0 and not target.herbRoutes.knowledge and plan.summary:find('sessions: 1'))
target.herbSessionActive = true
assert(not T.Apply(plan))
rejected(T.Preview, exported)
target.herbSessionActive = nil
target.herbRoutes.serial = 3
assert(not T.Apply(plan) and #target.herbSessions == 0, 'A stale preview must not commit')
local function invalid()
  rejected(T.PreviewValue, value)
  assert(#target.herbSessions == 0 and target.herbRoutes.serial == 3 and not target.herbRoutes.knowledge)
end
value.version = 2; invalid(); value.version = 1
value.sessions[1].archive = {}; invalid(); value.sessions[1].archive = nil
value.sessions[1].pickups[1].point = 100; invalid(); value.sessions[1].pickups[1].point = 1
value.sessions[1].pickups[1].profession = 'other'; invalid(); value.sessions[1].pickups[1].profession = 'herbs'
value.knowledge[8].rows[1].location.x = -1; invalid(); value.knowledge[8].rows[1].location.x = a.x
value.routes[1].parentID = 3; invalid(); value.routes[1].parentID = 1
value.routes[2].sources[99] = true; invalid(); value.routes[2].sources[99] = nil

plan = T.PreviewValue(value)
value.sessions[1].pickups[1].count = 99
assert(T.Apply(plan))
assert(not T.Apply(plan), 'A successful plan cannot be replayed')
local restored, db = target.herbSessions[1], target.herbRoutes
assert(restored.pickups[1].count==2 and restored.pickups[3].visit==2 and restored.pickups[2].location.x==b.x)
assert(restored.observations[1].byProfession.mining.herbValues[2770]==false and restored.quotes[1].prices[13463]==100)
assert(restored.route[2].gap and restored.route[2].ended==6 and restored.sites[1].hit==stamp+5)
assert(not db.world and addon.db.profile==profile and db.excludedZones[map][1].reason=='Water')
local parent, linked = db.items[1], db.items[2]
assert(parent.id>3 and linked.parentID==parent.id and linked.trashed and linked.trailSites[1].profession=='mining')
assert(db.performance[parent.id][2].lapSeconds==45 and parent.sources[restored.routeSourceID])
local detached, block = next(db.knowledge)
assert(detached>8 and block.maps[map] and S.Unpack('pickups',block.data)[1].count==4)
local draft = assert(R.ReadRevision(parent.versions[1]))
assert(draft.sources[detached] and draft.sources[restored.routeSourceID] and draft.rule.minUnit==3)
assert(T.Apply(T.Preview(exported)))
assert(#target.herbSessions==1 and #db.items==2 and not next(db.knowledge,detached) and #db.excludedZones[map]==1)
assert(#db.recoveredSites[map]==1 and db.recoveredSites[map][1].profession=='mining' and db.recoveredSites[map][1].x==b.x)
parent.points[1].x = 0.1
local conflict = T.Preview(exported)
assert(conflict.summary:find('conflicts: 2') and T.Apply(conflict))
assert(#db.items==4 and db.items[3].points[1].x==a.x and parent.points[1].x==0.1 and db.items[4].parentID==db.items[3].id)
-- Restore a deleted session without counting its saved discoveries twice.
local localRows = {}
R.WalkGathered(restored, nil, function(e, p)
  localRows[#localRows+1] = {id=e.id,name=e.name,profession=e.profession,at=e.at,count=e.count,
    node=e.node,gathered=true,visit=e.visit,action=e.action,firstAction=e.firstAction,location=p}
end)
local id = restored.routeSourceID
target.herbSessions = {}
db.knowledge[id] = {start=stamp, rows=localRows}
local withDetached = T.Export()
local recover = T.Preview(exported)
assert(db.knowledge[id] and T.Apply(recover))
assert(not db.knowledge[id] and target.herbSessions[1].routeSourceID==id and #db.items==4)
assert(T.Apply(T.Preview(withDetached)))
assert(not db.knowledge[id] and #target.herbSessions==1 and #db.items==4)
target.herbStorage.version = 42
rejected(T.Preview, exported)
rejected(T.Export)
addon.db.char, m.log, S.busy = previous, active, busy
