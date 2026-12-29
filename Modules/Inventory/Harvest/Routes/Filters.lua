-- Route filters use current quotes and inventory, not the value recorded at pickup.
local _, addonTable = ...
local H, targets = addonTable.Harvest, addonTable.HerbTargets
local R = H.Routes

local function ByName(a, b)
  if a.name == b.name then return a.id < b.id end
  return a.name < b.name
end

-- Both route windows share one ordered scan. Keep only the fields used by
-- filters, not decoded session histories or their trail and inventory data.
function R.ResourceCatalog(check)
  local cache = R.resourceCatalog
  if cache and cache.db == R.db and cache.sessions == H.module.sessions and cache.revision == R.knowledgeRevision then
    return cache.maps
  end
  local maps, lastLog, lastVisit, source, number = {}, nil, nil, nil, 0
  local revision = R.knowledgeRevision
  local _, err = R.EachHerb(nil, nil, function(entry, point, log, visit)
    if lastLog ~= log then
      lastLog, source = log, {imported = log.imported}
    end
    if lastVisit ~= visit then lastVisit, number = visit, number + 1 end
    local map = point.map
    local events = maps[map]
    if not events then events = {}; maps[map] = events end
    local i = #events
    events[i+1], events[i+2], events[i+3], events[i+4] = entry.id, point, source, number
    events[i+5], events[i+6] = entry.name or false, H.Origin(entry, log)
    events[i+7], events[i+8] = entry.count or 0, entry.at or false
  end, nil, check)
  if err then return nil, err end
  if revision == R.knowledgeRevision then
    R.resourceCatalog = {db = R.db, sessions = H.module.sessions, revision = revision, maps = maps}
  end
  return maps
end

local function Observe(rows, id, point, log, visit)
  local i = #rows
  rows[i+1], rows[i+2], rows[i+3], rows[i+4] = id, point, log, visit
end

function R.HerbStats(map, selected, route, profession, observations, check, browse, events, all)
  local rows, groups = {}, {}
  local function Include(id, point, log, visit, name, kind, count, at)
    if all and not R.IsExcluded(nil, point) then Observe(all, id, point, log, visit) end
    if profession and profession ~= "both" and profession ~= kind then return end
    if not browse and R.IsExcluded(route, point) then return end
    if observations then Observe(observations, id, point, log, visit) end
    local group = groups[id]
    if not group then
      local row = {id = id, name = name, price = H.Price(id) or false,
        locations = 0, count = 0, sessions = 0, visits = 0}
      group = {zone = R.NewZone(map), points = {}, row = row}
      if browse then row.sites = group.points end
      rows[#rows + 1], groups[id] = row, group
    end
    local row = group.row
    row.profession = row.profession and row.profession ~= kind and "both" or kind
    -- Imports prove only a location. Never use them as yield samples.
    if not log.imported then
      row.count = row.count + count
      if browse and at and (not row.last or at >= row.last) then
        row.last, row.latest = at, point
      end
      if group.log ~= log then group.log, row.sessions = log, row.sessions + 1 end
      if group.visit ~= visit then group.visit, row.visits = visit, row.visits + 1 end
    end
    local index = row.locations + 1
    group.points[index] = point
    if R.AddStop(group.zone, group.points, index) then row.locations = index else group.points[index] = nil end
  end
  profession = R.Profession(route, profession)
  if events then
    for i = 1, #events, 8 do
      Include(events[i], events[i+1], events[i+2], events[i+3], events[i+4], events[i+5], events[i+6], events[i+7])
      if check then check() end
    end
  else
    local _, err = R.EachHerb(map, selected, function(entry, point, log, visit)
      Include(entry.id, point, log, visit, entry.name, H.Origin(entry, log), entry.count, entry.at)
    end, profession, check)
    if err then return nil, err end
  end
  addonTable.Work:Sort(rows, ByName, check)
  return rows
end

local function ByPrice(a, b)
  if a.price == b.price then return ByName(a, b) end
  return a.price > b.price
end

-- All active rules must match. Pins add resources without taking a place in the top N.
function R.ResolveRule(map, selected, herbs, rule, route, rows, profession)
  if not rule then return herbs end
  local result, ranked = {}, rule.top and {}
  for id in pairs(herbs or {}) do result[id] = true end
  local required, inventory
  if rule.low or rule.plan then
    local settings = H.settings()
    inventory = settings.goalRealm and targets.Realm or targets.Bag
    if rule.plan then
      local list = settings.goalList and targets.Find(settings.goalList)
      if not list then return result, "Choose a saved craft list in Harvest goals first." end
      local ids, amounts = targets.Requirements(list)
      if #ids == 0 then return result, "Save craft quantities for the selected Herb Panel list first." end
      required = amounts
    end
  end
  local priced = rule.minUnit or rule.minNode or rule.top
  if not rows then
    local err
    rows, err = R.HerbStats(map, selected, route, profession)
    if err then return nil, err end
  end
  for _, row in ipairs(rows) do
    local id, price = row.id, row.price
    if not result[id] and (not priced or price) and (not required or required[id])
      and (not rule.minUnit or price >= rule.minUnit)
      and (not rule.minNode or row.visits > 0 and 1.0 * price * row.count >= 1.0 * rule.minNode * row.visits) then
      local owned = inventory and inventory(id)
      if inventory and owned == nil then return result, "Realm counts unavailable. Check Harvest goals." end
      if (not rule.low or owned < rule.low) and (not required or owned < required[id]) then
        if ranked then ranked[#ranked + 1] = row else result[id] = true end
      end
    end
  end
  if ranked then
    table.sort(ranked, ByPrice)
    for i = 1, math.min(rule.top, #ranked) do result[ranked[i].id] = true end
  end
  return result
end
