local H, R, options, overlay, timers, move, setCombat, getMini, setView, panel = ...
local toggle, radius, color, fade, clear = options.mapPaint, options.herbRangeRadius,
  options.mapPaintColor, options.mapPaintFade, options.clearMapPaint
local showMini, opacity = options.showMinimapPaint, options.minimapPaintOpacity
do
  local enabled, db, letters = H.module.IsEnabled, R.db, options.showRouteSiteLetters
  local saved = H.settings().showMinimapSiteLetters
  function H.module:IsEnabled() return false end
  R.db = nil
  letters.set(nil, true)
  assert(letters.get(), 'Save the site letter setting without loading routes when Harvest is disabled')
  H.settings().showMinimapSiteLetters, H.module.IsEnabled, R.db = saved, enabled, db
end
assert(showMini.get() and opacity.get() == 12)
showMini.set(nil, false)
local mapFrame = WorldMapFrame
local getMap = mapFrame.GetMapID
local viewed = 17
function mapFrame:GetMapID() return viewed end
local hidden, originalRadius = R.db.hidden, radius.get()
R.db.hidden = true
H.settings().mapPaint = nil
R.RefreshMaps()
assert(toggle.get() == 'farming' and not timers[0.1], 'Default to In session without painting outside a session')
H.settings().mapPaint = true
assert(toggle.get() == 'farming', 'Use In session for the old enabled checkbox')
H.settings().mapPaint = false
assert(toggle.get() == 'off', 'Keep the old disabled checkbox off')
local red, green, blue, alpha = color.get()
assert(green > red and green > blue and alpha > 0 and alpha < 1)
radius.set(nil, 60)
mapFrame:Hide()
toggle.set(nil, 'always')
move(0.2, 0.005, 0.4, 17)
mapFrame:Show()
move(0.2, 0.005, 0.4, 17)
local paint = overlay.paint
local function surfaceStrength(surface, x, y)
  local px, py = x * surface.width, y * surface.height
  local found
  for _, pool in pairs(surface.paint.chunks or {surface.paint}) do
    for i = 1, pool.used do
      local strip = pool[i]
      if px >= strip.x and px < strip.x + strip.width and py >= -strip.y and py < -strip.y + strip.height then
        assert(strip.shown and not found, 'Display each part of the brush only once')
        found = strip
      end
    end
  end
  return found and found.opacity or 0, found
end
local function strength(x, y) return surfaceStrength(overlay, x, y) end
local function near(actual, expected, message)
  assert(math.abs(actual - expected) < 0.005, message)
end
assert(overlay.shown, 'Record with the map closed and no visible route')
near(strength(0.001, 0.4), alpha, 'Keep paint at the map edge')
assert(strength(-0.001, 0.4) == 0 and strength(0.005, 0.44) == 0, 'Clip to the map and respect the ring radius')

for _, x in ipairs({0.008, 0.009, 0.02, 0.026, 0.035, 0.05, 0.052, 0.065, 0.077, 0.09}) do
  move(0.25, x, 0.4, 17)
end
for i = 0, 100 do
  local x = (i + 0.13) / 1000
  near(strength(x, 0.401), alpha, 'A straight stroke is continuous and has one coat at any speed')
  near(strength(x, 0.419), alpha, 'The side of the stroke should be as strong as the center')
end
for i = 1, 4 do move(0.25, 0.09, 0.4 + i * 0.02, 17) end
near(strength(0.091, 0.438), alpha, 'A turn should not add a coat where the brush never left')
move(0.25, 0.09, 0.45, 17)
move(0.25, 0.09, 0.42, 17)
move(0.25, 0.078, 0.4, 17)
for i = 5, 0, -1 do move(0.25, 0.005 + i * 0.012, 0.4, 17) end
local twice = 1 - (1 - alpha)^2
near(strength(0.042, 0.4), twice, 'Returning over ground after leaving it adds exactly one coat')
move(0.2, 0.005, 0.4, 17)
near(strength(0.005, 0.4), twice, 'Standing still adds no paint')

