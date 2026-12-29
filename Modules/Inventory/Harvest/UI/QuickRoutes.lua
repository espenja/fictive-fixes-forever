-- Temporary map choices and measured results for the current zone.
local _, addonTable = ...
local H = addonTable.Harvest
local R, UI = H.Routes, H.UI
local PAGE = 6

local function Dialog(width, height)
  local w = UI.Dialog(width, height)
  w.title = UI.Line(w, "TOPLEFT", 14, -15, width - 54, "GameFontNormal")
  UI.Window(w)
  UI.Button(w, "x", -9, 24, function() w:Hide() end, -9)
  w.rows = {}
  return w
end

local function Page(w, count)
  local pages = math.max(1, math.ceil(count / PAGE))
  w.page = math.max(1, math.min(pages, w.page))
  w.number:SetText(w.page .. " / " .. pages)
  w.prev:SetShown(w.page > 1)
  w.next:SetShown(w.page < pages)
  return (w.page - 1) * PAGE
end

local function Pager(w, y, draw)
  w.prev = UI.Button(w, "<", -107, 28, function() w.page = w.page - 1; draw(w) end, y)
  w.number = H.Label(w, "GameFontHighlightSmall", "TOPRIGHT", -51, y - 6)
  w.next = UI.Button(w, ">", -12, 28, function() w.page = w.page + 1; draw(w) end, y)
end

local function ToggleRun(route)
  local active = R.ActiveRun()
  if active and active.route == route then
    R.EndRunTracking(route)
    return "Run finished."
  end
  local ok, err = R.StartRunTracking(route)
  return ok and "Tracking this route only. Finish the run here." or err
end

local function CurrentMap()
  local _, _, map = H.PlayerPosition()
  return map or R.PlayerMapID()
end

