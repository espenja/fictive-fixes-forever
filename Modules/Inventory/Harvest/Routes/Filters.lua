-- Route filters use current quotes and inventory, not the value recorded at pickup.
local _, addonTable = ...
local H, targets = addonTable.Harvest, addonTable.HerbTargets
local R = H.Routes

local function ByName(a, b)
  if a.name == b.name then return a.id < b.id end
  return a.name < b.name
end

function R.HerbStats(map, selected, route, profession, observations, check)
  local rows, groups = {}, {}
  local _, err = R.EachHerb(map, selected, function(entry, point, log, visit)
    if R.IsExcluded(route, point) then return end
    local id = entry.id
    if observations then
      -- Preserve visit order without allocating a table per pickup.
      local i = #observations
      observations[i+1], observations[i+2], observations[i+3], observations[i+4] = id, point, log, visit
    end
    local group = groups[id]
    if not group then
      local row = {id = id, name = entry.name, price = H.Price(id) or false,
        locations = 0, count = 0, sessions = 0, visits = 0}
      group = {zone = R.NewZone(map), points = {}, row = row}
      rows[#rows + 1], groups[id] = row, group
    end
    local row = group.row
    local kind = H.Origin(entry, log)
    row.profession = row.profession and row.profession ~= kind and "both" or kind
    -- Imports prove only a location. Never use them as yield samples.
    if not log.imported then
      row.count = row.count + entry.count
      if group.log ~= log then group.log, row.sessions = log, row.sessions + 1 end
      if group.visit ~= visit then group.visit, row.visits = visit, row.visits + 1 end
    end
    local index = row.locations + 1
    group.points[index] = point
    if R.AddStop(group.zone, group.points, index) then row.locations = index end
  end, R.Profession(route, profession), check)
  if err then return nil, err end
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
