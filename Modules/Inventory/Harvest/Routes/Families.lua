-- A family shares exclusions, not its waypoints, filters or display settings.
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
  R.ResumeSiteUpdates(route)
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
function R.Propose(route, existing)
  local draft, err = R.Generate(route.map, route.herbs, route.minVisits or 1,
    route.mode, route.radius, route, route.rule, nil, existing)
  if not draft then return nil, err end
  draft.name = route.name
  return draft
end

function R.ReviewEntry(route, master, draft, err, dependency)
  return {route = route, draft = draft, error = err, revision = route.revision,
    master = master, masterRevision = master.revision, dependency = dependency}
end

function R.ReviewPlans(route, family, expand)
  local master = R.Master(route)
  local proposals = {}
  local function Add(target, dependency)
    local draft, err
    if master.trashed and expand or dependency and not dependency.draft then
      err = "The master route cannot be updated."
    else
      draft, err = R.Propose(target)
    end
    local entry = R.ReviewEntry(target, master, draft, err, dependency)
    proposals[#proposals + 1] = entry
    return entry
  end
  if not family and not (expand and route ~= master) then Add(route); return proposals end
  local dependency = expand and Add(master)
  for _, child in ipairs(R.items) do
    if child.parentID == master.id and not child.trashed and (family or child == route) then Add(child, dependency) end
  end
  return proposals
end

function R.ApplyProposals(proposals)
  local changed, applied = 0, {}
  for _, entry in ipairs(proposals) do
    local route = entry.route
    local master = entry.master
    local ready = entry.dependency and applied[entry.dependency]
      or not entry.dependency and master.revision == entry.masterRevision
    if entry.draft and ready and not route.trashed and route.revision == entry.revision and R.Master(route) == master then
      local ok, err = R.ApplyFilters(route, entry.draft, nil, "Reviewed update", true)
      if ok then applied[entry], changed = true, changed + 1 else entry.error = err end
    end
  end
  if changed > 0 then H.Storage.Optimize(); R.Changed() end
  return changed, #proposals - changed
end

local summaries, anchor = {}, {}

local function Relevant(route, map, kind)
  return route.map == map and not route.trashed and (route.profession == "both" or R.Profession(route) == kind)
end

function R.Discover(log, e)
  R.resourceCatalog = nil
  if not log.knowledge then R.knowledgeRevision = R.knowledgeRevision + 1 end
  if R.builder or R.discoveries then R.RefreshBuilder() end
  local kind = H.Origin(e, log)
  if not kind then return end
  if anchor.log ~= log then anchor = {log = log} end
  local p = R.GatherPoint(anchor, e, kind, log)
  if not p then return end
  R.RefreshPendingSites(p.map)
  local summary = summaries[p.map]
  if not summary and R.items then
    for _, route in ipairs(R.items) do
      if Relevant(route, p.map, kind) then
        summary = {new = 0, revisited = 0, affected = {}}
        summaries[p.map] = summary
        break
      end
    end
  end
  R.IndexGather(log, e, p, kind, summary)
end

function R.RecordDiscovery(summary, e, p, kind, status, newItem)
  if status == "new" then summary.new = summary.new + 1
  elseif status == "known" and e.node then summary.revisited = summary.revisited + 1 end
  if not newItem then return end
  local affected = false
  for _, route in ipairs(R.items) do
    if Relevant(route, p.map, kind) and (not route.herbs or route.rule or route.herbs[e.id])
        and not R.IsExcluded(route, p) and not (status and R.QueueSiteUpdate(route, p, kind, status)) then
      affected, summary.affected[route] = true, true
      route.pendingUpdate = true
    end
  end
  if affected and status == "new" and not H.settings().calm then
    addonTable.Addon:Print("New " .. R.ProfessionName(kind) .. " site: " .. e.name .. " · " .. R.ZoneName(p.map) .. ". Review it in Routes.")
  end
end

function R.ReviewDiscoveries()
  local finished = summaries
  summaries, anchor = {}, {}
  if not next(finished) then return end
  R.AfterDiscoveries(function()
    local new, revisited, routes = 0, 0, {}
    for _, summary in pairs(finished) do
      new, revisited = new + summary.new, revisited + summary.revisited
      for route in pairs(summary.affected) do routes[#routes + 1] = route end
    end
    if #routes > 0 and not H.settings().calm then R.OfferUpdates(routes, new, revisited) end
  end)
end

function R.ResetDiscoveryIndex()
  addonTable.Work:Cancel(R, "resourceCatalog")
  R.resourceCatalog = nil
  R.ClearSiteIndex()
  summaries, anchor = {}, {}
end