local function DrawQuick(w, message)
  local map = CurrentMap()
  if w.map ~= map then w.map, w.page = map, 1 end
  w.title:SetText(map and R.ZoneName(map) or "Zone unavailable")
  local choice, active = R.QuickChoice(map), R.ActiveRun()
  local items = w.items
  wipe(items)
  for _, route in ipairs(R.items) do
    if route.map == map and not route.trashed and not route.needsDetour then items[#items + 1] = route end
  end
  local offset = Page(w, #items)
  for i, row in ipairs(w.rows) do
    local route = items[i + offset]
    row.route = route
    row:SetShown(route ~= nil)
    if route then
      local solo = choice == route
      local kind = route.profession == "both" and "Both" or H.modeNames[route.profession or "herbs"]
      row.name:SetText((solo and "|cff85f7a6Solo|r   " or "") .. kind .. " · " .. route.name)
      row.run:SetText(active and active.route == route and "Finish run" or "Start run")
    end
  end
  local status = "Choose a route to show only that route in this zone."
  if #items == 0 then status = "No saved routes in this zone."
  elseif R.db.hidden or not (R.db.world or R.db.mini) then status = "Maps hidden. Use Manage to enable your map layers."
  elseif choice == "all" then status = "Showing all routes on their enabled map layers."
  elseif choice == "none" then status = "Hiding all routes in this zone."
  elseif choice then status = "Solo: " .. choice.name end
  w.status:SetText(message or status)
end

local function CreateQuick()
  local w = Dialog(428, 326)
  w.items = {}
  w.status = UI.Line(w, "TOPLEFT", 14, -40, 400, "GameFontHighlightSmall")
  for i = 1, PAGE do
    local row = CreateFrame("Frame", nil, w)
    row:SetSize(404, 23)
    row:SetPoint("TOPLEFT", 12, -60 - (i - 1) * 28)
    row.select = UI.Button(row, "", -163, 241, function()
      if w.map ~= CurrentMap() or row.route.trashed then return DrawQuick(w) end
      R.SetQuickChoice(w.map, row.route)
      w:Hide()
    end, 0)
    row.name = UI.Line(row.select, "TOPLEFT", 7, -6, 227, "GameFontHighlightSmall")
    row.run = UI.Button(row, "", -81, 78, function() DrawQuick(w, ToggleRun(row.route)) end, 0)
    row.stats = UI.Button(row, "Compare", 0, 78, function()
      w:Hide()
      R.ShowPerformance(row.route)
    end, 0)
    w.rows[i] = row
  end
  local function Choose(choice)
    if not w.map or w.map ~= CurrentMap() then return DrawQuick(w) end
    R.SetQuickChoice(w.map, choice)
    w:Hide()
  end
  w.all = UI.Button(w, "Show all routes", -286, 130, function() Choose("all") end, -231)
  w.none = UI.Button(w, "Hide all routes", -149, 130, function() Choose("none") end, -231)
  w.restore = UI.Button(w, "Restore settings", -12, 130, function() Choose(nil) end, -231)
  UI.Line(w, "TOPLEFT", 14, -263, 402, "GameFontHighlightSmall", "Temporary choices keep your saved map settings. Switching ends a run.")
  w.manage = UI.Button(w, "Manage routes", -286, 130, function() w:Hide(); R.Open() end, -289, "primary")
  Pager(w, -289, DrawQuick)
  return w
end

function R.ShowQuickRoutes(button)
  if R.quick and R.quick:IsShown() then return R.quick:Hide() end
  R.quick = R.quick or CreateQuick()
  local w = R.quick
  w:ClearAllPoints()
  w:SetPoint("BOTTOMRIGHT", button or H.module.panel.routes, "TOPRIGHT", 0, 4)
  w.page = 1
  DrawQuick(w)
  w:Show()
end

-- Keep the chosen route first. Include previous measured revisions even after
-- their editable snapshots expire. A comparison never pools different plans.
local function AddRoute(items, route)
  local history = R.db.performance and R.db.performance[route.id]
  local current = route.revision or 1
  items[#items + 1] = {route = route, revision = current, stats = history and history[current], current = true}
  if not history then return end
  local versions = {}
  for revision in pairs(history) do
    if revision ~= current then versions[#versions + 1] = revision end
  end
  table.sort(versions)
  for i = #versions, 1, -1 do
    local revision = versions[i]
    items[#items + 1] = {route = route, revision = revision, stats = history[revision]}
  end
end

local function DrawPerformance(w, message)
  local route, active = w.route, R.ActiveRun()
  local tracking = active and active.route == route
  w.title:SetText("Route performance   ·   " .. R.ZoneName(route.map) .. "   ·   " .. route.name)
  w.run:SetText(tracking and "Finish run" or "Start run")
  w.mode:SetText(H.modeNames[w.view])
  w.status:SetText(message or (active and ("Tracking " .. active.route.name .. "   ·   " .. H.Clock(active.seconds)
    .. "   ·   " .. R.PerformanceView(active, w.view).nodes .. " nodes   ·   " .. active.laps .. " laps") or "Only finished runs appear below."))
  local items = w.items
  wipe(items)
  AddRoute(items, route)
  for _, other in ipairs(R.items) do
    if other ~= route and not other.trashed and other.map == route.map then AddRoute(items, other) end
  end
  local offset = Page(w, #items)
  for i, row in ipairs(w.rows) do
    local item = items[offset + i]
    row:SetShown(item ~= nil)
    if item then
      local s = R.PerformanceView(item.stats, w.view)
      row.name:SetText(("#%d v%d   %s"):format(item.route.id, item.revision, item.route.name))
      row.sample:SetText(s and ("%d runs · %d nodes · %d actions · %s"):format(s.runs, s.nodes, s.actions or s.nodes, H.Clock(s.seconds)) or "Not measured")
      local value = s and s.nodes > 0 and s.missing == 0 and H.Money(s.value / s.nodes) or "—"
      local materials = s and s.nodes > 0 and s.count and ("%.2f"):format(s.count / s.nodes) or "—"
      row.perNode:SetText(s and (value .. "/node   ·   " .. materials .. " materials/node") or "")
      row.gold:SetText(s and (s.missing > 0 and "Missing prices" or ("%.2fg"):format(s.value * 0.36 / s.seconds)) or "—")
      row.rate:SetText(s and ("%.1f"):format(s.nodes * 3600.0 / s.seconds) or "—")
      row.laps:SetText(s and tostring(s.laps) or "—")
      row.lap:SetText(s and s.laps > 0 and H.Clock(s.lapSeconds / s.laps) or "—")
      row.dry:SetText(s and ("%.1f%%"):format(100 * s.dry / s.seconds) or "—")
      local travel
      if item.current then local _, _, seconds = R.Metrics(item.route); travel = seconds end
      row.travel:SetText(travel and H.Clock(travel) or "—")
    end
  end
end

local function CreatePerformance()
  local w = Dialog(816, 557)
  w.items = {}
  w.status = UI.Line(w, "TOPLEFT", 15, -45, 465, "GameFontHighlightSmall")
  w.mode = UI.Button(w, "", -132, 190, function()
    w.view = w.view == "herbs" and "mining" or w.view == "mining" and "both" or "herbs"
    DrawPerformance(w)
  end, -38)
  w.run = UI.Button(w, "", -14, 112, function() DrawPerformance(w, ToggleRun(w.route)) end, -38, "primary")
  local headings = {"Revision / measured sample", "Gold/hr", "Nodes/hr", "Laps", "Avg lap", "Dry time", "Est. travel"}
  local positions = {16, 269, 369, 450, 508, 611, 708, 804}
  for i, heading in ipairs(headings) do
    UI.Line(w, "TOPLEFT", positions[i], -76, positions[i + 1] - positions[i], "GameFontNormalSmall", heading)
  end
  for i = 1, PAGE do
    local row = CreateFrame("Frame", nil, w)
    row:SetPoint("TOPLEFT", 0, -95 - (i - 1) * 58)
    row:SetSize(816, 57)
    if i % 2 == 1 then UI.Section(row, 0, 57) end
    row.name = UI.Line(row, "TOPLEFT", 16, -5, 245, "GameFontHighlightSmall")
    row.sample = UI.Line(row, "TOPLEFT", 16, -22, 249, "GameFontDisableSmall")
    row.perNode = UI.Line(row, "TOPLEFT", 16, -39, 500, "GameFontHighlightSmall")
    for col, key in ipairs({"gold", "rate", "laps", "lap", "dry", "travel"}) do
      row[key] = UI.Line(row, "TOPLEFT", positions[col + 1], -13, positions[col + 2] - positions[col + 1], "GameFontHighlightSmall")
    end
    w.rows[i] = row
  end
  UI.Line(w, "TOPLEFT", 16, -451, 790, "GameFontHighlightSmall", "Rates use tracked time and prices at pickup. Small samples may mislead. Older runs lack material counts.")
  UI.Line(w, "TOPLEFT", 16, -471, 790, "GameFontHighlightSmall", "Dry time counts seconds beyond 90 without a selected node. Laps follow the saved path from the first waypoint.")
  UI.Line(w, "TOPLEFT", 16, -491, 790, "GameFontHighlightSmall", "Estimated travel uses the current path, not measured lap times. Pauses and lost positions interrupt laps.")
  w.refresh = UI.Button(w, "Refresh", -690, 112, function() DrawPerformance(w) end, -521)
  Pager(w, -521, DrawPerformance)
  return w
end

function R.ShowPerformance(route)
  R.performance = R.performance or CreatePerformance()
  local w = R.performance
  w.route, w.page = route, 1
  w.view = H.module.allLoot and "both" or H.module.mode
  DrawPerformance(w)
  w:Show()
end

function R.CloseQuickRoutes()
  R.ResetQuickChoices()
  if R.quick then R.quick:Hide() end
  if R.performance then R.performance:Hide() end
end
