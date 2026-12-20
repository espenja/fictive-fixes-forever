-- Restore the plan and its appearance, not links, visibility or run statistics.
local _, addonTable = ...
local H = addonTable.Harvest
local R, S = H.Routes, H.Storage
local LIMIT, BYTES = 5, 256 * 1024
local fields = {"name", "herbs", "minVisits", "sources", "allSources", "rule", "exclusions",
  "adaptive", "mode", "radius", "closed", "recorded", "legacy", "color", "opacity", "thickness"}

-- The storage worker already compressed most saved geometry. Reuse its immutable
-- strings without keeping the archive table or loading the points into memory.
local function PackGeometry(route, key)
  local rows = rawget(route, key)
  if rows then return S.Pack(key, rows) end
  local block = route.archive and route.archive[key]
  return block and block.data
end

local function Size(version)
  return #version.settings + #version.points + (version.spawns and #version.spawns or 0) + #version.reason
end

function R.Remember(route, reason)
  local settings = {map = route.map, pointsCount = S.Count(route, "points"), spawnsCount = S.Count(route, "spawns")}
  for _, key in ipairs(fields) do settings[key] = route[key] end
  local version = {revision = route.revision or 1, at = time(), reason = reason,
    settings = S.Pack("catalog", {settings}), points = PackGeometry(route, "points"), spawns = PackGeometry(route, "spawns")}
  if not version.settings or not version.points or (S.Has(route, "spawns") and not version.spawns) then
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
    if draft.points and (draft.spawns or draft.spawnsCount == 0 and not version.spawns) then
      draft.pointsCount, draft.spawnsCount = nil, nil
      return draft
    end
  end
  return nil, "Cannot read this version. The saved route has not changed."
end

function R.RestoreRevision(route, version)
  local draft, err = R.ReadRevision(version)
  if not draft then return nil, err end
  local saved, problem = R.Remember(route, "Restore version " .. version.revision)
  if not saved then return nil, problem end
  for _, key in ipairs(fields) do route[key] = draft[key] end
  route.points, route.spawns = draft.points, draft.spawns
  R.Touch(route)
  S.Optimize()
  R.Changed()
  return true
end
