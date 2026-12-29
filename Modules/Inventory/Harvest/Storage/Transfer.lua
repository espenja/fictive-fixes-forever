-- Share data, never executable Lua or compressed input from another player.
local _, addonTable = ...
local H = addonTable.Harvest
local S, R, M = H.Storage, H.Routes, H.module
local T = {}
H.Transfer = T
local lib, floor, concat = S.deflate, math.floor, table.concat
local pageBytes, maxText, maxValues = 6000, 32 * 1024 * 1024, 4000000
local tooLarge = "Transfer exceeds the safe size limit. Use a smaller dataset."
local damaged = "Damaged transfer. Copy every chunk in order from the same export."
local unsupported = "Unknown transfer version. Export again with the same addon version."
local function NoCheck() end

-- Count repeated strings at full size: a tiny reference on the wire can be
-- several KiB each time SavedVariables writes it to disk.
local function Limits()
  local tables, bytes = 0, 0
  return function(s)
    if s then
      bytes = bytes + #s
      assert(bytes <= 64 * 1024 * 1024, tooLarge)
    else
      tables = tables+1
      assert(tables <= 300000, tooLarge)
    end
  end
end

-- Each chunk fits in an edit box. Check both the order and the complete set,
-- including a last page that might otherwise look like a valid shorter export.
local function Checksum(data)
  return ("%.0f"):format(lib:Adler32(data) % 4294967296.0)
end

