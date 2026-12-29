-- Sessions already contain mapped pickups. Keep only the yields and coordinates
-- for gathers outside a recording and for sessions the player deletes.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local detached = setmetatable({}, {__mode = "kv"})
R.knowledgeRevision = 0

local function NextSource()
  R.db.sourceSerial = (R.db.sourceSerial or 0) + 1
  return R.db.sourceSerial
end

function R.SourceID(log)
  if not log.routeSourceID then log.routeSourceID = NextSource() end
  return log.routeSourceID
end

-- Use the same page separator as session archives. Older discoveries are one page.
local function Pack(rows, check)
  if #rows <= 64 then return H.Storage.Pack("pickups", rows) end
  local parts = {}
  for first = 1, #rows, 64 do
    local page = {}
    for i = first, math.min(first + 63, #rows) do page[#page + 1] = rows[i] end
    if check then check() end
    local data, err = H.Storage.Pack("pickups", page)
    if not data then return nil, err end
    if check then
      check()
      local decoded, problem = H.Storage.Unpack("pickups", data)
      if not decoded or not H.Storage.Equal(page, decoded) then return nil, problem or "Discovery page mismatch" end
      check()
    end
    parts[#parts + 1] = data
  end
  return table.concat(parts, ":")
end

local function Store(log, rows)
  if #rows == 0 then return end
  local id = R.SourceID(log)
  local maps = {}
  for _, row in ipairs(rows) do maps[row.location.map] = true end
  local data = Pack(rows)
  local knowledge = R.db.knowledge or {}
  R.db.knowledge = knowledge
  knowledge[id] = {start = log.start, data = data, rows = not data and rows or nil, imported = log.imported,
    maps = maps, count = #rows}
  R.knowledgeRevision = R.knowledgeRevision + 1
  if log.imported then R.IndexImportedSites(rows) end
  if R.builder or R.discoveries then R.RefreshBuilder() end
  return id
end

function R.SitePages(key, block)
  local data, count, first = block.data, 0, 1
  return function()
    if type(data) ~= "string" or data == "" then return nil, "Missing archive data" end
    if first > #data + 1 then return end
    local last = data:find(":", first, true) or #data + 1
    local page, err = H.Storage.Unpack(key, data:sub(first, last - 1))
    if not page then return nil, err end
    count, first = count + #page, last + 1
    if block.count and (count > block.count or last > #data and count ~= block.count) then
      return nil, "Archive row count mismatch"
    end
    return page
  end
end

function R.ReadSitePages(key, block, consume)
  local nextPage = R.SitePages(key, block)
  while true do
    local page, err = nextPage()
    if err then return nil, err end
    if not page then return true end
    consume(page)
  end
end

-- Only a scheduled reader may migrate an old, unpaged block. Leave the source
-- intact until every replacement page has survived a round trip.
local function ReadSaved(id, saved, consume, check)
  if saved.rows then
    if saved.count and #saved.rows ~= saved.count then return nil, "Discovery row count mismatch" end
    consume(saved.rows)
    return true
  end
  local data = saved.data
  local legacy
  local ok, err = R.ReadSitePages("pickups", saved, function(page)
    if check then
      check()
      if #page > 64 and not data:find(":", 1, true) then legacy = page end
    end
    consume(page)
  end)
  if ok and legacy then
    local replacement, problem = Pack(legacy, check)
    if not replacement then
      H.Storage.db.problem = "Cannot split saved discoveries #" .. id .. ": " .. tostring(problem)
    elseif saved.data == data and not saved.rows then
      saved.data = replacement
      local log = detached[saved]
      if log and log.data == data then log.data = replacement end
    end
  end
  return ok, err
end

function R.ReadKnowledge(id, saved, consume, check)
  local ok, err = ReadSaved(id, saved, consume, check)
  if ok then return true end
  local message = "Cannot read saved discoveries #" .. id .. ": " .. tostring(err)
  if H.Storage.db then H.Storage.db.problem = message end
  return nil, message
end

local function Load(id, saved, check)
  local log = detached[saved]
  if log and log.data == saved.data then return log end
  local pickups
  local ok, err = R.ReadKnowledge(id, saved, function(page)
    if not pickups then pickups = page
    else for _, row in ipairs(page) do pickups[#pickups + 1] = row end end
  end, check)
  if not ok then return nil, err end
  -- A synchronous reader may have created the selected source while we yielded.
  log = detached[saved]
  if log and log.data == saved.data then return log end
  log = {knowledge = true, routeSourceID = id, start = saved.start, pickups = pickups, data = saved.data,
    name = saved.imported and "Imported discoveries" or "Saved discoveries", imported = saved.imported}
  detached[saved] = log
  return log
end

-- Keep an open page per map. Finish a whole visit before starting another
-- page, so split stacks and repeated strikes never count as extra visits.
local pages = {}
local function OpenPage(map, at)
  local knowledge = R.db.knowledge or {}
  R.db.knowledge = knowledge
  local page = pages[map]
  if page and knowledge[page.id] == page.saved then
    if page.saved.count < 64 then return page end
    if not addonTable.Work:Busy(R, "discovery") then
      local data = Pack(page.saved.rows)
      if data then page.saved.data, page.saved.rows = data, nil end
    end
  end
  local saved = {start = at, maps = {[map] = true}, rows = {}, count = 0}
  local id = NextSource()
  knowledge[id] = saved
  page = {id = id, saved = saved, log = Load(id, saved)}
  pages[map] = page
  return page
end

function R.SaveGather(e, site)
  local page = site.page or OpenPage(site.map, e.at)
  local saved, rows = page.saved, page.log.pickups
  -- A delayed material can belong to an earlier visit or a closed page.
  local index = #rows + 1
  if site.page then
    while rows[index - 1].visit ~= e.visit do index = index - 1 end
  end
  local row = {id = e.id, name = e.name, count = e.count, at = e.at, gathered = true,
    profession = e.profession, visit = e.visit, action = e.action, firstAction = e.firstAction,
    node = not site.page or nil, location = {map = site.map, x = site.x, y = site.y}}
  table.insert(rows, index, row)
  site.page = page
  saved.rows, saved.count, saved.data = rows, #rows, nil
  R.knowledgeRevision = R.knowledgeRevision + 1
  R.Discover(page.log, row)
end

function R.Sources(map, ids, check)
  if not R.db or not R.db.knowledge then return H.module.sessions end
  local list, problem = {}
  for id, saved in pairs(R.db.knowledge) do
    if (not ids or ids[id]) and (not map or not saved.maps or saved.maps[map]) then
      local log, err = Load(id, saved, check)
      if log then list[#list + 1] = log else problem = problem or err end
    end
    if check then check() end
  end
  addonTable.Work:Sort(list, function(a, b)
    if a.start == b.start then return a.routeSourceID < b.routeSourceID end
    return a.start < b.start
  end, check)
  -- Keep the live session last and the order of the user's history unchanged.
  for _, log in ipairs(H.module.sessions) do
    list[#list + 1] = log
    if check then check() end
  end
  return list, problem
end

-- A visit may span several actions. Anchor all its mapped yields to its first
-- known position, not the player's position on each loot message.
function R.GatherPoint(state, e, kind, log)
  local visit = state.visit
  if not visit or kind ~= state.kind or e.node or e.visit ~= visit.visit or not e.visit and not visit.node then
    state.visit, state.kind, state.point = e, kind, nil
  end
  state.point = state.point or e.location
  if not state.point and e.point then
    if state.lookup then state.point = state.lookup(e.point)
    elseif log.route then state.point = log.route[e.point] end
  end
  return state.point
end

function R.WalkGathered(log, map, callback, profession, check)
  local state = {}
  local rows = check and H.Storage.Rows(log, "pickups", check) or log.pickups
  if check and H.Storage.Has(log, "route") then
    local trail
    state.lookup = function(index)
      trail = trail or H.Storage.Rows(log, "route", check)
      return trail[index]
    end
  end
  for _, e in ipairs(rows) do
    if check then check() end
    local kind = H.Origin(e, log)
    if kind and (not profession or profession == "both" or profession == kind) then
      local point = R.GatherPoint(state, e, kind, log)
      if point and (not map or point.map == map) then callback(e, point, log, state.visit) end
    end
  end
end

function R.EachHerb(map, selected, callback, profession, check)
  local ids
  if selected and R.db and R.db.knowledge then
    ids = {}
    for log in pairs(selected) do if log.knowledge then ids[log.routeSourceID] = true end end
  end
  local sources, err = R.Sources(map, ids, check)
  if err then return nil, err end
  for _, log in ipairs(sources) do
    if check then check() end
    if not selected or selected[log] then R.WalkGathered(log, map, callback, profession, check) end
  end
  return true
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
  local ok, err = R.EachHerb(map, nil, function(e, point, log) Include(e.id, point, H.Origin(e, log)) end)
  if not ok then return nil, err end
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

-- A saved site has coordinates and a profession, but no reliable item or yield.
-- Stage every addition before changing the character's discoveries.
function R.RecoverRouteSites(check)
  local db, revision, items = R.db, R.knowledgeRevision, R.items
  local known, added, watched = {}, {}, {}
  local count, zones, skipped = 0, 0, 0
  local function Grid(map, kind)
    local grids = known[map]
    if not grids then grids = {}; known[map] = grids end
    if not grids[kind] then grids[kind] = {points = {}} end
    return grids[kind]
  end
  local function Known(p, kind)
    local points = Grid(p.map, kind).points
    points[#points + 1] = p
  end
  local ok, err = R.EachHerb(nil, nil, function(e, p, log)
    Known(p, H.Origin(e, log))
  end, nil, check)
  if not ok then return err end
  for _, list in pairs(db.recoveredSites or {}) do
    for _, p in ipairs(list) do Known(p, p.profession); check() end
  end
  local function Recover(map, p, kind)
    local grid = Grid(map, kind)
    if not grid.lookup then
      grid.lookup, grid.pending = R.SpawnLookup(map, grid.points), R.NewZone(map)
      grid.points = {}
    end
    if grid.lookup(p) then return end
    local index = #grid.points + 1
    grid.points[index] = p
    if not R.AddStop(grid.pending, grid.points, index) then grid.points[index] = nil; return end
    local list = added[map]
    if not list then
      list = {}
      for i, old in ipairs(db.recoveredSites and db.recoveredSites[map] or {}) do list[i] = old; check() end
      added[map], zones = list, zones + 1
    end
    list[#list + 1] = {map = map, x = p.x, y = p.y, profession = kind}
    count = count + 1
  end
  local function Scan(route)
    -- Legacy plans without site data copied waypoints into spawns on load.
    if route.legacy then skipped = skipped + 1; return end
    local key = route.recorded and "trailSites" or "spawns"
    local sites = H.Storage.Rows(route, key, check)
    if not sites then return end
    local uncertain
    for _, p in ipairs(sites) do
      local kind = p.profession or route.profession or "herbs"
      if kind == "both" and not p.profession then
        if not uncertain then skipped, uncertain = skipped + 1, true end
      else
        if kind == "herbs" or kind == "both" then Recover(route.map, p, "herbs") end
        if kind == "mining" or kind == "both" then Recover(route.map, p, "mining") end
      end
      check()
    end
  end
  for i, route in ipairs(items) do
    watched[i] = {route, route.revision}
    Scan(route)
    for _, version in ipairs(route.versions or {}) do
      local draft, problem = R.ReadRevision(version)
      if not draft then return problem end
      Scan(draft)
      check()
    end
    check()
  end
  local stale = "Routes or discoveries changed. Run recovery again."
  if R.db ~= db or revision ~= R.knowledgeRevision or #watched ~= #R.items then return stale end
  for i, pair in ipairs(watched) do
    if pair[1] ~= R.items[i] or pair[2] ~= pair[1].revision then return stale end
  end
  if count > 0 then
    db.recoveredSites = db.recoveredSites or {}
    for map, list in pairs(added) do db.recoveredSites[map] = list end
    R.knowledgeRevision = R.knowledgeRevision + 1
    R.RefreshBuilder()
  end
  local result = count == 0 and "No missing sites found." or ("Recovered %d sites in %d zones."):format(count, zones)
  if skipped > 0 then result = result .. (" Skipped %d unverified plans."):format(skipped) end
  return result
end

function R.Master(route)
  if route.parentID then
    for _, candidate in ipairs(R.items) do
      if candidate.id == route.parentID then return candidate end
    end
  end
  return route
end

