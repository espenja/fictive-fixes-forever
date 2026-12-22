local sessions, db, items, busy = m.sessions, R.db, R.items, H.Storage.busy
local function herb(x, id)
  return {gathered=true, node=true, id=id or 13463, name=id and 'Icecap' or 'Dreamfoil', at=1000,
    count=2, location={x=x,y=0.4,map=17}}
end
local first = {start=1000, pickups={herb(0.1),herb(0.3),herb(0.6,13467)}}
local second = {start=1000, pickups={herb(0.8)}}
m.sessions = {first,second}
R.db = {items={},serial=0}
R.items = R.db.items
local master=R.Save(assert(R.Generate(17,{[first]=true},nil,1,false,'Exact',0)))
local child=R.LinkedCopy(master)
local separate=R.Duplicate(child)
assert(child.parentID==master.id and not separate.parentID and not child.enabled)
assert(R.SourceSet(child)[first] and not R.SourceSet(child)[second])
child.herbs={[13463]=true}
local tools=R.ShowTools(child)
assert(tools.source.text:find('Master:') and tools.herbs.text:find('Dreamfoil') and not tools.herbs.text:find('Icecap'))
tools.close.scripts.OnClick()
local plans=R.ReviewPlans(master,true)
assert(#plans==1 and #plans[1].draft.points==2 and #child.points==3)
assert(R.ApplyProposals(plans)==1 and #child.points==2 and #master.points==3)
assert(R.ApplyProposals(plans)==0, 'Stale previews must not replace a newer revision')
R.KeepKnowledge(first); table.remove(m.sessions,1)
local source=next(R.SourceSet(child))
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
second.pickups[2]=discovery
R.Discover(second,discovery)
assert(child.pendingUpdate and #child.points==2 and #master.points==3)
R.ReviewDiscoveries()
local updates=R.ReviewPlans(master,true,true)
assert(#updates==2 and #updates[1].draft.points==5 and #updates[2].draft.points==4)
assert(R.ApplyProposals(updates)==2 and #separate.points==3 and not child.pendingUpdate)
assert(not R.SourceSet(child) and #child.points==4 and #master.points==5)
R.Trash(master); R.Delete(master)
assert(not child.parentID and #child.points==4 and not child.trashed)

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
local chosen={[mixed]=true}
mixed.route={}
for i,e in ipairs(mixed.pickups) do mixed.route[i],e.point=e.location,i end
local trail=assert(R.Generate(17,chosen,nil,1,true))
assert(#trail.trailSites==3 and trail.trailSites[1].profession=='both' and not trail.spawns)
local loops=H.BuildHerbLoops(mixed,'mining')
local loop=R.LoopDrafts(mixed,loops,false,'mining')[17]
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
local retained=next(R.SourceSet(minerals))
assert(retained.routeSourceID==detached and retained.pickups[5].profession=='mining')
assert(retained.pickups[5].visit==3 and retained.pickups[5].action==5 and retained.pickups[5].firstAction)
assert(#R.Propose(minerals).spawns==2 and #R.Propose(combined).spawns==3 and #R.Propose(old).spawns==2)
R.ResetDiscoveryIndex()
R.CloseTools()
if not busy then H.Storage.Stop() end
m.sessions, R.db, R.items = sessions, db, items
