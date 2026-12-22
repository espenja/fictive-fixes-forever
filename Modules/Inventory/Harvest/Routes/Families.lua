-- A family shares source observations, not its waypoints, filters or display settings.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes

local function Matches(list, p)
  if not list or not list[1] then return false end
  local w, h = H.MapYards(p.map)
  if not w then w, h = 4500, 3000 end
  for i, other in ipairs(list) do
    if other.map == p.map and ((other.x - p.x) * w)^2 + ((other.y - p.y) * h)^2 <= 225 then return i end
  end
end

function R.IsExcluded(route, p)
  if not R.db then return false end
  local zones = R.db.excludedZones
  if zones and Matches(zones[p.map], p) then return true end
  if not route then return false end
  if Matches(route.exclusions, p) then return true end
  return not not Matches(R.Master(route).familyExclusions, p)
end

function R.ExclusionList(route, scope)
  if scope == "Zone" then return R.db.excludedZones and R.db.excludedZones[route.map] end
  if scope == "Family" then return R.Master(route).familyExclusions end
  return route.exclusions
end

function R.Exclude(route, scope, point, reason)
  local list = R.ExclusionList(route, scope) or {}
  local index = Matches(list, point)
  if not reason and not index then return nil, "No matching exclusion." end
  if scope == "Route" then
    local ok, err = R.Remember(route, "Location exclusion")
    if not ok then return nil, err end
    route.exclusions = list
  elseif scope == "Family" then
    R.Master(route).familyExclusions = list
  else
    R.db.excludedZones = R.db.excludedZones or {}
    R.db.excludedZones[route.map] = list
  end
  if reason then
    list[index or #list + 1] = {map = point.map, x = point.x, y = point.y, reason = reason}
  else
    table.remove(list, index)
  end
  if scope == "Route" then R.Touch(route) end
  for _, other in ipairs(R.items) do
    if other == route or scope == "Zone" and other.map == route.map
        or scope == "Family" and R.Master(other) == R.Master(route) then other.pendingUpdate = true end
  end
  R.Changed()
  return true
end

function R.Touch(route)
  R.EndRunTracking(route)
  route.updated, route.tag = time(), nil
  route.revision = (route.revision or 1) + 1
  if not route.parentID then
    for _, child in ipairs(R.items) do
      if child.parentID == route.id then child.pendingUpdate = true end
    end
  end
end

function R.LinkedCopy(route)
  local copy = R.Duplicate(route, true)
  return copy
end

-- Review builds private drafts. A failed plan never replaces a route with too few stops.
function R.Propose(route, expand)
  local master = R.Master(route)
  local selected
  if not expand then selected = R.SourceSet(master) end
  local draft, err = R.Generate(route.map, selected, route.herbs, route.minVisits or 1,
    false, route.mode, route.radius, route.adaptive, route, route.rule)
  if not draft then return nil, err end
  draft.name = route.name
  return draft
end

function R.ReviewPlans(route, family, expand)
  local master = R.Master(route)
  local proposals = {}
  local function Add(target)
    local draft, err = R.Propose(target, expand)
    proposals[#proposals + 1] = {route = target, draft = draft, error = err, revision = target.revision}
  end
  if not family then Add(route); return proposals end
  if expand and not master.trashed then Add(master) end
  for _, child in ipairs(R.items) do
    if child.parentID == master.id and not child.trashed then Add(child) end
  end
  return proposals
end

function R.ApplyProposals(proposals)
  local changed, skipped = 0, 0
  for _, entry in ipairs(proposals) do
    local route = entry.route
    if entry.draft and not route.trashed and route.revision == entry.revision then
      local ok, err = R.ApplyFilters(route, entry.draft, nil, "Reviewed update")
      if ok then changed = changed + 1 else entry.error = err; skipped = skipped + 1 end
    else
      skipped = skipped + 1
    end
  end
  return changed, skipped
end

-- Index a zone only when a mapped gather can affect a saved route. Discard the
-- temporary index at session end; independent sources hold the lasting record.
local index, summaries = {}, {}
local function Add(grid, id, p)
  local herb = grid[id]
  if not herb then
    herb = R.NewZone(p.map)
    herb.points = {}
    grid[id] = herb
  end
  local i = #herb.points + 1
  herb.points[i] = p
  if R.AddStop(herb, herb.points, i) then return true end
  herb.points[i] = nil
end

function R.Discover(log, e)
  local p = e.location or (e.point and log.route and log.route[e.point])
  local kind = H.Origin(e, log)
  if not kind or not p or not R.items or not R.items[1] then return end
  local map = p.map
  local grid = index[map] and index[map][kind]
  if not grid then
    local relevant = false
    for _, route in ipairs(R.items) do
      if route.map == map and not route.trashed and (route.profession == "both" or R.Profession(route) == kind) then
        relevant = true
        break
      end
    end
    if not relevant then return end
    grid = {}
    index[map] = index[map] or {}
    index[map][kind] = grid
    R.EachHerb(map, nil, function(entry, point)
      if entry ~= e then
        Add(grid, entry.id, point)
        Add(grid, "sites", point)
      end
    end, kind)
  end
  if e.visit then
    if grid.visit == e.visit and grid.log == log then p = grid.anchor
    else grid.visit, grid.log, grid.anchor = e.visit, log, p end
  end
  local summary = summaries[map] or {new = 0, revisited = 0, affected = {}}
  summaries[map] = summary
  local newSite = Add(grid, "sites", p)
  if newSite then summary.new = summary.new + 1
  elseif e.node then summary.revisited = summary.revisited + 1 end
  if not Add(grid, e.id, p) then return end
  local affected = false
  for _, route in ipairs(R.items) do
    if route.map == map and not route.trashed and (route.profession == "both" or R.Profession(route) == kind)
        and (not route.herbs or route.rule or route.herbs[e.id])
        and not R.IsExcluded(route, p) then
      affected, summary.affected[route] = true, true
      route.pendingUpdate = true
    end
  end
  if affected and newSite and not H.settings().calm then
    addonTable.Addon:Print("New " .. R.ProfessionName(kind) .. " site: " .. e.name .. " · " .. R.ZoneName(map) .. ". Review it in Routes.")
  end
end

function R.ReviewDiscoveries()
  local new, revisited, routes = 0, 0, {}
  for _, summary in pairs(summaries) do
    new, revisited = new + summary.new, revisited + summary.revisited
    for route in pairs(summary.affected) do routes[#routes + 1] = route end
  end
  index, summaries = {}, {}
  if #routes > 0 and not H.settings().calm then R.OfferUpdates(routes, new, revisited) end
end

function R.ResetDiscoveryIndex()
  index, summaries = {}, {}
end
