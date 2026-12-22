-- Active and archived sessions already contain mapped pickups. Store a separate, compact
-- discovery record when that history goes away, never another copy of the full trail.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local detached = setmetatable({}, {__mode = "kv"})

function R.SourceID(log)
  if not log.routeSourceID then
    R.db.sourceSerial = (R.db.sourceSerial or 0) + 1
    log.routeSourceID = R.db.sourceSerial
  end
  return log.routeSourceID
end

local function Store(log, rows)
  if #rows == 0 then return end
  local id = R.SourceID(log)
  local data = H.Storage.Pack("pickups", rows)
  local knowledge = R.db.knowledge or {}
  R.db.knowledge = knowledge
  knowledge[id] = {start = log.start, data = data, rows = not data and rows or nil, imported = log.imported}
  return id
end

local function Load(id, saved)
  local log = detached[saved]
  if not log then
    local pickups = saved.rows or H.Storage.Unpack("pickups", saved.data)
    if not pickups then return end
    log = {knowledge = true, routeSourceID = id, start = saved.start, pickups = pickups,
      name = saved.imported and "Imported discoveries" or "Saved discoveries", imported = saved.imported}
    detached[saved] = log
  end
  return log
end

function R.Sources()
  if not R.db or not R.db.knowledge then return H.module.sessions end
  local list = {}
  for id, saved in pairs(R.db.knowledge) do
    local log = Load(id, saved)
    if log then list[#list + 1] = log end
  end
  table.sort(list, function(a, b)
    if a.start == b.start then return a.routeSourceID < b.routeSourceID end
    return a.start < b.start
  end)
  -- Keep the live session last and the order of the user's history unchanged.
  for _, log in ipairs(H.module.sessions) do list[#list + 1] = log end
  return list
end

-- A visit may span several actions. Anchor all its mapped yields to its first
-- known position, not the player's position on each loot message.
function R.WalkGathered(log, map, callback, profession)
  local visit, origin, point
  for _, e in ipairs(log.pickups) do
    local kind = H.Origin(e, log)
    if kind and (not profession or profession == "both" or profession == kind) then
      if not visit or kind ~= origin or e.node or e.visit ~= visit.visit or not e.visit and not visit.node then
        visit, origin, point = e, kind, nil
      end
      point = point or e.location or (e.point and log.route and log.route[e.point])
      if point and (not map or point.map == map) then callback(e, point, log, visit) end
    end
  end
end

function R.EachHerb(map, selected, callback, profession)
  for _, log in ipairs(R.Sources()) do
    if not selected or selected[log] then R.WalkGathered(log, map, callback, profession) end
  end
end

function R.KeepKnowledge(log)
  local rows, last = {}, nil
  R.WalkGathered(log, nil, function(e, p, _, visit)
    rows[#rows + 1] = {id = e.id, name = e.name, at = e.at, count = e.count,
      profession = H.Origin(e, log), visit = e.visit, action = e.action, firstAction = e.firstAction,
      node = visit ~= last or nil, gathered = true, location = {map = p.map, x = p.x, y = p.y}}
    last = visit
  end)
  return Store(log, rows)
end

function R.MergeKnowledge(map, rows)
  local grids, additions = {herbs = {}, mining = {}}, {}
  local function Include(id, point, profession)
    local grid = grids[profession][id]
    if not grid then
      grid = R.NewZone(map)
      grid.points = {}
      grids[profession][id] = grid
    end
    local index = #grid.points + 1
    grid.points[index] = point
    if R.AddStop(grid, grid.points, index) then return true end
    grid.points[index] = nil
  end
  R.EachHerb(map, nil, function(e, point, log) Include(e.id, point, H.Origin(e, log)) end)
  local now, lastSite, lastKind = time()
  for _, row in ipairs(rows) do
    local kind = row.profession or "herbs"
    if Include(row.id, row, kind) then
      local first = not row.site or row.site ~= lastSite or kind ~= lastKind
      additions[#additions + 1] = {id = row.id, name = C_Item.GetItemInfo(row.id) or ("Item #" .. row.id),
        profession = kind, node = first or nil, gathered = true, location = {x = row.x, y = row.y, map = map}}
      lastSite, lastKind = row.site, kind
    end
  end
  return Store({start = now, imported = true}, additions)
end

function R.Master(route)
  if route.parentID then
    for _, candidate in ipairs(R.items) do
      if candidate.id == route.parentID then return candidate end
    end
  end
  return route
end

function R.SourceSet(route)
  local ids = R.Master(route).sources
  if not ids then return end
  local selected = {}
  for _, log in ipairs(R.Sources()) do
    if ids[log.routeSourceID] then selected[log] = true end
  end
  return selected
end