move(0.2, 0.9, 0.4, 17)
assert(strength(0.5, 0.4) == 0 and strength(0.9, 0.4) > 0, 'Do not paint across a teleport')
move(0.2, nil, nil, 17)
move(0.2, 0.89, 0.4, 17)
near(strength(0.89, 0.4), twice, 'Missing positions start a new stroke')
color.set(nil, 0.1, 0.2, 0.8, 0.24)
local _, recolored = strength(0.89, 0.4)
assert(recolored.green == 0.2 and recolored.blue == 0.8)
near(strength(0.89, 0.4), 1 - (1 - 0.24)^2, 'Changing opacity updates existing coats')

setCombat(true)
move(0.2, 0.95, 0.4, 17)
assert(not overlay.shown and not timers[0.1])
setCombat(false)
R.RefreshMaps(nil, 'PLAYER_REGEN_ENABLED')
assert(strength(0.95, 0.4) == 0, 'Combat stops sampling until the timer resumes')

move(0.2, 0.2, 0.3, 18)
viewed = 18
move(0.2, 0.2, 0.3, 18)
assert(strength(0.2, 0.3) > 0 and strength(0.89, 0.4) == 0, 'Show only the map being viewed')
viewed = 17
move(0.2, 0.2, 0.3, 18)
clear.func()
assert(strength(0.89, 0.4) > 0, 'Clearing the current area must not clear the map being browsed')
viewed = 18
move(0.2, 0.2, 0.3, 18)
assert(not overlay.shown, 'Stay clear while standing still')
move(0.2, 0.212, 0.3, 18)
near(strength(0.2, 0.3), 0.24, 'Start painting again on movement')

toggle.set(nil, 'off')
assert(not overlay.shown and not timers[0.1])
move(5, 0.6, 0.3, 18)
toggle.set(nil, 'always')
assert(overlay.shown and strength(0.6, 0.3) == 0, 'Disabling hides existing paint and does not record travel')
fade.set(nil, 1)
move(30, 0.2, 0.3, 18)
local function shade(value)
  local interval = (1 - (1 - 0.24)^8) / 32
  return math.floor(value / interval + 0.5) * interval
end
near(strength(0.2, 0.3), shade(1 - (1 - 0.24 * (25 / 60)) * (1 - 0.24)), 'A new coat blends with a faded old coat')
move(25, 0.2, 0.3, 18)
near(strength(0.2, 0.3), shade(0.24 * (35 / 60)), 'The first coat fades independently of the second')
fade.set(nil, 0)
near(strength(0.2, 0.3), 0.24, 'Turning off fade does not restore an expired coat')
fade.set(nil, 1)
move(35, 0.2, 0.3, 18)
assert(not overlay.shown and paint.used == 0, 'Fully faded paint disappears')
fade.set(nil, 0)
assert(not overlay.shown, 'Disabling fade must not restore expired paint')

radius.set(nil, 1)
move(0.2, 0.201, 0.3, 18)
move(0.25, 0.219, 0.3, 18)
for i = 202, 218 do
  assert(strength(i / 1000, 0.3) > 0, 'A small brush paints between samples without gaps')
end
radius.set(nil, 290)
fade.set(nil, 1)
mapFrame:Hide()
for _, x in ipairs({0.13, 0.37, 0.62, 0.87}) do
  move(0.2, x, 0.25, 18)
  move(0.2, x, 0.75, 18)
