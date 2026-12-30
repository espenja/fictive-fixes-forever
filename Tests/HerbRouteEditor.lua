local R, firstRoute, ghost, line, farm = ...
local cursor, shiftKey = GetCursorPosition, IsShiftKeyDown
local previousExploration = C_MapExplorationInfo
C_MapExplorationInfo = {GetExploredMapTextures = function(map)
  if map == 17 then return {{textureWidth=300,textureHeight=200,offsetX=100,offsetY=200,
    fileDataIDs={91,92}}} end
end}
local mx, my
function GetCursorPosition() return mx, my end
local shift=false
function IsShiftKeyDown() return shift end
local editor=R.Preview(firstRoute)
assert(editor.ignoreUnreachable == false and editor.planning.ignore.text == 'Ignore unreachable [ ]',
  'Unreachable sites must remain required by default')
assert(editor.map.exploredCount == 2 and editor.map.exploredTiles[1].texture == 91
  and editor.map.exploredTiles[2].texture == 92 and editor.map.tiles[1].alpha == 1,
  'Show explored map tiles above the fogged base map at full opacity')
do
  local playerMap,position,heading=C_Map.GetBestMapForUnit,C_Map.GetPlayerMapPosition,GetPlayerFacing
  local canvas=editor.map
  local function tick() canvas.scripts.OnUpdate(canvas,0.11) end
  C_Map.GetBestMapForUnit=function() return firstRoute.map end
  C_Map.GetPlayerMapPosition=function() return {x=0.62,y=0.4} end
  GetPlayerFacing=function() return 1.25 end
  tick()
  assert(canvas.player.shown and canvas.liveCoords.text=='You: 62.0, 40.0' and canvas.player.arrow.rotation==1.25)
  canvas.findMe.scripts.OnClick()
  assert(canvas.width==2*canvas.view.width and canvas.player.x-canvas.panX==canvas.view.width/2)
  assert(-canvas.player.y-canvas.panY==canvas.view.height/2)
  local oldPan=canvas.panX
  C_Map.GetPlayerMapPosition=function() return {x=0.72,y=0.6} end
  GetPlayerFacing=function() return nil end
  tick()
  assert(canvas.player.x==canvas.width*0.72 and canvas.panX==oldPan and not canvas.player.arrow.shown)
  canvas.findMe.scripts.OnClick()
  assert(canvas.width==2*canvas.view.width and canvas.player.x-canvas.panX==canvas.view.width/2)
  C_Map.GetBestMapForUnit=function() return firstRoute.map+1 end
  tick(); assert(not canvas.player.shown and not canvas.liveCoords.shown and not canvas.findMe.shown)
  C_Map.GetBestMapForUnit=function() return firstRoute.map end
  C_Map.GetPlayerMapPosition=function() return nil end
  tick(); assert(not canvas.player.shown)
  C_Map.GetBestMapForUnit,C_Map.GetPlayerMapPosition,GetPlayerFacing=playerMap,position,heading
  canvas.fit.scripts.OnClick()
end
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
assert(editor.lines[1].ex==editor.map.width/2 and editor.lines[2].sx==editor.map.width/2)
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
assert(#firstRoute.manualAnchors==1 and firstRoute.manualAnchors[1].x==0.5
  and firstRoute.manualAnchors[1].y==0.5, 'Save the moved waypoint as a manual smoothing anchor')
