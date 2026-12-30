-- Preview detection settings, coverage and estimated travel costs before saving a route.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local modes = {"Exact", "Conservative", "Balanced", "Aggressive", "Custom"}
local fraction = {Exact = 0, Conservative = 0.5, Balanced = 0.75, Aggressive = 0.95, Custom = 1}
local limit = 500

-- The minimap zoom radius does not tell us when the client reveals a node.
local function DefaultRadius() return H.settings().detectionYards or 0 end
H.module.options.args.routes.args.detectionYards = {type = "range", name = "Gathering detection range (yards)",
  desc = "Both professions use this observed distance, not the minimap size. Zero keeps new routes exact.",
  order = 7, min = 0, max = limit, step = 1, get = DefaultRadius,
  set = function(_, value) H.settings().detectionYards = value end}
H.module.options.args.routes.args.ignoreUnreachable = {type = "toggle", name = "Ignore unreachable gathering locations",
  desc = "When planning around blocked areas, route through the walkable component that can cover the most locations. Ignore nodes in disconnected areas.",
  order = 8, width = "full",
  get = function() return H.settings().ignoreUnreachable or false end,
  set = function(_, value) H.settings().ignoreUnreachable = value end}

function R.DefaultPlan(map)
  local radius = DefaultRadius()
  return radius > 0 and H.MapYards(map) and "Balanced" or "Exact", radius
end

local function Validate(map, mode, radius)
  if not radius or radius < 0 or radius > limit or radius ~= math.floor(radius) then
    return "Enter a whole number from 0 to " .. limit .. " yards."
  end
  if mode ~= "Exact" then
    if radius == 0 then return "Enter a detection distance in yards or choose Exact." end
    if not H.MapYards(map) then return "Zone size unavailable. Choose Exact for this map." end
  end
end

local function Calculate(spawns, mode, radius, route, ignore)
  local width, height = H.MapYards(spawns[1].map)
  return R.OptimizeCoverage(spawns, width, height, mode == "Exact" and 0 or radius * fraction[mode], route, ignore)
end

local function IsAnchor(point, anchors)
  for _, anchor in ipairs(anchors or {}) do
    if point.map == anchor.map and point.x == anchor.x and point.y == anchor.y then return true end
  end
  return false
end

