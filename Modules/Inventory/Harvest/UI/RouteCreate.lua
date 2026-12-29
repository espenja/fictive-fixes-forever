-- Choose resources from a zone. Path settings belong to the map preview.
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

-- Reading a pickup is cheap. Keep the worker's time limit, but count a batch
-- of these small operations as one step toward its per-frame work limit.
local function ScanBudget(check)
  local left = 16
  return function()
    left = left - 1
    if left == 0 or not Work:TimeLeft() then
      left = 16
      check()
    end
  end
end

function R.WarmResourceCatalog()
  if not M.sessions[1] and not (R.db.knowledge and next(R.db.knowledge)) then return end
  Work:Run(R, "resourceCatalog", function(check)
    R.ResourceCatalog(ScanBudget(check))
  end, nil, function(message)
    H.Storage.db.problem = "Cannot index gathering locations: " .. message
  end)
end

local function Zones(route, check, browse)
  -- A window opened during login shares the scan, even if the other window closes.
  while Work:Busy(R, "resourceCatalog") do coroutine.yield() end
  local catalog, err = R.ResourceCatalog(check)
  if not catalog then return {}, err end
  local zones, maps = {}, {}
  local function Include(map)
    if maps[map] then return end
    maps[map] = true
    zones[#zones + 1] = {id = map, name = R.ZoneName(map), events = catalog[map] or {}}
  end
  for map in pairs(catalog) do
    if not route or map == route.map then Include(map) end
  end
  if R.db.recoveredSites then
    for map in pairs(R.db.recoveredSites) do if not route or route.map == map then Include(map) end end
  end
  -- Base routes can also recover sites from older routes without item records.
  if not browse and (not route or route.base) then
    for _, saved in ipairs(R.items) do
      if not saved.trashed and (not route or route.map == saved.map)
          and H.Storage.Count(saved, saved.recorded and "trailSites" or "spawns") > 0 then
        Include(saved.map)
      end
      check()
    end
  end
  Work:Sort(zones, ByName, check)
  return zones, err
end

local function DrawList(list)
  local pages = math.max(1, math.ceil(#list.items / PAGE))
  list.page = math.min(pages, math.max(1, list.page))
  list.pageLabel:SetText(list.page .. " / " .. pages)
  list.empty:SetShown(#list.items == 0)
  for i, row in ipairs(list.rows) do
    local item = list.items[(list.page - 1) * PAGE + i]
    row:SetShown(item ~= nil)
    if item then
      local checked = list.selected and list.selected[item.id]
      local auto = not checked and list.matches and list.matches[item.id]
      row.bg:SetColorTexture(1, 1, 1, checked and 0.2 or auto and 0.13 or i % 2 == 1 and 0.08 or 0.035)
      local icon
      if not item.recovered then icon = select(2, addonTable.Resources.Matches(item.id, item.profession)) end
      row.icon:SetTexture(icon or 134400)
      row.icon:SetDesaturated(H.settings().greyscale or false)
      row.price:SetText(item.recovered and "" or item.price and H.Money(item.price) or "No price")
      local kind = item.profession == "both" and "Both" or R.ProfessionName(item.profession)
      local samples = item.visits > 0 and ("%d gathered · %d %s"):format(item.count,
        item.visits, item.visits == 1 and "visit" or "visits") or (item.recovered and "Unknown yield · no visit data" or "Imported sites only")
      row.detail:SetText(("%s · %d %s · %s"):format(kind, item.locations, item.locations == 1 and "site" or "sites", samples))
      local mark = checked and "[x]  " or auto and "[auto]  " or not list.selected and not list.matches and "[all]  " or "[ ]  "
      row.label:SetText(mark .. item.name)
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
  b.plan:SetText(b.usePlan and "Missing ingredients: on" or "Missing ingredients: off")
  b.loading = false
end

local function Summary(b, check)
  local zone, list = b.zone, b.herbs
  if not zone then b.summary:SetText(""); return end
  if b.sourceError then b.summary:SetText(""); DrawList(list); return end
  local matches = list.selected
  local rule, err = ReadRule(b)
  if rule then matches, err = R.ResolveRule(zone.id, nil, matches, rule, b.editing, list.stats) end
  list.matches = rule and matches
  DrawList(list)
  local visits = tonumber(b.visits:GetText())
  if not visits or visits < 1 or visits ~= math.floor(visits) then err = "Minimum visits must be a whole number of at least 1." end
  if err then b.summary:SetText(err); return end
  local herbs = 0
  for _, row in ipairs(list.stats) do if not matches or matches[row.id] then herbs = herbs + 1 end end
  local spots = R.CountStops(zone.id, nil, matches, visits, b.source, b.profession, b.observations, check)
  local total = zone.total and ("/" .. zone.total) or " (zone total unavailable)"
  b.summary:SetText(("Resources: %d/%d   ·   Locations: %d%s"):format(herbs, #list.stats, spots, total))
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
  if sourcesChanged then
    local zone = b.zone
    b.observations, b.sourceError, b.herbs.matches = {}, b.zoneError, nil
    local rows
    if zone and not b.sourceError then
      local separate = not zone.total and (b.editing or b.profession ~= "both") and {}
      rows, b.sourceError = R.HerbStats(zone.id, nil, b.editing, b.profession, b.observations, check, false, zone.events, separate)
      if rows and not zone.total then
        local all = b.source and b.source.base and baseSource or nil
        zone.total = R.CountStops(zone.id, nil, nil, 1, all, "both", separate or b.observations, check)
      end
    end
    b.herbs.stats = rows or {}
    ShowHerbs(b, b.zone)
  end
  Summary(b, check)
  b.professionButton:SetText(R.ProfessionName(b.profession))
  b.base:SetShown(not b.editing and b.zone ~= nil)
  b.base:SetText(b.source and b.source.base and "Base route: on" or "Base route: off")
  if b.sourceError then
    b.status:SetText(b.sourceError)
  elseif not b.zone then
    b.status:SetText(b.editing and "No mapped resources remain in this zone. The saved route is unchanged."
      or "No mapped resources yet. Gather herbs or ore, or import known sites.")
  elseif b.editing and b.editing.recorded then
    b.status:SetText("Saving replaces this recorded path with a loop through the filtered sites in this zone.")
  elseif b.source and b.source.base then
    b.status:SetText("Base routes also include saved sites without resource details until you filter by resource.")
  elseif b.zone and R.db.recoveredSites and R.db.recoveredSites[b.zone.id] then
    b.status:SetText("Recovered sites have no known yield. Use All resources or a profession without an item filter to include them.")
  elseif #b.herbs.stats == 0 then
    b.status:SetText(b.editing and "No sites match this profession." or "Try another profession, or turn on Base route to include older saved sites.")
  else
    b.status:SetText("Preview to adjust the path and detection range. A known site does not guarantee a drop.")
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
  b.zone = zone
  b.zoneLabel:SetText(not zone and "No zones" or b.editing and zone.name or (zone.name .. "  ·  " .. b.index .. " / " .. #b.zones))
  if refresh then return Changed(b, true, check) end
  local route, herbs = b.editing, b.herbs
  if not route and (not b.defaultName or b.name:GetText() == b.defaultName) then
    b.defaultName = zone and (zone.name .. (b.source and " - Base" or "")) or ""
    b.name:SetText(b.defaultName)
  end
  if route and route.mode then b.planMode, b.radius = route.mode, route.radius
  elseif b.source and b.source.base then b.planMode, b.radius = "Exact", 0
  elseif zone then b.planMode, b.radius = R.DefaultPlan(zone.id) end
  b.selections, herbs.selected = {}, nil
  if route and route.herbs then
    herbs.selected = {}
    for id in pairs(route.herbs) do herbs.selected[id] = true end
  end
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
end

function R.CloseBuilder()
  if R.discoveries then R.discoveries:Hide() end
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
  if b.sourceError then b.status:SetText(b.sourceError); return end
  local name = b.name:GetText():gsub("|", ""):match("^%s*(.-)%s*$")
  if name == "" then b.status:SetText("Enter a route name."); return end
  local visits = tonumber(b.visits:GetText())
  if not visits or visits < 1 or visits ~= math.floor(visits) then
    b.status:SetText("Minimum visits must be a whole number of at least 1.")
    return
  end
  -- A filter or source change invalidates the preview before saving.
  if not b.draft then
    local herbs = b.herbs.selected
    local rule, err = ReadRule(b)
    if err then b.status:SetText(err); return end
    if herbs and not next(herbs) and not rule then b.status:SetText("Select resources or use a rule."); return end
    local draft, reason = R.Generate(b.zone.id, nil, herbs, visits, false, b.planMode, b.radius,
      b.editing and b.editing.adaptive or false, b.source, rule, b.profession)
    if not draft then b.status:SetText(reason); return end
    if b.style and b.style.color then
      draft.color, draft.opacity, draft.thickness = b.style.color, b.style.opacity, b.style.thickness
    end
    b.draft = draft
    if b.editing then preview = true end
  end
  b.draft.name = name
  if preview then
    ClearFocus(b)
    Compare(b)
    R.Preview(b.draft, false, function(route)
      if b.draft == route then
        b.planMode, b.radius = route.mode, route.radius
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
  list.selected = selected
  Changed(b)
end

local function CreateList(b, selectSite)
  local list = CreateFrame("Frame", nil, b)
  local width = 506
  list:SetSize(width, 360)
  list:SetPoint("TOPLEFT", 16, -90)
  list.rows = {}
  H.Label(list, "GameFontNormal", "TOPLEFT", 0, -5, "Find resource")
  b.search = H.UI.Input(list, 105, 0, 240)
  b.search:SetScript("OnTextChanged", function() if not b.loading and list.stats then ShowHerbs(b) end end)
  b.sort = H.UI.Button(list, "", 0, 148, function()
    b.sortIndex = b.sortIndex % #sorts + 1
    ShowHerbs(b)
  end, 0)
  if selectSite then
    list.all = H.UI.Button(list, "Show all sites", 0, 148, function() selectSite(nil) end, -34)
    H.Label(list, "GameFontHighlightSmall", "TOPLEFT", 0, -41, "Click a resource to see its sites on the map.")
  else
    list.all = H.UI.Button(list, "All", -411, 95, function() SelectHerbs(b, "all") end, -34)
    list.none = H.UI.Button(list, "None", -309, 95, function() SelectHerbs(b, "none") end, -34)
    list.invert = H.UI.Button(list, "Invert", -197, 105, function() SelectHerbs(b, "invert") end, -34)
    list.high = H.UI.Button(list, "High value (50s+)", 0, 190, function() SelectHerbs(b, "high") end, -34)
  end
  list.empty = H.Label(list, "GameFontHighlight", "TOP", 0, -151, "No matching resources")
  for i = 1, PAGE do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(width, 39)
    row:SetPoint("TOPLEFT", 0, -68 - (i - 1) * 43)
    H.UI.Highlight(row)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(30, 30)
    row.icon:SetPoint("LEFT", 5, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.label = Line(row, 43, -5, 310)
    row.detail = Line(row, 43, -21, width - 48, "GameFontHighlightSmall")
    row.price = Line(row, 359, -5, 139)
    row.price:SetJustifyH("RIGHT")
    row:SetScript("OnClick", function()
      local item = list.items[(list.page - 1) * PAGE + i]
      if selectSite then selectSite(not (list.selected and list.selected[item.id]) and item or nil); return end
      local key = item.id
      list.selected = list.selected or {}
      list.selected[key] = not list.selected[key] or nil
      Changed(b)
    end)
    list.rows[i] = row
  end
  local function Page(delta)
    list.page = list.page + delta
    DrawList(list)
  end
  list.pageLabel = H.Label(list, "GameFontHighlight", "TOP", 0, -339)
  list.previous = H.UI.Button(list, "Previous", -width / 2 - 33, 82, function() Page(-1) end, -333)
  list.next = H.UI.Button(list, "Next", -width / 2 + 115, 82, function() Page(1) end, -333)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  return list
end

local function CreateRules(b)
  local frame = CreateFrame("Frame", nil, b)
  frame:SetPoint("TOPLEFT", 535, -82)
  frame:SetSize(355, 372)
  H.UI.Section(frame, 0, 84, "Location filters")
  H.Label(frame, "GameFontNormal", "TOPLEFT", 18, -34, "Profession")
  b.professionButton = H.UI.Button(frame, "", -18, 165, function()
    b.selections[b.profession] = b.herbs.selected
    b.profession = nextProfession[b.profession]
    b.herbs.selected = b.selections[b.profession]
    Changed(b, true)
  end, -27)
  local function Field(key, label, y, numeric)
    H.Label(frame, "GameFontNormal", "TOPLEFT", 18, y - 5, label)
    local box = H.UI.Input(frame, 241, y, 96)
    if numeric then box:SetNumeric(true) end
    box:SetMaxLetters(numeric and 5 or 9)
    box:SetScript("OnTextChanged", function() FilterEdited(b) end)
    b[key] = box
  end
  Field("visits", "Minimum visits per site", -55, true)
  H.UI.Section(frame, -92, 280, "Automatic resource rules")
  local help = H.Label(frame, "GameFontHighlightSmall", "TOPLEFT", 18, -122,
    "Resources must match all filled rules. Checked resources always count. Leave rules blank to use only the list on the left.")
  help:SetWidth(318)
  help:SetJustifyH("LEFT")
  Field("minUnit", "Min. price per item (silver)", -174)
  Field("minNode", "Min. value per visit (silver)", -204)
  Field("top", "Top items by price", -234, true)
  Field("low", "Stock below", -264, true)
  b.plan = H.UI.Button(frame, "", -125, 212, function()
    b.usePlan = not b.usePlan
    b.plan:SetText(b.usePlan and "Missing ingredients: on" or "Missing ingredients: off")
    Changed(b)
  end, -298)
  b.clearRules = H.UI.Button(frame, "Clear rules", -18, 99, function() SetRule(b); Changed(b) end, -298)
  local goals = H.Label(frame, "GameFontHighlightSmall", "TOPLEFT", 18, -333,
    "Stock and missing ingredients use the inventory and craft list in Harvest goals.")
  goals:SetWidth(318)
  goals:SetJustifyH("LEFT")
  return frame
end

local function CreateBuilder()
  local b = H.UI.Dialog(896, 586)
  b.title = H.Label(b, "GameFontNormalLarge", "TOPLEFT", 16, -13, "Create a farming route")
  H.UI.Window(b)
  H.UI.Section(b, -37, 38)
  H.UI.Section(b, -464, 72)
  b.onEscape = Back
  b.close = H.UI.Button(b, "x", -10, 24, Back, -9)
  H.Label(b, "GameFontNormal", "TOPLEFT", 16, -49, "Zone")
  b.previousZone = H.UI.Button(b, "<", -804, 30, function() ChooseZone(b, -1) end, -44)
  b.zoneLabel = Line(b, 99, -49, 268)
  b.nextZone = H.UI.Button(b, ">", -492, 30, function() ChooseZone(b, 1) end, -44)
  b.blocks = H.UI.Button(b, "Zone blocks", -370, 112, function()
    if b.zone then R.EditBlocks(b.zone.id, nil, false, function() b.draft = nil end) end
  end, -44)
  H.Label(b, "GameFontNormal", "TOPLEFT", 552, -49, "Route name")
  b.name = H.UI.Input(b, 648, -44, 232)
  b.herbs = CreateList(b)
  b.rules = CreateRules(b)
  b.summary = Line(b, 16, -474, 864)
  b.status = H.Label(b, "GameFontNormal", "TOPLEFT", 16, -495)
  b.status:SetWidth(864)
  b.status:SetJustifyH("LEFT")
  b.cancel = H.UI.Button(b, "Cancel", -798, 82, Back, -548)
  b.base = H.UI.Button(b, "Base route: off", -630, 156, function()
    b.source = not b.source and baseSource or nil
    for _, zone in ipairs(b.zones) do zone.total = nil end
    if b.source then
      b.profession, b.loading = "both", true
      b.visits:SetText("1")
      SetRule(b)
    end
    ChooseZone(b, 0)
  end, -548)
  b.preview = H.UI.Button(b, "Preview", -138, 112, function() Build(b, true) end, -548)
  b.save = H.UI.Button(b, "Save route", -16, 112, function() Build(b, false) end, -548, "primary")
  return b
end

local function Scan(b)
  local route, refresh = b.editing, b.ready
  local map = refresh and b.zone and b.zone.id
  CancelSummary(b)
  b.draft, b.scanning, b.knowledgeRevision = nil, true, R.knowledgeRevision
  b.summary:SetText("")
  b.status:SetText("Reading known resource sites…")
  for _, control in ipairs(b.scanControls) do control:Hide() end
  Work:Run(R, "builder", function(check)
    check = ScanBudget(check)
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
    b.scanning, b.ready = nil, true
    b.previousZone:SetShown(not route and #b.zones > 1)
    b.nextZone:SetShown(not route and #b.zones > 1)
    b.blocks:SetShown(b.zone ~= nil)
    b.save:SetShown(b.zone ~= nil)
    b.preview:SetShown(b.zone ~= nil)
    b.name:Show()
    b.herbs:Show()
    b.rules:Show()
  end, function(message)
    b.scanning, b.zones, b.zone = nil, nil, nil
    b.status:SetText("Cannot load resource sites: " .. tostring(message))
  end)
end

-- The catalog shows what was gathered, including sites excluded from routes.
local function DisplaySites(b, item)
  b.herbs.selected = item and {[item.id] = true} or nil
  b.selected = item and item.id
  local sites, kinds = {}, {}
  local last, latest
  if b.zone then
    local zone = R.NewZone(b.zone.id)
    for _, row in ipairs(b.herbs.stats) do
      if not item or item == row then
        if row.last and (not last or row.last > last) then last, latest = row.last, row.latest end
        for _, point in ipairs(row.sites) do
          local index = #sites + 1
          sites[index] = point
          local added, stop = R.AddStop(zone, sites, index)
          if not added then sites[index] = nil end
          kinds[stop] = kinds[stop] and kinds[stop] ~= row.profession and "both" or row.profession
        end
      end
    end
  end
  b.sites, b.kinds = sites, kinds
  b.summary:SetText((item and item.name or R.ProfessionName(b.profession)) .. "  ·  " .. #sites .. " locations")
  b.latest:SetText(last and ("Last gather: %s  ·  %.1f, %.1f"):format(date("%d %b %Y %H:%M", last), latest.x * 100, latest.y * 100) or "")
  DrawList(b.herbs)
  b.redraw()
end

local function AddRecoveredRows(rows, map, profession)
  local sites = R.db.recoveredSites and R.db.recoveredSites[map]
  if not sites then return end
  local groups = {}
  for _, site in ipairs(sites) do
    local kind = site.profession
    if profession == "both" or profession == kind then
      local row = groups[kind]
      if not row then
        row = {id = kind, profession = kind, recovered = true, sites = {}, locations = 0, visits = 0,
          name = kind == "herbs" and "Recovered herb sites" or "Recovered mining sites"}
        groups[kind], rows[#rows + 1] = row, row
      end
      row.locations = row.locations + 1
      row.sites[row.locations] = site
    end
  end
end

local function ReadDiscoveries(b, delta)
  local map = b.zone and b.zone.id or select(3, H.PlayerPosition())
  local selected = not delta and b.selected
  b.herbs:Hide()
  b.summary:SetText("Reading zone discoveries…")
  b.latest:SetText("")
  local zones, index, rows, problem
  Work:Run(b, "sites", function(check)
    check = ScanBudget(check)
    if delta and b.revision == R.knowledgeRevision then zones = b.zones
    else zones, problem = Zones(nil, check, true) end
    index = 1
    if problem or #zones == 0 then return end
    if delta then index = (b.index - 1 + delta) % #zones + 1
    else
      for i, zone in ipairs(zones) do if zone.id == map then index = i; break end end
    end
    local zone = zones[index]
    local events = zone.events
    rows = events[b.profession]
    if rows then
      for _, row in ipairs(rows) do if not row.recovered then row.price = H.Price(row.id) or false end end
    else
      rows, problem = R.HerbStats(zone.id, nil, nil, b.profession, nil, check, true, events)
      if rows then AddRecoveredRows(rows, zone.id, b.profession) end
      events[b.profession] = rows
    end
  end, function()
    b.zones, b.index, b.zone = zones, index, zones[index]
    b.revision = R.knowledgeRevision
    b.previousZone:SetShown(#zones > 1)
    b.nextZone:SetShown(#zones > 1)
    b.zoneLabel:SetText(b.zone and (b.zone.name .. "  ·  " .. index .. " / " .. #zones) or "No zones")
    b.herbs.stats = rows or {}
    if delta then b.search:SetText("") end
    ShowHerbs(b, true)
    local item
    if selected then
      for _, row in ipairs(b.herbs.stats) do if row.id == selected then item = row; break end end
    end
    DisplaySites(b, item)
    b.herbs:Show()
    if problem then b.summary:SetText(problem)
    elseif not b.zone then b.summary:SetText("No discoveries yet. Gather herbs or ore to add locations.") end
  end, function(message) b.summary:SetText("Cannot read discoveries: " .. message) end)
end

local function CreateDiscoveries()
  local b = H.UI.Dialog(1178, 548)
  b.title = H.Label(b, "GameFontNormalLarge", "TOPLEFT", 16, -13, "Zone discoveries")
  H.UI.Window(b)
  b.onEscape = Back
  b.close = H.UI.Button(b, "Back to routes", -16, 132, Back, -9)
  b.recovery = Line(b, 207, -15, 628, "GameFontHighlightSmall")
  b.recover = H.UI.Button(b, "Recover route sites", -158, 174, function()
    if Work:Busy(b, "recover") then return end
    b.recovery:SetText("Checking all zones, including Trash and saved versions…")
    Work:Run(b, "recover", function(check)
      return R.RecoverRouteSites(ScanBudget(check))
    end, function(message) b.recovery:SetText(message) end, function(problem)
      b.recovery:SetText("Recovery failed: " .. problem)
    end)
  end, -9)
  H.UI.Section(b, -40, 38)
  b.previousZone = H.UI.Button(b, "<", -1132, 30, function() ReadDiscoveries(b, -1) end, -47)
  b.zoneLabel = Line(b, 55, -53, 275)
  b.nextZone = H.UI.Button(b, ">", -818, 30, function() ReadDiscoveries(b, 1) end, -47)
  b.professionButton = H.UI.Button(b, "", -656, 148, function()
    b.profession = nextProfession[b.profession]
    b.professionButton:SetText(R.ProfessionName(b.profession))
    ReadDiscoveries(b, 0)
  end, -47)
  H.Label(b, "GameFontHighlightSmall", "TOPLEFT", 532, -54, "H: herbs     M: minerals     +: both     ·     Scroll to zoom. Drag to pan.")
  b.herbs = CreateList(b, function(item) DisplaySites(b, item) end)
  b.summary = Line(b, 16, -463, 506, "GameFontNormal")
  b.latest = Line(b, 16, -486, 506)
  H.Label(b, "GameFontHighlightSmall", "TOPLEFT", 16, -512, "Includes sites inside blocks. Route filters do not change this list.")
  b.map = H.CreateRouteMap(b, 630, 420)
  b.map.view:SetPoint("TOPLEFT", 532, -90)
  b.map.controls:SetPoint("TOPRIGHT", -16, -47)
  b.map.empty:SetText("No mapped discoveries yet.")
  b.markers = {used = 0}
  b.redraw = function()
    if b.zone then H.ShowRouteArt(b.map, b.zone.id) else H.ResetRouteMap(b.map) end
    for i, point in ipairs(b.sites) do H.MapSite(b.map, b.markers, i, point.x, point.y, b.kinds[i], 1) end
    H.TrimMapSites(b.markers, #b.sites)
  end
  b:SetScript("OnHide", function()
    Work:Cancel(b, "sites")
    Work:Cancel(b, "recover")
    b.search:ClearFocus()
    b.herbs.stats, b.herbs.items, b.herbs.selected = nil, nil, nil
    b.zones, b.zone, b.sites, b.kinds, b.selected = nil, nil, nil, nil, nil
    H.TrimMapSites(b.markers, 0)
    H.ResetRouteMap(b.map)
  end)
  return b
end

function R.OpenDiscoveries()
  R.discoveries = R.discoveries or CreateDiscoveries()
  local b = R.discoveries
  b:SetScale(math.min(1, UIParent:GetWidth() / b:GetWidth(), UIParent:GetHeight() / b:GetHeight()))
  b.recovery:SetText("Recover missing locations from all saved routes, Trash and versions.")
  b.sortIndex, b.profession = 1, "both"
  b.professionButton:SetText(R.ProfessionName(b.profession))
  b.search:SetText("")
  b:Show()
  ReadDiscoveries(b)
end

function R.RefreshBuilder()
  if R.discoveries and R.discoveries:IsShown() then ReadDiscoveries(R.discoveries) end
  local b = R.builder
  if not b or not b:IsShown() then return end
  if b.knowledgeRevision ~= R.knowledgeRevision then Scan(b) end
  return b.scanning
end

function R.CreateWindow(route, style)
  if not R.builder then
    local b = CreateBuilder()
    b.scanControls = {b.previousZone, b.nextZone, b.blocks, b.save, b.preview, b.name, b.base, b.herbs, b.rules}
    R.builder = b
  end
  local b = R.builder
  b.editing, b.source, b.style, b.ready = route, route, style, nil
  b.profession, b.defaultName = R.Profession(route), nil
  b.title:SetText(route and "Edit route filters" or "Create a farming route")
  b.save:SetText(route and "Save filters" or "Save route")
  b.zoneLabel:SetText(route and R.ZoneName(route.map) or "Loading zones…")
  if route then b.name:SetText(style and style.box:GetText() or route.name) end
  b.loading, b.sortIndex = true, 1
  b.visits:SetText(tostring(route and route.minVisits or 1))
  SetRule(b, route and route.rule)
  Scan(b)
  b:Show()
end
