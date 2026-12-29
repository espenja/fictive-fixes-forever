-- Restore the plan and its appearance, not links, visibility or run statistics.
local _, addonTable = ...
local H = addonTable.Harvest
local R, S = H.Routes, H.Storage
local LIMIT, BYTES = 5, 256 * 1024
local fields = {"name", "profession", "herbs", "minVisits", "sources", "allSources", "base", "rule", "exclusions",
  "adaptive", "mode", "radius", "closed", "recorded", "legacy", "color", "opacity", "thickness", "manualPoints",
  "ignoreUnreachable", "ignoredSpawns", "manualAnchors"}

-- The storage worker already compressed most saved geometry. Reuse its immutable
-- strings without keeping the archive table or loading the points into memory.
local function PackGeometry(route, key)
  local rows = rawget(route, key)
  if rows then return S.Pack(key, rows) end
  local block = route.archive and route.archive[key]
  return block and block.data
end

local function Size(version)
  return #version.settings + #version.points + (version.spawns and #version.spawns or 0)
    + (version.trailSites and #version.trailSites or 0) + #version.reason
end

function R.Remember(route, reason)
  local settings = {map = route.map, pointsCount = S.Count(route, "points"), spawnsCount = S.Count(route, "spawns")}
  for _, key in ipairs(fields) do settings[key] = route[key] end
  settings.manualPoints = R.ManualPoints(route)
  settings.trailSiteCount = S.Count(route, "trailSites")
  local version = {revision = route.revision or 1, at = time(), reason = reason, profession = route.profession,
    settings = S.Pack("catalog", {settings}), points = PackGeometry(route, "points"),
    spawns = PackGeometry(route, "spawns"), trailSites = PackGeometry(route, "trailSites")}
  if not version.settings or not version.points or (S.Has(route, "spawns") and not version.spawns)
      or (S.Has(route, "trailSites") and not version.trailSites) then
    return nil, "Could not save the current route to history."
  end
  local bytes = Size(version)
  if bytes > BYTES then return nil, "This route exceeds the 256 KiB history limit." end
  local versions = route.versions or {}
  local keep = 0
  for i = 1, math.min(#versions, LIMIT - 1) do
    bytes = bytes + Size(versions[i])
    if bytes > BYTES then break end
    keep = i
  end
  for i = #versions, keep + 1, -1 do versions[i] = nil end
  table.insert(versions, 1, version)
  route.versions = versions
  route.manualPoints = settings.manualPoints
  return true
end

local function UnpackGeometry(key, data, count)
  if not data then return end
  local rows
  for part in data:gmatch("[^:]+") do
    local page = S.Unpack(key, part)
    if not page then return end
    if not rows then rows = page
    else for _, point in ipairs(page) do rows[#rows + 1] = point end end
  end
  if rows and #rows == count then return rows end
end

-- Always decode a private draft. A failed read must leave both the route and its history intact.
function R.ReadRevision(version)
  local settings = S.Unpack("catalog", version.settings)
  local draft = settings and settings[1]
  if draft then
    draft.points = UnpackGeometry("points", version.points, draft.pointsCount)
    draft.spawns = UnpackGeometry("spawns", version.spawns, draft.spawnsCount)
    draft.trailSites = UnpackGeometry("trailSites", version.trailSites, draft.trailSiteCount)
    if draft.points and (draft.spawns or draft.spawnsCount == 0 and not version.spawns)
        and (draft.trailSites or (draft.trailSiteCount or 0) == 0 and not version.trailSites) then
      draft.pointsCount, draft.spawnsCount, draft.trailSiteCount = nil, nil, nil
      return draft
    end
  end
  return nil, "Cannot read this version. The saved route has not changed."
end

local function CopyAnchors(points)
  local copy = {}
  for i, point in ipairs(points or {}) do
    copy[i] = {map = point.map, x = point.x, y = point.y}
  end
  return copy
end

local function CountPoint(counts, point, delta)
  local map = point.map or false
  local byMap = counts[map]
  if not byMap then byMap = {}; counts[map] = byMap end
  local byX = byMap[point.x]
  if not byX then byX = {}; byMap[point.x] = byX end
  byX[point.y] = (byX[point.y] or 0) + delta
end

local function MarkPoint(points, point)
  local byMap = points[point.map or false]
  if not byMap then byMap = {}; points[point.map or false] = byMap end
  local byX = byMap[point.x]
  if not byX then byX = {}; byMap[point.x] = byX end
  byX[point.y] = true
end

local function HasPoint(points, point)
  local byMap = points[point.map or false]
  local byX = byMap and byMap[point.x]
  return byX and byX[point.y]
end

local function MarkAddedPoints(before, after, changed)
  local counts = {}
  for _, point in ipairs(before) do CountPoint(counts, point, 1) end
  for _, point in ipairs(after) do
    local byMap = counts[point.map or false]
    local byX = byMap and byMap[point.x]
    local count = byX and byX[point.y] or 0
    if count > 0 then byX[point.y] = count - 1
    else MarkPoint(changed, point) end
  end
end

function R.ManualAnchors(route, points)
  if route.manualAnchors then return CopyAnchors(route.manualAnchors) end
  if not R.ManualPoints(route) then return {} end
  points = points or S.Rows(route, "points") or route.points or {}
  local versions, changed, foundEdit = route.versions or {}, {}, false
  local complete = true
  for i, version in ipairs(versions) do
    if version.reason == "Edit waypoints" then
      foundEdit = true
      local before = R.ReadRevision(version)
      local after = i == 1 and points or (R.ReadRevision(versions[i - 1]))
      if before and before.points and (i == 1 or after and after.points) then
        MarkAddedPoints(before.points, i == 1 and points or after.points, changed)
      else
        complete = false
      end
    end
  end
  if not foundEdit or not complete then return CopyAnchors(points) end

  local anchors, emitted = {}, {}
  for _, point in ipairs(points) do
    if HasPoint(changed, point) and not HasPoint(emitted, point) then
      MarkPoint(emitted, point)
      anchors[#anchors + 1] = {map = point.map, x = point.x, y = point.y}
    end
  end
  return anchors
end

function R.RestoreRevision(route, version)
  local draft, err = R.ReadRevision(version)
  if not draft then return nil, err end
  draft.blocked = route.blocked
  local points, failure = R.ClearPath(draft, draft.points)
  if not points then return nil, failure end
  local saved, problem = R.Remember(route, "Restore version " .. version.revision)
  if not saved then return nil, problem end
  for _, key in ipairs(fields) do route[key] = draft[key] end
  route.points, route.spawns, route.trailSites = points, draft.spawns, draft.trailSites
  route.closed, route.needsDetour = R.PathClosed(draft, points), nil
  R.Touch(route)
  S.Optimize()
  R.Changed()
  return true
end
