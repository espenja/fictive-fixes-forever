local H, R, addon, options, overlay, timers, move, setCombat, getMini, setView, panel = ...
local Q = H.MapReminders
local frame = WorldMapFrame
local oldMap, oldCursor, oldShift, oldTooltip = frame.GetMapID, GetCursorPosition, IsShiftKeyDown, GameTooltip
local hidden, viewed = R.db.hidden, 17
R.db.hidden = true
function frame:GetMapID() return viewed end
local shift, mouseX, mouseY = false, 0, 0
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
  shift = shifted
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

options.mapReminderColor.set(nil, 0.2, 0.4, 0.8, 0.6)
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
assert(layer.reminders.used == 32, 'Zooming out shows the circle when the spot fits again')
setView(true, false, 100)
move(0.2, 0.46, 0.4, 17)
assert(layer.reminders.used == 2 and arrow.ey < -180 and arrow.ey < arrow.sy,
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
assert(layer.reminders.used == 32, 'Walking back within range restores the circle')
near(layer.reminders[1].sx, 125)
near(layer.reminders[1].sy, -165, 'An eastward reminder rotates below the player when facing west')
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
assert(not layer.shown and not overlay.shown)
click('RightButton', true, 0, 0)
assert(#stockClicks == 5 and #marks == 2, 'Disabling Harvest restores native click behavior')
Q.Enable()
R.RefreshMaps()
assert(layer.shown and overlay.shown and #marks == 2, 'Re-enabling draws the saved reminders')

move(0.5, 0.522, 0.4, 18)
assert(#marks == 2 and not layer.shown and overlay.shown, 'Returning on a different map does not clear a reminder')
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
assert(not addon.db.char.harvestReturnReminders and not layer.shown and not overlay.shown,
  'Clear saved reminders across all zones and hide them on both maps')
assert(quick.shown and not quick.clearReminders.shown and quick.height == originalHeight and rowTop(quick.options) == originalOptionsY,
  'Remove the clear action without closing the menu or leaving an empty row')
shift = false
clickCrest(nil, 'RightButton')
GameTooltip = oldTooltip

H.settings().mapReminderColor = nil
Minimap.GetEffectiveScale = nil
frame.GetMapID, GetCursorPosition, IsShiftKeyDown = oldMap, oldCursor, oldShift
R.db.hidden = hidden
R.RefreshMaps()
