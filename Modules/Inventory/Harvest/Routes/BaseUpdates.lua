-- Add discoveries to the saved loop without rebuilding history or moving manual bends.
local _, addonTable = ...
local H, Work = addonTable.Harvest, addonTable.Work
local R = H.Routes

-- Keep the original saved flag for existing routes, revisions and backups.
-- It controls automatic additions only, never which sites are read.
function R.CanAutoAdd(route, profession, herbs, rule, visits)
  return profession == "both" and not herbs and not rule and visits == 1
    and not (route and (route.parentID or route.adaptive or route.recorded))
end

local function Automatic(route)
  return route.base and R.CanAutoAdd(route, route.profession, route.herbs, route.rule, route.minVisits or 1)
end

local function Busy(route)
  local run = R.ActiveRun()
  return route.needsDetour or run and run.route == route or R.EditingPoints(route)
    or R.builder and R.builder.editing == route
end

-- Insert on the leg with the least extra travel, including the closing leg.
local function Insert(points, site, zone, check)
  local function Distance(a, b)
    return math.sqrt(((a.x - b.x) * zone.width)^2 + ((a.y - b.y) * zone.height)^2)
  end
  local best, cost = 0, math.huge
  local previous = points[1]
  local from = Distance(previous, site)
  for i = 2, #points + 1 do
    local p = points[i] or points[1]
    local to = Distance(p, site)
    local extra = from + to - Distance(previous, p)
    if extra < cost then best, cost = i, extra end
    previous, from = p, to
    check()
  end
  table.insert(points, best, {map = site.map, x = site.x, y = site.y})
end

local function Extend(route, additions, check)
  local zone, sites, points = R.NewZone(route.map), {}, nil
  for i, p in ipairs(H.Storage.Rows(route, "spawns", check)) do
    sites[i] = p
    R.AddStop(zone, sites, i)
    check()
  end
  local changed, replan = false, false
  for i = 1, #additions do
    local site = additions[i]
    if not R.IsExcluded(route, site) then
      local n = #sites + 1
      sites[n] = site
      local added, index = R.AddStop(zone, sites, n)
      if added then
        local blocked = R.BlockedSite(route, site)
        if not blocked and route.mode and route.mode ~= "Exact" then
          replan = true
        elseif not blocked then
          if not points then
            points = {}
            for i, p in ipairs(H.Storage.Rows(route, "points", check)) do points[i] = p; check() end
          end
          Insert(points, site, zone, check)
        end
        changed = true
      else
        sites[n] = nil
        local p = sites[index]
        if p.profession ~= "both" and (p.profession or "herbs") ~= site.profession then
          sites[index] = {map = p.map, x = p.x, y = p.y, profession = "both"}
          changed = true
        end
      end
    end
    check()
  end
  if not changed then return end
  if replan then
    if R.ManualPoints(route) then
      local source = H.Storage.Rows(route, "points", check)
      local path, _, ignored = R.PreserveManualPath(route, sites, route.mode, route.radius, source,
        route.ignoreUnreachable, R.ManualAnchors(route, source))
      return sites, path, ignored
    end
    local draft = {map = route.map, blocked = route.blocked, ignoreUnreachable = route.ignoreUnreachable}
    if R.Plan(draft, sites, route.mode, route.radius) then return sites, draft.points, draft.ignoredSpawns, draft.closed end
    return sites
  end
  if points then points = R.ClearPath(route, points) else points = route.points end
  return sites, points, route.ignoredSpawns
end

function R.ResumeSiteUpdates(route)
  if not route.newSites or Busy(route) or Work:Busy(route, "siteUpdates") then return end
  Work:Run(route, "siteUpdates", function(check)
    while route.newSites and not Busy(route) do
      if route.trashed or not Automatic(route) then route.newSites = nil; return end
      local batch, revision = route.newSites, route.revision
      local count = #batch
      local sites, points, ignored, closed = Extend(route, batch, check)
      if route.newSites == batch and #batch == count and route.revision == revision and not Busy(route) and not route.trashed then
        if not sites then route.newSites = nil; return end
        if not points or not R.Remember(route, "New gathering sites") then
          route.newSites, route.pendingUpdate = nil, true
          R.RefreshManager()
          if not H.settings().calm then addonTable.Addon:Print(route.name .. ": Could not add new sites. Use Review update in Routes.") end
          return
        end
        route.newSites = nil
        route.points, route.spawns, route.ignoredSpawns = points, sites, ignored
        if closed ~= nil then route.closed = closed end
        R.Touch(route)
        H.Storage.Optimize()
        R.Changed()
        R.RefreshRoutePreview(route)
      end
    end
  end, nil, function(message)
    route.pendingUpdate = true
    addonTable.Addon:Print("Cannot add sites to route: " .. message)
  end)
end

function R.QueueSiteUpdate(route, p, kind, status)
  if not Automatic(route) then return false end
  if status == "known" then return true end
  local list = route.newSites or {}
  route.newSites = list
  list[#list + 1] = {map = p.map, x = p.x, y = p.y, profession = kind}
  R.ResumeSiteUpdates(route)
  return true
end
