-- Edit a private copy of route waypoints until the user saves the changes.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local preview

local function SamePoint(a, b)
  return a and b and a.map == b.map and a.x == b.x and a.y == b.y
end

local function AddAnchor(anchors, point)
  for _, anchor in ipairs(anchors) do if SamePoint(anchor, point) then return end end
  anchors[#anchors + 1] = {map = point.map, x = point.x, y = point.y}
end

local function RemoveAnchor(anchors, point)
  for i = #anchors, 1, -1 do
    if SamePoint(anchors[i], point) then table.remove(anchors, i) end
  end
end

local function Segment(frame, i, slot)
  local points, route = frame.points, frame.route
  local p, q = points[i - 1] or points[#points], points[i]
  local color = route.color
  H.RouteLine(frame.map, frame.lines, slot, p.x, p.y, q.x, q.y,
    color[1], color[2], color[3], route.opacity, route.thickness)
end

local function Position(frame, dot, point)
  local map = frame.map
  dot:SetPoint("CENTER", map, "TOPLEFT", point.x * map:GetWidth(), -point.y * map:GetHeight())
end

local function Draw(frame)
  local route, map, points = frame.route, frame.map, frame.points
  H.ShowRouteArt(map, route.map)
  local editing = frame.undoStack ~= nil
  local closed = frame.closed
  if frame.brush and frame.brush:IsShown() then frame.brush.paint()
  else R.DrawBlocks(map, R.ZoneBlocks(route.map), route.blocked) end
  local count, dots = 0, 0
  for i, point in ipairs(points) do
    frame.incoming[i] = nil
    if (i > 1 or closed) and not point.gap then
      count = count + 1
      frame.incoming[i] = count
      Segment(frame, i, count)
    end
    if editing or not route.recorded or i == 1 or point.gap then
      dots = dots + 1
      local dot = frame.dots[dots]
      if not dot then
        dot = map:CreateTexture(nil, "OVERLAY")
        frame.dots[dots] = dot
      end
      local size = editing and 8 or 5
      dot:SetSize(size, size)
      if route.spawns then dot:SetColorTexture(1, 0.8, 0.12, 1)
      else dot:SetColorTexture(editing and 0.42 or 1, 1, editing and 0.72 or 1, 1) end
      Position(frame, dot, point)
      dot:Show()
    end
  end
  for i = count + 1, #frame.lines do frame.lines[i]:Hide() end
  for i = dots + 1, #frame.dots do frame.dots[i]:Hide() end
  local legend = (route.spawns or route.trailSites) and "  ·  H: herbs   M: minerals   +: both" or ""
  frame.summary:SetText((editing and "Editing" or "Preview") .. "  ·  " .. #points .. " path points" .. legend)
  frame.undo:SetShown(editing and #frame.undoStack > 0)
  R.DrawCoverage(frame)
end

-- Measure hits in screen units so handles stay usable at every zoom level.
local function Hit(frame, x, y, segment)
  local width, height = frame.map:GetWidth(), frame.map:GetHeight()
  local best, distance = nil, 9 * 9
  local previous = frame.points[#frame.points]
  for i, p in ipairs(frame.points) do
    local dx, dy = p.x * width - x, p.y * height - y
    if segment and frame.incoming[i] then
      local vx, vy = (previous.x - p.x) * width, (previous.y - p.y) * height
      local length = vx * vx + vy * vy
      if length > 0 then
        local t = math.max(0, math.min(1, -(dx * vx + dy * vy) / length))
        dx, dy = dx + vx * t, dy + vy * t
      end
    end
    local d = dx * dx + dy * dy
    if d < distance and (not segment or frame.incoming[i]) then best, distance = i, d end
    previous = p
  end
  return best
end

local function Drag(frame)
  local map, points = frame.map, frame.points
  local i = map.dragPoint
  local x, y = H.RouteCursor(map)
  if x == frame.lastX and y == frame.lastY then return end
  frame.lastX, frame.lastY = x, y
  local point = points[i]
  point.x = math.min(1, math.max(0, (x + frame.dx) / map:GetWidth()))
  point.y = math.min(1, math.max(0, (y + frame.dy) / map:GetHeight()))
  Position(frame, frame.dots[i], point)
  local nextIndex = i == #points and 1 or i + 1
  if frame.incoming[i] then Segment(frame, i, frame.incoming[i]) end
  if frame.incoming[nextIndex] then Segment(frame, nextIndex, frame.incoming[nextIndex]) end
  map.coords:SetFormattedText("Point %d  ·  %.1f, %.1f", i, point.x * 100, point.y * 100)
  if frame.route.spawns and GetTime() >= (frame.nextDraw or 0) then
    frame.nextDraw = GetTime() + 0.08
    R.DrawCoverage(frame)
  end
end

local function FinishDrag(frame)
  local i = frame.map.dragPoint
  if not i then return end
  Drag(frame)
  frame:SetScript("OnUpdate", nil)
  frame.map.dragPoint = nil
  frame.map.coords:SetText("")
  local p, old = frame.points[i], frame.original
  if p.x ~= old.x or p.y ~= old.y then
    table.insert(frame.undoStack, {index = i, old = old, previousAnchors = R.CopyCoordinates(frame.manualAnchors)})
    RemoveAnchor(frame.manualAnchors, old)
    AddAnchor(frame.manualAnchors, p)
    frame.undo:Show()
  end
  frame.original = nil
  frame.nextDraw = nil
  R.DrawCoverage(frame)
end

local function MouseDown(frame, button)
  if not frame.undoStack then
    local route = frame.route
    if button == "RightButton" and route.id and route.spawns and not frame.readOnly then
      local map = frame.map
      local x, y = H.RouteCursor(map)
      local best, distance = nil, 12 ^ 2
      for _, p in ipairs(route.spawns) do
        local d = (p.x * map:GetWidth() - x)^2 + (p.y * map:GetHeight() - y)^2
        if d < distance then best, distance = p, d end
      end
      if best then R.EditExclusion(route, best) end
    end
    return
  end
  if frame.map.dragPoint then return end
  local map, points = frame.map, frame.points
  local x, y = H.RouteCursor(map)
  local insert = button == "LeftButton" and IsShiftKeyDown()
  local i = Hit(frame, x, y, insert)
  if not i then return end
  local p = points[i]
  if insert then
    table.insert(frame.undoStack, {index = i, inserted = true, previousAnchors = R.CopyCoordinates(frame.manualAnchors)})
    local anchor = {map = p.map, x = x / map:GetWidth(), y = y / map:GetHeight()}
    table.insert(points, i, anchor)
    AddAnchor(frame.manualAnchors, anchor)
  elseif button == "RightButton" then
    if #points <= 2 then frame.summary:SetText("Keep at least two points."); return end
    local following = points[i + 1]
    table.insert(frame.undoStack, {index = i, removed = p, following = following,
      previousAnchors = R.CopyCoordinates(frame.manualAnchors)})
    RemoveAnchor(frame.manualAnchors, p)
    -- Removing the first point of a recorded segment must not bridge a loading screen.
    if following and (p.gap or i == 1) then
      points[i + 1] = {x = following.x, y = following.y, map = following.map, gap = i > 1 or nil}
    end
    table.remove(points, i)
  elseif button == "LeftButton" then
    map.dragPoint, frame.original = i, p
    frame.lastX, frame.lastY = x, y
    frame.dx, frame.dy = p.x * map:GetWidth() - x, p.y * map:GetHeight() - y
    points[i] = {x = p.x, y = p.y, map = p.map, gap = p.gap}
    frame:SetScript("OnUpdate", Drag)
    return
  else return end
  Draw(frame)
end

local function Undo(frame)
  local change = table.remove(frame.undoStack)
  local i = change.index
  if change.points or change.settingsOnly then
    frame.points, frame.mode, frame.radius = change.points or frame.points, change.mode, change.radius
    if change.previousManualPoints ~= nil then frame.manualPoints = change.previousManualPoints
    elseif change.manualPoints ~= nil then frame.manualPoints = change.manualPoints end
    if change.previousIgnoreUnreachable ~= nil then frame.ignoreUnreachable = change.previousIgnoreUnreachable end
    if change.previousAppliedIgnoreUnreachable ~= nil then
      frame.appliedIgnoreUnreachable = change.previousAppliedIgnoreUnreachable
    end
    if change.previousIgnoredSpawns ~= nil then frame.ignoredSpawns = change.previousIgnoredSpawns end
    if change.closed ~= nil then frame.closed = change.closed end
    frame.planning.baseline = nil
    frame.planning.settings:Set(change.mode, change.radius)
  elseif change.ignoreOnly then
    frame.ignoreUnreachable = change.previousIgnoreUnreachable
    frame.ignoredSpawns = change.previousIgnoredSpawns
    frame.planning.ignore:SetText(frame.ignoreUnreachable and "Ignore unreachable [x]" or "Ignore unreachable [ ]")
    frame.planning.baseline = nil
  elseif change.inserted then table.remove(frame.points, i)
  elseif change.removed then
    table.insert(frame.points, i, change.removed)
    if change.following then frame.points[i + 1] = change.following end
  else frame.points[i] = change.old end
  if change.previousAnchors then frame.manualAnchors = change.previousAnchors end
  Draw(frame)
end

local function Manual(frame)
  if not frame.undoStack then return frame.manualPoints end
  for i = #frame.undoStack, 1, -1 do
    local change = frame.undoStack[i]
    if change.points then return change.manualPoints == true end
    if change.index then return true end
  end
  return frame.manualPoints
end

function R.HasManualPreview(frame)
  return Manual(frame)
end

local function Edit(frame, editing)
  frame.points, frame.undoStack = frame.route.points, nil
  frame.closed = R.PathClosed(frame.route, frame.points)
  frame.manualPoints = R.ManualPoints(frame.route)
  frame.manualAnchors = R.ManualAnchors(frame.route, frame.points)
  frame.ignoreUnreachable = frame.route.ignoreUnreachable
  if frame.ignoreUnreachable == nil then frame.ignoreUnreachable = H.settings().ignoreUnreachable or false end
  frame.appliedIgnoreUnreachable = frame.ignoreUnreachable
  frame.ignoredSpawns = frame.route.ignoredSpawns or {}
  frame.mode, frame.radius = frame.route.mode, frame.route.radius
  if frame.planning then frame.planning.ignore:SetText(frame.ignoreUnreachable and "Ignore unreachable [x]" or "Ignore unreachable [ ]") end
  if editing then
    -- The array is private. Only moved points need copies.
    frame.points, frame.undoStack = {}, {}
    for i, p in ipairs(frame.route.points) do frame.points[i] = p end
  end
  if not editing then
    R.ResetPlanning(frame)
    R.ResumeSiteUpdates(frame.route)
  end
  frame.edit:SetShown(not editing)
  frame.save:SetShown(editing)
  frame.cancel:SetShown(editing)
  frame.hint:SetText(editing and "Drag a point to move it. Shift-click a line to add a point. Right-click a point to remove it."
    or (frame.route.spawns and (frame.route.id and "Right-click a saved node to exclude it. " or "") .. "Yellow squares: path points."
      or "Scroll to zoom. Drag the map to pan."))
  Draw(frame)
  R.RefreshPendingSites()
end

-- Route sites keep coordinates, not item IDs. Match saved sites to actual
-- discoveries with the same profession and merge radius as route updates.
local function ReadIcons(route, check)
  local catalog, err = R.ResourceCatalog(check)
  if not catalog then return nil, err end
  local events = catalog[route.map]
  if not events then return {} end
  local profession = R.Profession(route)
  local rows = route.rule and R.HerbStats(route.map, route, profession, nil, check, false, events)
  local herbs, problem = R.ResolveRule(route.map, route.herbs, route.rule, route, rows, profession)
  if problem then return nil, problem end
  local lookup = R.SpawnLookup(route.map, route.spawns)
  local icons, cache = {}, {}
  for i = 1, #events, 8 do
    local id, point, kind = events[i], events[i+1], events[i+5]
    if (profession == "both" or profession == kind) and (not herbs or herbs[id]) then
      local index = lookup(point, kind)
      local site = index and route.spawns[index]
      if site and not icons[site] then icons[site] = H.SiteIcon(cache, id, kind) end
    end
    check()
  end
  return icons
end

function R.RefreshPendingSites(map)
  local frame = preview
  local route = frame and frame.route
  if not route or not frame:IsShown() or not route.spawns or map and route.map ~= map then return end
  local p, work = frame.planning, addonTable.Work
  local compare = not frame.readOnly and route.id and not route.trashed
  local wantIcons = H.settings().resourceIcons
  if not wantIcons then frame.icons = nil end
  if frame.scanSites == route.spawns and frame.scanRevision == route.revision
      and frame.scanKnowledge == R.knowledgeRevision and not map and (not wantIcons or frame.icons) then return end
  if not compare and not wantIcons then work:Cancel(frame, "pendingSites"); return end
  frame.scanSites, frame.scanRevision, frame.scanKnowledge = route.spawns, route.revision, R.knowledgeRevision
  if compare then
    frame.pending = nil
    p.discoveries:SetText("Checking discoveries…")
  end
  local problem, icons
  work:Run(frame, "pendingSites", function(check)
    while work:Busy(R, "resourceCatalog") do coroutine.yield() end
    check = R.ScanBudget(check)
    if wantIcons then icons, problem = ReadIcons(route, check) end
    if compare then
      local pending, err = R.PendingSites(route, check)
      problem = err or problem
      return pending
    end
  end, function(pending)
    frame.icons = H.settings().resourceIcons and icons or nil
    if compare then
      frame.pending = pending
      p.discoveries:SetText(problem and "Scan failed" or ("|cff339fff%d new|r"):format(#pending))
    end
    R.DrawCoverage(frame)
    if problem then p.note:SetText(problem) end
  end, function(err)
    p.discoveries:SetText("Scan failed")
    p.note:SetText(err)
  end)
end

local function CreatePreview()
  local frame = H.UI.Dialog(1180, 696)
  frame.title = H.Label(frame, "GameFontNormalLarge", "TOPLEFT", 18, -15)
  H.UI.Window(frame)
  frame.title:SetJustifyH("LEFT")
  frame.title:SetWordWrap(false)
  local function Blocks(localOnly)
    local route = frame.route
    frame.planning.settings.radius:ClearFocus()
    return R.EditBlocks(route.map, route, localOnly, function()
      if not frame.undoStack or #frame.undoStack == 0 then
        Edit(frame, frame.undoStack ~= nil)
      else
        frame.hint:SetText("Blocks saved. Recalculate or save points to apply them to your unsaved path.")
      end
      if frame.onSave then frame.onSave(route) end
    end, frame)
  end
  frame.routeBlocks = H.UI.Button(frame, "Edit route blocks", -222, 130, function() return Blocks(true) end, -11)
  frame.zoneBlocks = H.UI.Button(frame, "Edit zone blocks", -84, 130, function() return Blocks(false) end, -11)
  frame.onEscape = function()
    if frame.brush and frame.brush:IsShown() then frame.brush:Hide() else frame:Hide() end
  end
  H.UI.Button(frame, "Close", -18, 58, function() frame:Hide() end, -11)
  local toolbar = CreateFrame("Frame", nil, frame)
  frame.toolbar = toolbar
  toolbar:SetSize(840, 72)
  toolbar:SetPoint("TOPLEFT", 18, -610)
  frame.summary = H.Label(toolbar, "GameFontNormal", "TOPLEFT", 0, -7)
  frame.summary:SetWidth(383)
  frame.legend = H.Label(toolbar, "GameFontHighlightSmall", "TOPRIGHT", 0, -8,
    "|cff24ff6bCovered|r   |cffff4038Missed (!)|r   |cffb8bdc7Blocked|r   |cffff8514Unreachable|r   |cff339fffNew|r")
  frame.summary:SetJustifyH("LEFT")
  frame.hint = H.Label(toolbar, "GameFontHighlightSmall", "TOPLEFT", 0, -26)
  frame.hint:SetTextColor(0.8, 0.84, 0.85)
  frame.map = H.CreateRouteMap(frame, 840, 560)
  H.FindPlayerButton(frame.map, frame, -598, -11)
  frame.iconButton = H.IconButton(frame, -441, -11, function()
    R.RefreshPendingSites()
    R.DrawCoverage(frame)
  end)
  frame.map.view:SetPoint("TOPLEFT", 18, -48)
  frame.map.controls:ClearAllPoints()
  frame.map.controls:SetPoint("TOPRIGHT", toolbar, "TOPRIGHT", 0, -44)
  frame.lines, frame.dots, frame.incoming = {}, {}, {}
  frame.sites, frame.extraMarkers = {used = 0}, {used = 0}
  frame.redraw = function() Draw(frame) end
  R.CreatePlanning(frame, function() Edit(frame, true) end)
  frame.map.finishDrag = function() FinishDrag(frame) end
  frame.map.view:SetScript("OnMouseDown", function(view, button)
    if frame.brush and frame.brush:IsShown() then frame.brush.Start(view, button)
    else MouseDown(frame, button) end
  end)
  frame.map.view:SetScript("OnMouseUp", function(view, button)
    if frame.map.painting then frame.brush.Finish(view, button)
    else FinishDrag(frame) end
  end)
  frame.edit = H.UI.Button(toolbar, "Edit points", -724, 116, function() Edit(frame, true) end, -44, "primary")
  frame.undo = H.UI.Button(toolbar, "Undo", -724, 116, function() Undo(frame) end, -44)
  frame.cancel = H.UI.Button(toolbar, "Cancel", -460, 116, function() Edit(frame, false) end, -44)
  frame.save = H.UI.Button(toolbar, "Save points", -328, 116, function()
    local route = frame.route
    if route.spawns then
      local mode, radius = frame.planning.settings:Get()
      if mode ~= frame.mode or radius ~= (frame.radius or 0)
          or frame.ignoreUnreachable ~= frame.appliedIgnoreUnreachable then
        frame.planning.note:SetText("Recalculate to apply changed settings, or cancel to keep the saved route.")
        return
      end
    end
    local path = {map = route.map, blocked = route.blocked, closed = frame.closed}
    local points, problem = R.ClearPath(path, frame.points)
    if not points then frame.summary:SetText(problem); return end
    if route.id then
      local ok, err = R.Remember(route, "Edit waypoints")
      if not ok then frame.summary:SetText(err); return end
    end
    if route.spawns then route.mode, route.radius = frame.mode, frame.radius end
    route.ignoreUnreachable = frame.ignoreUnreachable
    route.ignoredSpawns = #frame.ignoredSpawns > 0 and frame.ignoredSpawns or nil
    route.manualPoints = Manual(frame)
    route.manualAnchors = route.manualPoints and R.CopyCoordinates(frame.manualAnchors) or nil
    route.points, route.needsDetour = points, nil
    route.closed = frame.closed
    Edit(frame, false)
    if route.id then
      R.Touch(route)
      H.Storage.Optimize()
      R.Changed()
    end
    if frame.onSave then frame.onSave(route) end
  end, -44, "primary")
  frame:SetScript("OnHide", function()
    frame:SetScript("OnUpdate", nil)
    if frame.brush then frame.brush:Hide() end
    local route = frame.route
    addonTable.Work:Cancel(frame, "pendingSites")
    frame.pending, frame.scanSites, frame.icons = nil, nil, nil
    frame.route, frame.points, frame.undoStack, frame.original, frame.map.dragPoint = nil, nil, nil, nil, nil
    if route then R.ResumeSiteUpdates(route) end
    frame.onSave = nil
    frame.planning.settings.radius:ClearFocus()
    H.HideCorridor(frame.map)
    H.ResetRouteMap(frame.map)
  end)
  return frame
end

function R.Preview(route, editing, onSave, readOnly)
  if not preview then preview = CreatePreview() end
  if preview:IsShown() then preview:Hide() end
  preview.title:SetText(route.name)
  preview.route, preview.onSave = route, onSave
  preview.readOnly = readOnly
  preview.legend:SetShown(route.spawns ~= nil)
  preview.iconButton:SetShown(route.spawns ~= nil)
  preview.title:SetWidth((readOnly or not route.spawns) and 175 or 465)
  preview.routeBlocks:SetShown(not readOnly)
  preview.zoneBlocks:SetShown(not readOnly)
  preview.summary:SetTextColor(unpack(H.Theme().accent))
  if editing then R.ResetPlanning(preview) end
  preview:Show()
  Edit(preview, editing or false)
  if readOnly then
    preview.edit:Hide()
    preview.planning:Hide()
    preview.hint:SetText("Preview only. Close to return without changing the saved route.")
  end
  return preview
end

function R.EditingPoints(route)
  return preview and preview.route == route and preview.undoStack ~= nil
end

function R.UnsavedPoints(route)
  return R.EditingPoints(route) and (#preview.undoStack > 0 or preview.map.dragPoint or preview.manualPoints)
end

function R.RefreshRoutePreview(route)
  if preview and preview.route == route and not preview.readOnly and (not preview.undoStack or #preview.undoStack == 0) then
    Edit(preview, preview.undoStack ~= nil)
  end
end

function R.ClosePreview()
  if preview then preview:Hide() end
end
