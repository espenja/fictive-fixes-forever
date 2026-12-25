-- Read history once for both route discoveries and availability. A live gather
-- only touches its own zone or joins the queue behind the historical rows.
local _, addonTable = ...
local H = addonTable.Harvest
local R, M = H.Routes, H.module
local zones, frame, worker, pending, first, queued
local yield = coroutine.yield
local budget = 64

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

local remaining
local function Tick()
  remaining = remaining - 1
  if remaining <= 0 then yield() end
end

local function Catalog(rows)
  for _, p in ipairs(rows) do
    local kind = p.profession or "herbs"
    Include(p, p.id, kind, true)
    if p.ids then
      for id in pairs(p.ids) do
        if id ~= p.id then Include(p, id, kind, true); Tick() end
      end
    end
    Tick()
  end
end

local function Detached(rows)
  for _, e in ipairs(rows) do
    Include(e.location, e.id, e.profession or "herbs")
    Tick()
  end
  yield()
end

-- Legacy sessions may locate a pickup by trail index alone. Keep only the
-- current trail page instead of decoding the entire recording on demand.
local function TrailLookup(block)
  local nextPage, page, offset = R.SitePages("route", block), nil, 0
  return function(index)
    if index <= offset then nextPage, page, offset = R.SitePages("route", block), nil, 0 end
    while not page or index > offset + #page do
      if page then offset = offset + #page end
      yield()
      local err
      page, err = nextPage()
      if not page then
        if err then H.Storage.db.problem = "Cannot index trail: " .. tostring(err) end
        return
      end
    end
    return page[index - offset]
  end
end

local function Session(log)
  local pinned = queued[log]
  local catalog = not pinned and rawget(log, "catalog")
  if catalog then return Catalog(catalog) end
  local archive = log.archive
  if not pinned and archive and archive.catalog then
    return R.ReadSitePages("catalog", archive.catalog, function(page) Catalog(page); yield() end)
  end
  -- A session can close before this step. Pin its raw rows and skip queued
  -- entries by identity: a delayed item lookup can confirm an earlier row.
  local state = {}
  if archive and archive.route then state.lookup = TrailLookup(archive.route) end
  local function Pickups(rows)
    for i = 1, #rows do
      local e = rows[i]
      local kind = not queued[e] and H.Origin(e, log)
      if kind then
        local p = R.GatherPoint(state, e, kind, log)
        if p then Include(p, e.id, kind, true) end
      end
      Tick()
    end
  end
  local rows = pinned or rawget(log, "pickups")
  if rows then return Pickups(rows) end
  if archive and archive.pickups then
    return R.ReadSitePages("pickups", archive.pickups, function(page) Pickups(page); yield() end)
  end
end

local function Apply(entry)
  if entry.review then return entry.review() end
  local site, item = Include(entry.point, entry.event.id, entry.kind)
  if entry.summary then R.RecordDiscovery(entry.summary, entry.event, entry.point, entry.kind, site, item) end
end

local function Build()
  if R.db and R.db.knowledge then
    for id, saved in pairs(R.db.knowledge) do
      R.ReadKnowledge(id, saved, Detached)
      Tick()
    end
  end
  for _, log in ipairs(M.sessions) do
    local _, err = Session(log)
    if err then H.Storage.db.problem = "Cannot index gathering sites: " .. tostring(err) end
    Tick()
  end
  while first <= #pending do
    Apply(pending[first])
    first = first + 1
    Tick()
  end
end

local function Stop()
  if frame then frame:Hide() end
  worker, pending, first, queued = nil, nil, nil, nil
end

function R.StepDiscoveryIndex()
  if not worker then return end
  local perf = addonTable.Perf
  local start = perf and perf:Start()
  remaining = budget
  local ok, err = coroutine.resume(worker)
  if perf then
    perf:Count("Harvest.discovery.rows", budget - remaining)
    perf:Finish("Harvest.discovery.step", start)
  end
  if not ok then
    R.ResetDiscoveryIndex()
    error(err)
  end
  if coroutine.status(worker) == "dead" then Stop(); return end
  return true
end

local function Update()
  if not InCombatLockdown() then R.StepDiscoveryIndex() end
end

local function Start()
  if not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnUpdate", Update)
  end
  zones, pending, first, queued = {}, {}, 1, {}
  worker = coroutine.create(Build)
  frame:Show()
end

function R.SiteZone(map, start)
  if not zones and start then Start() end
  if zones then return Zone(map) end
end

function R.IndexImportedSites(rows)
  if not zones then return end
  for _, e in ipairs(rows) do Include(e.location, e.id, e.profession) end
end

function R.IndexGather(log, e, p, kind, summary)
  if not zones then
    if not summary then return end
    Start()
  end
  if not worker then
    local site, item = Include(p, e.id, kind)
    if summary then R.RecordDiscovery(summary, e, p, kind, site, item) end
    return
  end
  queued[log], queued[e] = log.pickups, true
  pending[#pending + 1] = {event = e, point = p, kind = kind, summary = summary}
  local perf = addonTable.Perf
  if perf then perf:Count("Harvest.discovery.queued") end
end

function R.AfterDiscoveries(review)
  if worker then pending[#pending + 1] = {review = review} else review() end
end

function R.ClearSiteIndex()
  -- On shutdown we cannot finish decoding history. Keep affected routes
  -- reviewable without declaring an unverified location a new discovery.
  if pending then
    for i = first, #pending do
      local entry = pending[i]
      if entry.summary then R.RecordDiscovery(entry.summary, entry.event, entry.point, entry.kind, false, true) end
    end
  end
  Stop()
  zones = nil
end
