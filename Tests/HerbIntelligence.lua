do
  local oldLog, oldSessions, oldPrice, oldInfo = m.log, m.sessions, H.Price, C_Item.GetItemInfo
  local oldMode = m.mode
  m.mode = 'herbs'
  local oldServer, oldBucket, oldNearby, oldEnabled, oldPrint = I.Server, I.Bucket, I.Nearby, I.Enabled, print
  local first, second, active = {}, {}, {}
  m.sessions, m.log = {first, second, active}, active
  local stamp = time()
  I.Server = function() return stamp, 4, 0, 20261216 end
  local dream, ice = 13463, 13467
  local quotes = {[dream] = 10000, [ice] = 30000}
  local herbNames = {[dream] = 'Dreamfoil', [ice] = 'Icecap'}
  C_Item.GetItemInfo = function(id) return herbNames[id] end
  H.Price = function(id) return quotes[id] or false end
  local function Bucket(log, area, duration, nodes, id)
    local b = {at = stamp - (log == first and 172800 or 86400), day = log == first and 2 or 3,
      date = log == first and 20261214 or 20261215, hour = 23, zone = area, sub = 'Hills',
      seconds = duration, nodes = nodes, value = nodes * 5000}
    if id then b.herbs, b.herbValues = {[id] = nodes}, {[id] = b.value} end
    log.observations = log.observations or {}
    table.insert(log.observations, b)
    return b
  end
  local function Find(rows, label)
    for _, row in ipairs(rows) do if row.left == label then return row end end
  end
  local function Has(text, part) return text:find(part, 1, true) end

  local gather = Bucket(first, 'Valley', 1200, 6, dream)
  gather.watched, gather.encounters, gather.gatherers = 1200, 4, 2
  gather.friendly, gather.hostile, gather.repeatPlayers, gather.peak, gather.visibleSeconds = 3, 1, 1, 2, 600
  local dry = Bucket(first, 'Valley', 1800, 0)
  local other = Bucket(first, 'Valley', 600, 2, ice)
  gather.route, dry.route, other.route = 'Loop v1', 'Loop v1', 'Loop v2'
  local rows = I.IntelRows('Schedule', {group = 'Herb'})
  local dreamRow = Find(rows, 'Dreamfoil')
  assert(dreamRow.right == H.Money(60000) .. '/hr' and Has(dreamRow.detail, '6.0 herbs/hr'))
  assert(Has(dreamRow.detail, H.Money(30000)) and Has(Find(rows, 'Icecap').detail, '2.0 herbs/hr'))
  rows = I.IntelRows('Schedule', {group = 'Route', herb = dream})
  assert(Has(Find(rows, 'Loop v1').detail, '7.2 herbs/hr') and Has(Find(rows, 'Loop v2').detail, '0.0 herbs/hr'))
  rows = I.IntelRows('Competition', {group = 'Route'})
  assert(Find(rows, 'Loop v1').right == '12.0 sightings/hr' and Has(Find(rows, 'Loop v1').detail, '6.0 gatherers/hr'))
  assert(Has(rows[2].left, '0.50') and Has(rows[2].detail, '3 friendly') and Has(rows[2].detail, '1 hostile'))
  assert(Find(rows, 'Loop v2').right == 'Not observed', 'Unwatched time is not zero sightings')

  -- Both professions share two hours of searching, but only one hour was watched.
  local ore, crystal = 10620, 12363
  quotes[ore], quotes[crystal] = 10000, 800000
  herbNames[crystal] = 'Arcane Crystal'
  local mixed = Bucket(first, 'Field', 3600, 2)
  mixed.watched, mixed.encounters = 3600, 5
  mixed.actions, mixed.value = 4, 1900000
  mixed.herbs = {[dream] = 120, [ore] = 5, [crystal] = 1}
  mixed.byProfession = {
    herbs = {nodes = 1, actions = 1, value = 1100000, herbs = {[dream] = 120}},
    mining = {nodes = 1, actions = 3, value = 800000, herbs = {[ore] = 5, [crystal] = 1},
      herbValues = {[ore] = 50000, [crystal] = 750000}},
  }
  Bucket(first, 'Field', 3600, 0).byProfession = {}
  rows = I.IntelRows('Schedule', {zone = 'Field', group = 'Profession', mode = 'both'})
  assert(Find(rows, 'Herbalism').right == H.Money(600000) .. '/hr')
  assert(Find(rows, 'Mining').right == H.Money(425000) .. '/hr')
  assert(Find(rows, 'Shared observation time').right == '5.0 sightings/hr')
  rows = I.IntelRows('Schedule', {zone = 'Field', mode = 'both'})
  assert(rows[1].right == H.Money(1025000) .. '/hr' and Has(rows[1].detail, H.Money(950000)))
  assert(Has(rows[2].left, '4 actions') and Has(rows[2].right, '63.000 materials/node'))
  rows = I.IntelRows('Schedule', {zone = 'Field', mode = 'mining', group = 'Herb'})
  local rare = Find(rows, 'Arcane Crystal')
  assert(rare and Has(rare.detail, '0.5 materials/hr') and Has(rare.detail, H.Money(375000)))
  assert(not Find(rows, 'Dreamfoil'))
  assert(#I.IntelRows('Schedule', {zone = 'Valley', mode = 'mining'}) == 0, 'Legacy data lacks Mining coverage')

  first.observations = {}
  for _, log in ipairs({first, second}) do
    local past = Bucket(log, 'Valley', 1800, 12, dream)
    past.watched, past.encounters = 1800, 2
    Bucket(log, 'Peak', 1800, 6, ice)
    Bucket(log, 'Unpriced', 1800, 100, 13465)
    Bucket(log, 'Old', 1800, 100, ice).at = stamp - 40 * 86400
    Bucket(log, 'Weekend', 1800, 100, ice).day = 7
    Bucket(log, 'Noon', 1800, 100, ice).hour = 12
  end
  Bucket(first, 'Lucky', 300, 100, ice)
  local live = Bucket(active, 'Valley', 1199, 1, dream)
  live.hour, live.day, live.at, live.date = 0, 4, stamp, 20261216
  live.watched, live.encounters = 1199, 15
  I.Bucket, I.Nearby = function() return live end, function() return 2 end
  rows = I.IntelRows('Best zones', {})
  assert(Find(rows, '#1  Peak').right == H.Money(360000) .. '/hr', 'Compare current prices across midnight')
  assert(Find(rows, '#2  Valley').right == H.Money(240000) .. '/hr', 'Exclude the active session from history')
  assert(Find(rows, 'Not ranked: Unpriced').right == 'Missing quotes')
  assert(Find(rows, 'Not ranked: Lucky') and Find(rows, 'Not ranked: Old'))
  assert(Find(I.IntelRows('Best zones', {day = 'weekend'}), '#1  Weekend'))
  assert(Find(I.IntelRows('Best zones', {hour = 12}), '#1  Noon'))
  quotes[ice] = 10000
  assert(Find(I.IntelRows('Best zones', {}), '#1  Valley'), 'Refresh auction prices on the next report')
  quotes[ice] = 30000

  local messages, enabled = {}, true
  I.Enabled = function(key) return key == 'alerts' and enabled end
  print = function(message) messages[#messages + 1] = message end
  local each, scans = I.Each, 0
  I.Each = function(...)
    scans = scans + 1
    return each(...)
  end
  I.CheckAlert()
  assert(#messages == 0 and scans == 0, 'No history scan or warning before twenty observed minutes')
  live.seconds, live.watched = 1200, 1200
  rows = I.IntelRows('Live', {})
  assert(Has(Find(rows, 'Outlook').detail, 'higher than usual') and Find(rows, 'Consider Peak'))
  live.watched, live.encounters = nil, nil
  assert(Has(Find(I.IntelRows('Live', {}), 'Outlook').detail, 'Not enough player observations'))
  live.watched, live.encounters, live.nodes, live.herbs[dream] = 1200, 15, 8, 8
  scans = 0
  I.CheckAlert()
  I.CheckAlert()
  assert(scans == 1, 'Repeated alerts in the same server hour reuse earlier sessions')
  I.Each = each
  assert(#messages == 0 and Has(Find(I.IntelRows('Live', {}), 'Outlook').detail, 'on pace'))
  quotes[dream] = 1000
  assert(Has(Find(I.IntelRows('Live', {}), 'Outlook').detail, 'prices are lower'))
  quotes[dream] = 10000
  live.nodes, live.herbs[dream], enabled = 1, 1, false
  I.CheckAlert()
  assert(#messages == 0)
  enabled = true
  I.CheckAlert()
  I.CheckAlert()
  assert(#messages == 1 and Has(messages[1], 'Consider Peak'), 'Only one warning per slow session')

  first.pickups, second.pickups, active.pickups = {}, {}, {}
  for i = 1, 80 do Bucket(first, 'Hill ' .. i, 60, 1, dream) end
  active = {pickups = {}}
  m.log, m.sessions[3] = active, active
  live = Bucket(active, 'Valley', 1200, 1, dream)
  I.CheckAlert()
  assert(#messages == 1, 'Large alert comparisons must not run in the sample callback')
  live.zone = 'Peak'
  drainWork(I, 'alert')
  assert(#messages == 1, 'Do not deliver a warning for a zone the player left')
  live.zone = 'Valley'
  I.CheckAlert()
  drainWork(I, 'alert')
  assert(#messages == 2 and Has(messages[2], 'Consider Peak'), 'A stale alert must not silence the current zone')
  local view = I.Open()
  assert(view.empty.shown and not view.results and Has(view.empty.text, 'Preparing'))
  view.tabs.Schedule.scripts.OnClick()
  drainWork(view, 'report')
  assert(Find(view.results, 'Hill 80') and view.rows[1].shown, 'Only the latest report may publish')
  assert(view.filters.zone.values[1] == false and view.filters.zone.values[2] == 'Hill 1')
  view.tabs.Competition.scripts.OnClick()
  I.Close()
  drainWork(view, 'report')
  assert(not view.results and not view.names and not view.filter and not view.filters.zone.values
    and not view.filters.herb.labels, 'Closing Insights releases report and filter data even during a refresh')
  m.mode = oldMode
  m.log, m.sessions, H.Price, C_Item.GetItemInfo = oldLog, oldSessions, oldPrice, oldInfo
  I.Server, I.Bucket, I.Nearby, I.Enabled, print = oldServer, oldBucket, oldNearby, oldEnabled, oldPrint
end
