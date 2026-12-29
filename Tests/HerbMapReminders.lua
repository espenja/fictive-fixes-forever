local H, R, addon, options, overlay, timers, move, setCombat, getMini, setView, panel = ...
local Q = H.MapReminders
local frame = WorldMapFrame
local oldMap, oldCursor, oldShift, oldTooltip = frame.GetMapID, GetCursorPosition, IsShiftKeyDown, GameTooltip
local hidden, viewed = R.db.hidden, 17
R.db.hidden = true
function frame:GetMapID() return viewed end
local oldAlt, oldFacing = IsAltKeyDown, GetPlayerFacing
local shift, alt, mouseX, mouseY = false, false, 0, 0
function IsAltKeyDown() return alt end
function GetCursorPosition() return mouseX, mouseY end
function IsShiftKeyDown() return shift end
function Minimap:GetScript(event) return self.scripts[event] end
function Minimap:GetEffectiveScale() return 2 end
local stockClicks = {}
Minimap:SetScript('OnMouseUp', function(_, button) stockClicks[#stockClicks + 1] = button end)
Q.Enable()
local function click(button, shifted, dx, dy)
  local cx, cy = Minimap:GetCenter()
  mouseX, mouseY = (cx + dx) * 2, (cy - dy) * 2
  shift, alt = shifted == true, shifted == 'alt'
  Minimap:GetScript('OnMouseUp')(Minimap, button)
end
local function near(actual, expected, message)
  assert(math.abs(actual - expected) < 0.001, message)
end

setView(false, false, 100)
move(0.5, 0.5, 0.4, 17)
click('RightButton', false, 80, 0)
click('LeftButton', true, 80, 0)
click('RightButton', true, 90, 90)
setCombat(true)
click('RightButton', true, 80, 0)
setCombat(false)
assert(not Q.Has() and #stockClicks == 4, 'Leave ordinary, out-of-mask, and combat clicks alone')

GameTooltip = {Hide = function() end}
local clickCrest = panel.refreshPrices.scripts.OnClick
shift = false
clickCrest(nil, 'RightButton')
local quick = panel.quickSettings
assert(quick.shown and not quick.clearReminders.shown, 'Hide the clear action when there are no reminders')
local function rowTop(button)
  return button.y + (button.parent == quick.clearPaint.parent and 0 or button.parent.y)
end
quick.lockGuide.scripts.OnClick()
assert(options.lockGuide.get() and quick.lockGuide.text == 'Lock arrow: On')
local originalHeight, originalOptionsY = quick.height, rowTop(quick.options)
local spacing = rowTop(quick.paint) - rowTop(quick.clearPaint)
local footerGap = rowTop(quick.clearPaint) - rowTop(quick.breakdown)
click('RightButton', true, 80, 0)
assert(quick.clearReminders.shown and quick.height == originalHeight + spacing
  and rowTop(quick.options) == originalOptionsY - spacing)
assert(rowTop(quick.clearPaint) - rowTop(quick.clearReminders) == spacing
  and rowTop(quick.clearReminders) - rowTop(quick.breakdown) == footerGap
  and footerGap >= quick.clearReminders.height,
  'Show the reminder action last in Maps and keep the footer separate')
assert(Q.guide.shown and not Q.guide.mouseEnabled, 'A newly created locked guide lets clicks through')
quick.lockGuide.scripts.OnClick()
assert(Q.guide.mouseEnabled and not options.lockGuide.get(), 'Unlock without hiding the guide')
local marks = addon.db.char.harvestReturnReminders
local layer = getMini()
assert(#stockClicks == 4 and #marks == 1 and layer.shown and overlay.shown,
  'An accepted click draws both reminders without a stock minimap ping')
assert(timers[0.1] and R.VisibleCount() == 0, 'Reminders work with no routes or paint')
near(marks[1].x, 0.5 + 80 / 3000, 'Use minimap zoom and effective scale for the click')
near(marks[1].y, 0.4)
local worldLine = overlay.reminders[1]
near(worldLine.sx, overlay.width * (0.5 + 105 / 3000))
near(worldLine.sy, -overlay.height * 0.4)
assert(layer.reminders.used > 0 and layer.reminders.used < 32, 'Clip a ring crossing the minimap edge')
for i = 1, layer.reminders.used do
  local line = layer.reminders[i]
  for _, coords in ipairs({{line.sx, line.sy}, {line.ex, line.ey}}) do
    local dx, dy = coords[1] - 100, coords[2] + 100
    assert(dx * dx + dy * dy < 100^2, 'Keep partial circles inside the minimap')
  end
end
click('RightButton', true, 65, 0)
assert(#marks == 0 and not layer.shown and not overlay.shown and not quick.clearReminders.shown and #stockClicks == 4,
  'Shift-right-click inside the last circle clears it on both maps without a ping')
click('RightButton', true, 80, 0)

options.mapPriorityReminderColor.set(nil, 0.2, 0.4, 0.8, 0.6)
assert(worldLine.red == 0.2 and worldLine.opacity == 0.6 and layer.reminders[1].red == 0.2,
  'Recolor existing reminders on both maps')

move(0.2, marks[1].x - 105 / 3000, 0.4, 17)
assert(layer.reminders.used > 2 and layer.reminders.used < 32 and layer.reminders[1].sx < 198,
  'Show the partial circle, not an arrow, when only its center is offscreen')
move(0.2, 0.46, 0.4, 17)
local arrow = layer.reminders[1]
assert(layer.shown and layer.reminders.used == 2 and arrow.ex > 180 and arrow.ex > arrow.sx,
  'An offscreen reminder east of the player points right at the edge')
near(arrow.ey, -100)
assert(arrow.red == 0.2 and arrow.opacity == 0.6 and overlay.shown, 'Keep the reminder color and world map circle')
setView(false, false, 300)
move(0.2, 0.46, 0.4, 17)
local ring = layer.rings[1]
assert(ring.shown and not arrow.shown, 'Zooming out replaces the edge arrow with a complete circle')
near(ring.width * 56 / 64, 200 * 25 / 300, 'Keep the visible ring diameter at 50 yards')
near(ring.x, (marks[1].x - 0.46) * 3000 / 3)
setView(true, false, 100)
move(0.2, 0.46, 0.4, 17)
assert(not ring.shown and layer.reminders.used == 2 and arrow.ey < -180 and arrow.ey < arrow.sy,
  'The arrow rotates to point down when facing west')
near(arrow.ex, 100)

setView(false, false, 100)
move(0.2, marks[1].x - 0.05, 0.325, 17)
local roundTip = arrow.ex
assert(roundTip > 150 and (arrow.ex - 100)^2 + (arrow.ey + 100)^2 < 100^2)
setView(false, true, 100)
move(0.2, marks[1].x - 0.05, 0.325, 17)
assert(arrow.ex > roundTip + 15 and arrow.ey < -180 and arrow.ex < 200 and arrow.ey > -200,
  'A diagonal arrow stays near the corner of a square minimap')

setView(true, false, 100)
move(0.2, 0.505, 0.4, 17)
assert(ring.shown and not arrow.shown, 'Walking back within range restores the circle')
near(ring.width * 56 / 64, 50)
near(ring.x, 0)
near(ring.y, -65, 'An eastward reminder rotates below the player when facing west')
click('RightButton', true, 0, -70)
assert(#marks == 2 and #stockClicks == 4)
near(marks[2].x, 0.505 - 70 / 3000, 'A click above the player faces west on a rotating minimap')
near(marks[2].y, 0.4)
local west = marks[2]
click('RightButton', true, 0, -98)
assert(#marks == 3, 'A click outside the existing circles still adds a reminder')
click('RightButton', true, 0, -87)
assert(#marks == 2 and marks[2] == west and layer.shown and overlay.shown and #stockClicks == 4,
  'Clicking where two circles overlap clears only the nearer one')

Q.Disable()
R.StopMaps()
assert(not layer.shown and not overlay.shown and not Q.guide.shown)
click('RightButton', true, 0, 0)
assert(#stockClicks == 5 and #marks == 2, 'Disabling Harvest restores native click behavior')
Q.Enable()
R.RefreshMaps()
assert(layer.shown and overlay.shown and #marks == 2, 'Re-enabling draws the saved reminders')

move(0.5, 0.522, 0.4, 18)
assert(#marks == 2 and not layer.shown and overlay.shown and not Q.guide.shown,
  'A different zone does not clear a reminder or guide the player to it')
viewed = 18
move(0.5, 0.522, 0.4, 18)
assert(not overlay.shown, 'Only show reminders on the world map they belong to')
viewed = 17
move(0.5, 0.522, 0.4, 17)
assert(#marks == 1 and marks[1].x < 0.5, 'Entering one circle clears it without affecting another')

click('RightButton', true, 0, 0)
move(0.2, 0.522, 0.4, 17)
assert(#marks == 2, 'A reminder placed underfoot stays until leaving it')
move(0.2, 0.534, 0.4, 17)
move(0.2, 0.522, 0.4, 17)
assert(#marks == 1, 'Returning to the spot clears the underfoot reminder')
Minimap:Hide()
move(0.2, 0.482, 0.4, 17)
assert(#marks == 0 and not layer.shown and not overlay.shown and not timers[0.1] and not timers[0.5],
  'Clear the last reminder even with the minimap closed and stop polling')
Minimap:Show()
assert(not quick.clearReminders.shown, 'Hide the action when the last reminder clears on return')

click('RightButton', true, 0, -70)
viewed = 18
move(0.5, 0.5, 0.4, 18)
assert(quick.clearReminders.shown and not overlay.shown, 'Offer to clear reminders in other zones too')
click('RightButton', true, 0, -70)
assert(layer.shown and overlay.shown)
quick.clearReminders.scripts.OnClick()
assert(not addon.db.char.harvestReturnReminders and not layer.shown and not overlay.shown and not Q.guide.shown,
  'Clear saved reminders across all zones and hide them on both maps')
assert(quick.shown and not quick.clearReminders.shown and quick.height == originalHeight and rowTop(quick.options) == originalOptionsY,
  'Remove the clear action without closing the menu or leaving an empty row')
shift = false
clickCrest(nil, 'RightButton')
GameTooltip = oldTooltip

-- The screen arrow follows the player, even with a north-up or hidden minimap.
local facing = 0
function GetPlayerFacing() return facing end
setView(false, false, 100)
viewed = 17
move(0.5, 0.5, 0.4, 17)
options.mapReminderColor.set(nil, 0.9, 0.7, 0.1, 0.8)
click('RightButton', 'alt', 0, -40)
local guide = Q.guide
local function drag(frame, x, y, interrupted)
  function frame:StartMoving() self.moving = true end
  function frame:StopMovingOrSizing() self.moving = false end
  function frame:GetPoint() return 'TOP', UIParent, 'TOP', self.x, self.y end
  frame.scripts.OnDragStart(frame)
  assert(frame.moving)
  frame.x, frame.y = x, y
  if interrupted then frame:Hide() else frame.scripts.OnDragStop(frame) end
  assert(not frame.moving, 'Stop dragging when the guide disappears')
end
drag(guide, 93, -170)
guide:Hide()
Q.guide = nil
move(0.1, 0.5, 0.4, 17)
guide = Q.guide
assert(guide.x == 93 and guide.y == -170, 'Restore the guide independently of the tracker')
options.lockGuide.set(nil, true)
guide.scripts.OnDragStart(guide)
assert(not guide.mouseEnabled and not guide.dragging, 'A locked guide cannot be dragged')
options.lockGuide.set(nil, false)
assert(guide.mouseEnabled and guide.x == 93 and guide.y == -170, 'Unlock in the same place')
drag(guide, -30, -140, true)
move(0.1, 0.5, 0.4, 17)
assert(H.settings().guidePosition[3] == -30 and guide.shown, 'Keep the last position after an interrupted drag')
guide.scripts.OnDragStart(guide)
H.settings().guidePosition = {'TOP', 'TOP', 21, -90}
H.settings().lockGuide = true
H.module:ProfileChanged()
assert(not guide.moving and not guide.mouseEnabled and guide.x == 21 and guide.y == -90,
  'Changing profiles during a drag must use the new position and lock')
H.settings().guidePosition, H.settings().lockGuide = nil, false
H.module:ProfileChanged()
assert(guide.mouseEnabled and guide.x == 0 and guide.y == 140, 'Restore the default position and unlock the reused arrow')
local function heading()
  near(guide.arrow.rotation, guide.gem.rotation, 'The gem and rim must stay aligned')
  return guide.arrow.rotation
end
local pending = addon.db.char.harvestReturnReminders
assert(#pending == 1 and not pending[1].high and guide.shown and guide.label.text == 'Normal  ·  40 yd')
near(heading(), 0, 'Face north for a northern target')
local originalTheme = options.theme.get()
options.theme.set(nil, 'frost')
move(0.1, 0.5, 0.4, 17)
assert(guide.gem.red == 0.43 and guide.gem.green == 0.84 and guide.gem.blue == 1)
assert(worldLine.red == 0.9 and ring.red == 0.9, 'The theme must not override circle colors')
click('RightButton', true, 90, 0)
near(heading(), -math.pi / 2, 'An eastern target points right')
assert(pending[2].high and guide.label.text == 'High  ·  90 yd' and guide.gem.red == 0.43,
  'A more distant priority circle takes over immediately without replacing the theme')
options.theme.set(nil, 'ember')
move(0.1, 0.5, 0.4, 17)
assert(guide.gem.red == 1 and guide.gem.green == 0.67 and guide.gem.blue == 0.38)
options.greyscale.set(nil, true)
move(0.1, 0.5, 0.4, 17)
assert(guide.gem.red == guide.gem.blue and guide.gem.red == guide.gem.green)
options.greyscale.set(nil, false)
options.theme.set(nil, originalTheme)
click('RightButton', true, -60, 0)
click('RightButton', 'alt', 0, 70)
near(heading(), math.pi / 2, 'A western target points left')
assert(#stockClicks == 5 and #pending == 4 and guide.label.text == 'High  ·  60 yd',
  'Select the nearest high-priority circle, not the latest click or the closest normal circle')
facing = math.pi / 2
move(0.1, 0.5, 0.4, 17)
near(heading(), 0, 'Facing west puts a western target straight ahead')
facing = nil
move(0.1, 0.5, 0.4, 17)
assert(not guide.shown, 'Hide the arrow when facing is unavailable')
facing = 0
setCombat(true)
move(0.1, 0.5, 0.4, 17)
assert(not guide.shown and not timers[0.1])
setCombat(false)
R.RefreshMaps(nil, 'PLAYER_REGEN_ENABLED')
assert(guide.shown and guide.label.text == 'High  ·  60 yd')
Minimap:Hide()
move(0.1, 0.5 - 60 / 3000, 0.4, 17)
near(heading(), -math.pi / 2)
assert(#pending == 3 and guide.label.text == 'High  ·  150 yd',
  'Arriving at one priority circle guides to the next before any normal circle')
move(0.1, 0.5 + 90 / 3000, 0.4, 17)
near(heading(), math.atan2(90, 40))
assert(#pending == 2 and guide.label.text == 'Normal  ·  98 yd',
  'Fall back to the nearest normal circle in yards')
move(0.1, 0.5, 0.38, 17)
near(math.abs(heading()), math.pi)
assert(#pending == 1 and guide.label.text == 'Normal  ·  110 yd')
move(0.1, 0.5, 0.435, 17)
assert(#pending == 0 and not guide.shown and not timers[0.1] and not timers[0.5],
  'Hide the arrow and stop the timer after the last arrival')
Minimap:Show()
IsAltKeyDown, GetPlayerFacing = oldAlt, oldFacing
H.settings().mapPriorityReminderColor = nil

-- Drawing works even when all normal map layers and reminders are off.
move(0.1,0.5,0.4,17)
setView(false,false,100)
quick.drawingTools.scripts.OnClick()
local tools=R.miniBlocks
assert(tools.shown and not tools.canvas.mouseEnabled and timers[0.1])
assert(tools.brush.x < tools.eraser.x-tools.eraser.width and tools.eraser.x < tools.close.x-tools.close.width)
assert(tools.handle.x > tools.width+tools.less.x and tools.handle.x+tools.handle.width < tools.width+tools.more.x-tools.more.width,
  'Keep the drag target clear of both size buttons')
 tools.canvas:SetSize(200,200)
local function cursor(dx,dy)
  local cx,cy=Minimap:GetCenter()
  mouseX,mouseY=(cx+dx)*2,(cy-dy)*2
end
local function stroke(dx,dy,ex,ey)
  cursor(dx,dy)
  tools.canvas.scripts.OnMouseDown(nil,'LeftButton')
  cursor(ex or dx,ey or dy)
  tools.canvas.scripts.OnMouseUp(nil,'LeftButton')
end
local function cell(dx,dy)
  return R.gridWidth*math.floor((0.4+dy/2000)*R.gridHeight)+math.floor((0.5+dx/3000)*R.gridWidth)+1
end
tools.brush.scripts.OnClick()
assert(tools.tool=='brush' and tools.canvas.scripts.OnEnter and tools.brush.active.shown and not tools.eraser.active.shown)
cursor(0,0)
tools.canvas.scripts.OnEnter(tools.canvas)
assert(tools.scripts.OnUpdate,'Hover should schedule the brush preview')
tools.scripts.OnUpdate(tools)
assert(tools.previewUsed>0 and tools.previewLines[1].shown,'Show the selected brush size beneath the cursor')
local preview=tools.previewLines[1]
tools.eraser.scripts.OnClick()
tools.canvas.scripts.OnEnter(tools.canvas)
tools.scripts.OnUpdate(tools)
assert(tools.previewUsed>0 and preview.red==1 and preview.green==0.3,'Preview the eraser size too')
assert(not tools.brush.active.shown and tools.eraser.active.shown)
tools.canvas.scripts.OnLeave(tools.canvas)
assert(tools.previewUsed==0 and not preview.shown)
tools.brush.scripts.OnClick()
tools.more.scripts.OnClick()
tools.canvas.scripts.OnEnter(tools.canvas)
tools.scripts.OnUpdate(tools)
assert(tools.previewUsed>0,'Preview follows brush-size changes')
tools.canvas.scripts.OnLeave(tools.canvas)
function tools.StartMoving(self) self.moving=true end
function tools.StopMovingOrSizing(self) self.moving=nil end
function tools.GetPoint() return 'TOP',Minimap,'BOTTOM',12,34 end
tools.handle.scripts.OnDragStart()
assert(tools.moving)
tools.handle.scripts.OnDragStop()
assert(not tools.moving and H.settings().miniBlocksPosition[2]=='BOTTOM'
  and H.settings().miniBlocksPosition[3]==12 and H.settings().miniBlocksPosition[4]==34,
  'Drag the quick-edit frame and save its minimap-relative position')
tools.less.scripts.OnClick()
stroke(2,0)
assert(R.ZoneBlocks(17)[cell(2,0)] and not R.ZoneBlocks(17)[cell(10,0)],
  'Separate sites eight yards apart on this minimap')
stroke(10,0)
tools.eraser.scripts.OnClick(); stroke(2,0)
assert(not R.ZoneBlocks(17)[cell(2,0)] and R.ZoneBlocks(17)[cell(10,0)])
stroke(10,0)
local auto={id=701,revision=1,map=17,name='Automatic',profession='both',mode='Exact',radius=0,
  points={{map=17,x=0.35,y=0.4},{map=17,x=0.65,y=0.4}},color={1,1,1},opacity=1,thickness=2}
auto.spawns=auto.points
table.insert(R.items,auto)
tools.brush.scripts.OnClick()
assert(tools.canvas.mouseEnabled)
stroke(90,90)
assert(not R.ZoneBlocks(17),'Ignore the corners of a round minimap')
stroke(-70,0,70,0)
local cells=R.ZoneBlocks(17)
assert(cells[cell(-70,0)] and cells[cell(0,0)] and cells[cell(70,0)] and tools.used>0)
assert(#auto.points>2 and not auto.needsDetour and auto.revision==2 and not R.BlockReview(auto),
  ('Automatic detour state: points=%d needs=%s revision=%s review=%s')
    :format(#auto.points, tostring(auto.needsDetour), tostring(auto.revision), tostring(R.BlockReview(auto) ~= nil)))
tools.eraser.scripts.OnClick()
stroke(-70,0,70,0)
assert(not R.ZoneBlocks(17) and tools.used==0 and #auto.points==2 and auto.revision==3)
table.remove(R.items)
setView(true,true,200)
tools.brush.scripts.OnClick()
tools.more.scripts.OnClick()
stroke(90,90)
local rotated=cell(180,-180)
assert(R.ZoneBlocks(17)[rotated] and R.ZoneBlocks(17)[rotated+1] and not R.ZoneBlocks(17)[cell(180,180)])
tools.eraser.scripts.OnClick(); stroke(90,90)
assert(not R.ZoneBlocks(17))
tools.less.scripts.OnClick()
tools.brush.scripts.OnClick()
cursor(0,0); tools.canvas.scripts.OnMouseDown(nil,'LeftButton')
move(0.1,0.5,0.4,18)
tools.canvas.scripts.OnMouseUp(nil,'LeftButton')
assert(not R.ZoneBlocks(17) and not R.ZoneBlocks(18),'Never join strokes across zones')
setCombat(true); move(0.1,0.5,0.4,17)
assert(not tools.shown and not tools.canvas.mouseEnabled and not timers[0.1])
setCombat(false); R.RefreshMaps(nil,'PLAYER_REGEN_ENABLED')
assert(tools.shown and not tools.canvas.mouseEnabled)
tools.brush.scripts.OnClick(); tools.brush.scripts.OnClick()
assert(not tools.canvas.mouseEnabled)
quick.drawingTools.scripts.OnClick()
assert(not tools.shown and not timers[0.1] and not H.settings().drawingTools)

H.settings().mapReminderColor = nil
Minimap.GetEffectiveScale = nil
frame.GetMapID, GetCursorPosition, IsShiftKeyDown = oldMap, oldCursor, oldShift
R.db.hidden = hidden
R.RefreshMaps()
