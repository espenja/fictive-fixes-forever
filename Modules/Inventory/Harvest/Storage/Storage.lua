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
local frame, job, rerun, pressure, days, now, sessionIndex, routeIndex

function S.Release()
  wipe(cache)
  H.ReleaseHistory()
end

-- Only the printable blocks and the small index enter SavedVariables. The weak
-- cache is outside the saved objects, so opening a window cannot duplicate data.
local function Read(block, key)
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
  end
  if #list ~= block.count then return nil, "Archive row count mismatch" end
  cache[block] = list
  return list
end

local meta = {}
function meta.__index(owner, key)
  if not streams[key] then return end
  local archive = rawget(owner, "archive")
  local block = archive and archive[key]
  if not block then return end
  local rows, err = Read(block, key)
  if not rows then
    S.db.problem = "Cannot read " .. key .. ": " .. tostring(err)
    error(S.db.problem)
  end
  return rows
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
local function RemoveCityRows(rows)
  local kept = 0
  for index, row in ipairs(rows) do
    if not H.IsCity(row.zone, row.map, row.sub) then
      kept = kept + 1
      if kept ~= index then rows[kept] = row end
    end
  end
  if kept == #rows then return false end
  for index = #rows, kept + 1, -1 do rows[index] = nil end
  return true
end

local function CleanCityInsights(log)
  if log.cityChecked then return end
  for _, key in ipairs(summaries) do
    -- Read validates every archived page before we replace the block with editable rows.
    local rows = log[key]
    if rows and RemoveCityRows(rows) then
      log[key] = #rows > 0 and rows or nil
      log.pending = nil
      if key == "observations" then log.choices, log.encounters = nil, nil end
    end
  end
  log.cityChecked = true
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
local function Catalog(log)
  local sites, seen = {}, {}
  local count, site, visit = 0
  for _, e in ipairs(log.pickups) do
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
  return Catalog(log)
end

function S.UniqueCount()
  local seen, count = {}, 0
  for _, log in ipairs(M.sessions) do
    local catalog
    if log.archive and log.archive.catalog then
      local err
      catalog, err = Read(log.archive.catalog, "catalog")
      if not catalog then S.db.problem = "Site catalog: " .. tostring(err); return nil end
    else
      catalog = S.Catalog(log)
    end
    for _, p in ipairs(catalog) do
      local key = ("%s:%d:%.6f:%.6f"):format(p.profession or "herbs",p.map,p.x,p.y)
      if not seen[key] then seen[key], count = true, count+1 end
    end
  end
  return count
end

local function Index(log)
  local pickups = log.pickups
  local names, herbs = {}, EmptySummary(log)
  local minerals, mining
  for _, e in ipairs(pickups) do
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
  log.firstZone = pickups[1] and pickups[1].zone
  log.herbSummary, log.herbNames = herbs, names
  log.miningSummary, log.miningNames = mining, minerals
  local catalog, n = Catalog(log)
  if n > 0 then log.catalog, log.locations = catalog, n end
end