function T.Encode(value, check)
  check = check or NoCheck
  assert(type(value) == "table" and type(value.kind) == "string", unsupported)
  local pages, sums, buffer, size, total = {}, {}, {}, 0, 0
  local function Flush()
    local page = lib:EncodeForPrint(concat(buffer))
    total = total + #page
    assert(total <= maxText, tooLarge)
    pages[#pages+1], sums[#sums+1] = page, Checksum(page)
    buffer, size = {}, 0
    check()
  end
  local function Emit(s)
    local first = 1
    while size + #s - first + 1 >= pageBytes do
      local last = first + pageBytes - size - 1
      buffer[#buffer+1] = s:sub(first, last)
      Flush()
      first = last + 1
    end
    if first <= #s then
      buffer[#buffer+1] = first == 1 and s or s:sub(first)
      size = size + #s - first + 1
    end
  end
  local strings, count, values, charge = {}, 0, 0, Limits()
  local function Write(v, depth, key)
    values = values + 1
    assert(depth <= 24 and values <= maxValues, tooLarge)
    if values % 16 == 0 then check() end
    local kind = type(v)
    if kind == "table" and not key then
      charge()
      Emit("{")
      for k, child in pairs(v) do Write(k, depth+1, true); Write(child, depth+1) end
      Emit("}")
    elseif kind == "string" then
      charge(v)
      assert(#v <= 8192, tooLarge)
      if strings[v] then Emit("r" .. strings[v] .. ":")
      else
        if count < 4096 then count = count+1; strings[v] = count end
        Emit("s" .. #v .. ":")
        Emit(v)
      end
    elseif kind == "number" then
      assert(math.abs(v) < math.huge, "Invalid number in transfer.")
      Emit(("n%.17g:"):format(v))
    elseif kind == "boolean" then Emit(v and "t" or "f")
    else error("Unsupported value in transfer.") end
  end
  Write(value, 1)
  if size > 0 then Flush() end
  local header = "FFF1:" .. #pages .. ":" .. Checksum(concat(sums, ":")) .. ":"
  for i, page in ipairs(pages) do
    pages[i] = header .. i .. ":" .. page .. "."
    total = total + #pages[i] - #page + 1
    check()
  end
  assert(total <= maxText, tooLarge)
  return concat(pages, "\n")
end

local function ReadPages(text, check)
  assert(type(text) == "string", damaged)
  assert(#text <= maxText, tooLarge)
  local pages, sums, offset, count, checksum = {}, {}, 1
  while offset <= #text do
    local last = text:find(".", offset, true)
    assert(last and last - offset < 8192, damaged)
    local line = text:sub(offset, last-1)
    local version, n, sum, i, page = line:match("^%s*(FFF%d+):(%d+):(%d+):(%d+):([a-zA-Z0-9()]+)$")
    assert(version, damaged)
    assert(version == "FFF1", unsupported)
    if not count then count, checksum = tonumber(n), sum end
    assert(tonumber(n) == count and count <= 4200 and sum == checksum and tonumber(i) == #pages+1, damaged)
    local raw = lib:DecodeForPrint(page)
    assert(raw and #raw <= pageBytes and (#raw == pageBytes or #pages+1 == count)
      and lib:EncodeForPrint(raw) == page, damaged)
    pages[#pages+1], sums[#sums+1] = raw, Checksum(page)
    offset = last+1
    check()
    if #pages == count then break end
  end
  assert(#pages == count and #text-offset < 8192 and not text:find("%S", offset)
    and checksum == Checksum(concat(sums, ":")), damaged)
  return concat(pages)
end

function T.Decode(text, check)
  check = check or NoCheck
  local raw = ReadPages(text, check)
  local strings, pos, values, charge = {}, 1, 0, Limits()
  local function Read(depth, key)
    values = values+1
    assert(depth <= 24 and values <= maxValues, tooLarge)
    if values % 16 == 0 then check() end
    local tag = raw:sub(pos, pos)
    pos = pos+1
    if tag == "{" and not key then
      charge()
      local result = {}
      while raw:sub(pos, pos) ~= "}" do
        local k = Read(depth+1, true)
        assert(result[k] == nil, damaged)
        result[k] = Read(depth+1)
      end
      pos = pos+1
      return result
    end
    if tag == "t" or tag == "f" then return tag == "t" end
    local last = raw:find(":", pos, true)
    assert(last and last-pos <= 32, damaged)
    local n = tonumber(raw:sub(pos, last-1))
    assert(n and math.abs(n) < math.huge, damaged)
    pos = last+1
    if tag == "n" then return n end
    if tag == "r" then
      local value = assert(strings[n], damaged)
      charge(value)
      return value
    end
    assert(tag == "s" and n >= 0 and n <= 8192 and n == floor(n) and pos+n <= #raw+1, damaged)
    local s = raw:sub(pos, pos+n-1)
    charge(s)
    if #strings < 4096 then strings[#strings+1] = s end
    pos = pos+n
    return s
  end
  local result = Read(1)
  assert(pos == #raw+1 and type(result) == "table" and type(result.kind) == "string", damaged)
  return result
end

-- The same field lists strip private and transient data on export and reject
-- unknown fields on import. Never accept an archive block from the wire.
local invalid = "Invalid Harvest record. No data changed."
local function Number(v) return type(v) == "number" and v >= 0 and v < 9007199254740992.0 end
local function Integer(v) return Number(v) and v == floor(v) end
local function ID(v) return Integer(v) and v > 0 and v <= 2147483647 end
local function Map(v) return ID(v) and v <= 65535 end
local function Unit(v) return Number(v) and v <= 1 end
local function Text(v) return type(v) == "string" and #v <= 1024 and not v:find("[|%c]") end
local function Bool(v) return type(v) == "boolean" end
local function Origin(v) return v == "herbs" or v == "mining" end
local function Mode(v) return Origin(v) or v == "both" end
local function Hour(v) return Integer(v) and v < 24 end
local function Day(v) return ID(v) and v <= 7 end
local function Stamp(v) return Integer(v) and v <= 4294967295.0 end
local function Price(v) return v == false or Number(v) end
local function SetValue(v) return v == true end
local function Variant(v) return Text(v) and v:match("^item:%d+[:%d%-]*$") end
local function Options(options)
  return function(v) return options[v] end
end
local function Array(item) return {item=item, key=ID, array=true} end
local function Dict(key, item) return {item=item, key=key} end
local function Record(fields, required, validate)
  local names = {}
  for key in required:gmatch("%w+") do names[#names+1] = key end
  return {fields=fields, required=names, validate=validate}
end
local function Extend(base, fields)
  for key, field in pairs(base.fields) do fields[key] = field end
  return fields
end

local function Copy(value, spec, strict, check)
  if type(spec) == "function" then
    assert(spec(value), invalid)
    return value
  end
  assert(type(value) == "table", invalid)
  local result, count = {}, 0
  if spec.fields then
    for k, v in pairs(value) do
      local field = spec.fields[k]
      if field then result[k] = Copy(v, field, strict, check)
      elseif strict then error("Unsupported Harvest field. Check the addon version.") end
    end
    for _, k in ipairs(spec.required) do
      if result[k] == nil then error("Missing Harvest field: " .. k) end
    end
    if spec.validate then spec.validate(result, check) end
  else
    for k, v in pairs(value) do
      assert(spec.key(k), invalid)
      count = count+1
      if count % 8 == 0 then check() end
      result[k] = Copy(v, spec.item, strict, check)
    end
    if spec.array then
      for i = 1, count do
        if i % 128 == 0 then check() end
        assert(result[i] ~= nil, invalid)
      end
    end
  end
  return result
end

local set = Dict(ID, SetValue)
local position = Record({map=Map, x=Unit, y=Unit}, "map x y")
local point = Record(Extend(position, {profession=Mode, gap=Bool}), "map x y")
local path = Record(Extend(point, {t=Number, stop=Number, ended=Number, zone=Text}), "map x y t")
local yields = Record({id=Integer, name=Text, count=ID, at=Stamp, gathered=Bool, profession=Origin,
  action=ID, visit=ID, firstAction=Bool, node=Bool, location=position}, "id name location")
local pickup = Record(Extend(yields, {zone=Text, elapsed=Number, price=Number, vendorOnly=Bool,
  icon=function(v) return ID(v) or v == "Interface\\Icons\\INV_Misc_Coin_01" end,
  point=ID, variant=Variant, serverAt=Stamp, serverDay=Day, serverHour=Hour, subzone=Text,
  tracking=Bool, skill=Integer, routeTag=Text, sighting=Number, turnYards=Number}),
  "id name count at zone elapsed", function(e)
    assert(e.id <= 9999999 and (e.id > 0 or e.price and not e.profession and not e.gathered), invalid)
    assert(not e.variant or tonumber(e.variant:match("^item:(%d+)")) == e.id, invalid)
  end)
local totals = Record({count=Integer, value=Number, missing=Bool}, "count value")
local zone = Record(Extend(totals, {seconds=Number, nodes=Integer, actions=Integer}), "count value seconds nodes")
local run = Record(Extend(zone, {name=Text, map=ID, difficulty=Integer, at=Stamp, from=Number,
  done=Bool, herbs=totals, mining=totals, both=totals}), "name at from seconds count value")
local metric = Record({nodes=Integer, actions=Integer, value=Number, missing=Bool, attempts=Integer,
  failed=Integer, quietNodes=Integer, visits=Integer, misses=Integer, herbs=Dict(ID, ID),
  herbValues=Dict(ID, Price)}, "nodes value")
local observation = Record(Extend(metric, {at=Stamp, day=Day, hour=Hour, date=Integer, zone=Text,
  sub=Text, map=Map, route=Text, x=Unit, y=Unit, seconds=Number, active=Number, moving=Number,
  mounted=Number, yards=Number, dry=Number, combat=Number, deaths=Integer, watched=Number,
  visibleSeconds=Number, encounters=Integer, friendly=Integer, hostile=Integer, repeatPlayers=Integer,
  gatherers=Integer, peak=Integer, impact=Array(Number), miningImpact=Array(Integer),
  byProfession=Dict(Origin, metric)}), "at day hour zone seconds nodes value", function(b)
    assert((b.x == nil) == (b.y == nil) and (not b.x or b.map), invalid)
    if b.impact then
      assert(#b.impact % 3 == 0 and (not b.byProfession or b.miningImpact and #b.miningImpact == #b.impact/3), invalid)
    end
  end)
local catalog = Record(Extend(position, {id=ID, ids=set, profession=Origin, visits=ID}), "id map x y visits")
local site = Record(Extend(catalog, {at=Stamp, zone=Text, sub=Text, day=Day, hour=Hour, route=Text,
  hit=Stamp, direct=Bool, nearby=Integer, peak=Integer, sampled=Integer, successes=Integer,
  gathers=Integer, last=Stamp, firstHit=Stamp, lastHit=Stamp, firstVisit=ID, lastVisit=ID}),
  "at id map x y", function(p)
    assert(not p.sampled or p.successes, invalid)
    assert(not p.firstHit or p.firstVisit and p.lastHit and p.lastVisit, invalid)
  end)
local quote = Record({at=Stamp, date=Integer, day=Day, hour=Hour, zone=Text, sub=Text, route=Text,
  prices=Dict(ID, Number), origins=Dict(ID, Mode), samples=Dict(ID, ID)}, "at prices", function(q, check)
    if q.samples then
      for id in pairs(q.prices) do check(); assert(q.samples[id], invalid) end
    end
  end)
local session = Record(Extend(zone, {name=Text, start=Stamp, best=ID, allLoot=Bool, filtered=Bool,
  manualStart=Bool, favorite=Bool, routeDeleted=Bool, routeSourceID=ID, insightImported=Bool,
  pickups=Array(pickup), route=Array(path), zones=Dict(Text, zone), runs=Array(run),
  observations=Array(observation), sites=Array(site), quotes=Array(quote), catalog=Array(catalog)}),
  "start seconds count nodes value pickups zones", function(log, check)
    assert(not log.best or log.pickups[log.best] and log.pickups[log.best].price, invalid)
    assert(not log.runs or #log.runs > 0, invalid)
    for i, e in ipairs(log.pickups) do
      if i % 32 == 0 then check() end
      assert(not e.point or log.route and log.route[e.point], invalid)
    end
  end)
local discovery = Record({start=Stamp, imported=Bool, rows=Array(yields)}, "start rows", function(saved, check)
  for i, row in ipairs(saved.rows) do
    if i % 32 == 0 then check() end
    assert(row.id > 0 and row.id <= 9999999 and (saved.imported or row.count), invalid)
  end
end)

local exclusions = Array(Record(Extend(position, {reason=Text}), "map x y"))
local rule = Record({top=ID, plan=Bool, minUnit=Number, minNode=Number, low=ID}, "")
local modes = Options({Exact=true, Conservative=true, Balanced=true, Aggressive=true, Custom=true})
local visibility = Options({zone=true, gather=true, manual=true, always=true})
local function ValidatePlan(draft, check)
  assert(#draft.points > 0 and #draft.color == 3 and draft.thickness > 0 and draft.thickness <= 6, invalid)
  assert(not draft.spawns or #draft.spawns > 0, invalid)
  assert(not draft.radius or draft.radius <= 500, invalid)
  assert(not draft.mode or draft.mode == "Exact" or draft.radius and draft.radius > 0, invalid)
  assert(not draft.ignoredSpawns or draft.ignoreUnreachable and draft.spawns, invalid)
  assert(not draft.manualAnchors or draft.manualPoints, invalid)
  if draft.ignoredSpawns then
    for _, index in ipairs(draft.ignoredSpawns) do assert(index >= 1 and index <= #draft.spawns, invalid) end
  end
  for _, key in ipairs({"points", "spawns", "trailSites", "exclusions", "familyExclusions"}) do
    if draft[key] then
      for i, p in ipairs(draft[key]) do
        if i % 32 == 0 then check() end
        assert(p.map == draft.map, invalid)
      end
    end
  end
end
local planFields = "map name points color opacity thickness"
local draft = Record({map=Map, name=Text, profession=Mode, herbs=set, minVisits=ID, sources=set,
  allSources=Bool, base=Bool, rule=rule, exclusions=exclusions, adaptive=Bool, mode=modes, radius=Integer,
  closed=Bool, recorded=Bool, legacy=Bool, manualPoints=Bool, ignoreUnreachable=Bool,
  ignoredSpawns=Array(Integer), manualAnchors=Array(point), color=Array(Unit), opacity=Unit, thickness=Number,
  points=Array(point), spawns=Array(point), trailSites=Array(point)}, planFields, ValidatePlan)
local revision = Record({revision=ID, at=Stamp, reason=Text, draft=draft}, "revision at reason draft")
local route = Record(Extend(draft, {id=ID, parentID=ID, revision=ID, updated=Stamp, world=Bool,
  mini=Bool, visibility=visibility, enabled=Bool, trashed=Bool, familyExclusions=exclusions,
  pendingUpdate=Bool, versions=Array(revision)}), "id " .. planFields, ValidatePlan)
local statsFields = "runs seconds nodes value missing dry laps lapSeconds"
local stats = Record({runs=Integer, seconds=Number, nodes=Integer, actions=Integer, count=Integer,
  value=Number, missing=Integer, dry=Number, laps=Integer, lapSeconds=Number}, statsFields)
local performance = Dict(ID, Record(Extend(stats, {byProfession=Dict(Origin, stats)}), statsFields, function(p)
  assert(not p.byProfession or p.byProfession.herbs and p.byProfession.mining, invalid)
end))
local dataset = Record({kind=Text, version=ID, sessions=Array(session), knowledge=Dict(ID, discovery),
  routes=Array(route), performance=Dict(ID, performance), excludedZones=Dict(Map, exclusions),
  recoveredSites=Dict(Map, Array(Record(Extend(position, {profession=Origin}), "map x y profession")))},
  "kind version sessions knowledge routes performance excludedZones")

local stale = "Harvest data changed. Preview or export again."
local function Unavailable(char)
  if char.herbSessionActive or M.log then return "Finish the active Harvest session first, including paused sessions." end
  if S.busy then return "Wait for Harvest storage work to finish, then try again." end
  if char.herbStorage and (type(char.herbStorage) ~= "table" or char.herbStorage.version ~= 1) then
    return "Unsupported Harvest storage version. No data changed."
  end
end

local function CheckList(rows, check)
  local count = 0
  for i, row in pairs(rows) do
    count = count+1
    assert(ID(i) and i <= #rows and type(row) == "table", invalid)
    if count % 64 == 0 then check() end
  end
  assert(count == #rows, invalid)
end

local function State(check)
  local char = addonTable.Addon.db.char
  local problem = Unavailable(char)
  if problem then error(problem) end
  local db = char.herbRoutes or {world=true, mini=true, items={}, serial=0}
  local logs = char.herbSessions or {}
  assert(type(db) == "table" and type(db.items) == "table" and type(logs) == "table"
    and (not db.knowledge or type(db.knowledge) == "table") and (not db.performance or type(db.performance) == "table")
    and (not db.excludedZones or type(db.excludedZones) == "table")
    and (not db.recoveredSites or type(db.recoveredSites) == "table")
    and Integer(db.serial or 0) and Integer(db.sourceSerial or 0), invalid)
  CheckList(logs, check)
  CheckList(db.items, check)
  return {char=char, db=db, original=char.herbRoutes, logs=logs, history=char.herbSessions,
    items=db.items, count=#logs, routes=#db.items, serial=db.serial, sourceSerial=db.sourceSerial,
    knowledge=db.knowledge, performance=db.performance, revision=R.knowledgeRevision, watched={}}
end

-- Keep references and edit stamps only. Don't retain decoded copies in the
-- plan, or replace any existing objects that an editor might still be using.
local function Watch(state, owner, key)
  local list = state.watched
  list[#list+1] = {owner, key, owner[key]}
end

local function Current(state)
  local db, char = state.db, state.char
  if char ~= addonTable.Addon.db.char or state.original ~= char.herbRoutes or state.history ~= char.herbSessions
      or state.items ~= db.items or state.count ~= #state.logs or state.routes ~= #db.items
      or state.serial ~= db.serial or state.sourceSerial ~= db.sourceSerial
      or state.knowledge ~= db.knowledge or state.performance ~= db.performance
      or state.revision ~= R.knowledgeRevision then return false end
  for _, field in ipairs(state.watched) do if field[1][field[2]] ~= field[3] then return false end end
  return true
end

local function ReadBlock(key, block, check)
  local rows = {}
  assert(R.ReadSitePages(key, block, function(page)
    for i, row in ipairs(page) do
      rows[#rows+1] = row
      if i % 64 == 0 then check() end
    end
    check()
  end))
  return rows
end

local geometry = {"points", "spawns", "trailSites"}
local function ReadVersion(v, check)
  local settings = assert(S.Unpack("catalog", v.settings))
  local old = settings[1]
  assert(#settings == 1 and old, invalid)
  for _, key in ipairs(geometry) do
    local n = key == "trailSites" and (old.trailSiteCount or 0) or old[key .. "Count"]
    assert(Integer(n) and (v[key] or n == 0), invalid)
    if v[key] then old[key] = ReadBlock(key, {data=v[key], count=n}, check) end
  end
  return {revision=v.revision, reason=v.reason, at=v.at, draft=old}
end

local function ReadOwner(owner, spec, check)
  assert(not owner.loops, "Enable Harvest once to migrate older plans before transferring them.")
  local record = {}
  for k, v in pairs(owner) do record[k] = v end
  for key, block in pairs(owner.archive or {}) do
    assert(spec.fields[key] and record[key] == nil and Integer(block.count), invalid)
    record[key] = ReadBlock(key, block, check)
  end
  if spec == route and owner.versions then
    record.versions = {}
    for i, v in ipairs(owner.versions) do record.versions[i] = ReadVersion(v, check) end
  end
  return Copy(record, spec, false, check)
end

local function ReadKnowledge(saved, check)
  local rows = saved.rows or ReadBlock("pickups", saved, check)
  assert(not saved.count or #rows == saved.count, invalid)
  return Copy({rows=rows, start=saved.start, imported=saved.imported}, discovery, false, check)
end

local function ValidateLinks(data, check)
  local sources, routes = {}, {}
  for _, log in ipairs(data.sessions) do
    local id = log.routeSourceID
    if id then
      assert(not sources[id] and not data.knowledge[id], "Duplicate Harvest source ID.")
      sources[id] = true
    end
    check()
  end
  local function Sources(owner)
    for id in pairs(owner.sources or {}) do
      assert(sources[id] or data.knowledge[id], "Missing route source. Export the complete Harvest history.")
      check()
    end
  end
  for _, item in ipairs(data.routes) do
    assert(not routes[item.id], "Duplicate Harvest route ID.")
    routes[item.id] = item
    Sources(item)
    if item.versions then
      assert(#item.versions <= 5, invalid)
      for _, v in ipairs(item.versions) do
        assert(v.draft.map == item.map, invalid)
        Sources(v.draft)
      end
    end
    check()
  end
  for _, item in ipairs(data.routes) do
    if item.parentID then
      local parent = routes[item.parentID]
      assert(parent and not parent.parentID and parent.map == item.map, "Missing or invalid route parent.")
    end
    check()
  end
  for id in pairs(data.performance) do assert(routes[id], "Missing measured route."); check() end
  for _, field in ipairs({"excludedZones", "recoveredSites"}) do
    for map, list in pairs(data[field] or {}) do
      for _, p in ipairs(list) do assert(map == p.map, invalid); check() end
    end
  end
end

function T.Export(check)
  check = check or NoCheck
  local state = State(check)
  local db = state.db
  local data = {kind="harvest", version=1, sessions={}, knowledge={}, routes={},
    performance=Copy(db.performance or {}, dataset.fields.performance, false, check),
    excludedZones=Copy(db.excludedZones or {}, dataset.fields.excludedZones, false, check),
    recoveredSites=db.recoveredSites and Copy(db.recoveredSites, dataset.fields.recoveredSites, false, check)}
  for i, log in ipairs(state.logs) do
    Watch(state, log, "name")
    Watch(state, log, "favorite")
    data.sessions[i] = ReadOwner(log, session, check)
    check()
  end
  for id, saved in pairs(db.knowledge or {}) do
    assert(ID(id), invalid)
    data.knowledge[id] = ReadKnowledge(saved, check)
    check()
  end
  for i, item in ipairs(db.items) do
    Watch(state, item, "revision")
    Watch(state, item, "trashed")
    data.routes[i] = ReadOwner(item, route, check)
    check()
  end
  ValidateLinks(data, check)
  local text = T.Encode(data, check)
  assert(not Unavailable(state.char) and Current(state), stale)
  return text
end

-- Only locally encoded, checked pages can enter a saved revision. Repack after
-- translating the source IDs, without using the live route's undo stack.
local function Pack(key, rows, check)
  local parts = {}
  for first = 1, math.max(#rows, 1), 64 do
    local page = {}
    for i = first, math.min(#rows, first+63) do page[#page+1] = rows[i] end
    local data = assert(S.Pack(key, page))
    check()
    local decoded = assert(S.Unpack(key, data))
    assert(#page == #decoded, invalid)
    for i, row in ipairs(page) do
      assert(S.Equal(row, decoded[i], key ~= "pickups"), "Failed to save transferred records.")
    end
    parts[#parts+1] = data
    check()
  end
  return concat(parts, ":")
end

local function PackVersions(item, check)
  local bytes = 0
  for i, v in ipairs(item.versions) do
    local old = v.draft
    local saved = {revision=v.revision, at=v.at, reason=v.reason, profession=old.profession}
    for _, key in ipairs(geometry) do
      local rows = old[key]
      old[key == "trailSites" and "trailSiteCount" or key .. "Count"] = rows and #rows or 0
      if rows then
        saved[key], old[key] = Pack(key, rows, check), nil
        bytes = bytes + #saved[key]
      end
    end
    saved.settings = assert(S.Pack("catalog", {old}))
    bytes = bytes + #saved.settings + #saved.reason
    assert(bytes <= 256 * 1024, "Route history exceeds the 256 KiB limit after import. No data changed.")
    item.versions[i] = saved
    check()
  end
end

local function Equal(a, b, check, skip)
  if a == b then return true end
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  local count = 0
  for k, v in pairs(a) do
    if not skip or not skip[k] then
      local other = b[k]
      if type(v) == "number" and (k == "x" or k == "y" or k == "t" or k == "stop" or k == "ended") then
        local tolerance = (k == "x" or k == "y") and 0.000000501 or 0.000501
        if not other or math.abs(v-other) > tolerance then return false end
      elseif not Equal(v, other, check) then return false end
    end
    count = count+1
    if count % 32 == 0 then check() end
  end
  for k in pairs(b) do
    if not (skip and skip[k]) and a[k] == nil then return false end
    count = count+1
    if count % 64 == 0 then check() end
  end
  return true
end

local skipIndex = {routeSourceID=true, catalog=true, insightImported=true}
local function SameLog(log, existing, check)
  if not Equal(log, existing, check, skipIndex) then
    -- The storage worker may have summarized the imported rows since the
    -- first preview. Only skip if the new rows produce those exact totals.
    local copy = {}
    for k, v in pairs(log) do copy[k] = v end
    if not S.Rollup(copy, 0, {}, true, check) or not Equal(copy, existing, check, skipIndex) then return false end
  end
  return not log.catalog or not existing.catalog or Equal(log.catalog, existing.catalog, check)
end

local function Bucket(index, key)
  local list = index[key]
  if not list then list = {}; index[key] = list end
  return list
end

-- Deleting a session leaves its gathered rows under the same source ID.
-- Restoring that session must not turn those rows into a second set of visits.
local function SameYields(log, saved, check)
  if saved.imported or #saved.rows == 0 then return false end
  local i, last, same = 0, nil, true
  R.WalkGathered(log, nil, function(e, p, _, visit)
    i = i+1
    local row = saved.rows[i]
    if not row or row.id ~= e.id or row.name ~= e.name or row.count ~= e.count or row.at ~= e.at
        or row.visit ~= e.visit or row.action ~= e.action or row.firstAction ~= e.firstAction
        or row.profession ~= H.Origin(e, log) or not row.gathered or (not not row.node) ~= (visit ~= last)
        or row.location.map ~= p.map or row.location.x ~= p.x or row.location.y ~= p.y then same = false end
    last = visit
  end, nil, check)
  return same and i == #saved.rows
end

local function MergeSources(state, data, check)
  local logs, blocks, taken, sources = {}, {}, {}, {}
  local serial = state.db.sourceSerial or 0
  local function Fresh()
    serial = serial+1
    assert(ID(serial), invalid)
    return serial
  end
  for i, log in ipairs(state.logs) do
    Watch(state, state.logs, i)
    local list = Bucket(logs, log.start)
    list[#list+1] = log
    if log.routeSourceID then serial = math.max(serial, log.routeSourceID) end
    check()
  end
  for id, block in pairs(state.db.knowledge or {}) do
    local list = Bucket(blocks, block.start)
    list[#list+1] = id
    serial = math.max(serial, id)
    check()
  end
  -- Match one-to-one. Two real sessions can start in the same second, and
  -- multiple observations of the same position are not duplicate yields.
  for _, log in ipairs(data.sessions) do
    local id, match = log.routeSourceID
    local list = logs[log.start]
    if list then
      for _, candidate in ipairs(list) do
        check()
        if not taken[candidate] and candidate.seconds == log.seconds and candidate.count == log.count
            and SameLog(log, ReadOwner(candidate, session, check), check) then
          match, taken[candidate] = candidate, true
          break
        end
      end
    end
    if match then
      state.duplicates = state.duplicates+1
      Watch(state, match, "name")
      Watch(state, match, "favorite")
      if id then
        sources[id] = match.routeSourceID or Fresh()
        if not match.routeSourceID then state.assign[match] = sources[id] end
      end
    else
      if list then state.conflicts = state.conflicts+1 end
      log.routeSourceID = nil
      local detached = blocks[log.start]
      if detached then
        for _, existing in ipairs(detached) do
          local block = state.db.knowledge[existing]
          if not taken[existing] and SameYields(log, ReadKnowledge(block, check), check) then
            Watch(state, state.db.knowledge, existing)
            taken[existing], state.reattach[existing], log.routeSourceID = true, true, existing
            state.duplicates = state.duplicates+1
            break
          end
          check()
        end
      end
      if id and not log.routeSourceID then log.routeSourceID = Fresh() end
      if id then sources[id] = log.routeSourceID end
      state.addLogs[#state.addLogs+1] = log
    end
    check()
  end
  for id, block in pairs(data.knowledge) do
    local list = blocks[block.start]
    if list then
      for _, existing in ipairs(list) do
        check()
        if not taken[existing] and Equal(block, ReadKnowledge(state.db.knowledge[existing], check), check) then
          taken[existing], sources[id] = true, existing
          state.duplicates = state.duplicates+1
          break
        end
      end
    end
    if not sources[id] and not block.imported and logs[block.start] then
      for _, candidate in ipairs(logs[block.start]) do
        if not taken[candidate] and SameYields(ReadOwner(candidate, session, check), block, check) then
          taken[candidate], sources[id] = true, candidate.routeSourceID or Fresh()
          if not candidate.routeSourceID then state.assign[candidate] = sources[id] end
          state.duplicates = state.duplicates+1
          break
        end
        check()
      end
    end
    if not sources[id] then
      if list then state.conflicts = state.conflicts+1 end
      local maps = {}
      for i, row in ipairs(block.rows) do
        maps[row.location.map] = true
        if i % 32 == 0 then check() end
      end
      sources[id] = Fresh()
      state.addBlocks[sources[id]] = {start=block.start, imported=block.imported, maps=maps,
        count=#block.rows, data=Pack("pickups", block.rows, check)}
      state.yields = state.yields + #block.rows
    end
    check()
  end
  state.nextSource = serial
  return sources
end

local function Translate(owner, sources, check)
  if not owner.sources then return end
  local ids = {}
  for id in pairs(owner.sources) do ids[sources[id]] = true; check() end
  owner.sources = ids
end

local skipID = {id=true}
local function MergeRoutes(state, data, sources, check)
  local names, taken, ids = {}, {}, {}
  local serial = state.db.serial or 0
  for id in pairs(state.db.performance or {}) do serial = math.max(serial, id); check() end
  for _, item in ipairs(state.items) do
    local list = Bucket(names, item.name)
    list[#list+1] = item
    serial = math.max(serial, item.id)
    check()
  end
  -- Match masters first, even if the export lists a linked copy first.
  for pass = 1, 2 do
    for _, item in ipairs(data.routes) do
      check()
      if (pass == 2) == (item.parentID ~= nil) then
        if item.parentID then item.parentID = ids[item.parentID] end
        Translate(item, sources, check)
        if item.versions then
          for _, v in ipairs(item.versions) do Translate(v.draft, sources, check) end
        end
        local old, list = item.id, names[item.name]
        local history = data.performance[old]
        if list then
          for _, candidate in ipairs(list) do
            check()
            local stats = state.db.performance and state.db.performance[candidate.id]
            if not taken[candidate] and candidate.map == item.map and Equal(history, stats, check)
                and Equal(item, ReadOwner(candidate, route, check), check, skipID) then
              ids[old], taken[candidate] = candidate.id, true
              state.duplicates = state.duplicates+1
              Watch(state, candidate, "revision")
              Watch(state, candidate, "trashed")
              break
            end
          end
        end
        if not ids[old] then
          if list then state.conflicts = state.conflicts+1 end
          serial = serial+1
          assert(ID(serial), invalid)
          ids[old], item.id = serial, serial
          if R.ZoneBlocks(item.map) then
            local points, err = R.ClearPath(item, item.points)
            assert(points, err)
            item.points, item.closed = points, R.PathClosed(item, item.points)
          end
          if item.versions then PackVersions(item, check) end
          state.addRoutes[#state.addRoutes+1] = item
          state.addStats[serial] = history
        end
      end
    end
  end
  state.nextRoute = serial
end

local function MergeZones(state, data, check, field, additions)
  if not data[field] then return 0 end
  local count = 0
  Watch(state, state.db, field)
  local zones = state.db[field]
  for map, list in pairs(data[field]) do
    local current = zones and zones[map]
    if zones then Watch(state, zones, map) end
    local merged, seen = {}, {}
    local function Include(p)
      local key = ("%.17g:%.17g:%s"):format(p.x, p.y, p.profession or p.reason or "")
      if seen[key] then return false end
      seen[key] = true
      return true
    end
    if current then
      for i, p in ipairs(current) do
        Watch(state, current, i)
        Include(p)
        merged[i] = p
        check()
      end
      Watch(state, current, #current+1)
    end
    for _, p in ipairs(list) do
      if Include(p) then
        merged[#merged+1] = p
        additions[map] = merged
        count = count+1
      else state.duplicates = state.duplicates+1 end
      check()
    end
  end
  return count
end

-- Expose only the summary. Discarding a preview also frees its staged rows.
local previews = setmetatable({}, {__mode="k"})
function T.PreviewValue(value, check)
  check = check or NoCheck
  assert(type(value) == "table" and value.kind == "harvest" and value.version == 1, unsupported)
  local state = State(check)
  local data = Copy(value, dataset, true, check)
  ValidateLinks(data, check)
  state.addLogs, state.assign, state.reattach, state.addBlocks = {}, {}, {}, {}
  state.addRoutes, state.addStats, state.addZones, state.addSites = {}, {}, {}, {}
  state.duplicates, state.conflicts, state.yields = 0, 0, 0
  local sources = MergeSources(state, data, check)
  MergeRoutes(state, data, sources, check)
  local exclusions = MergeZones(state, data, check, "excludedZones", state.addZones)
  local recovered = MergeZones(state, data, check, "recoveredSites", state.addSites)
  assert(not Unavailable(state.char) and Current(state), stale)
  local plan = {summary=("Add sessions: %d. Saved discovery rows: %d. Routes: %d. Zone exclusions: %d. Recovered sites: %d. " ..
    "Skip duplicates: %d. Keep both copies on conflicts: %d. Normal recording and observation retention applies."):format(
    #state.addLogs, state.yields, #state.addRoutes, exclusions, recovered, state.duplicates, state.conflicts)}
  previews[plan] = state
  return plan
end

function T.Preview(text, check)
  return T.PreviewValue(T.Decode(text, check), check)
end

local function AddRecords(db, field, records)
  if not next(records) then return end
  local target = db[field] or {}
  for k, v in pairs(records) do target[k] = v end
  db[field] = target
end

function T.Apply(plan)
  local state = previews[plan]
  if not state then return nil, stale end
  local char, db = state.char, state.db
  local problem = Unavailable(char)
  if problem then return nil, problem end
  if InCombatLockdown() then return nil, "Leave combat before importing Harvest data." end
  if not Current(state) then return nil, stale end
  previews[plan] = nil
  if #state.addLogs == 0 and #state.addRoutes == 0 and not next(state.addBlocks)
      and not next(state.assign) and not next(state.addZones) and not next(state.addSites) then return true end
  -- All decoding and fallible work ended before this non-yielding commit.
  for log, id in pairs(state.assign) do log.routeSourceID = id end
  for id in pairs(state.reattach) do db.knowledge[id] = nil end
  for i, log in ipairs(state.addLogs) do state.logs[state.count+i] = log end
  for i, item in ipairs(state.addRoutes) do state.items[state.routes+i] = item end
  AddRecords(db, "knowledge", state.addBlocks)
  AddRecords(db, "performance", state.addStats)
  AddRecords(db, "excludedZones", state.addZones)
  AddRecords(db, "recoveredSites", state.addSites)
  db.serial, db.sourceSerial = state.nextRoute, state.nextSource
  char.herbSessions, char.herbRoutes = state.logs, db
  if S.Ready() then
    R.knowledgeRevision = R.knowledgeRevision+1
    H.Insights.ResetSites()
    if R.builder or R.discoveries then R.RefreshBuilder() end
    R.Changed()
    S.Optimize()
  end
  return true
end
