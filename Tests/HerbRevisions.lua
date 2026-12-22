local S = H.Storage
local busy, problem = S.busy, S.db.problem
local points = {{map=17,x=0.2,y=0.3}, {map=17,x=0.6,y=0.7}, {map=17,x=0.8,y=0.9,gap=true}}
local route = {id=912, map=17, name='Hill', revision=1, tag='Hill 1', points=points,
  color={1,0.8,0.3}, opacity=0.9, thickness=2, mode='Exact', radius=0, adaptive=true,
  herbs={[13463]=true}, minVisits=2, sources={[12]=true}, rule={minimum=5000},
  exclusions={{map=17,x=0.2,y=0.1,reason='Cave'}}, profession='both',
  spawns={{map=17,x=0.2,y=0.3,profession='mining'},{map=17,x=0.6,y=0.7,profession='both'}}}
local window = R.ShowRevisions(route)
assert(not window.rows[1]:IsShown())
window:Hide()
assert(R.Remember(route, 'Change filters'))
assert(route.points==points and route.revision==1 and route.tag=='Hill 1')
local saved = route.versions[1]
route.name,route.points,route.spawns = 'Field', {points[2],points[1]}, nil
route.profession='herbs'
route.rule.minimum,route.color[1],route.sources[12],route.herbs[13463] = 1,0,nil,nil
route.exclusions[1].reason = 'Danger'
route.revision,route.parentID,route.visibility,route.enabled = 2,42,'manual',false
route.performance = {runs=3}
local draft = assert(R.ReadRevision(saved))
assert(not draft.id and draft.name=='Hill' and draft.points[3].gap and draft.spawns[1].x==0.2)
assert(draft.rule.minimum==5000 and draft.color[1]==1 and draft.sources[12] and draft.herbs[13463])
assert(draft.exclusions[1].reason=='Cave')
draft.points[1].x=0
-- A damaged block must not partially replace the live route or consume history.
local intact = saved.spawns
saved.spawns = intact:sub(1,-2)
assert(not R.RestoreRevision(route,saved))
assert(route.revision==2 and route.name=='Field' and #route.versions==1)
saved.spawns = intact
local preview = R.Preview(draft,false,nil,true)
R.ClosePreview()
window = R.ShowRevisions(route)
assert(window.rows[1]:IsShown() and window.rows[1].detail.text:find('Change filters'))
window.rows[1].preview.scripts.OnClick(window.rows[1].preview)
assert(preview:IsShown() and preview:GetFrameLevel()>window:GetFrameLevel()+3, 'Preview must cover version history and its row buttons')
R.ClosePreview()
window.rows[1].restore.scripts.OnClick(window.rows[1].restore)
assert(route.id==912 and route.name=='Hill' and route.revision==3 and not route.tag)
assert(route.profession=='both' and route.spawns[1].profession=='mining' and route.spawns[2].profession=='both')
assert(route.points[1].x==0.2 and route.spawns[1].x==0.2 and route.rule.minimum==5000)
assert(route.parentID==42 and route.performance.runs==3 and route.visibility=='manual' and not route.enabled)
assert(window.rows[2]:IsShown() and route.versions[1].revision==2)
window:Hide()
route.allSources=true
assert(R.RestoreRevision(route,route.versions[1]))
assert(route.revision==4 and route.name=='Field' and not route.spawns and not route.allSources)
for i=4,7 do
  route.revision=i
  assert(R.Remember(route,'Move points'))
end
assert(#route.versions==5 and route.versions[1].revision==7 and route.versions[5].revision==3)

-- Saved geometry can span several independently compressed pages.
local page = assert(S.Pack('points',points))
local block = {data=page..':'..page,count=6}
local trail = {map=17,name='Trail',recorded=true,archive={points=block}}
trail.trailSites={{map=17,x=0.2,y=0.3,profession='mining'}}
assert(R.Remember(trail,'Rename'))
local before = assert(R.ReadRevision(trail.versions[1]))
assert(before.recorded and #before.points==6 and before.points[6].gap and not rawget(trail,'points'))
assert(before.trailSites[1].profession=='mining' and not before.spawns)
local n = math.ceil(132*1024/(#page+1))
block.data,block.count = (page..':'):rep(n-1)..page,3*n
assert(R.Remember(trail,'Move points'))
assert(R.Remember(trail,'Move points'))
assert(#trail.versions==1, 'Drop the oldest snapshots when their combined size exceeds the budget')
local previous = trail.versions[1]
block.data,block.count = block.data..':'..block.data,block.count*2
assert(not R.Remember(trail,'Too large') and trail.versions[1]==previous)
if not busy then S.Stop() end
S.db.problem = problem
