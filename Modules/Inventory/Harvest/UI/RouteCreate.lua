-- Build a draft from selected zones, sessions, herb types and visit thresholds.
local _, addonTable = ...
local H = addonTable.Harvest
local M, R = H.module, H.Routes
local PAGE = 6

local function ByName(a, b)
  if a.name == b.name then return a.id < b.id end
  return a.name < b.name
end

-- Include maps without pickups: a player can still save the recorded path.
local function Zones(onlyMap)
  local zones, maps = {}, {}
  local function Include(log, map)
    local zone = maps[map]
    if not zone then
      zone = {id = map, name = R.ZoneName(map), sessions = {}, herbs = {}, seen = {}}
      zones[#zones + 1], maps[map] = zone, zone
    end
    local sessions = zone.sessions
    if sessions[#sessions] ~= log then sessions[#sessions + 1] = log end
    return zone
  end
  for i = #M.sessions, 1, -1 do
    local log = M.sessions[i]
    if not onlyMap and log.route then
      local last
      for _, point in ipairs(log.route) do
        if point.map ~= last then Include(log, point.map); last = point.map end
      end
    end
    for _, entry in ipairs(log.pickups) do
      local point = entry.gathered and (entry.location or (log.route and log.route[entry.point]))
      if point and (not onlyMap or onlyMap == point.map) then
        local zone = Include(log, point.map)
        if not zone.seen[entry.id] then
          zone.seen[entry.id] = true
          zone.herbs[#zone.herbs + 1] = entry
        end
      end
    end
  end
  table.sort(zones, ByName)
  for _, zone in ipairs(zones) do
    zone.seen = nil
    table.sort(zone.herbs, ByName)
  end
  return zones
end

local function DrawList(list)
  local count = #list.items
  local pages = math.max(1, math.ceil(count / PAGE))
  list.page = math.min(pages, math.max(1, list.page))
  list.heading:SetText(list.title .. (list.selected and ("  ·  " .. list.count .. " selected") or ("  ·  All (" .. count .. ")")))
  list.all:SetShown(list.selected ~= nil)
  list.pageLabel:SetText(list.page .. " / " .. pages)
  for i, row in ipairs(list.rows) do
    local item = list.items[(list.page - 1) * PAGE + i]
    row:SetShown(item ~= nil)
    if item then
      local key = row.stamp and item or item.id
      local checked = list.selected and list.selected[key]
      row.bg:SetColorTexture(1, 1, 1, checked and 0.2 or i % 2 == 1 and 0.08 or 0.035)
      local name = item.name
      if row.stamp then
        if item.pickups[1] or (item.runs and item.runs[1] and item.runs[1].from == 0) then
          name = H.FarmName(item)
        end
        row.stamp:SetText(date("%Y-%m-%d  %H:%M:%S", item.start))
      end
      row.label:SetText((checked and "[x]  " or "[ ]  ") .. (name or "Recorded path"))
    end
  end
end

local function Changed(b)
  b.draft = nil
  if b.sessions.count ~= 1 then b.recorded = false end
  b.mode:SetText(b.recorded and "Use herb spots" or "Use recorded path")
  b.mode:SetShown(not b.editing)
  b.herbs:SetShown(not b.recorded)
  b.minimum:SetShown(not b.recorded)
  b.visits:SetShown(not b.recorded)
  b.explanation:SetShown(b.recorded)
  b.adaptive:SetShown(not b.recorded and b.zone ~= nil)
  b.planning:SetShown(not b.recorded and b.zone ~= nil)
  if b.editing and not b.zone then
    b.status:SetText("No mapped herbs remain in this zone. The saved route is unchanged.")
  elseif b.editing and (b.sessions.count == 0 and b.sessions.selected or b.herbs.count == 0 and b.herbs.selected) then
    b.status:SetText("Saved sources are unavailable. Choose replacements or click Use all.")
  elseif b.editing then
    b.status:SetText("Saving rebuilds the loop from mapped herbs and replaces manual waypoints.")
  elseif not b.zone then
    b.status:SetText("No recorded sessions. Turn on Record farming routes and start a session.")
  elseif b.recorded then
    b.status:SetText("Preview or save the path you took in this zone.")
  elseif #b.zone.herbs == 0 then
    b.status:SetText("No mapped herbs here. Select one session to use its recorded path.")
  else
    b.status:SetText("Select rows to narrow the loop, or select one session to use its recorded path.")
  end
end

local function ChooseZone(b, delta)
  if #b.zones > 0 then b.index = (b.index - 1 + delta) % #b.zones + 1 end
  local zone = b.zones[b.index]
  if delta ~= 0 and zone == b.zone then return end
  b.zone = zone
  b.zoneLabel:SetText(zone and (zone.name .. "  ·  " .. b.index .. " / " .. #b.zones) or "No zones")
  if not b.defaultName or b.name:GetText() == b.defaultName then
    b.defaultName = zone and zone.name or ""
    b.name:SetText(b.defaultName)
  end
  b.sessions.items, b.herbs.items = zone and zone.sessions or {}, zone and zone.herbs or {}
  for _, list in ipairs({b.sessions, b.herbs}) do
    list.page, list.selected, list.count = 1, nil, 0
    DrawList(list)
  end
  Changed(b)
end

function R.CloseBuilder()
  local b = R.builder
  if not b then return end
  b.name:ClearFocus()
  b.visits:ClearFocus()
  b.planning.radius:ClearFocus()
  b:Hide()
  b.zones, b.zone, b.draft = nil, nil, nil
  b.editing, b.style = nil, nil
  b.sessions.items, b.sessions.selected = nil, nil
  b.herbs.items, b.herbs.selected = nil, nil
end

local function Back()
  R.Open()
end

local function Build(b, preview)
  if not b.zone then return end
  if (b.sessions.selected and b.sessions.count == 0) or (b.herbs.selected and b.herbs.count == 0) then
    b.status:SetText("Choose replacement sessions or herbs, or click Use all.")
    return
  end
  local name = b.name:GetText():gsub("|", ""):match("^%s*(.-)%s*$")
  if name == "" then b.status:SetText("Enter a route name."); return end
  local visits = b.recorded and 1 or tonumber(b.visits:GetText())
  if not visits or visits < 1 or visits ~= math.floor(visits) then
    b.status:SetText("Minimum visits must be a whole number of at least 1.")
    return
  end
  -- Save the previewed points even if the current session keeps recording.
  if not b.draft then
    local herbs = not b.recorded and b.herbs.selected or nil
    local mode, radius = b.planning:Get()
    if not b.recorded and not radius then b.status:SetText("Enter a detection range in yards."); return end
    local draft, err = R.Generate(b.zone.id, b.sessions.selected, herbs, visits, b.recorded, mode, radius, b.weighted)
    if not draft then b.status:SetText(err); return end
    b.draft = draft
  end
  b.draft.name = name
  if preview then
    b.name:ClearFocus()
    b.visits:ClearFocus()
    b.status:SetText(#b.draft.points .. " points  ·  Save this route or adjust your choices.")
    b.planning.radius:ClearFocus()
    R.Preview(b.draft, false, function(route)
      if not route.recorded and b.draft == route then
        b.planning:Set(route.mode, route.radius)
        b.status:SetText(#route.points .. " points  ·  Save to keep your changes.")
      end
    end)
  else
    if b.editing then
      local style = b.style
      b.editing.color = {unpack(style.color)}
      b.editing.opacity, b.editing.thickness = style.opacity, style.thickness
      R.ApplyFilters(b.editing, b.draft)
    else
      R.Save(b.draft)
    end
    Back()
  end
end

local function Line(parent, x, y, width)
  local label = H.Label(parent, "GameFontHighlight", "TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(false)
  return label
end

local function CreateList(b, x, title, sessions)
  local list = CreateFrame("Frame", nil, b)
  list:SetSize(282, 273)
  list:SetPoint("TOPLEFT", x, -112)
  list.title, list.rows = title, {}
  list.heading = H.Label(list, "GameFontNormal", "TOPLEFT", 4, -5)
  list.all = H.UI.Button(list, "Use all", 0, 65, function()
    list.selected, list.count = nil, 0
    DrawList(list)
    Changed(b)
  end, 0)
  for i = 1, PAGE do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(282, 35)
    row:SetPoint("TOPLEFT", 0, -26 - (i - 1) * 37)
    H.UI.Highlight(row)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.label = Line(row, 7, sessions and -3 or -10, 268)
    if sessions then row.stamp = H.Label(row, "GameFontHighlightSmall", "TOPLEFT", 30, -19) end
    row:SetScript("OnClick", function()
      local item = list.items[(list.page - 1) * PAGE + i]
      local key = sessions and item or item.id
      list.selected = list.selected or {}
      if list.selected[key] then
        list.selected[key], list.count = nil, list.count - 1
        if list.count == 0 then list.selected = nil end
      else
        list.selected[key], list.count = true, list.count + 1
      end
      DrawList(list)
      Changed(b)
    end)
    list.rows[i] = row
  end
  local function Page(delta)
    list.page = list.page + delta
    DrawList(list)
  end
  list.pageLabel = H.Label(list, "GameFontHighlight", "TOP", 0, -255)
  list.previous = H.UI.Button(list, "Previous", -175, 82, function() Page(-1) end, -249)
  list.next = H.UI.Button(list, "Next", -25, 82, function() Page(1) end, -249)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  return list
end


local function CreateBuilder()
  local b = H.UI.Dialog(608, 503, "DIALOG")
  b.title = H.Label(b, "GameFontNormalLarge", "TOPLEFT", 16, -13, "Create a farming route")
  H.UI.Window(b)
  H.UI.Section(b, -37, 70)
  H.UI.Section(b, -420, 37)
  b.close = H.UI.Button(b, "x", -10, 24, Back, -9)
  H.Label(b, "GameFontNormal", "TOPLEFT", 16, -49, "Zone")
  b.previousZone = H.UI.Button(b, "<", -509, 30, function() ChooseZone(b, -1) end, -43)
  b.zoneLabel = Line(b, 105, -49, 260)
  b.nextZone = H.UI.Button(b, ">", -210, 30, function() ChooseZone(b, 1) end, -43)
  b.minimum = H.Label(b, "GameFontNormal", "TOPLEFT", 421, -49, "Minimum visits")
  b.visits = H.UI.Input(b, 541, -43, 51)
  b.visits:SetNumeric(true)
  b.visits:SetMaxLetters(5)
  b.visits:SetScript("OnTextChanged", function() b.draft = nil end)
  H.Label(b, "GameFontNormal", "TOPLEFT", 16, -84, "Route name")
  b.name = H.UI.Input(b, 105, -78, 292)
  b.mode = H.UI.Button(b, "", -16, 171, function()
    if not b.zone then return end
    if b.sessions.count ~= 1 then b.status:SetText("Select one session to use its recorded path."); return end
    b.recorded = not b.recorded
    Changed(b)
  end, -78)
  b.sessions = CreateList(b, 16, "Sessions", true)
  b.herbs = CreateList(b, 310, "Herbs", false)
  b.explanation = H.Label(b, "GameFontHighlight", "TOPLEFT", 322, -150,
    "Recorded path\n\nKeep the original path in this zone. Herb and visit filters only apply to loops.")
  b.explanation:SetWidth(252)
  b.status = H.Label(b, "GameFontNormal", "TOPLEFT", 16, -396)
  b.status:SetWidth(576)
  b.status:SetJustifyH("LEFT")
  b.planning = R.PlanControls(b, -427, function() b.draft = nil end)
  b.adaptive = H.UI.Button(b, "Adaptive: off", -287, 189, function()
    b.weighted = not b.weighted
    b.adaptive:SetText(b.weighted and "Adaptive: on" or "Adaptive: off")
    Changed(b)
  end, -467)
  b.cancel = H.UI.Button(b, "Cancel", -510, 82, Back, -467)
  b.preview = H.UI.Button(b, "Preview", -116, 90, function() Build(b, true) end, -467)
  b.save = H.UI.Button(b, "Save route", -16, 94, function() Build(b, false) end, -467, "primary")
  return b
end

local function RestoreSelection(list, saved, field)
  if not saved then return false end
  -- An empty selection here means the saved sources expired, not permission to use every session.
  list.selected = {}
  for _, item in ipairs(list.items) do
    local id = item[field]
    if saved[id] then
      list.selected[field == "id" and id or item] = true
      list.count = list.count + 1
    end
  end
  DrawList(list)
  local expected = 0
  for _ in pairs(saved) do expected = expected + 1 end
  return list.count ~= expected
end

function R.CreateWindow(route, style)
  if not R.builder then R.builder = CreateBuilder() end
  local b = R.builder
  b.editing, b.style = route, style
  b.zones, b.index, b.defaultName = Zones(route and route.map), 1, nil
  b.title:SetText(route and "Edit route filters" or "Create a farming route")
  b.save:SetText(route and "Save filters" or "Save route")
  b.previousZone:SetShown(not route)
  b.nextZone:SetShown(not route)
  b.weighted = route and route.adaptive or false
  b.adaptive:SetText(b.weighted and "Adaptive: on" or "Adaptive: off")
  b.visits:SetText(tostring(route and route.minVisits or 1))
  ChooseZone(b, 0)
  if route then
    b.zoneLabel:SetText(R.ZoneName(route.map))
    b.name:SetText(style.box:GetText())
    if b.zone then
      local missingSessions = RestoreSelection(b.sessions, route.sources, "routeSourceID")
      local missingHerbs = RestoreSelection(b.herbs, route.herbs, "id")
      Changed(b)
      if missingSessions or missingHerbs then
        b.status:SetText("Some saved sources are missing. Review both lists before rebuilding.")
      elseif not route.sources and not route.allSources then
        b.status:SetText("Older route: choose source sessions or use all mapped herbs in this zone.")
      elseif route.recorded then
        b.status:SetText("Saving replaces this recorded path with a loop through the selected herbs.")
      end
    end
  end
  if route and route.mode then b.planning:Set(route.mode, route.radius)
  elseif b.zone then b.planning:Set(R.DefaultPlan(b.zone.id)) end
  b:Show()
end
