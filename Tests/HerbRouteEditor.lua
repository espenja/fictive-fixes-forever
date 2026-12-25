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
GetCursorPosition, IsShiftKeyDown = cursor, shiftKey
