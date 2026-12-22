local H,I,R,m,addon,options=...
local S = H.Storage
do
  local sessions, current, price, server = m.sessions, m.log, H.Price, I.Server
  local mode, allLoot = m.mode, m.allLoot
  m.mode, m.allLoot = 'herbs', false
  local now, day, id = 1800000000, 86400, 13463
  local days = {activity = 30, encounters = 30, sites = 90, prices = 90}
  local forever = {activity = 0, encounters = 0, sites = 0, prices = 0}
  local old, edge = now - 91 * day, now - 30 * day
  local log = {observations = {}, sites = {}, quotes = {}}
  m.sessions, m.log = {log}, nil
  H.Price = function() return 100 end
  I.Server = function() return now, 2, 9, 20261214 end

  local function Bucket(at, watched, nodes)
    local b = {at = at, date = 20260914, day = 2, hour = 9, zone = 'Forest', sub = 'Hill', route = 'A',
      x = 0.2, y = 0.25, map = 17, seconds = watched or 300, active = watched or 300,
      watched = watched, nodes = nodes, value = nodes * 100}
    log.observations[#log.observations + 1] = b
    return b
  end
  local first, second = Bucket(old, 60, 1), Bucket(old + 60, 240, 8)
  first.encounters, first.peak, first.friendly, first.yards, first.visits = 3, 3, 2, 400, 1
  second.encounters, second.peak, second.friendly, second.yards, second.visits = 4, 2, 1, 500, 2
  first.herbs, first.herbValues = {[id] = 2}, {[id] = 100}
  second.herbs, second.herbValues = {[id] = 9, [13467] = 1}, {[id] = false, [13467] = 800}
  second.missing = true
  local unknown = Bucket(old + 300, nil, 20)
  local detailed = Bucket(edge, 60, 2)
  detailed.date = 20261114
  local pendingOnly = Bucket(edge + 1, 10, 0)
  pendingOnly.active, pendingOnly.date = nil, detailed.date
  local changed, pending = S.Rollup(log, now, forever)
  assert(not changed and pending.shared == old and pending.activity == unknown.at)
  local split = {activity = 30, encounters = 0, prices = 90, sites = 90}
  assert(not S.Rollup(log, now, split), 'Do not shorten the detailed retention of shared rows')
  changed, pending = S.Rollup(log, now, days)
  assert(changed and pending.shared == edge and pending.encounters == edge + 1 and not pending.activity)
  assert(#log.observations == 4 and log.observations[2] == unknown and not unknown.watched)
  assert(log.observations[3] == detailed and detailed.seconds == 60, 'Keep the exact cutoff detailed')
  assert(first.seconds == 300 and first.watched == 300 and first.nodes == 9 and first.value == 900)
  assert(first.peak == 3 and first.friendly == 3 and first.encounters == 7 and first.yards == 900 and first.visits == 3)
  assert(first.herbs[id] == 11 and first.herbValues[id] == false and first.herbValues[13467] == 800)
  assert(not S.Rollup(log, now, days), 'A second pass cannot count the same observations twice')
  local _, due = S.Rollup(log, now + 1, days)
  assert(not due.shared and due.encounters == edge + 1)
  log.observations = {first, unknown}
  local report = I.IntelRows('Competition', {group = 'Zone'})
  assert(report[1].right == '84.0 sightings/hr' and report[2].left:find('Peak: 3'))
  local row = I.IntelRows('Schedule', {group = 'Zone', herb = id})[1]
  assert(row.detail:find('66.0 herbs/hr', 1, true) and row.detail:find('Pickup price unknown'))

  -- The hourly average must not erase the two rates used by Competition impact.
  local w = CreateFrame('Frame')
  w.log, w.time, w.pickups, w.route = log, 0, {}, CreateFrame('Button')
  w.map = H.CreateRouteMap(w)
  w.redraw = function() H.DrawAnalysis(w) end
  H.CreateAnalysis(w)
  H.CreateGuideButtons(w)
  H.ResetAnalysis(w)
  local a = w.analysis
  a.layers[5].scripts.OnClick()
  local impact
  for _, tile in ipairs(a.tiles) do if tile.shown then impact = tile.detail end end
  assert(impact and impact:find('-60.0 nodes/hr', 1, true) and impact:find('Low: 120.0 nodes/hr', 1, true))

  local function Quote(offset, hour, herb, ice)
    return {at = old + offset, zone = 'Forest', date = 20260914, day = 2, hour = hour,
      prices = {[id] = herb, [13467] = ice}}
  end
  Bucket(old + 360, 60, 0).route = 'B'
  Bucket(old + 420, 60, 0).x = 0.3
  Bucket(old + 480, 60, 0).hour = 10
  Bucket(old + 540, 60, 0).sub = 'Valley'
  Bucket(old + 600, 60, 0)
  assert(S.Rollup(log, now, forever, true) and not S.Rollup(log, now, forever, true))
  assert(first.seconds == 360 and #log.observations == 6, 'Merge new observations only into the matching cell and filters')
  assert(I.IntelRows('Competition', {route = 'A', sub = 'Hill', hour = 9})[1].right == '60.0 sightings/hr')

  log.quotes = {Quote(day - 3600, 9, 100, 300), Quote(day - 1800, 10, 101), Quote(day, 11, 102, 500)}
  assert(S.Rollup(log, now, days))
  local daily = log.quotes[1]
  assert(#log.quotes == 2 and daily.prices[id] == 100.5 and daily.samples[13467] == 1 and not daily.hour)
  assert(not I.Match(daily, {hour = 9}) and I.Match(daily, {day = 2}) and log.quotes[2].hour == 11)
  assert(S.Rollup(log, now + 1, days))
  assert(daily.samples[id] == 3 and daily.prices[id] == 101 and daily.prices[13467] == 400)
  assert(not S.Rollup(log, now + 1, days))

  log.pickups = {}
  for i, x in ipairs({0.1, 0.3, 0.5}) do
    log.pickups[i] = {id = id, count = 1, node = true, gathered = true, location = {x = x, y = 0.5, map = 17}}
  end
  local function Pass(i, hit, direct, route)
    local at = old + i * 60
    return {map = 17, x = 0.1, y = 0.5, id = id, zone = 'Forest', route = route or 'A',
      day = 2, hour = 9, at = at, hit = hit and at, direct = direct, nearby = i == 3 and 4 or 0}
  end
  log.sites = {Pass(1), Pass(2, true, true), Pass(3, true), Pass(4), Pass(5), Pass(6)}
  local raw = I.SiteRows({})[1]
  assert(raw.right == '1/5 sampled (20%)' and raw.detail:find('Peak players 4'))
  assert(S.Rollup(log, now, forever, true) and #log.sites == 1)
  local rolled = I.SiteRows({})[1]
  assert(rolled.detail == raw.detail and rolled.right == raw.right)
  local route = H.MergeHerbStops(17, nil, nil, 1, nil, true)
  assert(#route == 2 and route[1].x ~= 0.1 and route[2].x ~= 0.1, 'Direct gathers cannot rescue an unreliable stop')
  local later = {sites = {Pass(7), Pass(8, true)}}
  assert(S.Rollup(later, now, days))
  log.sites[2], log.sites[3], log.sites[4] = later.sites[1], Pass(9, nil, nil, 'B'), Pass(10, true)
  local all, selected = I.SiteRows({})[1], I.SiteRows({route = 'A'})[1]
  assert(S.Rollup(log, now, days) and not S.Rollup(log, now, days))
  assert(all.detail == I.SiteRows({})[1].detail and selected.detail == I.SiteRows({route = 'A'})[1].detail)
  assert(I.SiteRows({route = 'B'})[1].right == '0/1 sampled (0%)')
  -- Share exposure time and encounters, not yields or pickup prices.
  log.observations = {}
  local herb, vein, extra = Bucket(old, 60, 1), Bucket(old + 60, 60, 1), Bucket(old + 120, 60, 0)
  herb.actions, herb.encounters = 1, 2
  herb.byProfession = {herbs={nodes=1, actions=1, value=100, herbs={[id]=2}, herbValues={[id]=100}}}
  vein.actions, vein.encounters = 2, 1
  vein.byProfession = {mining={nodes=1, actions=2, attempts=2, value=100, herbs={[10620]=3}, herbValues={[10620]=100}}}
  extra.actions, extra.missing = 1, true
  extra.byProfession = {mining={actions=1, attempts=2, failed=1, herbs={[10620]=2}, herbValues={[10620]=false}, missing=true}}
  local legacy = Bucket(old + 180, 60, 3)
  local a, b, c, d = Pass(1), Pass(2), Pass(3), Pass(4)
  for _, pass in ipairs({a,b,c}) do pass.profession, pass.ids = 'mining', {[id]=true, [12363]=true} end
  c.ids[12363] = nil
  d.ids = {[id]=true}
  log.sites = {a,b,c,d}
  local q1, q2 = Quote(1,9,100), Quote(2,10,200,500)
  q2.origins = {[id]='mining', [13467]='mining'}
  log.quotes = {q1,q2}
  assert(S.Rollup(log, now, days) and not S.Rollup(log, now, days))
  assert(#log.observations == 2 and log.observations[2] == legacy and herb.watched == 180 and herb.encounters == 3)
  assert(herb.nodes == 2 and herb.actions == 4 and herb.missing and herb.byProfession.herbs.value == 100)
  local mining = herb.byProfession.mining
  assert(mining.nodes == 1 and mining.actions == 3 and mining.attempts == 4 and mining.failed == 1)
  assert(mining.herbs[10620] == 5 and mining.herbValues[10620] == false and mining.missing and mining.value == 100)
  assert(herb.impact[6] == 1 and herb.miningImpact[1] == 0 and herb.miningImpact[2] == 1)
  assert(#log.sites == 3 and log.sites[1].visits == 2 and log.sites[1].profession == 'mining' and log.sites[1].ids[12363])
  assert(q1.origins[id] == 'both' and q1.prices[id] == 150 and q1.origins[13467] == 'mining')
  m.sessions, m.log, H.Price, I.Server = sessions, current, price, server
  m.mode, m.allLoot = mode, allLoot
end