local function SimplifyClearCoverage(route, spawns, points, width, height, radius, anchors)
  local manual = R.ManualPoints(route)
  if route.recorded or not manual or anchors == nil or #points <= 2 then return points end
  local closed, flags, checks = R.PathClosed(route, points), {}, 0
  local first, last = closed and 1 or 2, closed and #points or #points - 1
  local minimum = closed and 3 or 2
  for i = last, first, -1 do
    local previous = points[i - 1] or (closed and points[#points])
    local following = points[i + 1] or (closed and points[1])
    if #points > minimum and not IsAnchor(points[i], anchors)
        and previous and following and R.ClearSegment(route, previous, following) then
      checks = checks + 1
      local removed = table.remove(points, i)
      if R.MeasureCoverage(spawns, points, width, height, radius, flags, closed) ~= #spawns then
        table.insert(points, i, removed)
      end
      if checks >= 256 then break end
    end
  end
  return points
end
-- Keep saved bends, detour every leg, then restore full discovery-range coverage.
function R.CoverAllPath(route, spawns, mode, radius, source, ignore, selection, anchors)
  if not spawns or #spawns == 0 then return nil, "No known locations to cover." end
  if not mode then mode, radius = R.DefaultPlan(route.map) end
  radius = radius or H.settings().detectionYards or 0
  if ignore == nil then ignore = route.ignoreUnreachable end
  if ignore == nil then ignore = H.settings().ignoreUnreachable end
  local width, height = H.MapYards(route.map)
  if not width then
    if mode ~= "Exact" then return nil, "Cannot verify coverage because this map has no yard scale." end
    width, height = 1, 1
  end
  local automatic = selection and not anchors and not R.ManualPoints(route)
  if not selection then
    local problem
    selection, problem = R.SelectCoverageSpawns(spawns, width, height,
      mode == "Exact" and 0 or radius * fraction[mode], route, ignore)
    if not selection then return nil, problem end
  end
  local active, stops = selection.active, selection.anchors
  if #active == 0 then return nil, "No known locations are reachable outside the blocked areas." end
  local points = {}
  source = source or H.Storage.Rows(route, "points") or route.points
  for i, p in ipairs(source) do
    points[i] = {map = p.map, x = p.x, y = p.y, gap = p.gap}
  end
  if #points == 1 then points[2] = {map = points[1].map, x = points[1].x, y = points[1].y} end
  if #points < 2 then return nil, "Need at least two route points to cover locations." end
  local reach = mode == "Exact" and 0 or radius * fraction[mode]
  local function Distance(p, q)
    local dx, dy = (p.x - q.x) * width, (p.y - q.y) * height
    return math.sqrt(dx * dx + dy * dy)
  end
  local flags, maxInsertions = {}, #spawns * 2
  for _ = 1, maxInsertions do
    local safe, problem = R.ClearPath(route, points)
    if not safe then return nil, problem end
    points = safe
    local closed = R.PathClosed(route, points)
    if automatic and closed and #points > #source then R.UncrossLoop(points, route) end
    local count, length = R.MeasureCoverage(active, points, width, height, reach, flags, closed)
    if count == #active then
      if automatic and closed and reach > 0 and #points > 2 and not route.recorded then
        local mask = (route.blocked or R.ZoneBlocks(route.map)) and route
        points = R.RefineLoop(active, points, width, height, reach, mask, length)
      else
        points = SimplifyClearCoverage(route, active, points, width, height, reach, anchors)
      end
      return points, nil, selection.ignored
    end
    local site, siteIndex
    for i, covered in ipairs(flags) do if not covered then site, siteIndex = active[i], i; break end end
    if not site then break end

    local legs = closed and #points or #points - 1
    local best, added = 1, math.huge
    for i = 1, legs do
      local a, b = points[i], points[i % #points + 1]
      local extra = Distance(a, site) + Distance(site, b) - Distance(a, b)
      if extra < added then best, added = i, extra end
    end
    local stop = stops[siteIndex]
    if not stop then return nil, "No clear route can reach every location within this detection range." end
    table.insert(points, best + 1, stop)
  end
  return nil, "No safe route covers every known location at this detection range. Adjust blocks, range or points."
end

function R.PreserveManualPath(route, spawns, mode, radius, source, ignore, anchors)
  return R.CoverAllPath(route, spawns, mode, radius, source, ignore, nil, anchors)
end

function R.Plan(route, spawns, mode, radius)
  if not mode then mode, radius = R.DefaultPlan(route.map) end
  radius = radius or DefaultRadius()
  local err = Validate(route.map, mode, radius)
  if err then return nil, err end
  local ignore = route.ignoreUnreachable
  if ignore == nil then ignore = H.settings().ignoreUnreachable or false end
  local candidate, problem, selection = Calculate(spawns, mode, radius, route, ignore)
  if not candidate then return nil, problem end
  route.closed = #candidate > 2
  local points, ignored
  points, problem, ignored = R.CoverAllPath(route, spawns, mode, radius, candidate, ignore, selection)
  if not points then return nil, problem end
  route.mode, route.radius, route.spawns = mode, radius, spawns
  route.ignoreUnreachable, route.ignoredSpawns = ignore, ignored
  route.points, route.closed = points, R.PathClosed(route, points)
  return route
end

function R.Metrics(route)
  local width, height = H.MapYards(route.map)
  if not width then return end
  local points, spawns = route.points, R.CoverageLocations(route)
  if spawns and #spawns > 0 then
    local range = (route.radius or 0) * (fraction[route.mode] or 1)
    local hits, yards = R.MeasureCoverage(spawns, points, width, height, range, nil, route.closed)
    return yards, 100 * hits / #spawns, yards / 14
  end
  local yards = 0
  for i = 2, #points do
    local a, b = points[i-1], points[i]
    if not b.gap then yards = yards + math.sqrt(((a.x-b.x)*width)^2 + ((a.y-b.y)*height)^2) end
  end
  return yards, nil, yards / 14
end

local descriptions = {
  Exact = "Visit each node. Detection range does not shorten this path.",
  Conservative = "Use half the range. Leave room for missed sightings.",
  Balanced = "Use 75% of the range to shorten the path with a safety margin.",
  Aggressive = "Use 95% of the range. Small errors can hide nodes.",
  Custom = "Use the full range you enter, with no safety margin.",
}

local function Help(button, title, text)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  local function Leave(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end
  button:SetScript("OnLeave", Leave)
  button:SetScript("OnHide", Leave)
end

local function Label(parent, y, font)
  local text = H.Label(parent, font or "GameFontHighlightSmall", "TOPLEFT", 18, y)
  text:SetWidth(276)
  text:SetJustifyH("LEFT")
  return text
end

function R.PlanControls(parent, y, changed)
  local c = CreateFrame("Frame", nil, parent)
  c:SetPoint("TOPLEFT", 0, y)
  c:SetSize(312, 149)
  local function Refresh()
    local value, mode = tonumber(c.radius:GetText()), modes[c.index]
    c.mode:SetText(mode)
    c.description:SetText(descriptions[mode])
    local range = value and value * fraction[mode]
    c.range:SetText(mode == "Exact" and "Visits each node" or (range and range > 0 and range <= limit
      and ("Uses %g yd"):format(range) or "Set range"))
    c.thumb:SetPoint("CENTER", c.slider, "LEFT", math.min(1, (value or 0) / limit) * 84, 0)
    if not c.loading then changed() end
  end
  H.Label(c, "GameFontNormal", "TOPLEFT", 18, -5, "Path mode")
  c.mode = H.UI.Button(c, "", -18, 160, function()
    c.index = c.index % #modes + 1
    Refresh()
  end, 0)
  Help(c.mode, "Click to change path mode", "Exact visits nodes. The other modes pass within part of your detection range: Conservative 50%, Balanced 75%, Aggressive 95%, Custom 100%.")
  c.description = Label(c, -31)
  H.Label(c, "GameFontNormal", "TOPLEFT", 18, -74, "Detection range (yd)")
  c.range = H.Label(c, "GameFontNormalSmall", "TOPRIGHT", -18, -74)
  local box = H.UI.Input(c, 51, -95, 48, 22, 6)
  c.radius = box
  box:SetNumeric(true)
  box:SetMaxLetters(3)
  c.index = 1
  c.slider = CreateFrame("Button", nil, c)
  c.slider:SetPoint("TOPLEFT", 210, -95)
  c.slider:SetSize(84, 22)
  local rail = c.slider:CreateTexture(nil, "BACKGROUND")
  rail:SetSize(84, 3)
  rail:SetPoint("CENTER")
  rail:SetColorTexture(1, 1, 1, 0.35)
  c.thumb = c.slider:CreateTexture(nil, "ARTWORK")
  c.thumb:SetSize(6, 14)
  c.thumb:SetColorTexture(0.36, 0.94, 0.66, 1)
  local function Slide(slider)
    local offset = GetCursorPosition() / slider:GetEffectiveScale() - slider:GetLeft()
    local value = math.floor(math.max(0, math.min(1, offset / slider:GetWidth())) * limit + 0.5)
    if tonumber(box:GetText()) ~= value then box:SetText(tostring(value)) end
  end
  local function Stop(slider) slider:SetScript("OnUpdate", nil) end
  c.slider:SetScript("OnMouseDown", function(slider)
    box:ClearFocus()
    Slide(slider)
    slider:SetScript("OnUpdate", Slide)
  end)
  c.slider:SetScript("OnMouseUp", Stop)
  c.slider:SetScript("OnHide", Stop)
  box:SetScript("OnTextChanged", Refresh)
  local function Adjust(delta)
    local value = tonumber(box:GetText()) or 0
    box:SetText(tostring(math.max(0, math.min(limit, value + delta))))
  end
  c.less = H.UI.Button(c, "-", -267, 27, function() Adjust(-5) end, -95)
  c.more = H.UI.Button(c, "+", -180, 27, function() Adjust(5) end, -95)
  Help(box, "Detection range in yards", "Enter the distance at which nodes appear on your minimap (1–500 yards). Choose Exact if you don't know it. Recalculate to preview a new path.")
  function c:Set(mode, radius)
    self.loading = true
    for i, name in ipairs(modes) do if mode == name then self.index = i; break end end
    box:SetText(tostring(radius or 0))
    Refresh()
    self.loading = false
  end
  function c:Get() return modes[self.index], tonumber(box:GetText()) end
  return c
end

local function Travel(yards)
  return ("%.2f km  ·  %s"):format(yards * 0.0009144, H.Clock(math.floor(yards / 14 + 0.5)))
end

-- Keep observations visible when coverage is off, unavailable or not applicable to a recording.
local function DrawSites(frame, flags, locations)
  if frame.brush and frame.brush:IsShown() then locations, flags = frame.route.spawns, nil end
  locations = locations or frame.route.trailSites
  if locations then
    local icons = flags and frame.icons
    local height = frame.map:GetHeight()
    for i, site in ipairs(locations) do
      H.MapSite(frame.map, frame.sites, i, site.x, site.y, site.profession, 1,
        site.y * height < 20 and -13 or 13, flags and not flags[i], icons and flags[i] and icons[site])
    end
  end
  local total, extras = locations and #locations or 0, 0
  if locations == frame.route.spawns and not frame.pending then
    H.TrimMapSites(frame.extraMarkers, 0)
    H.TrimMapSites(frame.sites, total)
    return
  end
  local p, saved = frame.planning, frame.route.spawns
  local function Extra(site, state)
    total, extras = total + 1, extras + 1
    H.DiscoveryMarker(frame.map, frame.extraMarkers, extras, site, state)
    H.MapSite(frame.map, frame.sites, total, site.x, site.y, site.profession, 1,
      site.y * frame.map:GetHeight() < 20 and -13 or 13)
  end
  if saved and p.showIgnored and locations ~= saved then
    local nextActive = 1
    for _, site in ipairs(saved) do
      if locations[nextActive] == site then nextActive = nextActive + 1
      else Extra(site, R.BlockedSite(frame.route, site) and "blocked" or "unreachable") end
    end
  end
  if p.showNew and frame.pending then
    for _, site in ipairs(frame.pending) do Extra(site, "pending") end
  end
  H.TrimMapSites(frame.extraMarkers, extras)
  H.TrimMapSites(frame.sites, total)
end

function R.DrawCoverage(frame)
  local p, route = frame.planning, frame.route
  if not route.spawns then
    H.HideCorridor(frame.map)
    DrawSites(frame)
    return
  end
  p.manual:SetText(R.HasManualPreview(frame) and "Keeps manual bends. Reset points to drop them." or "Recalculate, then save points to keep changes.")
  local mode, radius = p.settings:Get()
  local width, height = H.MapYards(route.map)
  local err = Validate(route.map, mode, radius)
  p.note:SetText(err or (route.legacy and "Older route: saved waypoints stand in for original locations."
    or "Estimate at 100% mount speed (14 yd/s), without gathering or terrain."))
  local spawns, _, blocked = R.CoverageLocations(route, frame.ignoredSpawns)
  local skipped = #route.spawns - #spawns
  if skipped > 0 and not err then
    p.note:SetText(("%d blocked  ·  %d unreachable. Neither counts toward coverage."):format(blocked, skipped - blocked))
  end
  if err or not width then
    H.HideCorridor(frame.map)
    DrawSites(frame, nil, spawns)
    p.count:SetText(err and "" or "Map scale unavailable. Distances and coverage are unknown.")
    p.exact:SetText("")
    p.current:SetText("")
    p.saved:SetText("")
    return
  end
  local range = radius * fraction[mode]
  local allSpawns, points = route.spawns, frame.points
  if #spawns == 0 then
    H.HideCorridor(frame.map)
    DrawSites(frame, nil, spawns)
    p.count:SetText(("%d known · No unblocked, reachable locations."):format(#allSpawns))
    p.exact:SetText(""); p.current:SetText(""); p.saved:SetText("")
    return
  end
  local count, distance = R.MeasureCoverage(spawns, points, width, height, range, p.flags, frame.closed)
  local zone = R.ZoneBlocks(route.map)
  if not p.baseline or p.zoneMask ~= zone or p.routeMask ~= route.blocked or p.ignored ~= frame.ignoredSpawns then
    p.zoneMask, p.routeMask, p.ignored = zone, route.blocked, frame.ignoredSpawns
    local _, exact = R.MeasureCoverage(spawns, R.OrderLoop(spawns, width, height), width, height, 0)
    p.baseline = exact
  end
  local baseline = p.baseline
  local percent = count * 100 / #spawns
  local ignoredCount = #allSpawns - #spawns
  if ignoredCount > 0 then
    p.count:SetText(("%d known · |cff6aff90%d covered|r · |cffff7060%d missed|r · %d ignored · %.1f%% of reachable"):format(
      #allSpawns, count, #spawns - count, ignoredCount, percent))
  else
    p.count:SetText(("%d known   ·   |cff6aff90%d covered|r   ·   |cffff7060%d missed|r   ·   %.1f%%"):format(
      #spawns, count, #spawns - count, percent))
  end
  p.exact:SetText(("Exact: %d points  ·  %s"):format(#spawns, Travel(baseline)))
  p.current:SetText(("Path: %d points  ·  %s"):format(#points, Travel(distance)))
  local delta = baseline - distance
  if baseline <= 0 then
    p.saved:SetText("")
  elseif math.abs(delta) < baseline * 0.0005 then
    p.saved:SetText("Same distance")
  else
    p.saved:SetText(("%.1f%% %s"):format(math.abs(delta) * 100 / baseline, delta > 0 and "shorter" or "longer"))
  end
  if p.show then H.DrawCorridor(frame.map, spawns, points, width, height, range, p.flags, frame.icons)
  else H.HideCorridor(frame.map) end
  DrawSites(frame, p.show and p.flags or nil, spawns)
end

function R.CreatePlanning(frame, beginEdit)
  local p = CreateFrame("Frame", nil, frame)
  frame.planning = p
  p:SetPoint("TOPLEFT", 858, -48)
  p:SetSize(312, 630)
  p.flags = {}
  p.settingsTitle = H.UI.Section(p, 0, 319, "PLAN THE PATH")
  p.settings = R.PlanControls(p, -31, function()
    R.DrawCoverage(frame)
    local mode, radius = p.settings:Get()
    if not Validate(frame.route.map, mode, radius) and (mode ~= frame.mode or radius ~= frame.radius) then
      p.note:SetText("Recalculate to apply these settings. Save points to keep the new path.")
    end
  end)
  p.coverageTitle = H.UI.Section(p, -329, 301, "COVERAGE")
  p.ignore = H.UI.Button(p, "Ignore unreachable [ ]", -18, 276, function()
    if not frame.undoStack then beginEdit() end
    table.insert(frame.undoStack, {ignoreOnly = true, previousIgnoreUnreachable = frame.ignoreUnreachable,
      previousIgnoredSpawns = frame.ignoredSpawns})
    frame.undo:Show()
    frame.ignoreUnreachable = not frame.ignoreUnreachable
    p.ignore:SetText(frame.ignoreUnreachable and "Ignore unreachable [x]" or "Ignore unreachable [ ]")
    p.note:SetText(frame.ignoreUnreachable
      and "Recalculate to skip disconnected areas and cover the largest walkable region, then save points to keep this setting."
      or "Recalculate to require coverage of every unblocked location, then save points to keep this setting.")
  end, -206)
  Help(p.ignore, "Disconnected areas", "Nodes inside blocks are always skipped. Enable this to skip disconnected areas too, keeping the area that covers the most nodes.")
  p.count = Label(p, -373, "GameFontHighlight")
  p.exact = Label(p, -423)
  p.current = Label(p, -449)
  p.saved = Label(p, -476, "GameFontNormal")
  p.note = Label(p, -505)
  p.showIgnored, p.showNew = true, true
  local function Visibility(key, caption, x, width)
    local button
    local function Update() button:SetText(caption .. (p[key] and " [x]" or " [ ]")) end
    button = H.UI.Button(p, "", x, width, function()
      p[key] = not p[key]
      Update()
      R.DrawCoverage(frame)
    end, -553)
    Update()
    return button
  end
  p.ignoredToggle = Visibility("showIgnored", "Show ignored", -159, 135)
  p.newToggle = Visibility("showNew", "Show new", -18, 134)
  Help(p.ignoredToggle, "Show ignored locations", "Show blocked and unreachable sites without adding them to coverage or pathfinding.")
  Help(p.newToggle, "Show new discoveries", "Blue marks matching discoveries not yet saved in this route. They do not affect the path until you apply an update.")
  p.discoveries = Label(p, -594, "GameFontHighlightSmall")
  p.discoveries:SetWidth(130)
  p.review = H.UI.Button(p, "Review update", -18, 134, function()
    local mode, radius = p.settings:Get()
    if frame.undoStack and (#frame.undoStack > 0 or frame.map.dragPoint)
        or mode ~= (frame.route.mode or "Exact") or radius ~= (frame.route.radius or DefaultRadius()) then
      p.note:SetText("Save or cancel your changes before reviewing new discoveries.")
      return
    end
    local review, err = R.ReviewUpdate(frame.route, frame)
    if not review then p.note:SetText(err) end
  end, -588)
  Help(p.review, "Review update", "Check the zone for matching discoveries. Preview the proposed path before applying changes to the saved route.")
  p.note:SetTextColor(0.78, 0.82, 0.83)
  p.toggle = H.UI.Button(p, "", -18, 121, function()
    p.show = not p.show
    p.toggle:SetText(p.show and "Hide coverage" or "Show coverage")
    R.DrawCoverage(frame)
  end, -337)
  p.recommended = H.UI.Button(p, "Use measured range", -160, 134, function()
    local radius = R.RecommendedRadius()
    if not radius then
      p.note:SetText("No recommendation yet. Open Routes > Calibrate range to collect sightings.")
      return
    end
    local mode = p.settings:Get()
    if mode == "Exact" then mode = "Balanced" end
    local err = Validate(frame.route.map, mode, radius)
    if err then p.note:SetText(err); return end
    if not frame.undoStack then beginEdit() end
    if mode ~= frame.mode or radius ~= frame.radius then
      table.insert(frame.undoStack, {settingsOnly = true, mode = frame.mode, radius = frame.radius})
    end
    frame.mode, frame.radius = mode, radius
    p.settings:Set(mode, radius)
    frame.redraw()
    p.note:SetText(radius .. " yd  ·  " .. mode .. ". Save points to keep this path, or Recalculate first.")
  end, -160)
  Help(p.recommended, "Use the recommended detection range", "Use your calibrated range for this route. Exact switches to Balanced. Save points to keep the path or recalculate first.")
  local function Recalculate(reset)
    local mode, radius = p.settings:Get()
    local err = Validate(frame.route.map, mode, radius)
    if err then p.note:SetText(err); return end
    local manualBefore = R.HasManualPreview(frame)
    local preserve = not reset and manualBefore
    local ignore, anchors = frame.ignoreUnreachable, preserve and frame.manualAnchors or {}
    local points, problem, ignored
    local draft = {map = frame.route.map, blocked = frame.route.blocked, ignoreUnreachable = ignore, manualPoints = preserve}
    if preserve then
      draft.closed = frame.closed
      points, problem, ignored = R.CoverAllPath(draft, frame.route.spawns, mode, radius,
        frame.points, ignore, nil, anchors)
    else
      local planned
      planned, problem = R.Plan(draft, frame.route.spawns, mode, radius)
      if planned then points, ignored = planned.points, planned.ignoredSpawns end
    end
    if not points then p.note:SetText(problem); return end
    if not frame.undoStack then beginEdit() end
    table.insert(frame.undoStack, {points = frame.points, mode = frame.mode, radius = frame.radius, closed = frame.closed,
      manualPoints = preserve, previousManualPoints = frame.manualPoints,
      previousAnchors = R.CopyCoordinates(frame.manualAnchors),
      previousIgnoreUnreachable = frame.ignoreUnreachable,
      previousAppliedIgnoreUnreachable = frame.appliedIgnoreUnreachable,
      previousIgnoredSpawns = frame.ignoredSpawns})
    if not preserve then frame.manualPoints, frame.manualAnchors = false, {} end
    frame.points, frame.ignoredSpawns, frame.closed = points, ignored or {}, draft.closed
    frame.mode, frame.radius = mode, radius
    frame.appliedIgnoreUnreachable = ignore
    p.baseline = nil
    p.ignore:SetText(ignore and "Ignore unreachable [x]" or "Ignore unreachable [ ]")
    frame.redraw()
  end
  p.rebuild = H.UI.Button(p, "Recalculate path", -18, 276, function() Recalculate(false) end, -248, "primary")
  Help(p.rebuild, "Recalculate path", "Optimize the current locations with this range and blocks. Keep manual bends. Review update adds new discoveries.")
  p.manual = Label(p, -282)
  p.reset = H.UI.Button(frame.toolbar, "Reset points", -592, 116, function() Recalculate(true) end, -44)
  Help(p.reset, "Reset points", "Discard manual bends and rebuild from the current sites, mode, range and blocks. This does not add new discoveries. Undo or cancel before saving to restore the old path.")
  p.default = H.UI.Button(p, "Set default range", -18, 134, function()
    local _, radius = p.settings:Get()
    local err = Validate(frame.route.map, "Exact", radius)
    if err then p.note:SetText(err); return end
    H.settings().detectionYards = radius
    p.note:SetText(radius > 0 and "New routes will use Balanced with this detection distance." or "New routes will use Exact.")
  end, -160)
  Help(p.default, "Default detection range", "Set the range for new routes only. They start in Balanced mode, or Exact if the range is zero. This does not change saved routes.")
end

function R.ResetPlanning(frame)
  local p, route = frame.planning, frame.route
  local enabled = route.spawns ~= nil
  frame:SetWidth(enabled and not frame.readOnly and 1180 or 876)
  frame:SetScale(math.min(1, UIParent:GetHeight() / frame:GetHeight(), UIParent:GetWidth() / frame:GetWidth()))
  p:SetShown(enabled and not frame.readOnly)
  p.reset:SetShown(enabled and not frame.readOnly)
  local saved = enabled and not frame.readOnly and route.id ~= nil and not route.trashed
  p.newToggle:SetShown(saved)
  p.review:SetShown(saved)
  p.discoveries:SetShown(saved)
  if enabled then
    if frame.ignoreUnreachable == nil then frame.ignoreUnreachable = route.ignoreUnreachable or H.settings().ignoreUnreachable or false end
    frame.ignoredSpawns = frame.ignoredSpawns or route.ignoredSpawns or {}
    p.ignore:SetText(frame.ignoreUnreachable and "Ignore unreachable [x]" or "Ignore unreachable [ ]")
    local accent = H.Theme().accent
    p.settingsTitle:SetTextColor(unpack(accent))
    p.coverageTitle:SetTextColor(unpack(accent))
    p.baseline, p.show = nil, true
    p.toggle:SetText("Hide coverage")
    p.settings:Set(route.mode or "Exact", route.radius or DefaultRadius())
  end
end
