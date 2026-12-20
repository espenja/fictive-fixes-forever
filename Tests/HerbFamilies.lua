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
R.CloseTools()
if not busy then H.Storage.Stop() end
m.sessions, R.db, R.items = sessions, db, items
