-- Read history once for both route discoveries and availability. A live gather
-- only touches its own zone or joins the queue behind the historical rows.
local _, addonTable = ...
local H = addonTable.Harvest
local R, M = H.Routes, H.module
local Work = addonTable.Work
local zones, pending, first, queued, incomplete

local function Failed(message)
  incomplete = true
  H.Storage.db.problem = message
end

local function Zone(map)
  local zone = zones[map]
  if not zone then
    local width, height = H.MapYards(map)
    zone = {width = width or 4500, height = height or 3000, scaled = width ~= nil, cells = {}}
    zones[map] = zone
  end
  return zone
end

-- Route stops merge within 15 yards per item. Availability needs a separate
-- set of cells because even adjacent veins can have independent passes.
local function Add(grid, id, p)
  local item = grid[id]
  if not item then
    item = R.NewZone(p.map)
    item.points = {}
    grid[id] = item
  end
  local i = #item.points + 1
  item.points[i] = p
  if R.AddStop(item, item.points, i) then return true end
  item.points[i] = nil
end

local function Include(p, id, kind, history)
  local zone = Zone(p.map)
  local grid = zone[kind]
  if not grid then grid = {}; zone[kind] = grid end
  if history then H.Insights.IndexSite(zone, p, id, kind) end
  return Add(grid, "sites", p), Add(grid, id, p)
end

local function Catalog(rows, check)
  for _, p in ipairs(rows) do
    local kind = p.profession or "herbs"
    Include(p, p.id, kind, true)
    if p.ids then
      for id in pairs(p.ids) do
        if id ~= p.id then Include(p, id, kind, true); check() end
      end
    end
    check()
  end
  coroutine.yield()
end

-- Legacy sessions may locate a pickup by trail index alone. Keep only the
-- current trail page instead of decoding the entire recording on demand.
local function TrailLookup(block)
  local nextPage, page, offset = R.SitePages("route", block), nil, 0
  local failed
  return function(index)
    if failed then return end
    if index <= offset then nextPage, page, offset = R.SitePages("route", block), nil, 0 end
    while not page or index > offset + #page do
      if page then offset = offset + #page end
      coroutine.yield()
      local err
      page, err = nextPage()
      if not page or block.count and offset + #page > block.count then
        failed = true
        Failed("Cannot index trail: " .. tostring(err or "Invalid trail index or count"))
        return
      end
    end
    return page[index - offset]
  end
end

local function Session(log, check)
  local pinned, archive = queued[log], log.archive
  -- Older catalogs omitted trail-only visits, even when they had other sites.
  if not pinned and H.Storage.CatalogComplete(log) then
    local catalog = rawget(log, "catalog")
    if catalog then return Catalog(catalog, check) end
    if archive and archive.catalog then
      return R.ReadSitePages("catalog", archive.catalog, function(page) Catalog(page, check) end)
    end
    return
  end
  -- A session can close before this step. Pin its raw rows and skip queued
  -- entries by identity: a delayed item lookup can confirm an earlier row.
  local state = {}
  local trail = rawget(log, "route")
  if trail then state.lookup = function(index) return trail[index] end
  elseif archive and archive.route then state.lookup = TrailLookup(archive.route) end
  local function Pickups(rows)
    for i = 1, #rows do
      local e = rows[i]
      local kind = not queued[e] and H.Origin(e, log)
      if kind then
        local p = R.GatherPoint(state, e, kind, log)
        if p then Include(p, e.id, kind, true) end
      end
      check()
    end
  end
  local rows = pinned or rawget(log, "pickups")
  if rows then return Pickups(rows) end
  if archive and archive.pickups then
    return R.ReadSitePages("pickups", archive.pickups, function(page) Pickups(page); coroutine.yield() end)
  end
  if rawget(log, "catalog") or archive and archive.catalog then Failed("Cannot verify sites without pickups") end
end

local function Gather(e, p, kind, summary)
  local site, item = Include(p, e.id, kind)
  if summary then
    -- A match proves a revisit. A miss proves nothing if a source failed.
    local status = not site and "known" or not incomplete and "new"
    R.RecordDiscovery(summary, e, p, kind, status, item)
  end
end

local function Build(check)
  local function Detached(rows)
    for _, e in ipairs(rows) do
      -- A live zone page can grow while this reader is suspended. Its new
      -- rows must go through the queue once, after the historical sites.
      if not queued[e] then Include(e.location, e.id, e.profession or "herbs") end
      check()
    end
    coroutine.yield()
  end
  if R.db and R.db.knowledge then
    for id, saved in pairs(R.db.knowledge) do
      local ok, err = R.ReadKnowledge(id, saved, Detached, check)
      if not ok then Failed(err) end
      check()
    end
  end
  for _, log in ipairs(M.sessions) do
    local _, err = Session(log, check)
    if err then Failed("Cannot index gathering sites: " .. tostring(err)) end
    check()
  end
  while first <= #pending do
    local entry = pending[first]
    if entry.review then entry.review() else Gather(entry.event, entry.point, entry.kind, entry.summary) end
    first = first + 1
    check()
  end
end

local function Finish()
  pending, first, queued = nil, nil, nil
end

local function Start()
  zones, pending, first, queued, incomplete = {}, {}, 1, {}, false
  Work:Run(R, "discovery", Build, Finish, function(message)
    Failed("Cannot index gathering sites: " .. tostring(message))
    R.ResetDiscoveryIndex()
  end)
end

function R.SiteZone(map, start)
  if not zones and start then Start() end
  if zones then return Zone(map) end
end

function R.IndexImportedSites(rows)
  for _, e in ipairs(rows) do
    local p = e.location
    if zones then Include(p, e.id, e.profession) end
    if e.node then
      for _, route in ipairs(R.items) do
        if route.base and route.map == p.map and not route.trashed then R.QueueBaseSite(route, p, e.profession) end
      end
    end
  end
end

function R.IndexGather(log, e, p, kind, summary)
  if not zones then
    if not summary then return end
    Start()
  end
  if not pending then return Gather(e, p, kind, summary) end
  queued[log], queued[e] = log.pickups, true
  pending[#pending + 1] = {event = e, point = p, kind = kind, summary = summary}
  local perf = addonTable.Perf
  if perf then perf:Count("Harvest.discovery.queued") end
end

function R.AfterDiscoveries(review)
  if pending then pending[#pending + 1] = {review = review} else review() end
end

function R.ClearSiteIndex()
  -- On shutdown we cannot finish decoding history. Keep affected routes
  -- reviewable without declaring an unverified location a new discovery.
  if pending then
    for i = first, #pending do
      local entry = pending[i]
      if entry.summary then R.RecordDiscovery(entry.summary, entry.event, entry.point, entry.kind, "queued", true) end
    end
  end
  Work:Cancel(R, "discovery")
  Finish()
  zones = nil
end
