do
  local a = {x = 0.2, y = 0.2, map = 17, t = 0}
  local b = {x = 0.6, y = 0.2, map = 17, t = 10, profession = 'mining'}
  local c = {x = 0.4, y = 0.7, map = 17, t = 20, profession = 'both'}
  local route = {name = 'Mixed', map = 17, profession = 'both', points = {a, b}, spawns = {a, b, c},
    color = {0.5, 0.2, 1}, thickness = 2, opacity = 0.6, mode = 'Exact', radius = 0}
  local preview = R.Preview(route)
  local labels = preview.sites
  assert(labels[1].text == 'H' and labels[2].text == 'M' and labels[3].text == '+!',
    'Distinguish legacy herbs, minerals, and missed mixed sites without color')
  assert(preview.lines[1].red == 0.5 and preview.lines[1].opacity == 0.6)
  preview.planning.toggle.scripts.OnClick()
  assert(labels[3].shown and labels[3].text == '+' and not preview.map.corridor.markers[3].shown,
    'Hide estimates without losing the original gathering sites')
  R.ClosePreview()

  route.recorded, route.spawns, route.trailSites = true, nil, {b}
  R.Preview(route, true)
  assert(not preview.planning.shown and labels[1].text == 'M' and not labels[2].shown)
  local x = labels[1].x
  preview.points[2] = c
  preview.redraw()
  assert(labels[1].x == x and preview.dots[2].x ~= x, 'Editing a recorded path must not move its mineral site')
  R.ClosePreview()

  local map = H.CreateRouteMap(CreateFrame('Frame'))
  local log = {route = {a, b, c}, filtered = true, allLoot = true, pickups = {
    {id = 13463, elapsed = 0, point = 1, gathered = true, node = true, count = 1},
    {id = 12363, elapsed = 10, point = 2, gathered = true, profession = 'mining', node = true, count = 1},
    {id = 12363, elapsed = 20, point = 3, count = 1},
  }}
  H.DrawRouteMap(map, log, log.pickups, 10, false)
  assert(map.pins[1].site.text == 'H' and map.pins[2].site.text == 'M' and not map.pins[3].shown)
  H.DrawRouteMap(map, log, {log.pickups[3]}, 20, false)
  assert(map.pins[1].shown and not map.pins[1].site.shown, 'Ordinary gems must not inherit a gathering label')
  H.ResetRouteMap(map)

  local minimap, spells = C_Minimap, C_Spell
  local active = {active = true, spellID = 2580}
  C_Minimap = {GetNumTrackingTypes = function() return 1 end, GetTrackingInfo = function() return active end}
  C_Spell = {GetSpellName = function(id) return 'localized' .. id end}
  assert(R.GatherTracking() == 'mining')
  active.spellID, active.name = nil, 'localized2383'
  assert(R.GatherTracking() == 'herbs')
  active.active = false
  assert(not R.GatherTracking(), 'A mixed route does not imply active tracking')
  C_Minimap, C_Spell = minimap, spells
end