assert(farm.route[1].x==0.4,'The recording must not change')
assert(firstRoute.spawns[1].x==0.4 and editor.planning.count.text:find('1 missed'))
assert(not editor.map.corridor.markers[1].covered and editor.map.corridor.markers[2].covered)
editor.edit.scripts.OnClick()
down(0.5,0.5); position(0.4,0.4); mapView.scripts.OnMouseUp()
editor.save.scripts.OnClick()
assert(ghost.lines[1].sx==204 and line.shown)
R.ClosePreview()
C_MapExplorationInfo = previousExploration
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
local partition = {}
for row = 0, H - 1 do partition[row * W + math.floor(W / 2) + 1] = true end
local separated = {{map=994,x=0.2,y=0.3},{map=994,x=0.3,y=0.7},{map=994,x=0.8,y=0.5}}
local blocked = {map=994, blocked=partition}
local allSites = assert(R.SelectCoverageSpawns(separated, 1, 1, 0, blocked, false))
assert(#allSites.active == 3, 'Require coverage of all known sites by default')
local chosen = assert(R.SelectCoverageSpawns(separated, 1, 1, 0, blocked, true))
assert(#chosen.active == 2 and #chosen.ignored == 1 and chosen.ignored[1] == 3,
  'Ignore only disconnected sites outside the largest populated walkable area')
local partial = assert(R.Plan({map=994, blocked=partition, ignoreUnreachable=true,
  color={1,1,1}, opacity=1, thickness=2}, separated, 'Exact', 0))
assert(#partial.spawns == 3 and partial.ignoredSpawns[1] == 3
  and R.MeasureCoverage(R.CoverageLocations(partial), partial.points, 1, 1, 0) == 2,
  'Keep ignored locations in route data while covering every reachable site')
local wall, wallX = {}, math.floor(W / 2)
for row = 30, H - 30 do wall[row * W + wallX + 1] = true end
local open = {map=993, blocked=wall, closed=false}
local detour = assert(R.ClearPath(open, {{map=993,x=0.2,y=0.5},{map=993,x=0.8,y=0.5}}))
local anchor = {map=995,x=0.5,y=0.4}
local anchors = {{map=995,x=0.1,y=0.5},{map=995,x=0.2,y=0.5},{map=995,x=0.3,y=0.5},anchor,
  {map=995,x=0.6,y=0.5},{map=995,x=0.7,y=0.5},{map=995,x=0.8,y=0.5},{map=995,x=0.9,y=0.5}}
local spawns = {{map=995,x=0.1,y=0.5},{map=995,x=0.9,y=0.5}}
local baseline = {}
for i, point in ipairs(anchors) do
  baseline[i] = point.x == anchor.x and point.y == anchor.y
    and {map=point.map,x=point.x,y=0.5} or {map=point.map,x=point.x,y=point.y}
end
local legacy = {map=995,points=baseline,closed=false,manualPoints=false}
assert(R.Remember(legacy,'Edit waypoints'))
legacy.points, legacy.manualPoints = anchors, true
assert(R.Remember(legacy,'Automatic zone detour'))
local current = {}
for i, point in ipairs(anchors) do
  current[i] = {map=point.map,x=point.x,y=point.y}
end
table.insert(current, 5, {map=995,x=0.55,y=0.45})
legacy.points = current
local inferred = R.ManualAnchors(legacy, current)
assert(#inferred == 1 and inferred[1].x == anchor.x and inferred[1].y == anchor.y,
  'Infer moved legacy waypoints without mistaking automatic detours for manual anchors')
local manual = {map=995,closed=false,manualPoints=true}
local smoothed = assert(R.PreserveManualPath(manual,spawns,'Exact',0,anchors,false,inferred))
assert(#smoothed == 3 and smoothed[2].x == anchor.x and smoothed[2].y == anchor.y
  and R.MeasureCoverage(spawns,smoothed,3000,2000,0,nil,false) == #spawns,
  'Smooth automatic bends without removing a manually placed anchor or losing coverage')
assert(#detour <= 6 and detour[#detour].x == 0.8 and detour[#detour].y == 0.5
  and not R.ClearSegment(open, detour[#detour], detour[1]),
  'An open route must not gain a closing leg around an obstacle')
for i = 1, #detour - 1 do
  assert(R.ClearSegment(open, detour[i], detour[i + 1]), 'Smoothed detour crossed a blocked cell')
end
-- A stroke across the closing leg must reroute both loops, not the source trail.
local function loop(map)
  local path={{map=map,x=0.2,y=0.5},{map=map,x=0.5,y=0.2},{map=map,x=0.8,y=0.5}}
  return assert(R.Plan({map=map,name='Test',color={1,1,1},opacity=1,thickness=2},path,'Exact',0))
end
do
  local draft=loop(995)
  draft.closed=false
  draft.points={draft.points[1],draft.points[3]}
  draft.manualPoints=true
  draft.manualAnchors={draft.points[1]}
  R.Preview(draft)
  editor.planning.reset.scripts.OnClick()
  assert(editor.closed and #editor.points==3 and not draft.closed and #draft.points==2,
    'Reset must plan a new loop without inheriting or changing the saved open path')
  editor.undo.scripts.OnClick()
  assert(not editor.closed and #editor.points==2 and R.HasManualPreview(editor),
    'Undo must restore the open path and its manual edits')
  editor.planning.reset.scripts.OnClick()
  editor.save.scripts.OnClick()
  assert(draft.closed and not draft.manualPoints and not draft.manualAnchors and #draft.points==3,
    'Save the rebuilt loop without old manual anchors')
  R.ClosePreview()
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
assert(brush.id==991 and not brush.localOnly and brush.map==editor.map)
local function stroke(x,y,y2,button)
  down(x,y,button)
  position(x,y2)
  mapView.scripts.OnMouseUp(mapView,button or 'LeftButton')
end
local oldMouseButton = IsMouseButtonDown
local pressed
function IsMouseButtonDown(button) return button==pressed end
local function release(button)
  pressed=button
  down(0.2,0.8,button)
  if button=='LeftButton' then mapView.scripts.OnDragStart(mapView) end
  position(0.3,0.8)
  brush.scripts.OnUpdate(brush)
  pressed=nil
  position(0.6,0.8)
  brush.scripts.OnUpdate(brush)
  assert(not brush.scripts.OnUpdate and not brush.map.painting, 'Stop a stroke if the view misses mouse-up')
end
release('LeftButton')
local row=math.floor(H*0.8)*W
assert(brush.cells[row+math.floor(W*0.3)+1] and not brush.cells[row+math.floor(W*0.6)+1],
  'Never extend the stroke to the cursor after release')
release('RightButton')
assert(not next(brush.cells))
do
  local previous=InCombatLockdown
  pressed='LeftButton'
  down(0.2,0.8,pressed)
  InCombatLockdown=function() return true end
  position(0.6,0.8)
  brush.scripts.OnUpdate(brush)
  assert(not brush.map.painting and not brush.cells[row+math.floor(W*0.6)+1])
  down(0.6,0.8,pressed)
  assert(not brush.map.painting,'Combat must not start another stroke')
  InCombatLockdown=previous
  pressed=nil
  stroke(0.2,0.8,0.8,'RightButton')
end
local radius=brush.radius
brush.larger.scripts.OnClick()
assert(brush.radius==radius+1,'Increase the brush radius one cell at a time')
stroke(0.5,0.45,0.55)
assert(brush.cells[H/2*W+W/2+1+brush.radius])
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
assert(brush.map==editor.map and editor.sites[1].shown, 'Keep nodes visible while blocking the route')
down(0.1,0.1)
mapView.scripts.OnDragStart(mapView)
position(0.2,0.1)
mapView.scripts.OnDragStop(mapView)
assert(not brush.scripts.OnUpdate and not brush.map.painting and next(brush.cells),
  'A left drag must finish even when OnDragStop replaces OnMouseUp')
brush.cancel.scripts.OnClick()
assert(not a.blocked and not R.BlockEditorOpen(), 'Cancel must discard the pending mask')
brush=editor.routeBlocks.scripts.OnClick()
brush.smaller.scripts.OnClick()
assert(brush.radius==radius)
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
IsMouseButtonDown=oldMouseButton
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
editor.planning.reset.scripts.OnClick()
local resetKept=false
for _,p in ipairs(editor.points) do if p.x==anchor.x and p.y==anchor.y then resetKept=true end end
covered=R.MeasureCoverage(a.spawns,editor.points,3000,2000,0)
assert(not resetKept and covered==#a.spawns and not R.HasManualPreview(editor),
  'Reset points builds a full-coverage route from the saved herb locations')
editor.undo.scripts.OnClick()
local restored=false
for _,p in ipairs(editor.points) do if p.x==anchor.x and p.y==anchor.y then restored=true end end
assert(restored and R.HasManualPreview(editor),'Undo restores the old manual waypoints')
editor.save.scripts.OnClick()
assert(R.ManualPoints(a),'Recalculated routes retain their manual-edit flag')
editor.edit.scripts.OnClick()
editor.planning.ignore.scripts.OnClick()
editor.planning.reset.scripts.OnClick()
editor.save.scripts.OnClick()
assert(a.ignoreUnreachable == true,
  'Save points must persist Ignore unreachable after a successful recalculation')
assert(not R.ManualPoints(a) and not a.manualAnchors, 'Saving a reset must clear manual bends')
R.ClosePreview()
R.Preview(a,true)
assert(editor.ignoreUnreachable == true and editor.planning.ignore.text == 'Ignore unreachable [x]',
  'Restore the saved Ignore unreachable choice when reopening the route')
R.ClosePreview()
local standalone=R.EditBlocks(991,nil,false,function() error('Cancelled zone edit was saved') end)
local zoneView=standalone.map.view
mx,my=0.5*zoneView.width,500-0.5*zoneView.height
zoneView.scripts.OnMouseDown(zoneView,'LeftButton')
zoneView.scripts.OnDragStop(zoneView)
assert(not standalone.scripts.OnUpdate and not standalone.map.painting and next(standalone.cells))
standalone.cancel.scripts.OnClick()
assert(not R.ZoneBlocks(991) and not R.BlockEditorOpen())
while #R.items>count do table.remove(R.items) end
GetCursorPosition, IsShiftKeyDown = cursor, shiftKey
