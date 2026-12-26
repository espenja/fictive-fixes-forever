local R, firstRoute, ghost, line, farm = ...
local cursor, shiftKey = GetCursorPosition, IsShiftKeyDown
local mx, my
function GetCursorPosition() return mx, my end
local shift=false
function IsShiftKeyDown() return shift end
local editor=R.Preview(firstRoute)
editor.edit.scripts.OnClick()
local mapView=editor.map.view
local function position(px,py)
  mx=px*editor.map.width-editor.map.panX
  my=500-(py*editor.map.height-editor.map.panY)
end
local function down(px,py,button)
  position(px,py)
  mapView.scripts.OnMouseDown(mapView,button or 'LeftButton')
end
position(0.5,0.5)
mapView.scripts.OnMouseWheel(mapView,1)
down(0.4,0.4)
mapView.scripts.OnDragStart(mapView)
position(0.5,0.5)
editor.scripts.OnUpdate(editor)
assert(editor.lines[1].ex==382.5 and editor.lines[2].sx==382.5)
assert(firstRoute.points[1].x==0.4 and ghost.lines[1].sx==204 and line.shown)
mapView.scripts.OnDragStop(mapView)
assert(not editor.scripts.OnUpdate and not mapView.scripts.OnUpdate)
editor.undo.scripts.OnClick()
assert(editor.points[1].x==0.4 and not editor.undo.shown)
down(0.4,0.4); position(0.5,0.5); mapView.scripts.OnMouseUp()
editor.cancel.scripts.OnClick()
assert(firstRoute.points[1].x==0.4 and editor.points[1].x==0.4)
editor.edit.scripts.OnClick()
shift=true
down(0.4,0.5)
shift=false
assert(#editor.points==5 and #firstRoute.points==4)
down(0.4,0.5,'RightButton')
assert(#editor.points==4)
editor.undo.scripts.OnClick(); editor.undo.scripts.OnClick()
down(0.4,0.4); position(0.5,0.5); mapView.scripts.OnMouseUp()
editor.save.scripts.OnClick()
assert(firstRoute.points[1].x==0.5 and ghost.lines[1].sx==255 and not line.shown)
assert(farm.route[1].x==0.4,'The recording must not change')
assert(firstRoute.spawns[1].x==0.4 and editor.planning.count.text:find('1 missed'))
assert(not editor.map.corridor.markers[1].covered and editor.map.corridor.markers[2].covered)
editor.edit.scripts.OnClick()
down(0.5,0.5); position(0.4,0.4); mapView.scripts.OnMouseUp()
editor.save.scripts.OnClick()
assert(ghost.lines[1].sx==204 and line.shown)
R.ClosePreview()
local trail={map=17,recorded=true,name='Trail',color={1,1,1},opacity=1,thickness=2,
  points={{x=0.2,y=0.2},{x=0.3,y=0.2},{x=0.6,y=0.2,gap=true},{x=0.7,y=0.2}}}
R.Preview(trail,true)
down(0.6,0.2,'RightButton')
assert(editor.points[3].gap and not editor.lines[2].shown)
editor.undo.scripts.OnClick()
down(0.7,0.2); position(1.5,-0.5); mapView.scripts.OnMouseUp()
assert(editor.points[4].x==1 and editor.points[4].y==0)
R.ClosePreview()
assert(trail.points[4].x==0.7 and trail.points[3].gap)
do
  local db={zoneBlocks={[991]={[1]=true,[96*64]=true}},items={{blocked={[98]=true}}}}
  R.UpgradeBlockGrid(db)
  R.UpgradeBlockGrid(db)
  local zone,own=db.zoneBlocks[991],db.items[1].blocked
  assert(zone[1] and zone[3*384+4] and not zone[5] and zone[384*256])
  assert(own[4*384+5] and own[7*384+8] and not own[4*384+4] and not zone[4*384+5])
end
local W,H=R.gridWidth,R.gridHeight
-- A stroke across the closing leg must reroute both loops, not the source trail.
local function loop(map)
  local path={{map=map,x=0.2,y=0.5},{map=map,x=0.5,y=0.2},{map=map,x=0.8,y=0.5}}
  return assert(R.Plan({map=map,name='Test',color={1,1,1},opacity=1,thickness=2},path,'Exact',0))
end
local a,b=loop(991),loop(991)
local recorded,clear,other=loop(991),loop(991),loop(992)
recorded.recorded,recorded.closed,recorded.spawns=true,false,nil
recorded.points[2]=table.remove(recorded.points,3)
clear.points[1].y,clear.points[3].y=0.3,0.3
local count=#R.items
for i,item in ipairs({a,b,recorded,clear,other}) do
  item.id,item.revision,item.visibility=900+i,1,'always'
  table.insert(R.items,item)
end
R.Preview(a,true)
down(0.5,0.2); position(0.5,0.25); mapView.scripts.OnMouseUp()
editor.save.scripts.OnClick()
assert(a.manualPoints)
assert(R.Remember(b,'Edit waypoints'))
b.manualPoints=nil -- Older saved routes only have the edit reason.
recorded.manualPoints=true
editor.edit.scripts.OnClick()
local brush=editor.zoneBlocks.scripts.OnClick()
assert(brush.id==991 and not brush.localOnly)
local function stroke(x,y,y2,button)
  local v=brush.map.view
  mx,my=x*510,500-y*340
  v.scripts.OnMouseDown(v,button or 'LeftButton')
  my=500-y2*340
  v.scripts.OnMouseUp()
end
brush.larger.scripts.OnClick()
stroke(0.5,0.45,0.55)
assert(brush.cells[H/2*W+W/2+9])
brush.save.scripts.OnClick()
local review=R.review
assert(review:IsShown() and #review.proposals==3 and review.proposals[1].route==a)
assert(#a.points==3 and #b.points==3 and a.needsDetour and b.needsDetour and a.points[2].y==0.25)
assert(not R.LayerEnabled(a,991) and not clear.needsDetour and not other.needsDetour)
assert(#loop(991).points>3 and #loop(992).points==3)
review.apply.scripts.OnClick()
assert(#a.points>3 and editor.points[4] and R.LayerEnabled(a,991) and a.revision==3)
assert(review:IsShown() and #review.proposals==2 and b.needsDetour and #b.points==3)
review.next.scripts.OnClick()
review.apply.scripts.OnClick()
assert(recorded.recorded and not recorded.closed and #recorded.points>2)
review.close.scripts.OnClick()
assert(b.needsDetour and #b.points==3 and not R.LayerEnabled(b,991))
R.ShowReview({R.BlockReview(b)})
review.apply.scripts.OnClick()
assert(#b.points>3 and not review:IsShown() and not b.needsDetour)
for i,p in ipairs(a.points) do
  local q=a.points[i+1] or a.points[1]
  for j=0,200 do
    local x,y=p.x+(q.x-p.x)*j/200,p.y+(q.y-p.y)*j/200
    assert(not R.ZoneBlocks(991)[math.floor(y*H)*W+math.floor(x*W)+1])
  end
end
local previous=b.points
brush=editor.routeBlocks.scripts.OnClick()
brush.smaller.scripts.OnClick()
stroke(0.35,0.32,0.38)
brush.save.scripts.OnClick()
assert(a.blocked and not b.blocked and b.points==previous)
local localKey=next(a.blocked)
assert(not R.ZoneBlocks(991)[localKey])
brush=editor.routeBlocks.scripts.OnClick()
stroke(0.35,0.32,0.38,'RightButton')
brush.save.scripts.OnClick()
assert(not a.blocked and R.ZoneBlocks(991))
brush=editor.zoneBlocks.scripts.OnClick()
stroke(0.6,0,1)
brush.save.scripts.OnClick()
assert(not brush:IsShown() and R.ZoneBlocks(991)[math.floor(0.6*W)+1] and b.points==previous)
assert(review:IsShown() and not review.apply.shown and review.preview.shown
  and review.preview.text=="Edit zone blocks" and b.needsDetour)
local stale=review.proposals[1]
brush=editor.zoneBlocks.scripts.OnClick()
stroke(0.6,0,1,'RightButton')
brush.larger.scripts.OnClick()
stroke(0.5,0.45,0.55,'RightButton')
brush.save.scripts.OnClick()
assert(not R.ZoneBlocks(991) and #loop(991).points==3 and not review:IsShown())
assert(not b.needsDetour and R.LayerEnabled(b,991) and not R.ApplyDetour(stale))
local anchor
for _,p in ipairs(a.points) do if p.y==0.25 then anchor=p; break end end
assert(anchor,'The edited route retains its manually moved anchor')
editor.planning.rebuild.scripts.OnClick()
local kept=false
for _,p in ipairs(editor.points) do if p.x==anchor.x and p.y==anchor.y then kept=true end end
local covered=R.MeasureCoverage(a.spawns,editor.points,3000,2000,0)
assert(kept and covered==#a.spawns,
  ('Recalculate must keep the bend and cover all sites: kept=%s covered=%d/%d points=%d')
    :format(tostring(kept),covered,#a.spawns,#editor.points))
editor.save.scripts.OnClick()
assert(R.ManualPoints(a),'Recalculated routes retain their manual-edit flag')
R.ClosePreview()
while #R.items>count do table.remove(R.items) end
GetCursorPosition, IsShiftKeyDown = cursor, shiftKey
