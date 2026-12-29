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
local Work = addonTable.Work
local catalogVersion = 1
local current, completion

function S.Release()
  wipe(cache)
  H.ReleaseHistory()
end

-- Only the printable blocks and the small index enter SavedVariables. The weak
-- cache is outside the saved objects, so opening a window cannot duplicate data.
local function Decode(block, key, check, validateOnly)
  if type(block) ~= "table" or type(block.count) ~= "number" then return nil, "Invalid archive header" end
  local nextPage = H.Routes.SitePages(key, block)
  local list
  while true do
    local page, err = nextPage()
    if err then return nil, err end
    if not page then return list or true end
    if not validateOnly then
      if not list then list = page
      else for _, row in ipairs(page) do list[#list+1] = row end end
    end
    if check then check() end
  end
end

local function Read(block, key, check)
  local cached = cache[block]
  if cached then return cached end
  local list, err = Decode(block, key, check)
  if not list then return nil, err end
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
    local problem = "Cannot read " .. key .. ": " .. tostring(err)
    if S.db then S.db.problem = problem end
    error(problem)
  end
  return rows
end
S.Rows = Rows

local meta = {}
function meta.__index(owner, key)
  if streams[key] then return Rows(owner, key) end
end

function meta.__newindex(owner, key, value)
  if streams[key] then
    local archive = rawget(owner, "archive")
    if archive then archive[key] = nil end
    if key == "pickups" then owner.catalogVersion = nil end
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

function S.HerbNames(log, mode, check)
  mode = mode or M.mode
  if log.herbNames then
    if mode == "mining" then return log.miningNames or {} end
    -- Old herb-only archives have an empty name index because they had no
    -- gathering tags. Fill it only when the user opens the resource filter.
    if not log.filtered and not log.allLoot and not next(log.herbNames) then
      local names = {}
      for i, e in ipairs(Rows(log, "pickups", check)) do
        if check and i % 32 == 0 then check() end
        names[e.id] = e.name
      end
      log.herbNames = names
    end
    if mode == "herbs" or not log.miningNames then return log.herbNames end
    local names = {}
    for id, name in pairs(log.herbNames) do
      names[id] = name
      if check then check() end
    end
    for id, name in pairs(log.miningNames) do
      names[id] = name
      if check then check() end
    end
    return names
  end
  local names = {}
  for i, e in ipairs(Rows(log, "pickups", check)) do
    if check and i % 32 == 0 then check() end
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

function S.EachChoice(fn, check)
  for _, log in ipairs(M.sessions) do
    -- The user may open Insights before the background pass reaches this session.
    CleanCityInsights(log, check)
    for i, b in ipairs(log.choices or Rows(log, "observations", check) or {}) do
      fn(b)
      if check and i % 32 == 0 then check() end
    end
    if check then check() end
  end
end

-- Spatial catalog is independent of the movement recording and loot archive.
-- Group identical gathered positions within a session, retaining visit counts.
local function Catalog(log, pickups, check)
  local sites, seen = {}, {}
  local count, site, trail = 0
  local state = {}
  function state.lookup(index)
    trail = trail or Rows(log, "route", check)
    return trail and trail[index]
  end
  local function Include(id)
    if site.id == id then return end
    site.ids = site.ids or {[site.id]=true}
    site.ids[id] = true
  end
  local pending
  for i, e in ipairs(pickups) do
    if check and i % 32 == 0 then check() end
    if e.location then count = count + 1 end
    local origin = H.Origin(e, log)
    if origin then
      local p = H.Routes.GatherPoint(state, e, origin, log)
      if state.visit == e then site, pending = nil, nil end
      if not p then
        -- A later cast can provide the first position for this whole visit.
        if e ~= state.visit then
          pending = pending or {}
          pending[e.id] = true
        end
      else
        if not site then
          local key = ("%s:%d:%.6f:%.6f"):format(origin,p.map,p.x,p.y)
          site = seen[key]
          if not site then
            site = {map=p.map, x=p.x, y=p.y, id=state.visit.id, profession=origin, visits=0}
            sites[#sites+1], seen[key] = site, site
          end
          site.visits = site.visits + 1
          if state.visit ~= e then Include(state.visit.id) end
          if pending then for id in pairs(pending) do Include(id) end end
        end
        Include(e.id)
      end
    end
  end
  return sites, count
end

function S.CatalogComplete(log)
  return log.catalogVersion == catalogVersion
end

function S.Catalog(log, check)
  if S.CatalogComplete(log) then return Rows(log, "catalog", check) or {} end
  return Catalog(log, Rows(log, "pickups", check), check)
end

function S.UniqueCount(check)
  local seen, count = {}, 0
  for i, log in ipairs(M.sessions) do
    if check and i % 32 == 0 then check() end
    local catalog = rawget(log, "catalog")
    if not S.CatalogComplete(log) then
      catalog = S.Catalog(log, check)
    elseif log.archive and log.archive.catalog then
      local err
      catalog, err = Read(log.archive.catalog, "catalog", check)
      if not catalog then S.db.problem = "Site catalog: " .. tostring(err); return nil end
    end
    for j, p in ipairs(catalog or {}) do
      if check and j % 32 == 0 then check() end
      local key = ("%s:%d:%.6f:%.6f"):format(p.profession or "herbs",p.map,p.x,p.y)
      if not seen[key] then seen[key], count = true, count+1 end
    end
  end
  return count
end

local function Index(log, target, Check)
  local source, trail = Source(log, "pickups"), Source(log, "route")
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
  if source ~= Source(log, "pickups") or trail ~= Source(log, "route") then return false end
  target.firstZone = pickups[1] and pickups[1].zone
  target.herbSummary, target.herbNames = herbs, names
  target.miningSummary, target.miningNames = mining, minerals
  target.catalog, target.locations = #catalog > 0 and catalog or nil, n
  target.catalogVersion = catalogVersion
  return true
end

local function IndexChoices(log, target, Check)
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
  if source ~= Source(log, "observations") then return false end
  target.choices, target.encounters = choices, encounters
  return true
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

S.Equal = Equal

-- Codec calls are indivisible. Keep new pages small and check the clock between
-- packing and validating. Older, larger pages still use the same print format.
local function PackRows(rows, key, deep, Check, transform)
  local geometry = key == "route" or key == "points" or key == "spawns"
  local pageSize = geometry and 64 or 16
  local parts, offset, raw, count = {}, 0, 0, #rows
  repeat
    Check()
    local chunk, last = {}, min(count, offset + pageSize)
    for i = offset + 1, last do
      local row = rows[i]
      chunk[#chunk+1] = transform and transform(row) or row
    end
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
  return {data=table.concat(parts, ":"), raw=raw, count=count, deep=deep or nil}
end

local function Archive(owner, key, deep, Check)
  local old = owner.archive and owner.archive[key]
  if not rawget(owner, key) and not (old and deep and not old.deep) then return end
  local source = Source(owner, key)
  local rows = Rows(owner, key, Check)
  local packed = PackRows(rows, key, deep, Check)
  -- A route edit while suspended must win, even on the last page.
  if Source(owner, key) ~= source or #rows ~= packed.count then return end
  if not old or #old.data > #packed.data then
    if not owner.archive then owner.archive = {} end
    owner.archive[key] = packed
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

local function Session(owner, now, days, pressure, Check)
  if not CleanCityInsights(owner, Check) then return end
  if (not owner.herbSummary or not S.CatalogComplete(owner)) and not Index(owner, owner, Check) then return end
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
  if not owner.choices and S.Has(owner,"observations") then IndexChoices(owner, owner, Check) end
  local deep = pressure or days.pickups > 0 and now - owner.start >= days.pickups * 86400
  for _, key in ipairs(history) do Archive(owner, key, deep, Check) end
end

local function Active(char, log)
  return log == M.log or char.herbSessionActive and log == char.herbSessions[#char.herbSessions]
end

local function Pass(now, days, pressure, Check)
  for i = #M.sessions, 1, -1 do
    Check()
    current = M.sessions[i]
    if current and not Active(addonTable.Addon.db.char, current) then Session(current, now, days, pressure, Check) end
    current = nil
  end
  for i = #H.Routes.items, 1, -1 do
    Check()
    local route = H.Routes.items[i]
    if route then
      for _, key in ipairs(library) do Archive(route, key, pressure, Check) end
    end
  end
end

local function Optimize(check)
  local function Check()
    check()
    if current and Active(addonTable.Addon.db.char, current) then error("Harvest session resumed during optimization") end
  end
  local days, now = S.Days(), time()
  Pass(now, days, false, Check)
  -- Measure after normal compression. At most one extra pass may summarize
  -- recent observations; exceeding the budget never authorizes deletion.
  local budget = S.Budget()
  local usage = budget > 0 and S.Estimate(nil, Check) or 0
  if budget > 0 and usage >= budget * 0.9 then
    Pass(now, days, true, Check)
    usage = S.Estimate(nil, Check)
  end
  S.db.overBudget = usage > budget
  S.db.lastOptimized = now
end

function S.Ready()
  local char = addonTable.Addon.db.char
  return M:IsEnabled() and S.db and S.db == char.herbStorage and S.db.version == version
    and M.sessions == char.herbSessions and H.Routes.db == char.herbRoutes and H.Routes.items ~= nil
end

local function Finish(ok, message)
  local done = completion
  S.busy, S.clearing, S.rebuilding, completion, current = false, nil, nil, nil, nil
  S.Release()
  if done then done(ok, message) end
end

function S.Stop()
  Work:Cancel(S, "storage")
  Finish(nil, "Harvest storage work was cancelled.")
end

local function Start(body, done)
  S.busy, completion, current = true, done, nil
  Work:Run(S, "storage", body, function()
    local cleared = S.clearing
    Finish(true)
    if cleared then S.Optimize() elseif S.Ready() then S.RefreshStats() end
  end, function(message)
    local clearing = S.clearing
    if S.Ready() then S.db.problem = tostring(message) end
    Finish(nil, tostring(message))
    if not clearing and S.Ready() then S.RefreshStats() end
  end)
  return Work.frame
end

function S.Optimize()
  if not S.Ready() then return end
  -- An edit invalidates a suspended pass, even when it changed a row in place.
  if S.clearing or S.rebuilding then S.Stop() end
  S.db.problem = nil
  return Start(Optimize)
end

local function Schema(char)
  local db = char.herbStorage
  if db ~= nil and (type(db) ~= "table" or db.version ~= version) then
    return "Unsupported Harvest storage version"
  end
  if char.herbSessions ~= nil and type(char.herbSessions) ~= "table" then return "Invalid Harvest sessions" end
  local routes = char.herbRoutes
  if routes ~= nil and (type(routes) ~= "table" or type(routes.items) ~= "table"
      or routes.knowledge ~= nil and type(routes.knowledge) ~= "table"
      or routes.recoveredSites ~= nil and type(routes.recoveredSites) ~= "table") then return "Invalid Harvest routes" end
  if char.herbSessionActive ~= nil and type(char.herbSessionActive) ~= "boolean" then return "Invalid active session flag" end
  if char.herbSessionActive and (not char.herbSessions or #char.herbSessions == 0) then return "Missing active session" end
end

local function ValidRows(rows, key, check, active)
  if type(rows) ~= "table" then return false end
  local count, length = 0, #rows
  for i, row in pairs(rows) do
    if type(i) ~= "number" or i < 1 or i > length or i % 1 ~= 0 or type(row) ~= "table" then return false end
    if key == "pickups" and (type(row.id) ~= "number" or type(row.count) ~= "number"
        or active and type(row.zone) ~= "string") then return false end
    count = count + 1
    if check and count % 32 == 0 then check() end
  end
  return count == length
end

local function ValidateOwner(owner, keys, label, problems, check, restore)
  local function Problem(msg) problems[#problems+1] = label .. ": " .. msg end
  if type(owner) ~= "table" then Problem("invalid record"); return end
  local archive = owner.archive
  if archive ~= nil and type(archive) ~= "table" then Problem("invalid archive"); return end
  if keys == history then
    if not Source(owner, "pickups") then Problem("missing pickups") end
    if restore and (type(owner.seconds) ~= "number" or type(owner.start) ~= "number" or type(owner.zones) ~= "table"
        or type(owner.count) ~= "number" or type(owner.nodes) ~= "number" or type(owner.value) ~= "number") then
      Problem("invalid active session totals")
    elseif restore then
      for _, zone in pairs(owner.zones) do
        if type(zone) ~= "table" or type(zone.seconds) ~= "number" or type(zone.nodes) ~= "number"
            or type(zone.count) ~= "number" or type(zone.value) ~= "number" then
          Problem("invalid active session zone")
          break
        end
      end
    end
  end
  for _, key in ipairs(keys) do
    local rows = rawget(owner, key)
    if rows ~= nil and not ValidRows(rows, key, check, restore) then Problem("invalid " .. key) end
  end
  for key, block in pairs(archive or {}) do
    local known
    for _, allowed in ipairs(keys) do if key == allowed then known = true; break end end
    if not known then Problem("unknown archive stream")
    elseif rawget(owner, key) ~= nil then Problem("duplicate " .. key)
    else
      local rows, err = Decode(block, key, check, not restore)
      if err then Problem(key .. ": " .. tostring(err))
      elseif restore then
        if ValidRows(rows, key, check, true) then restore[key] = rows else Problem("invalid " .. key) end
      end
    end
  end
end

-- Check the saved strings, not the read cache. Never attach metatables, run
-- migrations or write a problem into the database during a data check.
function S.Validate(check, char)
  char = char or addonTable.Addon.db.char
  local problems = {}
  local schema = Schema(char)
  if schema then return {schema} end
  local sessions, routes = char.herbSessions or {}, char.herbRoutes or {}
  for i, log in ipairs(sessions) do
    ValidateOwner(log, history, "Session " .. i, problems, check, char.herbSessionActive and i == #sessions and {})
    if check then check() end
  end
  for i, route in ipairs(routes.items or {}) do
    local label = "Route " .. i
    ValidateOwner(route, library, label, problems, check)
    if type(route) == "table" and route.versions ~= nil then
      if type(route.versions) ~= "table" then problems[#problems+1] = label .. ": invalid history"
      else
        for j, saved in ipairs(route.versions) do
          local settings = type(saved) == "table" and S.Unpack("catalog", saved.settings)
          local draft = settings and #settings == 1 and settings[1]
          local name = label .. ", revision " .. j
          if not draft then problems[#problems+1] = name .. ": invalid settings"
          else
            for _, key in ipairs(library) do
              local count = key == "trailSites" and (draft.trailSiteCount or 0) or draft[key .. "Count"]
              if saved[key] or key == "points" or count ~= 0 then
                local _, err = Decode({data=saved[key], count=count}, key, check, true)
                if err then problems[#problems+1] = name .. " " .. key .. ": " .. tostring(err) end
              end
            end
          end
          if check then check() end
        end
      end
    end
    if check then check() end
  end
  for map, sites in pairs(routes.recoveredSites or {}) do
    local valid = type(map) == "number" and ValidRows(sites, "recoveredSites", check)
    if valid then
      for _, site in ipairs(sites) do
        if site.map ~= map or (site.profession ~= "herbs" and site.profession ~= "mining")
            or type(site.x) ~= "number" or site.x < 0 or site.x > 1
            or type(site.y) ~= "number" or site.y < 0 or site.y > 1 then valid = false; break end
        if check then check() end
      end
    end
    if not valid then problems[#problems+1] = "Invalid recovered sites for map " .. tostring(map) end
  end
  for id, saved in pairs(routes.knowledge or {}) do
    local err
    if type(saved) ~= "table" then err = "invalid record"
    elseif saved.rows then
      if not ValidRows(saved.rows, "knowledge", check) or saved.count and #saved.rows ~= saved.count then err = "invalid rows" end
    else
      local nextPage = H.Routes.SitePages("pickups", saved)
      while true do
        local page, reason = nextPage()
        if not page then err = reason; break end
        if check then check() end
      end
    end
    if err then problems[#problems+1] = "Saved discoveries " .. tostring(id) .. ": " .. tostring(err) end
    if check then check() end
  end
  return problems
end

local indexes = {"firstZone", "herbNames", "herbSummary", "miningNames", "miningSummary", "catalogVersion",
  "locations", "choices", "encounters"}

function S.Guard()
  local char = addonTable.Addon.db.char
  local problem = Schema(char)
  if problem then return nil, problem end
  for _, log in ipairs(char.herbSessions or {}) do
    if type(log) ~= "table" or log.archive ~= nil and type(log.archive) ~= "table" then return nil, "Invalid Harvest session" end
  end
  if char.herbRoutes then
    for _, route in ipairs(char.herbRoutes.items) do
      if type(route) ~= "table" or route.archive ~= nil and type(route.archive) ~= "table" then return nil, "Invalid Harvest route" end
    end
  end
  if char.herbSessionActive then
    local log = char.herbSessions[#char.herbSessions]
    local problems, restored = {}, {}
    ValidateOwner(log, history, "Active session", problems, nil, restored)
    if problems[1] then return nil, problems[1] end
    -- A cache entry is not writable history. Publish only after every stream
    -- decoded, then discard the summaries that would hide future pickups.
    if log.archive then
      for key, rows in pairs(restored) do rawset(log, key, rows) end
      log.archive = nil
      setmetatable(log, nil)
    end
    for _, key in ipairs(indexes) do log[key] = nil end
    log.catalog, log.pending = nil, nil
  end
  return true
end

function S.Load()
  if S.busy then S.Stop() end
  local ok, problem = S.Guard()
  if not ok then S.db = nil; return nil, problem end
  local char = addonTable.Addon.db.char
  char.herbSessions = char.herbSessions or {}
  M.sessions = char.herbSessions
  char.herbStorage = char.herbStorage or {version=version}
  S.db = char.herbStorage
  for _, log in ipairs(M.sessions) do
    if log.archive then setmetatable(log,meta) end
  end
  if char.herbSessionActive then CleanCityInsights(M.sessions[#M.sessions]) end
  if char.herbRoutes then
    for _, route in ipairs(char.herbRoutes.items) do if route.archive then setmetatable(route,meta) end end
  end
  return true
end

local function Strip(e)
  e.location, e.serverAt, e.serverDay, e.serverHour, e.subzone = nil, nil, nil, nil, nil
  e.skill, e.tracking, e.routeTag = nil, nil, nil
end

local function HasObservation(row)
  return row.location or row.serverAt or row.serverDay or row.serverHour or row.subzone
    or row.skill or row.tracking ~= nil or row.routeTag
end

local function StrippedCopy(row)
  if not HasObservation(row) then return row end
  local copy = {}
  for k, v in pairs(row) do copy[k] = v end
  Strip(copy)
  return copy
end

local function PrepareClear(log, stage, check)
  local raw = rawget(log, "pickups")
  local block = not raw and log.archive.pickups
  local rows = raw or assert(Decode(block, "pickups", check))
  stage.count = raw and #raw
  local changed
  for i, row in ipairs(rows) do
    if HasObservation(row) then
      if stage.active then
        -- Live views and loot callbacks hold these same entries. Keep their identity.
        stage.live = stage.live or {}
        stage.live[#stage.live+1] = row
      else
        changed = true
        if raw then break end
        Strip(row)
      end
    end
    if i % 32 == 0 then check() end
  end
  -- Archived rows came from a private decode. Raw history still belongs to
  -- the player, so copy only the changed rows of one page at a time.
  if changed then stage.packed = PackRows(rows, "pickups", block and block.deep, check, raw and StrippedCopy) end
end

local function CommitClear(log, stage)
  if stage.packed then
    log.archive = log.archive or {}
    log.archive.pickups = stage.packed
    rawset(log, "pickups", nil)
    setmetatable(log, meta)
  elseif stage.live then
    for _, row in ipairs(stage.live) do Strip(row) end
  end
  log.observations, log.sites, log.quotes, log.catalog = nil, nil, nil, nil
  log.choices, log.locations, log.encounters, log.pending = nil, nil, nil, nil
  log.catalogVersion, log.insightImported = nil, true
end

local function PrepareIndex(log, stage, check)
  if not Index(log, stage, check) then error("Pickups changed during rebuild") end
  if S.Has(log, "observations") and not IndexChoices(log, stage, check) then error("Observations changed during rebuild") end
  if stage.catalog then
    stage.packed = PackRows(stage.catalog, "catalog", log.archive and log.archive.catalog and log.archive.catalog.deep, check)
    stage.catalog = nil
  end
end

local function CommitIndex(log, stage)
  for _, key in ipairs(indexes) do log[key] = stage[key] end
  rawset(log, "catalog", nil)
  if stage.packed and not log.archive then log.archive = {} end
  if log.archive then
    log.archive.catalog = stage.packed
    setmetatable(log, meta)
  end
end

local function Maintain(clear, done)
  local char = addonTable.Addon.db.char
  local problem = Schema(char)
  if S.clearing or S.rebuilding then problem = "Harvest storage is busy" end
  if clear and not S.Ready() then problem = "Harvest is disabled" end
  if problem then
    if done then done(nil, problem) end
    return nil, problem
  end
  S.clearing, S.rebuilding = clear, not clear
  local sessions, active = char.herbSessions, char.herbSessionActive
  local live = clear and active and sessions[#sessions]
  local pickups = type(live) == "table" and rawget(live, "pickups")
  local count = type(pickups) == "table" and #pickups
  local prepare, commit = clear and PrepareClear or PrepareIndex, clear and CommitClear or CommitIndex
  return Start(function(check)
    local problems = S.Validate(check, char)
    if problems[1] then error(problems[1]) end
    if live and not count then error("Reload Harvest before clearing an archived active session") end
    wipe(cache)
    local stages = {}
    for i, log in ipairs(sessions or {}) do
      local stage = {log=log, active=Active(char, log), source=Source(log, "pickups")}
      stages[i] = stage
      if clear or not stage.active then prepare(log, stage, check) end
      check()
    end
    -- Nothing below yields. A failure, cancellation or edit during staging
    -- must never leave half the history cleared or half the indexes rebuilt.
    if char ~= addonTable.Addon.db.char or sessions ~= char.herbSessions or active ~= char.herbSessionActive
        or sessions and #sessions ~= #stages or live and (live ~= sessions[#sessions]
        or rawget(live, "pickups") ~= pickups or #pickups ~= count) then error("Harvest sessions changed") end
    for i, stage in ipairs(stages) do
      local log = sessions[i]
      if log ~= stage.log or stage.active ~= Active(char, log) or stage.source ~= Source(log, "pickups")
          or stage.count and stage.count ~= #stage.source then error("Harvest pickups changed") end
    end
    for _, stage in ipairs(stages) do
      if clear or not stage.active then commit(stage.log, stage) end
    end
  end, done)
end

function S.ClearObservations(done)
  return Maintain(true, done)
end

function S.RebuildIndexes(done)
  return Maintain(false, done)
end
