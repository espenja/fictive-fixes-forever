-- Store independent route copies, revisions, visibility choices and Trash.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local R = {}
H.Routes = R

-- A missing filter on an old route means all herbs, not all resources.
function R.Profession(route, override)
  local mode = override or (route and (route.profession or "herbs")) or "both"
  return mode == "all" and "both" or mode
end

function R.ProfessionName(mode)
  return mode == "both" and "All resources" or H.modeNames[mode or "herbs"]
end

function R.ZoneName(map)
  local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
  return info and info.name or ("Map " .. map)
end

local function CopySet(set)
  if not set then return end
  local result = {}
  for key, value in pairs(set) do if value then result[key] = true end end
  return result
end

local function CopyPoints(points)
  local result = {}
  for i, p in ipairs(points) do
    result[i] = {x = p.x, y = p.y, map = p.map, gap = p.gap, profession = p.profession}
  end
  return result
end

local function Draft(map, points, recorded, herbs, minVisits, profession)
  return {map = map, name = R.ZoneName(map), points = points, recorded = recorded or false,
    profession = profession or "both",
    closed = not recorded and #points > 2, herbs = CopySet(herbs), minVisits = minVisits or 1,
    world = true, mini = true, visibility = "zone", enabled = true,
    ignoreUnreachable = H.settings().ignoreUnreachable or false,
    color = {1, 0.78, 0.18}, opacity = 0.9, thickness = 2}
end

