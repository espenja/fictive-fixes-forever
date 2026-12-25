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
          trail.trailSites = R.TrailSites(log, map)
          trail.sources = SourceIDs(selected)
          return trail
        end
      end
    end
    return nil, "No connected trail in this zone."
  end
  profession = R.Profession(context, profession)
  local resolved, err = R.ResolveRule(map, selected, herbs, rule, context, nil, profession)
  if err then return nil, err end
  local points, problem = H.MergeHerbStops(map, selected, resolved, minVisits or 1, nil, adaptive, context, profession)
  if problem then return nil, problem end
  if not points then return nil, "Need two distinct resource locations. Try more sessions or fewer filters." end
  local route = Draft(map, points, false, herbs, minVisits, profession)
  route.adaptive, route.rule = adaptive, rule
  route.sources = SourceIDs(selected)
  route.allSources = not selected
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
  copy.sources, copy.allSources = CopySet(master.sources), master.allSources
  copy.world, copy.mini, copy.closed = route.world, route.mini, route.closed
  copy.mode, copy.radius, copy.adaptive = route.mode, route.radius, route.adaptive
  copy.legacy, copy.opacity, copy.thickness = route.legacy, route.opacity, route.thickness
  copy.exclusions = CopyExclusions(route.exclusions)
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
  route.points, route.spawns, route.closed = draft.points, draft.spawns, draft.closed
  route.recorded, route.legacy, route.pendingUpdate = false, nil, nil
  R.Touch(route)
  if not deferRefresh then H.Storage.Optimize(); R.Changed() end
  return true
end

function R.UpdateDraft(route)
  if route.recorded then return nil, "Recorded trails cannot be recalculated." end
  local draft, err
  if route.parentID or route.rule then
    draft, err = R.Propose(route, not route.parentID)
  else
    -- Keep untagged locations from older plans whose sessions predate saved discoveries.
    local points, problem = H.MergeHerbStops(route.map, nil, route.herbs, route.minVisits or 1, route.spawns, route.adaptive, route)
    if problem then return nil, problem end
    if not points then return nil, "No matching recorded resources in this zone." end
    draft = Draft(route.map, points, false, route.herbs, route.minVisits, R.Profession(route))
    draft.adaptive, draft.allSources = route.adaptive, true
    draft, err = R.Plan(draft, points, route.mode, route.radius)
  end
  if not draft then return nil, err end
  draft.name = route.name
  return draft
end

function R.Trash(route)
  R.EndRunTracking(route)
  if R.QuickChoice(route.map) == route then R.SetQuickChoice(route.map, nil) end
  route.trashed = true
  R.Changed()
end

function R.Restore(route)
  route.trashed = nil
  R.Changed()
end

function R.Delete(route)
  if not route.trashed then return end
  for i, item in ipairs(R.items) do
    if item == route then
      for _, child in ipairs(R.items) do
        if child.parentID == route.id then
          child.parentID, child.sources, child.allSources = nil, CopySet(route.sources), route.allSources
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

function R.LoopDrafts(log, loops, legacy, mode)
  local profession = legacy and "herbs" or R.Profession(nil, mode)
  local drafts = {}
  for map, indexes in pairs(loops) do
    local points = {}
    for i, index in ipairs(indexes) do
      local p = log.route[index]
      points[i] = {map = map, x = p.x, y = p.y, profession = indexes.professions and indexes.professions[index] or profession}
    end
    local route = Draft(map, points, false, nil, 1, profession)
    route.name = H.FarmName(log)
    route.sources = SourceIDs({[log] = true})
    route.visibility = "always"
    drafts[map] = R.Plan(route, points, legacy and "Exact" or nil)
  end
  return drafts
end

function R.SaveLoops(drafts)
  for _, route in pairs(drafts) do Insert(route) end
  R.Changed()
end

function R.Load()
  local char = addonTable.Addon.db.char
  if not char.herbRoutes then
    char.herbRoutes = {serial = 0, items = {}, world = true, mini = true}
  end
  R.db, R.items = char.herbRoutes, char.herbRoutes.items
  R.ResetDiscoveryIndex()
  -- Older plans kept only the last set of waypoints. They are the only surviving baseline.
  for _, route in ipairs(R.items) do
    if not route.recorded and not H.Storage.Has(route, "spawns") then
      route.spawns = CopyPoints(route.points)
      route.mode, route.radius, route.legacy = "Exact", 0, true
    end
  end
  -- Migrate each previously saved plan once, before recording retention runs.
  for _, log in ipairs(M.sessions) do
    if log.loops then
      for _, route in pairs(R.LoopDrafts(log, log.loops, true)) do
        if log.follow ~= "loop" then route.visibility, route.enabled = "manual", false end
        Insert(route)
      end
      if log.follow == "loop" then log.follow = "pace" end
      log.loops = nil
    end
  end
end