local function IndexChoices(log)
  local seen, choices, encounters = {}, {}, 0
  for _, b in ipairs(log.observations or {}) do
    if b.watched then encounters = encounters + 1 end
    local key = (b.zone or "") .. "\001" .. (b.sub or "") .. "\001" .. (b.route or "")
    if not seen[key] then
      choices[#choices+1] = {zone=b.zone, sub=b.sub, route=b.route}
      seen[key] = true
    end
  end
  log.choices, log.encounters = choices, encounters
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

-- One small independently validated page per frame. A reload before the final
-- page leaves the original field intact. ':' is outside LibDeflate's print alphabet.
local function Page(work)
  local rows, key = work.rows, work.key
  local chunk = {}
  local last = min(#rows, work.offset + (work.geometry and 256 or 64))
  for i = work.offset + 1, last do chunk[#chunk+1] = rows[i] end
  local data, bytes = S.Pack(key,chunk,work.deep)
  if not data then error(bytes) end
  local decoded, err = S.Unpack(key,data)
  if not decoded then error(err) end
  if #decoded ~= #chunk then error("Incorrect page size") end
  for i,row in ipairs(chunk) do
    if not Equal(row,decoded[i],work.geometry) then error("Failed round trip: " .. key) end
  end
  work.parts[#work.parts+1] = data
  work.raw, work.offset = work.raw + bytes, last
  if last < #rows then return end
  local block = {data=table.concat(work.parts,":"),raw=work.raw,count=last,deep=work.deep or nil}
  local old = work.old
  if not old or #old.data > #block.data then
    local owner = work.owner
    if not owner.archive then owner.archive = {} end
    owner.archive[key] = block
    rawset(owner,key,nil)
    setmetatable(owner,meta)
  elseif work.deep then old.deep = true end
  return true
end

local function Due(owner)
  if not owner.pending then return true end
  for tier, at in pairs(owner.pending) do
    local keep = days[tier]
    if tier == "shared" then
      keep = days.activity * days.encounters == 0 and 0 or math.max(days.activity, days.encounters)
    end
    if pressure or (keep > 0 and now - at >= keep * 86400) then return true end
  end
  return false
end

local function Prepare(owner, isRoute)
  local deep = pressure
  if not isRoute then
    CleanCityInsights(owner)
    deep = pressure or days.pickups > 0 and now - owner.start >= days.pickups * 86400
    if not owner.herbSummary then Index(owner) end
    if Due(owner) and (S.Has(owner,"observations") or S.Has(owner,"quotes") or S.Has(owner,"sites")) then
      local work = {}
      for _, key in ipairs(summaries) do work[key] = owner[key] end
      local changed, pending = S.Rollup(work,now,days,pressure)
      if changed then
        for _,key in ipairs(summaries) do owner[key] = work[key] end
        owner.choices = nil
      end
      owner.pending = pending
    end
    if not owner.choices and S.Has(owner,"observations") then IndexChoices(owner) end
  end
  return {owner=owner,keys=isRoute and library or history,index=0,deep=deep}
end

local function NextStream(work)
  local owner = work.owner
  while work.index < #work.keys do
    work.index = work.index + 1
    local key = work.keys[work.index]
    local old = owner.archive and owner.archive[key]
    if rawget(owner, key) or (old and work.deep and not old.deep) then
      work.key, work.rows, work.old = key, owner[key], old
      work.parts, work.raw, work.offset = {}, 0, 0
      work.geometry = key == "route" or key == "points" or key == "spawns"
      return true
    end
  end
  return false
end

local function Process(work)
  if not work.key then return not NextStream(work) end

  -- A route edit can replace the source between pages. Discard unfinished
  -- output rather than overwriting the edit. The queued pass picks it up.
  local owner, key = work.owner, work.key
  local block = owner.archive and owner.archive[key]
  if block ~= work.old or (not block and rawget(owner, key) ~= work.rows) then return true end
  if Page(work) then work.key, work.parts, work.rows = nil, nil, nil end
  return false
end

local function Begin()
  rerun, pressure, job = false, false, nil
  days, now = S.Days(), time()
  sessionIndex, routeIndex = #M.sessions, #H.Routes.items
  S.busy = true
  S.db.problem = nil
  frame:Show()
end

local function FinishPass()
  if rerun then return Begin() end

  -- Measure after normal compression. At most one extra pass may summarize
  -- recent observations; exceeding the budget never authorizes deletion.
  local budget = S.Budget()
  local usage = budget > 0 and S.Estimate() or 0
  if not pressure and budget > 0 and usage >= budget * 0.9 then
    pressure = true
    sessionIndex, routeIndex = #M.sessions, #H.Routes.items
    return
  end
  S.db.overBudget = usage > budget
  S.db.lastOptimized = now
  S.Stop()
  S.RefreshStats()
end

local function Step()
  if job then
    if Process(job) then job = nil end
  elseif sessionIndex > 0 then
    local log = M.sessions[sessionIndex]
    sessionIndex = sessionIndex - 1
    if log and log ~= M.log then job = Prepare(log, false) end
  elseif routeIndex > 0 then
    local route = H.Routes.items[routeIndex]
    routeIndex = routeIndex - 1
    if route then job = Prepare(route, true) end
  else
    FinishPass()
  end
end

local function Update()
  if InCombatLockdown() then return end
  local ok, err = pcall(Step)
  if not ok then
    S.db.problem = tostring(err)
    S.Stop()
    S.RefreshStats()
  end
end

function S.Optimize()
  if not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnUpdate", Update)
  end
  -- Several saves in one frame need only one follow-up pass.
  if S.busy then rerun = true else Begin() end
  return frame
end

function S.Stop()
  if frame then frame:Hide() end
  S.busy, job, rerun = false, nil, false
  S.Release()
end

function S.Load()
  local char = addonTable.Addon.db.char
  char.herbStorage = char.herbStorage or {version=version}
  S.db = char.herbStorage
  if S.db.version ~= version then error("Unsupported Harvest storage version") end
  -- Leave archived sessions to the background worker. The active log never goes through it.
  for _, log in ipairs(M.sessions) do
    if log.archive then setmetatable(log,meta) else CleanCityInsights(log) end
  end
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