end
mapFrame:Show()
move(28.6, 0.87, 0.75, 18)
near(strength(0.13, 0.25), shade(0.12), 'Keep the first coat at half strength beyond 32,768 cells')
move(30.1, 0.87, 0.75, 18)
assert(strength(0.13, 0.25) == 0 and strength(0.87, 0.75) > 0, 'Expire only the oldest stroke after its full minute')
fade.set(nil, 0)
assert(strength(0.13, 0.25) == 0, 'Disabling fade cannot revive expired cells pending cleanup')
mapFrame:Hide()
for i = 1, 64 do move(0.1, 0.87, 0.75, 18) end
mapFrame:Show()
move(0.2, 0.87, 0.75, 18)
assert(strength(0.13, 0.75) == 0 and strength(0.87, 0.75) > 0, 'Trim to the untimed limit even while standing still')
clear.func()
assert(not overlay.shown)
toggle.set(nil, 'off')

-- The minimap shows the same world coverage at a separate opacity.
showMini.set(nil, true)
setView(false, false, 100)
radius.set(nil, 60)
viewed = 17
mapFrame:Hide()
toggle.set(nil, 'always')
for i = 0, 5 do move(0.25, 0.225 + i * 0.011, 0.5, 17) end
local minimap = getMini()
assert(minimap.shown and not overlay.shown, 'Show paint on the minimap with the world map closed')
local function miniStrength(x, y) return surfaceStrength(minimap, x, y) end
near(miniStrength(0.07, 0.49), 0.06, 'A single pass uses half the minimap limit')
assert(miniStrength(0.49, 0.07) == 0, 'Place the west trail to the left on a north-up minimap')
setView(true, false, 100)
move(0.2, 0.28, 0.5, 17)
near(miniStrength(0.49, 0.07), 0.06, 'Rotate the west trail to the top when facing west')
assert(miniStrength(0.07, 0.49) == 0)
setView(true, false, 300)
move(0.2, 0.28, 0.5, 17)
assert(miniStrength(0.49, 0.07) == 0 and miniStrength(0.49, 0.23) > 0, 'Reproject the trail after zooming out')
setView(false, false, 25)
move(0.2, 0.28, 0.5, 17)
assert(miniStrength(0.04, 0.04) == 0, 'Do not show paint outside the round minimap')
setView(false, true, 25)
move(0.2, 0.28, 0.5, 17)
near(miniStrength(0.04, 0.04), 0.06, 'Paint into the corners of a square minimap')

mapFrame:Show()
color.set(nil, 0.8, 0.2, 0.1, 0.7)
near(strength(0.28, 0.5), 0.7, 'Use the color picker opacity on the world map')
near(miniStrength(0.5, 0.5), 0.06, 'Ignore the world map opacity on the minimap')
assert(minimap.paint[1].red == 0.8, 'Use the same color on both maps')
opacity.set(nil, 20)
near(miniStrength(0.5, 0.5), 0.1, 'Apply minimap opacity without waiting for movement')
near(strength(0.28, 0.5), 0.7, 'Do not change world map opacity')
local worldOpacity = options.worldMapPaintOpacity
worldOpacity.set(nil, 50)
near(strength(0.28, 0.5), 0.35, 'Dim existing paint without changing the base coat')
worldOpacity.set(nil, 0)
assert(not overlay.shown and minimap.shown, 'Hide only the world map trail')
near(miniStrength(0.5, 0.5), 0.1, 'Keep the minimap opacity unchanged')
worldOpacity.set(nil, 100)
near(strength(0.28, 0.5), 0.7, 'Restore the existing trail')
move(0.2, nil, nil, 17)
assert(not minimap.shown, 'Hide paint when player coordinates are missing')
move(0.2, 0.28, 0.5, 17)
near(miniStrength(0.5, 0.5), 0.15, 'Blend two coats without exceeding the minimap limit')
opacity.set(nil, 0)
assert(not minimap.shown and overlay.shown)
opacity.set(nil, 20)
showMini.set(nil, false)
assert(not minimap.shown and overlay.shown, 'Hide minimap paint without hiding world map paint')
showMini.set(nil, true)
fade.set(nil, 1)
move(30, 0.28, 0.5, 17)
near(miniStrength(0.5, 0.5), 0.0875, 'Fade the same coats on the minimap')
Minimap:Hide()
move(0.2, 0.28, 0.5, 17)
assert(not minimap.shown)
Minimap:Show()
setCombat(true)
move(0.2, 0.28, 0.5, 17)
assert(not minimap.shown)
setCombat(false)
R.RefreshMaps(nil, 'PLAYER_REGEN_ENABLED')
assert(minimap.shown, 'Show paint again outside combat')
local tooltip, shift = GameTooltip, IsShiftKeyDown
GameTooltip = {Hide = function() end}
IsShiftKeyDown = function() return false end
local clickCrest = panel.refreshPrices.scripts.OnClick
clickCrest(nil, 'RightButton')
panel.quickSettings.clearPaint.scripts.OnClick()
assert(not minimap.shown and not overlay.shown, 'Quick settings clears coverage on both maps')
assert(toggle.get() == 'always', 'Clearing does not turn off map paint')
clickCrest(nil, 'RightButton')
GameTooltip, IsShiftKeyDown = tooltip, shift