-- Keep map boundaries and gaps, but no references to the original session.
local function Trails(log, onlyMap)
  local trails = {}
  local last
  for _, p in ipairs(log.route) do
    if not onlyMap or onlyMap == p.map then
      local points = trails[p.map]
      if not points then points = {}; trails[p.map] = points end
      local gap = #points > 0 and (last ~= p.map or p.gap)
      points[#points + 1] = {x = p.x, y = p.y, map = p.map, gap = gap or nil}
    end
    last = p.map
  end
  return trails
end

-- Session indexes change when history is deleted. Two sessions can also start in the same second.
local function SourceIDs(selected)
  if not selected then return end
  local ids = {}
  for log in pairs(selected) do
    ids[R.SourceID(log)] = true
  end
  return ids
end

function R.Generate(map, selected, herbs, minVisits, recorded, mode, radius, adaptive, context, rule, profession)
  if not map then return nil, "Choose a zone." end
  if recorded then
    local log = selected and next(selected)
    if not log or next(selected, log) or not log.route then return nil, "Choose one recorded session." end
    local points = Trails(log, map)[map]
    if points then
      for i = 2, #points do
        if not points[i].gap then
          local trail = Draft(map, points, true)
          local path, problem = R.ClearPath(trail, points)
          if not path then return nil, problem end
          trail.points = path
          trail.trailSites = R.TrailSites(log, map)
          trail.sources = SourceIDs(selected)
          return trail
        end
      end
    end
    return nil, "No connected trail in this zone."
  end
  profession = R.Profession(context, profession)
  local resolved, err = R.ResolveRule(map, nil, herbs, rule, context, nil, profession)
  if err then return nil, err end
  local points, problem = H.MergeHerbStops(map, nil, resolved, minVisits or 1, nil, adaptive, context, profession)
  if problem then return nil, problem end
  if not points then return nil, "Need two distinct resource locations. Gather in this zone or loosen the filters." end
  local route = Draft(map, points, false, herbs, minVisits, profession)
  route.adaptive, route.rule = adaptive, rule
  route.blocked = context and context.blocked
  if context and context.ignoreUnreachable ~= nil then route.ignoreUnreachable = context.ignoreUnreachable end
  route.base = context and context.base
  route.allSources = true
  local preserve = context and R.ManualPoints and R.ManualPoints(context)
  if preserve and R.PreserveManualPath then
    if not mode then mode, radius = R.DefaultPlan(map) end
    radius = radius or H.settings().detectionYards or 0
    local source = H.Storage.Rows(context, "points") or context.points
    route.manualAnchors = R.ManualAnchors(context, source)
    local path, problem, ignored = R.PreserveManualPath(context, points, mode, radius,
      source, route.ignoreUnreachable, route.manualAnchors)
    if not path then return nil, problem end
    route.mode, route.radius, route.spawns = mode, radius, points
    route.closed = R.PathClosed(context, H.Storage.Rows(context, "points") or context.points)
    route.ignoredSpawns = ignored
    route.points, route.closed, route.manualPoints = path, route.closed, true
    return route
  end
  return R.Plan(route, points, mode, radius)
end

function R.Changed()
  R.RefreshMaps()
  R.RefreshManager()
end

local function Insert(route)
  R.db.serial = R.db.serial + 1
  route.id = R.db.serial
  route.revision, route.tag = 1, nil
  route.updated = time()
  route.name = route.name:gsub("|", ""):match("^%s*(.-)%s*$")
  if route.name == "" then route.name = R.ZoneName(route.map) end
  R.items[#R.items + 1] = route
  H.Storage.Optimize()
end

function R.Save(draft)
  local points, problem = R.ClearPath(draft, draft.points)
  if not points then return nil, problem end
  draft.points = points
  if not draft.recorded then draft.closed = R.PathClosed(draft, points) end
  Insert(draft)
  R.Changed()
  return draft
end

local function CopyExclusions(list)
  if not list then return end
  local copy = {}
  for i, p in ipairs(list) do copy[i] = {map = p.map, x = p.x, y = p.y, reason = p.reason} end
  return copy
end

function R.Duplicate(route, linked)
  local master = R.Master(route)
  local copy = Draft(route.map, CopyPoints(route.points), route.recorded, route.herbs, route.minVisits, R.Profession(route))
  if route.trailSites then copy.trailSites = CopyPoints(route.trailSites) end
  copy.parentID = linked and master.id or nil
  if route.recorded then copy.sources = CopySet(route.sources) else copy.allSources = true end
  copy.world, copy.mini, copy.closed = route.world, route.mini, route.closed
  copy.mode, copy.radius, copy.adaptive = route.mode, route.radius, route.adaptive
  copy.legacy, copy.opacity, copy.thickness = route.legacy, route.opacity, route.thickness
  copy.exclusions = CopyExclusions(route.exclusions)
  copy.blocked = CopySet(route.blocked)
  copy.base = route.base
  copy.manualPoints = R.ManualPoints(route)
  copy.manualAnchors = R.ManualPoints(route) and R.ManualAnchors(route, copy.points) or nil
  copy.ignoreUnreachable = route.ignoreUnreachable
  if route.ignoredSpawns then
    copy.ignoredSpawns = {}
    for i, index in ipairs(route.ignoredSpawns) do copy.ignoredSpawns[i] = index end
  end
  if not linked then copy.familyExclusions = CopyExclusions(master.familyExclusions) end
  if route.rule then
    copy.rule = {}
    for key, value in pairs(route.rule) do copy.rule[key] = value end
  end
  copy.name = route.name .. " (copy)"
  copy.color = {unpack(route.color)}
  if route.spawns then copy.spawns = CopyPoints(route.spawns) end
  copy.visibility, copy.enabled = "manual", false
  return R.Save(copy)
end

-- Replace only the plan. Keep the route identity, map visibility and style of the edited copy.
function R.ApplyFilters(route, draft, style, reason, deferRefresh)
  local points, problem = R.ClearPath(draft, draft.points)
  if not points then return nil, problem end
  local ok, err = R.Remember(route, reason or "Edit filters")
  if not ok then return nil, err end
  if style then
    route.color = {unpack(style.color)}
    route.opacity, route.thickness = style.opacity, style.thickness
  end
  route.rule, route.profession, route.trailSites = draft.rule, draft.profession, nil
  route.name, route.herbs, route.minVisits = draft.name, draft.herbs, draft.minVisits
  route.sources, route.allSources = draft.sources, draft.allSources
  route.adaptive, route.mode, route.radius = draft.adaptive, draft.mode, draft.radius
  route.points, route.spawns, route.closed = points, draft.spawns, R.PathClosed(draft, points)
  route.ignoreUnreachable, route.ignoredSpawns = draft.ignoreUnreachable, draft.ignoredSpawns
  route.blocked, route.needsDetour = draft.blocked, nil
  route.base = draft.base
  route.manualPoints = R.ManualPoints(draft)
  route.manualAnchors = draft.manualAnchors and CopyPoints(draft.manualAnchors)
  route.recorded, route.legacy, route.pendingUpdate = false, nil, nil
  R.Touch(route)
  if not deferRefresh then H.Storage.Optimize(); R.Changed() end
  return true
end

function R.UpdateDraft(route)
  if route.recorded then return nil, "Recorded trails cannot be recalculated." end
  local draft, err
  if route.parentID or route.rule or route.base then
    draft, err = R.Propose(route)
  else
    -- Keep untagged locations from older plans whose sessions predate saved discoveries.
    local points, problem = H.MergeHerbStops(route.map, nil, route.herbs, route.minVisits or 1, route.spawns, route.adaptive, route)
    if problem then return nil, problem end
    if not points then return nil, "No matching recorded resources in this zone." end
    draft = Draft(route.map, points, false, route.herbs, route.minVisits, R.Profession(route))
    draft.adaptive, draft.allSources = route.adaptive, true
    draft.closed = R.PathClosed(route, H.Storage.Rows(route, "points") or route.points)
    draft.blocked, draft.ignoreUnreachable = route.blocked, route.ignoreUnreachable
    if R.ManualPoints(route) and R.PreserveManualPath then
      local path, ignored
      local source = H.Storage.Rows(route, "points") or route.points
      draft.manualAnchors = R.ManualAnchors(route, source)
      path, err, ignored = R.PreserveManualPath(route, points, route.mode, route.radius,
        source, route.ignoreUnreachable, draft.manualAnchors)
      if path then
        draft.mode, draft.radius, draft.spawns = route.mode, route.radius, points
        draft.ignoredSpawns = ignored
        draft.points, draft.closed, draft.manualPoints = path, draft.closed, true
      else return nil, err end
    else
      draft, err = R.Plan(draft, points, route.mode, route.radius)
    end
  end
  if not draft then return nil, err end
  draft.ignoreUnreachable = route.ignoreUnreachable
  draft.name = route.name
  if R.ManualPoints(route) then draft.manualPoints = true end
  return draft
end

function R.Trash(route)
  R.EndRunTracking(route)
  if R.QuickChoice(route.map) == route then R.SetQuickChoice(route.map, nil) end
  route.trashed = true
  R.Changed()
end

function R.Restore(route)
  local points, problem = R.ClearPath(route, route.points)
  if not points then return nil, problem end
  route.points, route.closed = points, R.PathClosed(route, route.points)
  route.trashed, route.needsDetour = nil, nil
  R.ResumeBase(route)
  R.Changed()
  return true
end

function R.Delete(route)
  if not route.trashed then return end
  for i, item in ipairs(R.items) do
    if item == route then
      for _, child in ipairs(R.items) do
        if child.parentID == route.id then
          child.parentID = nil
          child.familyExclusions = CopyExclusions(route.familyExclusions)
        end
      end
      R.ForgetPerformance(route)
      table.remove(R.items, i)
      R.Changed()
      return
    end
  end
end

function R.TrashRecording(log)
  for map, points in pairs(Trails(log)) do
    local trail = Draft(map, points, true)
    trail.name, trail.trashed = H.FarmName(log), true
    trail.trailSites = R.TrailSites(log, map)
    trail.sources = SourceIDs({[log] = true})
    Insert(trail)
  end
  H.DropRoute(log)
  R.Changed()
end

-- Playback chooses the zones to show, not the pickups used to plan them.
function R.LoopDrafts(log, mode)
  local drafts, errors = {}, {}
  for _, point in ipairs(log.route) do
    local map = point.map
    if map and not drafts[map] and not errors[map] then
      local route, err = R.Generate(map, nil, nil, 1, false, nil, nil, nil, nil, nil, mode)
      if route then route.visibility = "always" end
      drafts[map], errors[map] = route, err
    end
  end
  return drafts, errors
end

local function MigrateLoops(log)
  for map, indexes in pairs(log.loops) do
    local points = {}
    for i, index in ipairs(indexes) do
      local p = log.route[index]
      points[i] = {map = map, x = p.x, y = p.y, profession = "herbs"}
    end
    local route = Draft(map, points, false, nil, 1, "herbs")
    route.name, route.allSources = H.FarmName(log), true
    if log.follow == "loop" then route.visibility = "always" else route.visibility, route.enabled = "manual", false end
    if R.Plan(route, points, "Exact") then Insert(route) end
  end
end

function R.SaveLoops(drafts)
  for _, route in pairs(drafts) do
    local points, err = R.ClearPath(route, route.points)
    if not points then return nil, err end
    route.points, route.closed = points, route.closed
  end
  for _, route in pairs(drafts) do Insert(route) end
  R.Changed()
  return true
end

function R.Load()
  local char = addonTable.Addon.db.char
  if not char.herbRoutes then
    char.herbRoutes = {serial = 0, items = {}, world = true, mini = true}
  end
  R.db, R.items = char.herbRoutes, char.herbRoutes.items
  R.UpgradeBlockGrid(R.db)
  R.ResetDiscoveryIndex()
  -- Older plans kept only the last set of waypoints. They are the only surviving baseline.
  for _, route in ipairs(R.items) do
    if not route.recorded and not H.Storage.Has(route, "spawns") then
      route.spawns = CopyPoints(route.points)
      route.mode, route.radius, route.legacy = "Exact", 0, true
    end
    R.ResumeBase(route)
  end
  -- Migrate each previously saved plan once, before recording retention runs.
  for _, log in ipairs(M.sessions) do
    if log.loops then
      MigrateLoops(log)
      if log.follow == "loop" then log.follow = "pace" end
      log.loops = nil
    end
  end
end
