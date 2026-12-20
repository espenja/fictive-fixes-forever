-- Store independent route copies, revisions, visibility choices and Trash.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local R = {}
H.Routes = R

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
    result[i] = {x = p.x, y = p.y, map = p.map, gap = p.gap}
  end
  return result
end

local function Draft(map, points, recorded, herbs, minVisits)
  return {map = map, name = R.ZoneName(map), points = points, recorded = recorded or false,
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
    if not log.routeSourceID then
      R.db.sourceSerial = (R.db.sourceSerial or 0) + 1
      log.routeSourceID = R.db.sourceSerial
    end
    ids[log.routeSourceID] = true
  end
  return ids
end

function R.Generate(map, selected, herbs, minVisits, recorded, mode, radius, adaptive)
  if not map then return nil, "Choose a zone." end
  if recorded then
    local log = selected and next(selected)
    if not log or next(selected, log) or not log.route then return nil, "Choose one recorded session." end
    local points = Trails(log, map)[map]
    if points then
      for i = 2, #points do
        if not points[i].gap then
          local trail = Draft(map, points, true)
          trail.sources = SourceIDs(selected)
          return trail
        end
      end
    end
    return nil, "No connected trail in this zone."
  end
  local points = H.MergeHerbStops(map, selected, herbs, minVisits or 1, nil, adaptive)
  if not points then return nil, "Need two distinct herb locations. Try more sessions or fewer filters." end
  local route = Draft(map, points, false, herbs, minVisits)
  route.adaptive = adaptive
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

function R.Duplicate(route)
  local copy = {}
  for k, v in pairs(route) do if k ~= "archive" then copy[k] = v end end
  copy.name = route.name .. " (copy)"
  copy.color = {unpack(route.color)}
  copy.herbs = CopySet(route.herbs)
  copy.sources = CopySet(route.sources)
  copy.points = CopyPoints(route.points)
  if route.spawns then copy.spawns = CopyPoints(route.spawns) end
  copy.visibility, copy.enabled = "manual", false
  return R.Save(copy)
end

-- Replace only the plan. Keep the route identity, map visibility and style of the edited copy.
function R.ApplyFilters(route, draft)
  route.name, route.herbs, route.minVisits = draft.name, draft.herbs, draft.minVisits
  route.sources, route.allSources = draft.sources, draft.allSources
  route.adaptive, route.mode, route.radius = draft.adaptive, draft.mode, draft.radius
  route.points, route.spawns, route.closed = draft.points, draft.spawns, draft.closed
  route.recorded, route.legacy = false, nil
  route.revision, route.tag = (route.revision or 1) + 1, nil
  H.Storage.Optimize()
  R.Changed()
end

function R.Update(route)
  if route.recorded then return nil, "Recorded trails cannot be recalculated." end
  local points = H.MergeHerbStops(route.map, nil, route.herbs, route.minVisits, route.spawns, route.adaptive)
  if not points then return nil, "No matching recorded herbs in this zone." end
  local planned, err = R.Plan(route, points, route.mode, route.radius)
  if not planned then return nil, err end
  -- Update from history explicitly adds all retained sessions, unlike editing filters.
  route.sources, route.allSources = nil, true
  route.revision, route.tag = (route.revision or 1) + 1, nil
  H.Storage.Optimize()
  R.Changed()
  return true
end

function R.Trash(route)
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
    trail.sources = SourceIDs({[log] = true})
    Insert(trail)
  end
  H.DropRoute(log)
  R.Changed()
end

function R.LoopDrafts(log, loops, legacy)
  local drafts = {}
  for map, indexes in pairs(loops) do
    local points = {}
    for i, index in ipairs(indexes) do
      local p = log.route[index]
      points[i] = {map = map, x = p.x, y = p.y}
    end
    local route = Draft(map, points)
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
