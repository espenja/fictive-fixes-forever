do
  local sessions, tooltip = m.sessions, GameTooltip
  local oldMode = m.mode
  m.mode = 'herbs'
  local log = {
    route = {{map = 17, x = 0.2, y = 0.25, t = 0}, {map = 18, x = 0.2, y = 0.25, t = 400, gap = true}},
    observations = {
      {map = 17, x = 0.2, y = 0.25, watched = 60, encounters = 3, friendly = 2, hostile = 1,
        gatherers = 1, nodes = 1, visits = 3, misses = 2},
      {map = 17, x = 0.2, y = 0.25, watched = 240, encounters = 4, friendly = 1, hostile = 2,
        gatherers = 1, nodes = 8, quietNodes = 4, visits = 1},
      {map = 17, x = 0.2, y = 0.25, seconds = 1000, nodes = 50, visits = 4, misses = 1},
      {map = 17, x = 0.6, y = 0.25, watched = 60, nodes = 0},
      {map = 17, x = 0.4, y = 0.25, seconds = 60, nodes = 2},
      {map = 17, watched = 30, encounters = 10, nodes = 2, visits = 1, misses = 1},
      {map = 18, x = 0.2, y = 0.25, watched = 30, nodes = 0},
    },
  }
  local trimmed = {observations = {
    {map = 17, x = 0.2, y = 0.25, watched = 120, nodes = 1, visits = 2, misses = 2},
    {map = 18, x = 0.2, y = 0.25, watched = 60, encounters = 1, nodes = 0},
  }}
  m.sessions = {log, trimmed, {}}
  GameTooltip = {
    SetOwner = function(self, owner) self.owner = owner end,
    IsOwned = function(self, owner) return self.owner == owner end,
    SetText = function(self, text) self.text = text end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
  }
  local w = CreateFrame('Frame')
  w.log, w.time, w.pickups, w.route = log, 0, {}, CreateFrame('Button')
  w.map = H.CreateRouteMap(w)
  w.redraw = function() H.DrawAnalysis(w) end
  H.CreateAnalysis(w)
  H.CreateGuideButtons(w)
  H.ResetAnalysis(w)
  local a = w.analysis
  local function tile(col)
    for _, t in ipairs(a.tiles) do
      if t.shown and t.col == col and t.row == 4 then return t end
    end
  end
  local function click(button)
    assert(button.shown)
    button.scripts.OnClick(button)
  end
  click(a.players)
  local cell = tile(4)
  cell.scripts.OnEnter(cell)
  assert(GameTooltip.shown and GameTooltip.text:find('84.0 encounters/hr', 1, true))
  assert(GameTooltip.text:find('00:05:00') and tile(14).detail:find('0.0 encounters/hr', 1, true))
  assert(not tile(9), 'Unwatched time must not appear as zero encounters')
  local width = cell.width + 1
  cell.scripts.OnMouseWheel(cell, 1)
  assert(cell.width + 1 == width * 1.5 and tile(4) == cell)
  click(a.scope)
  assert(not GameTooltip.shown and tile(4).detail:find('60.0 encounters/hr', 1, true))
  click(a.scope)
  click(a.layers[2])
  assert(tile(4).detail:find('24.0 gatherers/hr', 1, true))
  click(a.layers[3])
  assert(tile(4).detail:find('Friendly: 36.0/hr', 1, true) and tile(4).detail:find('Hostile: 36.0/hr', 1, true))
  assert(tile(4).detail:find('Unclassified: 1'))
  click(a.layers[4])
  assert(tile(4).detail:find('48.0 quiet nodes/hr', 1, true))
  click(a.layers[5])
  -- Three encounters in a minute is busier than four in four minutes.
  assert(tile(4).detail:find('-60.0 nodes/hr', 1, true) and tile(4).detail:find('Low: 120.0 nodes/hr', 1, true))
  assert(not tile(14), 'One exposure level is not a comparison')
  local mixed = {map = 17, x = 0.2, y = 0.25, watched = 300, encounters = 7, nodes = 9,
    byProfession = {herbs = {nodes = 6}, mining = {nodes = 3}},
    impact = {60, 3, 1, 240, 4, 8}, miningImpact = {1, 2}}
  local original = log.observations
  log.observations = {mixed}
  m.mode = 'mining'
  click(a.layers[5])
  assert(tile(4).detail:find('+30.0 nodes/hr', 1, true) and tile(4).detail:find('Low: 30.0 nodes/hr', 1, true))
  m.mode = 'herbs'
  click(a.layers[5])
  assert(tile(4).detail:find('-90.0 nodes/hr', 1, true) and tile(4).detail:find('High: 0.0 nodes/hr', 1, true))
  log.observations = original
  w.time = 400
  w.redraw()
  assert(not tile(4) and a.legend.text:find('both high and low'))
  click(a.layers[6])
  assert(not tile(4) and a.legend.text:find('No recorded visits'))
  w.time = 0
  w.redraw()
  assert(tile(4).detail:find('37.5% missed', 1, true) and not tile(14))
  click(a.scope)
  assert(tile(4).detail:find('50.0% missed', 1, true))
  click(a.toggle)
  assert(w.map.marker.shown and not a.layers[1].shown)

  H.ResetRouteMap(w.map)
  w.log = trimmed
  H.ResetAnalysis(w)
  click(a.players)
  assert(tile(4).detail:find('0.0 encounters/hr', 1, true))
  click(a.nextMap)
  assert(w.map.mapID == 18 and tile(4).detail:find('60.0 encounters/hr', 1, true))
  click(a.toggle)
  assert(w.map.empty.shown and not a.toggle.shown)
  w.log = {observations = {{map = 17, watched = 60}}}
  H.ResetAnalysis(w)
  assert(not a.players.shown, 'Do not invent map coordinates')
  m.mode = oldMode
  m.sessions, GameTooltip = sessions, tooltip
end
