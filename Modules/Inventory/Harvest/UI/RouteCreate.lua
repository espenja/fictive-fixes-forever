-- Build a draft from selected sessions, observed yields and visit thresholds.
local _, addonTable = ...
local H = addonTable.Harvest
local R, M = H.Routes, H.module
local Work = addonTable.Work
local PAGE = 6
local baseSource = {base = true, profession = "both"}
local nextProfession = {both = "herbs", herbs = "mining", mining = "both"}
local sorts = {"Name", "Value", "Frequency", "Locations"}
local sortFields = {nil, "price", "visits", "locations"}
local ruleFields = {"minUnit", "minNode", "top", "low"}

local function ByName(a, b)
  if a.name == b.name then return a.id < b.id end
  return a.name < b.name
end

-- Include maps without pickups: a player can still save the recorded path.
local function Zones(route, check)
  local zones, maps = {}, {}
  local function Include(log, map)
    local zone = maps[map]
    if not zone then
      zone = {id = map, name = R.ZoneName(map), sessions = {}}
      zones[#zones + 1], maps[map] = zone, zone
    end
    local sessions = zone.sessions
    if log and sessions[#sessions] ~= log then sessions[#sessions + 1] = log end
  end
  local sources, err = R.Sources(route and route.map, nil, check)
  local function Gathered(_, point, log) Include(log, point.map) end
  for i = #sources, 1, -1 do
    local log = sources[i]
    if not route and H.Storage.Has(log, "route") then
      local last
      for _, point in ipairs(H.Storage.Rows(log, "route", check)) do
        if point.map ~= last then Include(log, point.map); last = point.map end
        check()
      end
    end
    R.WalkGathered(log, route and route.map, Gathered, nil, check)
    check()
  end
  if not route or route.base then
    for _, saved in ipairs(R.items) do
      if not saved.trashed and (not route or route.map == saved.map)
          and H.Storage.Count(saved, saved.recorded and "trailSites" or "spawns") > 0 then
        Include(nil, saved.map)
      end
      check()
    end
  end
  Work:Sort(zones, ByName, check)
  return zones, err
end

local function Size(set)
  local count = 0
  if set then for _ in pairs(set) do count = count + 1 end end
  return count
end

local function DrawList(list)
  local pages = math.max(1, math.ceil(#list.items / PAGE))
  list.page = math.min(pages, math.max(1, list.page))
  if list.sessions then
    list.heading:SetText((list.locked and "Master sessions" or "Sessions") .. "  ·  " ..
      (list.selected and list.count .. " selected" or "All (" .. #list.items .. ")"))
    list.all:SetShown(not list.locked and list.selected ~= nil)
  end
  list.pageLabel:SetText(list.page .. " / " .. pages)
  for i, row in ipairs(list.rows) do
    local item = list.items[(list.page - 1) * PAGE + i]
    row:SetShown(item ~= nil)
    if item then
      local key = list.sessions and item or item.id
      local checked = list.selected and list.selected[key]
      local auto = not checked and list.matches and list.matches[key]
      row.bg:SetColorTexture(1, 1, 1, checked and 0.2 or auto and 0.13 or i % 2 == 1 and 0.08 or 0.035)
      local name = item.name
      if list.sessions then
        if item.knowledge then name = name or "Saved discoveries"
        elseif rawget(item, "pickups") and item.pickups[1] or item.firstZone
            or (item.runs and item.runs[1] and item.runs[1].from == 0) then
          name = H.FarmName(item)
        end
        row.detail:SetText(date("%Y-%m-%d  %H:%M:%S", item.start) .. (item.knowledge and "  ·  Saved" or ""))
      else
        local _, icon = addonTable.Resources.Matches(item.id, item.profession)
        row.icon:SetTexture(icon or 134400)
        row.icon:SetDesaturated(H.settings().greyscale or false)
        row.price:SetText(item.price and H.Money(item.price) or "No price")
        local kind = item.profession == "both" and "Both" or R.ProfessionName(item.profession)
        local samples = item.visits > 0 and ("%d gathered · %d %s · %d %s"):format(item.count,
          item.visits, item.visits == 1 and "visit" or "visits", item.sessions, item.sessions == 1 and "session" or "sessions")
          or "Imported sites only"
        row.detail:SetText(("%s · %d %s · %s"):format(kind, item.locations, item.locations == 1 and "site" or "sites", samples))
      end
      local mark = checked and "[x]  " or auto and "[auto]  " or not list.selected and not list.matches and "[all]  " or "[ ]  "
      row.label:SetText(mark .. (name or "Recorded path"))
    end
  end
end

-- Search only changes the visible rows. It never changes the saved resource choices.
local function ShowHerbs(b, deferDraw)
  local list = b.herbs
  local query = b.search:GetText():lower()
  local items = {}
  for _, row in ipairs(list.stats) do
    if row.name:lower():find(query, 1, true) then items[#items + 1] = row end
  end
  local field = sortFields[b.sortIndex]
  if field then
    table.sort(items, function(a, c)
      if a[field] == c[field] then return ByName(a, c) end
      return (a[field] or -1) > (c[field] or -1)
    end)
  end
  list.items, list.page = items, 1
  b.sort:SetText("Sort: " .. sorts[b.sortIndex])
  if not deferDraw then DrawList(list) end
end

local function ReadRule(b)
  local rule = {}
  for i, key in ipairs(ruleFields) do
    local text = b[key]:GetText()
    if text ~= "" then
      if i <= 2 then
        if not text:match("^%d+%.?%d?%d?$") then return nil, "Enter silver with up to two decimal places." end
        rule[key] = math.floor(tonumber(text) * 100 + 0.5)
      else
        rule[key] = tonumber(text)
      end
      if not rule[key] or rule[key] < 1 then return nil, "Use positive thresholds, or leave the fields blank." end
    end
  end
  if b.usePlan then rule.plan = true end
  if next(rule) then return rule end
end

local function SetRule(b, rule)
  b.loading = true
  for i, key in ipairs(ruleFields) do
    local value = rule and rule[key]
    b[key]:SetText(value and tostring(i <= 2 and value / 100 or value) or "")
  end
  b.usePlan = rule and rule.plan or false
  b.plan:SetText(b.usePlan and "Missing plan: on" or "Missing plan: off")
  b.loading = false
end

local function Summary(b, check)
  local zone, list = b.zone, b.herbs
  if not zone or b.recorded then b.summary:SetText(""); return end
  if b.sourceError then b.summary:SetText(b.sourceError); DrawList(list); return end
  local selected, matches = b.sessions.selected, list.selected
  local rule, err = ReadRule(b)
  if rule then matches, err = R.ResolveRule(zone.id, selected, matches, rule, b.editing, list.stats) end
  list.matches = rule and matches
  DrawList(list)
  local visits = tonumber(b.visits:GetText())
  if not visits or visits < 1 or visits ~= math.floor(visits) then err = "Minimum visits must be a whole number of at least 1." end
  if err then b.summary:SetText(err); return end
  local herbs, logs = 0, {}
  for _, row in ipairs(list.stats) do if not matches or matches[row.id] then herbs = herbs + 1 end end
  local spots = R.CountStops(zone.id, selected, matches, visits, b.source, logs, b.profession, b.observations, check)
  if not zone.total then
    b.summary:SetText(("Locations: %d   ·   Matching sessions: %d   ·   Zone total unavailable"):format(spots, Size(logs)))
    return
  end
  b.summary:SetText(("Yields: %d/%d   ·   Locations: %d/%d   ·   Excluded: %d   ·   Matching sessions: %d/%d"):format(
    herbs, #list.stats, spots, zone.total, math.max(0, zone.total - spots), Size(logs), #zone.sessions))
end

local function CancelSummary(b)
  if b.summaryTimer then
    M:CancelTimer(b.summaryTimer)
    b.summaryTimer = nil
  end
end

local function Changed(b, sourcesChanged, check)
  if b.loading or not b.zones or not check and R.RefreshBuilder() then return end
  CancelSummary(b)
  b.draft = nil
  local log = M.log
  local pickups = log and #log.pickups
  if b.live ~= log or b.pickups ~= pickups then
    b.live, b.pickups = log, pickups
    for _, zone in ipairs(b.zones) do zone.total = nil end
    sourcesChanged = true
  end
  if b.sessions.count ~= 1 then b.recorded = false end
  if sourcesChanged then
    DrawList(b.sessions)
    local zone = b.zone
    b.observations, b.sourceError, b.herbs.matches = {}, b.selectionError, nil
    local rows
    if zone and not b.sourceError then
      rows, b.sourceError = R.HerbStats(zone.id, b.sessions.selected, b.editing, b.profession, b.observations, check)
      if rows and not zone.total then
        local all = b.source and b.source.base and baseSource or nil
        zone.total = R.CountStops(zone.id, nil, nil, 1, all, nil, "both", nil, check)
      end
    end
    b.herbs.stats = rows or {}
    -- Summary draws the rows after it resolves the automatic matches.
    ShowHerbs(b, b.zone and not b.recorded)
  end
  Summary(b, check)
  b.mode:SetText(b.recorded and "Use resource sites" or "Use recorded path")
  b.professionButton:SetShown(not b.recorded)
  b.professionButton:SetText(R.ProfessionName(b.profession))
  b.mode:SetShown(not b.source)
  b.base:SetShown(not b.editing and b.zone ~= nil)
  b.base:SetText(b.source and b.source.base and "Base route: on" or "Base route: off")
  b.herbs:SetShown(not b.recorded)
  b.rules:SetShown(not b.recorded)
  b.minimum:SetShown(not b.recorded)
  b.visits:SetShown(not b.recorded)
  b.explanation:SetShown(b.recorded)
  b.adaptive:SetShown(not b.recorded and b.zone ~= nil)
  b.planning:SetShown(not b.recorded and b.zone ~= nil)
  if b.sourceError or not b.zone and b.zoneError then
    b.status:SetText(b.sourceError or b.zoneError)
  elseif b.editing and not b.zone then
    b.status:SetText("No mapped resources remain in this zone. The saved route is unchanged.")
  elseif b.editing and b.sessions.count == 0 and b.sessions.selected then
    b.status:SetText(b.sessions.locked and "No sources remain. Edit the master route first." or "Choose replacement sessions or click Use all.")
  elseif b.zone and b.source and b.source.base then
    b.status:SetText("Base route: all sessions and saved sites. Selecting sessions or yields limits the route to matching discoveries.")
  elseif b.zone and #b.zone.sessions == 0 then
    b.status:SetText("Only saved route sites remain. Turn on Base route to use them.")
  elseif b.editing then
    b.status:SetText("Preview before saving. Rebuilding replaces manual waypoints. Observed yields are not guaranteed.")
  elseif not b.zone then
    b.status:SetText("No recorded sessions. Turn on Record farming routes and start a session.")
  elseif b.recorded then
    b.status:SetText("Preview or save the path you took in this zone.")
  else
    b.status:SetText("Select observed yields to find sites, not guaranteed drops. Select one session to use its recorded path.")
  end
end

local function FilterEdited(b)
  if b.loading or not b.zones then return end
  b.draft = nil
  CancelSummary(b)
  b.summaryTimer = M:ScheduleTimer(function()
    b.summaryTimer = nil
    Changed(b)
  end, 0.2)
end

local function ChooseZone(b, delta, check, refresh)
  if #b.zones > 0 then b.index = (b.index - 1 + delta) % #b.zones + 1 end
  local zone = b.zones[b.index]
  if delta ~= 0 and zone == b.zone then return end
  b.zone, b.recorded = zone, refresh and b.recorded or false
  b.zoneLabel:SetText(zone and (zone.name .. "  ·  " .. b.index .. " / " .. #b.zones) or "No zones")
  if not b.editing and (not b.defaultName or b.name:GetText() == b.defaultName) then
    b.defaultName = zone and (zone.name .. (b.source and " - Base" or "")) or ""
    b.name:SetText(b.defaultName)
  end
  local route, sessions, herbs = b.editing, b.sessions, b.herbs
  sessions.items, sessions.page = zone and zone.sessions or {}, 1
  sessions.locked = route and route.parentID ~= nil
  if refresh then
    -- Keep explicit choices, including an empty set. Never widen a selection
    -- to all sources when an old session becomes a saved discovery.
    if sessions.locked then
      sessions.selected, b.selectionError = R.SourceSet(route, check)
      sessions.count = Size(sessions.selected)
    elseif sessions.selected then
      local ids, selected = {}, {}
      for log in pairs(sessions.selected) do
        if log.routeSourceID then ids[log.routeSourceID] = true end
        check()
      end
      for _, log in ipairs(sessions.items) do
        if sessions.selected[log] or ids[log.routeSourceID] then selected[log] = true end
        check()
      end
      sessions.selected, sessions.count, b.selectionError = selected, Size(selected), nil
      if b.recorded and (sessions.count ~= 1 or not H.Storage.Has(next(selected), "route")) then b.recorded = false end
    end
    return Changed(b, true, check)
  end
  sessions.selected, b.selectionError = nil, nil
  if route then sessions.selected, b.selectionError = R.SourceSet(route, check) end
  sessions.count = Size(sessions.selected)
  b.selections = {}
  herbs.selected = nil
  if route and route.herbs then
    herbs.selected = {}
    for id in pairs(route.herbs) do herbs.selected[id] = true end
  end
  herbs.count = Size(herbs.selected)
  b.loading = true
  b.search:SetText("")
  b.loading = false
  Changed(b, true, check)
end

local function ClearFocus(b)
  b.name:ClearFocus()
  b.visits:ClearFocus()
  b.search:ClearFocus()
  for _, key in ipairs(ruleFields) do b[key]:ClearFocus() end
  b.planning.radius:ClearFocus()
end

function R.CloseBuilder()
  local b = R.builder
  if not b then return end
  R.CloseBlocks()
  Work:Cancel(R, "builder")
  b.scanning, b.ready = nil, nil
  CancelSummary(b)
  b.observations, b.live = nil, nil
  ClearFocus(b)
  b:Hide()
  b.zones, b.zone, b.draft = nil, nil, nil
  local route = b.editing
  b.editing, b.source, b.style, b.selections = nil, nil, nil, nil
  if route then R.ResumeBase(route) end
  b.sessions.items, b.sessions.selected = nil, nil
  b.herbs.items, b.herbs.selected, b.herbs.stats, b.herbs.matches = nil, nil, nil, nil
end

local function Back()
  R.Open()
end

local function Metrics(route)
  local yards, coverage, seconds = R.Metrics(route)
  local locations = route.spawns and #route.spawns .. " locations" or "Recorded path"
  local text = locations .. "  ·  " .. #route.points .. " points"
  if not yards then return text .. "  ·  Map scale unavailable" end
  return ("%s  ·  %.2f km  ·  %s travel  ·  %s"):format(text, yards * 0.0009144, H.Clock(math.floor(seconds + 0.5)),
    coverage and ("%.1f%% covered"):format(coverage) or "Coverage unknown")
end

local function Compare(b)
  local text = "Preview:  " .. Metrics(b.draft)
  if b.editing then text = "Saved:     " .. Metrics(b.editing) .. "\n" .. text end
  b.status:SetText(text)
end

local function Build(b, preview)
  if R.RefreshBuilder() then return end
  if b.summaryTimer or b.live ~= M.log or b.pickups ~= (M.log and #M.log.pickups) then Changed(b) end
  if not b.zone then return end
  if b.sourceError and not b.recorded then b.status:SetText(b.sourceError); return end
  if b.sessions.selected and b.sessions.count == 0 then b.status:SetText("Choose source sessions first."); return end
  local name = b.name:GetText():gsub("|", ""):match("^%s*(.-)%s*$")
  if name == "" then b.status:SetText("Enter a route name."); return end
  local visits = b.recorded and 1 or tonumber(b.visits:GetText())
  if not visits or visits < 1 or visits ~= math.floor(visits) then
    b.status:SetText("Minimum visits must be a whole number of at least 1.")
    return
  end
  -- A filter or source change invalidates the preview before saving.
  if not b.draft then
    local herbs = not b.recorded and b.herbs.selected or nil
    local rule, err
    if not b.recorded then rule, err = ReadRule(b) end
    if err then b.status:SetText(err); return end
    if herbs and not next(herbs) and not rule then b.status:SetText("Select resources or use a rule."); return end
    local mode, radius = b.planning:Get()
    if not b.recorded and not radius then b.status:SetText("Enter a detection range in yards."); return end
    local draft, reason = R.Generate(b.zone.id, b.sessions.selected, herbs, visits, b.recorded, mode, radius,
      b.weighted, b.source, rule, b.profession)
    if not draft then b.status:SetText(reason); return end
    b.draft = draft
    if b.editing then preview = true end
  end
  b.draft.name = name
  if preview then
    ClearFocus(b)
    Compare(b)
    R.Preview(b.draft, false, function(route)
      if not route.recorded and b.draft == route then
        b.planning:Set(route.mode, route.radius)
        Compare(b)
      end
    end)
  else
    if b.editing then
      local saved, err = R.ApplyFilters(b.editing, b.draft, b.style)
      if not saved then b.status:SetText(err); return end
    else
      local saved, err = R.Save(b.draft)
      if not saved then b.status:SetText(err); return end
    end
    Back()
  end
end

local function Line(parent, x, y, width, font)
  local label = H.Label(parent, font or "GameFontHighlight", "TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(false)
  return label
end

local function SelectHerbs(b, action)
  local list = b.herbs
  local selected = {}
  if action == "all" and not ReadRule(b) then
    selected = nil
  elseif action ~= "none" then
    for _, row in ipairs(list.stats) do
      if action == "all" or (action == "high" and row.price and row.price >= 5000)
        or (action == "invert" and (list.selected or list.matches) and not (list.selected and list.selected[row.id])) then
        selected[row.id] = true
      end
    end
  end
  list.selected, list.count = selected, Size(selected)
  Changed(b)
end

local function CreateList(b, x, sessions)
  local list = CreateFrame("Frame", nil, b)
  local width = sessions and 272 or 430
  list:SetSize(width, 303)
  list:SetPoint("TOPLEFT", x, -112)
  list.sessions, list.rows = sessions, {}
  if sessions then
    list.heading = H.Label(list, "GameFontNormal", "TOPLEFT", 4, -5)
    list.all = H.UI.Button(list, "Use all", 0, 65, function()
      if list.locked then return end
      list.selected, list.count = nil, 0
      Changed(b, true)
    end, 0)
    H.Label(list, "GameFontHighlightSmall", "TOPLEFT", 4, -34, "Saved discoveries keep sites, not paths.")
  else
    H.Label(list, "GameFontNormal", "TOPLEFT", 0, -5, "Find yield")
    b.search = H.UI.Input(list, 77, 0, 197)
    b.search:SetScript("OnTextChanged", function() if not b.loading and list.stats then ShowHerbs(b) end end)
    b.sort = H.UI.Button(list, "", 0, 148, function()
      b.sortIndex = b.sortIndex % #sorts + 1
      ShowHerbs(b)
    end, 0)
    list.all = H.UI.Button(list, "All", -352, 78, function() SelectHerbs(b, "all") end, -28)
    list.none = H.UI.Button(list, "None", -268, 78, function() SelectHerbs(b, "none") end, -28)
    list.invert = H.UI.Button(list, "Invert", -181, 81, function() SelectHerbs(b, "invert") end, -28)
    list.high = H.UI.Button(list, "High value (50s+)", 0, 175, function() SelectHerbs(b, "high") end, -28)
  end
  for i = 1, PAGE do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(width, 35)
    row:SetPoint("TOPLEFT", 0, -55 - (i - 1) * 37)
    H.UI.Highlight(row)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    if sessions then
      row.label = Line(row, 7, -3, 258)
      row.detail = Line(row, 26, -19, width - 30, "GameFontHighlightSmall")
    else
      row.icon = row:CreateTexture(nil, "ARTWORK")
      row.icon:SetSize(28, 28)
      row.icon:SetPoint("LEFT", 5, 0)
      row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      row.label = Line(row, 39, -3, 245)
      row.detail = Line(row, 39, -19, width - 45, "GameFontHighlightSmall")
      row.price = Line(row, 290, -3, 132)
      row.price:SetJustifyH("RIGHT")
    end
    row:SetScript("OnClick", function()
      if list.locked then return end
      local item = list.items[(list.page - 1) * PAGE + i]
      local key = sessions and item or item.id
      list.selected = list.selected or {}
      if list.selected[key] then
        list.selected[key], list.count = nil, list.count - 1
        if list.count == 0 then list.selected = nil end
      else
        list.selected[key], list.count = true, list.count + 1
      end
      Changed(b, sessions)
    end)
    list.rows[i] = row
  end
  local function Page(delta)
    list.page = list.page + delta
    DrawList(list)
  end
  list.pageLabel = H.Label(list, "GameFontHighlight", "TOP", 0, -285)
  list.previous = H.UI.Button(list, "Previous", -width / 2 - 33, 82, function() Page(-1) end, -279)
  list.next = H.UI.Button(list, "Next", -width / 2 + 115, 82, function() Page(1) end, -279)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  return list
end

local function CreateRules(b)
  local frame = CreateFrame("Frame", nil, b)
  frame:SetPoint("TOPLEFT", 16, -421)
  frame:SetSize(716, 52)
  H.Label(frame, "GameFontHighlightSmall", "TOPLEFT", 0, 0,
    "Match all filled fields. Checked resources are always included. Plan and inventory use Harvest goals.")
  local function Field(key, label, x, offset, width, numeric)
    H.Label(frame, "GameFontNormalSmall", "TOPLEFT", x, -28, label)
    local box = H.UI.Input(frame, x + offset, -22, width)
    if numeric then box:SetNumeric(true) end
    box:SetMaxLetters(numeric and 5 or 9)
    box:SetScript("OnTextChanged", function() FilterEdited(b) end)
    b[key] = box
  end
  Field("minUnit", "Min unit (s)", 0, 70, 71)
  Field("minNode", "Min node (s)", 151, 79, 71)
  Field("top", "Top", 311, 29, 42, true)
  Field("low", "Stock below", 392, 77, 50, true)
  b.plan = H.UI.Button(frame, "", -59, 130, function()
    b.usePlan = not b.usePlan
    b.plan:SetText(b.usePlan and "Missing plan: on" or "Missing plan: off")
    Changed(b)
  end, -22)
  b.clearRules = H.UI.Button(frame, "Clear", 0, 54, function() SetRule(b); Changed(b) end, -22)
  return frame
end

local function CreateBuilder()
  local b = H.UI.Dialog(748, 618)
  b.title = H.Label(b, "GameFontNormalLarge", "TOPLEFT", 16, -13, "Create a farming route")
  H.UI.Window(b)
  H.UI.Section(b, -37, 70)
  H.UI.Section(b, -536, 37)
  b.close = H.UI.Button(b, "x", -10, 24, Back, -9)
  H.Label(b, "GameFontNormal", "TOPLEFT", 16, -49, "Zone")
  b.previousZone = H.UI.Button(b, "<", -649, 30, function() ChooseZone(b, -1) end, -43)
  b.zoneLabel = Line(b, 105, -49, 282)
  b.blocks = H.UI.Button(b, "Zone blocks", -247, 110, function()
    if b.zone then R.EditBlocks(b.zone.id, nil, false, function() b.draft = nil end) end
  end, -43)
  b.nextZone = H.UI.Button(b, ">", -210, 30, function() ChooseZone(b, 1) end, -43)
  b.minimum = H.Label(b, "GameFontNormal", "TOPLEFT", 561, -49, "Minimum visits")
  b.visits = H.UI.Input(b, 681, -43, 51)
  b.visits:SetNumeric(true)
  b.visits:SetMaxLetters(5)
  b.visits:SetScript("OnTextChanged", function() FilterEdited(b) end)
  H.Label(b, "GameFontNormal", "TOPLEFT", 16, -84, "Route name")
  b.name = H.UI.Input(b, 105, -78, 268)
  b.professionButton = H.UI.Button(b, "", -210, 154, function()
    b.selections[b.profession] = b.herbs.selected
    b.profession = nextProfession[b.profession]
    b.herbs.selected = b.selections[b.profession]
    b.herbs.count = Size(b.herbs.selected)
    Changed(b, true)
  end, -78)
  b.mode = H.UI.Button(b, "", -16, 171, function()
    if not b.zone then return end
    if b.sessions.count ~= 1 or not H.Storage.Has(next(b.sessions.selected), "route") then
      b.status:SetText("Select one session with a recorded path."); return
    end
    b.recorded = not b.recorded
    Changed(b)
  end, -78)
  b.sessions = CreateList(b, 16, true)
  b.herbs = CreateList(b, 302, false)
  b.rules = CreateRules(b)
  b.explanation = H.Label(b, "GameFontHighlight", "TOPLEFT", 322, -150,
    "Recorded path\n\nKeep the original path in this zone. Resource and visit filters only apply to loops.")
  b.explanation:SetWidth(370)
  b.summary = Line(b, 16, -475, 716)
  b.status = H.Label(b, "GameFontNormal", "TOPLEFT", 16, -498)
  b.status:SetWidth(716)
  b.status:SetJustifyH("LEFT")
  b.planning = R.PlanControls(b, -543, function() b.draft = nil; b.status:SetText("Preview to see the new plan.") end)
  b.adaptive = H.UI.Button(b, "Adaptive: off", -16, 175, function()
    b.weighted = not b.weighted
    b.adaptive:SetText(b.weighted and "Adaptive: on" or "Adaptive: off")
    b.draft = nil
    b.status:SetText("The location count is before adaptive routing. Preview to see the new plan.")
  end, -543)
  b.cancel = H.UI.Button(b, "Cancel", -650, 82, Back, -582)
  b.base = H.UI.Button(b, "Base route: off", -483, 156, function()
    b.source = not b.source and baseSource or nil
    for _, zone in ipairs(b.zones) do zone.total = nil end
    if b.source then
      b.profession, b.weighted = "both", false
      b.adaptive:SetText("Adaptive: off")
      b.loading = true
      b.visits:SetText("1")
      SetRule(b)
      b.planning:Set("Exact", 0)
    end
    ChooseZone(b, 0)
  end, -582)
  b.preview = H.UI.Button(b, "Preview", -116, 90, function() Build(b, true) end, -582)
  b.save = H.UI.Button(b, "Save route", -16, 94, function() Build(b, false) end, -582, "primary")
  return b
end

local function FinishWindow(b)
  local route = b.editing
  if route then
    b.zoneLabel:SetText(R.ZoneName(route.map))
    if b.zone and not b.sourceError then
      local master = R.Master(route)
      local missing = b.herbs.count
      if route.herbs then
        for _, row in ipairs(b.herbs.stats) do if route.herbs[row.id] then missing = missing - 1 end end
      end
      if missing > 0 or master.sources and Size(master.sources) ~= b.sessions.count then
        b.status:SetText("Some saved sources are missing. Review both lists before rebuilding.")
      elseif not master.sources and not master.allSources then
        b.status:SetText("Older route: choose source sessions or use all mapped resources in this zone.")
      elseif route.recorded then
        b.status:SetText("Saving replaces this recorded path with a loop through the selected resource sites.")
      end
    end
  end
  if route and route.mode then b.planning:Set(route.mode, route.radius)
  elseif b.zone then b.planning:Set(R.DefaultPlan(b.zone.id)) end
end

local function Scan(b)
  local route, refresh = b.editing, b.ready
  local map = refresh and b.zone and b.zone.id
  CancelSummary(b)
  b.draft, b.scanning, b.knowledgeRevision = nil, true, R.knowledgeRevision
  b.summary:SetText("")
  b.status:SetText("Reading recorded paths and resource sites…")
  for _, control in ipairs(b.scanControls) do control:Hide() end
  Work:Run(R, "builder", function(check)
    b.zones, b.zoneError = Zones(route, check)
    b.index = 1
    if map then
      for i, zone in ipairs(b.zones) do
        if zone.id == map then b.index = i; break end
        check()
      end
    end
    ChooseZone(b, 0, check, refresh and b.zones[b.index] and b.zones[b.index].id == map)
  end, function()
    if b.knowledgeRevision ~= R.knowledgeRevision then return Scan(b) end
    if not refresh then FinishWindow(b) end
    b.scanning, b.ready = nil, true
    b.previousZone:SetShown(not route)
    b.nextZone:SetShown(not route)
    b.sessions:Show()
    b.save:Show()
    b.preview:Show()
    b.name:Show()
  end, function(message)
    b.scanning, b.zones, b.zone = nil, nil, nil
    b.status:SetText("Cannot load recorded routes: " .. tostring(message))
  end)
end

function R.RefreshBuilder()
  local b = R.builder
  if not b or not b:IsShown() then return end
  if b.knowledgeRevision ~= R.knowledgeRevision then Scan(b) end
  return b.scanning
end

function R.CreateWindow(route, style)
  if not R.builder then
    local b = CreateBuilder()
    b.scanControls = {b.previousZone, b.nextZone, b.sessions, b.save, b.preview, b.name, b.mode, b.base,
      b.professionButton, b.herbs, b.rules, b.minimum, b.visits, b.explanation, b.adaptive, b.planning}
    R.builder = b
  end
  local b = R.builder
  b.editing, b.source, b.style, b.ready = route, route, style, nil
  b.profession, b.defaultName = R.Profession(route), nil
  b.title:SetText(route and "Edit route filters" or "Create a farming route")
  b.save:SetText(route and "Save filters" or "Save route")
  b.zoneLabel:SetText(route and R.ZoneName(route.map) or "Loading zones…")
  if route then b.name:SetText(style.box:GetText()) end
  b.weighted = route and route.adaptive or false
  b.adaptive:SetText(b.weighted and "Adaptive: on" or "Adaptive: off")
  b.loading, b.sortIndex = true, 1
  b.visits:SetText(tostring(route and route.minVisits or 1))
  SetRule(b, route and route.rule)
  Scan(b)
  b:Show()
end
