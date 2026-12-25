-- Index finished sessions and replace their data only after validating each archive page.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local S = {deflate = LibStub("LibDeflate")}
H.Storage = S
local version = 1
local streams = {pickups=true, route=true, sites=true, observations=true, quotes=true, points=true, spawns=true, catalog=true, trailSites=true}
local history = {"pickups", "route", "catalog", "observations", "sites", "quotes"}
local library = {"points", "spawns", "trailSites"}
local summaries = {"observations", "sites", "quotes"}
local min = math.min
local cache = setmetatable({}, {__mode="v"})
local Clock = GetTimePreciseSec and function() return GetTimePreciseSec() * 1000 end or debugprofilestop
local frame, job, deadline, remaining, current

-- Check only at Lua call sites, never inside a protected codec call or __index.
-- The work limit also bounds a slice when the clock is coarse or resets.
local function Check()
  remaining = remaining - 1
  if remaining <= 0 or Clock() >= deadline then coroutine.yield() end
end

function S.Release()
  wipe(cache)
  H.ReleaseHistory()
end

-- Only the printable blocks and the small index enter SavedVariables. The weak
-- cache is outside the saved objects, so opening a window cannot duplicate data.
local function Read(block, key, check)
  local cached = cache[block]
  if cached then return cached end
  local list = {}
  local data = block.data
  local first = 1
  while first <= #data do
    local last = data:find(":", first, true) or #data + 1
    local part, err = S.Unpack(key, data:sub(first, last - 1))
    if not part then return nil, err end
    for _, row in ipairs(part) do list[#list+1] = row end
    first = last + 1
    if check then check() end
  end
  if #list ~= block.count then return nil, "Archive row count mismatch" end
  cache[block] = list
  return list
end

local function Source(owner, key)
  local archive = rawget(owner, "archive")
  return rawget(owner, key) or (archive and archive[key])
end

local function Rows(owner, key, check)
  local block = Source(owner, key)
  if not block or rawget(owner, key) then return block end
  local rows, err = Read(block, key, check)
  if not rows then
    S.db.problem = "Cannot read " .. key .. ": " .. tostring(err)
    error(S.db.problem)
  end
  return rows
end

local meta = {}
function meta.__index(owner, key)
  if streams[key] then return Rows(owner, key) end
end

function meta.__newindex(owner, key, value)
  if streams[key] then
    local archive = rawget(owner, "archive")
    if archive then archive[key] = nil end
  end
  rawset(owner,key,value)
end

function S.Has(owner, key)
  return rawget(owner,key) ~= nil or (owner.archive and owner.archive[key] ~= nil)
end

function S.Count(owner, key)
  local rows = rawget(owner,key)
  if rows then return #rows end
  local block = owner.archive and owner.archive[key]
  return block and block.count or 0
end

local function EmptySummary(log)
  return {count=0, nodes=0, actions=0, value=0, seconds=log.seconds, start=log.start, total=0}
end

function S.Summary(log, mode)
  mode = mode or M.mode
  if not log or mode == "all" then return log end
  local herbs, mining = log.herbSummary, log.miningSummary
  if not herbs then return H.View(log, mode) end
  if mode == "mining" then return mining or EmptySummary(log) end
  -- Older archives indexed only tagged pickups. Unfiltered herb-only logs
  -- already have the correct totals in the session header.
  if not herbs.actions and not log.filtered and not log.allLoot then herbs = log end
  if not herbs.actions then herbs.actions = herbs.nodes end
  if mode == "herbs" or not mining then return herbs end
  if herbs.total == 0 then return mining end
  return {start=log.start, seconds=log.seconds, total=herbs.total + mining.total,
    count=herbs.count + mining.count, nodes=herbs.nodes + mining.nodes,
    actions=herbs.actions + mining.actions, value=herbs.value + mining.value,
    missing=herbs.missing or mining.missing}
end

function S.HerbNames(log, mode)
  mode = mode or M.mode
  if log.herbNames then
    if mode == "mining" then return log.miningNames or {} end
    -- Old herb-only archives have an empty name index because they had no
    -- gathering tags. Fill it only when the user opens the resource filter.
    if not log.filtered and not log.allLoot and not next(log.herbNames) then
      for _, e in ipairs(log.pickups) do log.herbNames[e.id] = e.name end
    end
    if mode == "herbs" or not log.miningNames then return log.herbNames end
    local names = {}
    for id, name in pairs(log.herbNames) do names[id] = name end
    for id, name in pairs(log.miningNames) do names[id] = name end
    return names
  end
  local names = {}
  for _, e in ipairs(log.pickups) do
    local origin = H.Origin(e, log)
    if origin and (mode == "all" or mode == "both" or origin == mode) then names[e.id] = e.name end
  end
  return names
end

-- Old sessions can contain both a city stop and outdoor farming. Keep all other rows in order.
local function WithoutCities(rows, check)
  local kept
  for index, row in ipairs(rows) do
    if check and index % 32 == 0 then check() end
    if H.IsCity(row.zone, row.map, row.sub) then
      if not kept then
        kept = {}
        for i = 1, index - 1 do
          kept[i] = rows[i]
          if check and i % 128 == 0 then check() end
        end
      end
    elseif kept then kept[#kept+1] = row end
  end
  return kept
end

local function CleanCityInsights(log, check)
  if log.cityChecked then return true end
  for _, key in ipairs(summaries) do
    local source = Source(log, key)
    local rows = Rows(log, key, check)
    local kept = rows and WithoutCities(rows, check)
    if source ~= Source(log, key) then return false end
    if kept then
      log[key] = #kept > 0 and kept or nil
      log.pending = nil
      if key == "observations" then log.choices, log.encounters = nil, nil end
    end
  end
  log.cityChecked = true
  return true
end

function S.EachChoice(fn)
  for _, log in ipairs(M.sessions) do
    -- The user may open Insights before the background pass reaches this session.
    CleanCityInsights(log)
    for _, b in ipairs(log.choices or log.observations or {}) do fn(b) end
  end
end

-- Spatial catalog is independent of the movement recording and loot archive.
-- Group identical gathered positions within a session, retaining visit counts.
local function Catalog(log, pickups, check)
  local sites, seen = {}, {}
  local count, site, visit = 0
  for i, e in ipairs(pickups) do
    if check and i % 32 == 0 then check() end
    local p = e.location
    if p then count = count + 1 end
    if e.node then
      site, visit = nil, e.visit
      local origin = p and H.Origin(e, log)
      if origin then
        local key = ("%s:%d:%.6f:%.6f"):format(origin,p.map,p.x,p.y)
        site = seen[key]
        if not site then
          site = {map=p.map, x=p.x, y=p.y, id=e.id, profession=origin, visits=0}
          sites[#sites+1], seen[key] = site, site
        end
        site.visits = site.visits + 1
      end
    end
    -- A byproduct or a later cast adds a yield, not another site.
    if site and (e.node or visit and e.visit == visit) and site.id ~= e.id then
      site.ids = site.ids or {[site.id]=true}
      site.ids[e.id] = true
    end
  end
  return sites, count
end

function S.Catalog(log)
  if log.catalog then return log.catalog end
  if log.herbSummary then return {} end
  return Catalog(log, log.pickups)
end

function S.UniqueCount(check)
  local seen, count = {}, 0
  for i, log in ipairs(M.sessions) do
    if check and i % 32 == 0 then check() end
    local catalog = rawget(log, "catalog")
    if log.archive and log.archive.catalog then
      local err
      catalog, err = Read(log.archive.catalog, "catalog", check)
      if not catalog then S.db.problem = "Site catalog: " .. tostring(err); return nil end
    elseif not catalog and not log.herbSummary then
      catalog = Catalog(log, Rows(log, "pickups", check), check)
    end
    for j, p in ipairs(catalog or {}) do
      if check and j % 32 == 0 then check() end
      local key = ("%s:%d:%.6f:%.6f"):format(p.profession or "herbs",p.map,p.x,p.y)
      if not seen[key] then seen[key], count = true, count+1 end
    end
  end
  return count
end

local function Index(log)
  local source = Source(log, "pickups")
  local pickups = Rows(log, "pickups", Check)
  local names, herbs = {}, EmptySummary(log)
  local minerals, mining
  for i, e in ipairs(pickups) do
    if i % 32 == 0 then Check() end
    local origin = H.Origin(e, log)
    if origin then
      local summary = herbs
      if origin == "mining" then
        if not mining then minerals, mining = {}, EmptySummary(log) end
        minerals[e.id], summary = e.name, mining
      else
        names[e.id] = e.name
      end
      summary.total = summary.total + 1
      summary.count = summary.count + e.count
      if e.node then summary.nodes = summary.nodes + 1 end
      if e.firstAction or e.node then summary.actions = summary.actions + 1 end
      if e.price and not e.vendorOnly then summary.value = summary.value + e.price * e.count else summary.missing = true end
    end
  end
  local catalog, n = Catalog(log, pickups, Check)
  if source ~= Source(log, "pickups") then return false end
  log.firstZone = pickups[1] and pickups[1].zone
  log.herbSummary, log.herbNames = herbs, names
  log.miningSummary, log.miningNames = mining, minerals
  if n > 0 then log.catalog, log.locations = catalog, n end
  return true
end

local function IndexChoices(log)
  local source = Source(log, "observations")
  local seen, choices, encounters = {}, {}, 0
  for i, b in ipairs(Rows(log, "observations", Check)) do
    if i % 32 == 0 then Check() end
    if b.watched then encounters = encounters + 1 end
    local key = (b.zone or "") .. "\001" .. (b.sub or "") .. "\001" .. (b.route or "")
    if not seen[key] then
      choices[#choices+1] = {zone=b.zone, sub=b.sub, route=b.route}
      seen[key] = true
    end
  end
  if source == Source(log, "observations") then log.choices, log.encounters = choices, encounters end
end

local function Equal(a,b,geometry)
  if a == b then return true end
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  for k,v in pairs(a) do
    if geometry and (k == "x" or k == "y" or k == "t" or k == "stop" or k == "ended") then
      local tolerance = (k == "x" or k == "y") and 0.000000501 or 0.000501
      if not b[k] or math.abs(v-b[k]) > tolerance then return false end
    elseif not Equal(v,b[k],false) then return false end
  end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

-- Codec calls are indivisible. Keep new pages small and check the clock between
-- packing and validating. Older, larger pages still use the same print format.
local function Archive(owner, key, deep)
  local old = owner.archive and owner.archive[key]
  if not rawget(owner, key) and not (old and deep and not old.deep) then return end
  local source = Source(owner, key)
  local rows = Rows(owner, key, Check)
  local geometry = key == "route" or key == "points" or key == "spawns"
  local pageSize = geometry and 64 or 16
  local parts, offset, raw, count = {}, 0, 0, #rows
  repeat
    Check()
    if Source(owner, key) ~= source or #rows ~= count then return end
    local chunk, last = {}, min(count, offset + pageSize)
    for i = offset + 1, last do chunk[#chunk+1] = rows[i] end
    local data, bytes = S.Pack(key, chunk, deep)
    if not data then error(bytes) end
    Check()
    local decoded, err = S.Unpack(key, data)
    if not decoded then error(err) end
    Check()
    if #decoded ~= #chunk then error("Incorrect page size") end
    for i, row in ipairs(chunk) do
      if not Equal(row, decoded[i], geometry) then error("Failed round trip: " .. key) end
    end
    parts[#parts+1], raw, offset = data, raw + bytes, last
  until offset == count
  -- A route edit while suspended must win, even on the last page.
  if Source(owner, key) ~= source or #rows ~= count then return end
  local data = table.concat(parts, ":")
  if not old or #old.data > #data then
    if not owner.archive then owner.archive = {} end
    owner.archive[key] = {data=data, raw=raw, count=count, deep=deep or nil}
    rawset(owner, key, nil)
    setmetatable(owner, meta)
  elseif deep then old.deep = true end
end

local function Due(owner, now, days, pressure)
  if not owner.pending then return true end
  for tier, at in pairs(owner.pending) do
    local keep = days[tier]
    if tier == "shared" then
      keep = days.activity * days.encounters == 0 and 0 or math.max(days.activity, days.encounters)
    end
    if pressure or (keep > 0 and now - at > keep * 86400) then return true end
  end
  return false
end

local function Session(owner, now, days, pressure)
  if not CleanCityInsights(owner, Check) then return end
  if not owner.herbSummary and not Index(owner) then return end
  if Due(owner, now, days, pressure) and (S.Has(owner,"observations") or S.Has(owner,"quotes") or S.Has(owner,"sites")) then
    local work, sources = {}, {}
    for _, key in ipairs(summaries) do
      sources[key] = Source(owner, key)
      work[key] = Rows(owner, key, Check)
    end
    local changed, pending = S.Rollup(work, now, days, pressure, Check)
    for _, key in ipairs(summaries) do
      if sources[key] ~= Source(owner, key) then return end
    end
    if changed then
      for _, key in ipairs(summaries) do owner[key] = work[key] end
      owner.choices = nil
    end
    owner.pending = pending
  end
  if not owner.choices and S.Has(owner,"observations") then IndexChoices(owner) end
  local deep = pressure or days.pickups > 0 and now - owner.start >= days.pickups * 86400
  for _, key in ipairs(history) do Archive(owner, key, deep) end
end

local function Pass(now, days, pressure)
  for i = #M.sessions, 1, -1 do
    Check()
    current = M.sessions[i]
    if current and current ~= M.log then Session(current, now, days, pressure) end
    current = nil
  end
  for i = #H.Routes.items, 1, -1 do
    Check()
    local route = H.Routes.items[i]
    if route then
      for _, key in ipairs(library) do Archive(route, key, pressure) end
    end
  end
end

local function Optimize()
  local days, now = S.Days(), time()
  Pass(now, days, false)
  -- Measure after normal compression. At most one extra pass may summarize
  -- recent observations; exceeding the budget never authorizes deletion.
  local budget = S.Budget()
  local usage = budget > 0 and S.Estimate(nil, Check) or 0
  if budget > 0 and usage >= budget * 0.9 then
    Pass(now, days, true)
    usage = S.Estimate(nil, Check)
  end
  S.db.overBudget = usage > budget
  S.db.lastOptimized = now
  if S.StatsVisible() then return S.DataRows(Check) end
end

local function Update()
  if InCombatLockdown() then return end
  local perf = addonTable.Perf
  local started = perf and perf:Start()
  if not job or current and current == M.log then
    current, job = nil, coroutine.create(Optimize)
  end
  deadline, remaining = Clock() + 1.5, 32
  local ok, result = coroutine.resume(job)
  if not ok or coroutine.status(job) == "dead" then
    if not ok then S.db.problem, result = tostring(result), nil end
    S.Stop()
    S.RefreshStats(result)
  end
  if perf then perf:Finish("Harvest.storage.worker", started) end
end

function S.Optimize()
  if not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnUpdate", Update)
  end
  -- Discard suspended work on edits, including in-place changes to raw rows.
  -- Several saves in one frame still start just one pass on the next update.
  job, current = nil, nil
  S.busy = true
  S.db.problem = nil
  frame:Show()
  return frame
end

function S.Stop()
  if frame then frame:Hide() end
  S.busy, job, current = false, nil, nil
  S.Release()
end

function S.Load()
  if S.busy then S.Stop() end
  local char = addonTable.Addon.db.char
  char.herbStorage = char.herbStorage or {version=version}
  S.db = char.herbStorage
  if S.db.version ~= version then error("Unsupported Harvest storage version") end
  -- Leave finished sessions to the background worker. The active log never goes through it.
  for _, log in ipairs(M.sessions) do
    if log.archive then setmetatable(log,meta) end
  end
  if char.herbSessionActive then CleanCityInsights(M.sessions[#M.sessions]) end
  if char.herbRoutes then
    for _, route in ipairs(char.herbRoutes.items) do if route.archive then setmetatable(route,meta) end end
  end
end

function S.ClearObservations()
  S.Stop()
  for _, log in ipairs(M.sessions) do
    local pickups = log.pickups
    for _, e in ipairs(pickups) do
      e.location, e.serverAt, e.serverDay, e.serverHour, e.subzone = nil, nil, nil, nil, nil
      e.skill, e.tracking, e.routeTag = nil, nil, nil
    end
    log.pickups = pickups
    log.observations, log.sites, log.quotes, log.catalog = nil, nil, nil, nil
    log.choices, log.locations, log.encounters, log.pending = nil, nil, nil, nil
    log.insightImported = true
  end
  S.Optimize()
end