do
  local m, worldRing = H.module, options.showWorldHerbRange
  local savedSessions, savedRing = m.sessions, worldRing.get()
  assert(not m.log)
  m.sessions = {}
  fade.set(nil, 0)
  radius.set(nil, 1)
  H.settings().mapPaint = nil
  R.RefreshMaps()
  assert(not minimap.shown and not overlay.shown and not timers[0.1], 'Session-only paint needs a session')
  worldRing.set(nil, 'always')
  move(0.2, 0.65, 0.5, 17)
  assert(not minimap.shown and strength(0.65, 0.5) == 0, 'Other live map layers must not record paint')
  m:StartSession()
  move(0.2, 0.70, 0.5, 17)
  assert(minimap.shown and strength(0.70, 0.5) > 0 and strength(0.65, 0.5) == 0,
    'Start painting on both maps without painting the earlier path')
  m:Pause()
  assert(not minimap.shown and strength(0.70, 0.5) == 0, 'Hide paint on both maps when paused')
  move(0.2, 0.71, 0.5, 17)
  m:Pause()
  move(0.2, 0.72, 0.5, 17)
  assert(minimap.shown and strength(0.72, 0.5) > 0 and strength(0.71, 0.5) == 0,
    'Resume without joining the stroke across the pause')
  m:Reset()
  assert(not minimap.shown and strength(0.72, 0.5) == 0, 'Hide paint on both maps when the session stops')
  move(0.2, 0.75, 0.5, 17)
  toggle.set(nil, 'always')
  assert(overlay.shown and strength(0.72, 0.5) > 0 and strength(0.75, 0.5) == 0,
    'Keep old paint without recording travel after the session')
  clear.func()
  -- New overlaps near the top must leave distant paint in place.
  radius.set(nil, 60)
  move(0.2, 0.5, 0.8, 17)
  local initial, distant = strength(0.5, 0.8)
  local moves, setPoint = 0, distant.SetPoint
  function distant:SetPoint(...)
    moves = moves + 1
    setPoint(self, ...)
  end
  for i = 1, 3 do
    move(0.2, 0.25, 0.2, 17)
    move(0.2, 0.45, 0.2, 17)
  end
  distant.SetPoint = setPoint
  near(strength(0.25, 0.2), 1 - (1 - initial)^3, 'Blend every pass through the upper trail')
  assert(moves == 0 and strength(0.5, 0.8) == initial, 'Do not reposition unchanged paint while moving')
  clear.func()
  m.sessions = savedSessions
  worldRing.set(nil, savedRing)
end
toggle.set(nil, 'off')
fade.set(nil, 0)
opacity.set(nil, 12)
radius.set(nil, originalRadius)
H.settings().mapPaintColor = nil
mapFrame.GetMapID = getMap
R.db.hidden = hidden
R.RefreshMaps()
