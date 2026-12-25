do
  local sessions, current = m.sessions, m.log
  local oldMode = m.mode
  m.mode = 'herbs'
  local settings, yards, price = H.settings, H.MapYards, H.Price
  local enabled, server = I.Enabled, I.Server
  local cfg, stamp = {detectionYards = 50}, time()
  H.settings = function() return cfg end
  H.MapYards = function(map) if map == 17 then return 1000, 500 end end
  I.Enabled = function(key) return key == 'positions' or key == 'visits' end
  I.Server = function() return stamp, 2, 8 end
  local function node(x, id, map)
    return {location = {x = x, y = 0.5, map = map or 17}, id = id or 13463,
      count = 1, gathered = true, node = true}
  end
  local past = {pickups = {node(0.25), node(0.26), node(0.25, 13463, 19)}}
  local log = {pickups = {}}
  m.log, m.sessions = log, {past, log}
  I.ResetSites()
  local b = {zone = 'Felwood', sub = 'North', day = 2, hour = 8, route = 'A'}
  local function gather(x)
    local e = node(x)
    log.pickups[#log.pickups + 1] = e
    I.VisitPickup(b, e, 1)
    local extra = node(x)
    extra.node = nil
    log.pickups[#log.pickups + 1] = extra
    I.VisitPickup(b, extra, 1)
  end
  I.VisitSample(b, 0.25, 0.5, 17, false)
  I.VisitSample(b, 0.25, 0.5, 19, 'herbs')
  while H.Routes.StepDiscoveryIndex() do end
  cfg.detectionYards = 0
  I.VisitSample(b, 0.25, 0.5, 17, 'herbs')
  I.EndVisits()
  assert(not b.visits, 'No inferred visits without Find Herbs, map scale and range')
  cfg.detectionYards = 50
  I.VisitSample(b, 0.25, 0.58, 17, 'herbs', 0)
  stamp = stamp + 10
  gather(0.255)
  I.VisitSample(b, 0.25, 0.5, 17, 'herbs', 3)
  I.VisitSample(b, 0.302, 0.5, 17, 'herbs', 1)
  I.VisitSample(b, 0.29, 0.5, 17, 'herbs', 1)
  I.VisitSample(b, 0.4, 0.5, 17, 'herbs', 1)
  assert(b.visits == 1 and not b.misses and log.sites[1].nearby == 3,
    'One cluster, one pass across the detection boundary, one successful cast')
  stamp = stamp + 50
  I.VisitSample(b, 0.25, 0.5, 17, 'herbs', 0)
  I.VisitSample(b, 0.4, 0.5, 17, 'herbs', 0)
  stamp = stamp + 60
  I.VisitSample(b, 0.25, 0.5, 17, 'herbs', 1)
  stamp = stamp + 10
  gather(0.25)
  I.EndVisits()
  assert(b.visits == 3 and b.misses == 1 and log.sites[2].nearby == 0)
  local rows = I.SiteRows({period = 0, route = 'A', herb = 13463})
  assert(#rows == 1 and rows[1].right == '2/3 sampled (67%)')
  assert(rows[1].detail:find('Avg return 1.0m', 1, true) and rows[1].detail:find('2.0m / 2.0 visits', 1, true))
  assert(#I.SiteRows({period = 0, herb = 13467}) == 0 and #I.SiteRows({period = 0, route = 'B'}) == 0)
  gather(0.7)
  I.EndVisits()
  assert(log.sites[4].direct and log.sites[4].hit, 'Keep gathers without a sampled approach separate')
  local vein = node(0.25, 10620)
  vein.profession, vein.visit = 'mining', 5
  I.VisitPickup(b, vein, 0)
  I.VisitPickup(b, {profession = 'mining', visit = 5, gathered = true, firstAction = true, id = 12363}, 0)
  I.EndVisits()
  assert(#log.sites == 5 and log.sites[5].ids[12363] and b.byProfession.mining.visits == 1)
  I.VisitSample(b, 0.25, 0.5, 17, 'mining', 0)
  I.EndVisits()
  assert(#log.sites == 6 and b.byProfession.mining.misses == 1 and b.byProfession.herbs.misses == 1)
  assert(#I.SiteRows({mode = 'both'}) == 3, 'Co-located mineral and herb passes stay separate')
  assert(I.SiteRows({mode = 'mining', herb = 12363})[1].right == '0/1 sampled (0%)')
  assert(#I.SiteRows({mode = 'herbs', herb = 12363}) == 0)
  local otherVein = node(0.256, 10620)
  otherVein.profession, otherVein.visit = 'mining', 6
  I.VisitPickup(b, otherVein, 0)
  I.EndVisits()
  assert(#I.SiteRows({mode = 'mining'}) == 2, 'Nearby deposits do not share a sampled site')
  m.sessions, m.log = {{pickups = {}}}, nil
  m.log = m.sessions[1]
  I.ResetSites()
  I.VisitSample(b, 0.25, 0.5, 17, 'herbs', 0)
  I.EndVisits()
  assert(not m.log.sites, 'Deleted sites cannot generate new visits')

  local routeLog = {pickups = {node(0.1), node(0.3, 13467), node(0.5), node(0.7)}, sites = {}}
  m.sessions = {routeLog}
  H.Price = function(id) return id == 13467 and 10000 or 100 end
  local function generate(adaptive)
    return H.MergeHerbStops(17, nil, nil, 1, nil, adaptive)
  end
  local function passes(index, hits, n)
    local e = routeLog.pickups[index]
    for i = 1, n do
      routeLog.sites[#routeLog.sites + 1] = {map = 17, x = e.location.x, y = 0.5, id = e.id,
        hit = i <= hits and stamp or nil}
    end
  end
  passes(1, 0, 4)
  assert(#generate(true) == 4, 'Keep sparse sites and use persistent positions without a trail')
  passes(1, 0, 1)
  passes(2, 1, 5)
  passes(3, 4, 5)
  passes(4, 4, 5)
  local adaptive = generate(true)
  assert(#generate(false) == 4 and #adaptive == 3 and adaptive[1].x == 0.3,
    'Only adaptive routes skip poor sites and favor valuable gathers')
  for _, p in ipairs(adaptive) do assert(p.x ~= 0.1) end
  routeLog.sites = {}
  for i = 1, 4 do passes(i, 0, 5) end
  assert(#generate(true) == 2, 'Never prune below two eligible stops')
  assert(not H.MergeHerbStops(17, nil, nil, 2, nil, true), 'Do not relax the minimum gather count')
  I.ResetSites()
  m.mode = oldMode
  m.sessions, m.log = sessions, current
  H.settings, H.MapYards, H.Price = settings, yards, price
  I.Enabled, I.Server = enabled, server
end
