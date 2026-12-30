local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local W, HEIGHT = R.gridWidth, R.gridHeight
local editor, standalone

function R.DrawBlocks(map, zone, own)
  local used = 0
  local w, h = map:GetWidth() / W, map:GetHeight() / HEIGHT
  local function Layer(cells, blue)
    if not cells then return end
    for key in pairs(cells) do
      local col = (key - 1) % W
      if col == 0 or not cells[key - 1] then
        local width = 1
        while col + width < W and cells[key + width] do width = width + 1 end
        used = used + 1
        map.blocks = map.blocks or {}
        local t = map.blocks[used] or map:CreateTexture(nil, "ARTWORK", nil, -1)
        map.blocks[used] = t
        t:SetColorTexture(1, 0.12, blue, 0.55)
        t:SetPoint("TOPLEFT", map, "TOPLEFT", col * w, -math.floor((key - 1) / W) * h)
        t:SetSize(width * w, h)
        t:Show()
      end
    end
  end
  Layer(zone, 0)
  Layer(own, 1)
  for i = used + 1, map.blockCount or 0 do map.blocks[i]:Hide() end
  map.blockCount = used
end

local function Paint(f)
  if f.localOnly then R.DrawBlocks(f.map, R.ZoneBlocks(f.id), f.cells)
  else R.DrawBlocks(f.map, f.cells, f.route and f.route.blocked) end
end

function R.BlockBrushSize(f, delta, label)
  f.brushIndex = math.max(1, math.min(34, f.brushIndex + delta))
  f.radius = f.brushIndex - 1
  f.size:SetText(label .. (2 * f.radius + 1))
end

function R.BlockStroke(f, x, y)
  x, y = math.min(W - 1, math.floor(x * W)), math.min(HEIGHT - 1, math.floor(y * HEIGHT))
  if x == f.x and y == f.y then return end
  local dx, dy = x - (f.x or x), y - (f.y or y)
  local steps = math.max(1, math.abs(dx), math.abs(dy))
  local r = f.radius
  for i = 0, steps do
    local cx, cy = math.floor(x - dx * i / steps + 0.5), math.floor(y - dy * i / steps + 0.5)
    for row = math.max(0, cy - r), math.min(HEIGHT - 1, cy + r) do
      for col = math.max(0, cx - r), math.min(W - 1, cx + r) do
        if (col - cx)^2 + (row - cy)^2 <= r*r then f.cells[row * W + col + 1] = f.ink end
      end
    end
  end
  f.x, f.y = x, y
  return true
end

local function Stroke(f)
  local map = f.map
  local x, y = H.RouteCursor(map)
  if R.BlockStroke(f, x / map:GetWidth(), y / map:GetHeight()) then Paint(f) end
end

function R.ShowBlockReviews(reviews)
  if not reviews then return end
  if R.review and R.review.proposals and R.review.proposals[1].zoneMask then R.review:Hide() end
  if #reviews > 0 then R.ShowReview(reviews) end
end

function R.BlockEditorOpen()
  return editor and editor:IsShown()
end

local function Stop(f)
  f.x, f.y, f.map.painting = nil, nil, nil
  f:SetScript("OnUpdate", nil)
end

local function Continue(f)
  -- A drag or a release outside the view can consume OnMouseUp.
  if InCombatLockdown() or not IsMouseButtonDown(f.map.painting) then Stop(f); return end
  Stroke(f)
end

local function Create(preview)
  local f
  if preview then
    f = CreateFrame("Frame", nil, preview)
    f:SetSize(840, 72)
    f:SetPoint("TOPLEFT", 18, -610)
    f.map = preview.map
    f.title = H.Label(f, "GameFontNormal", "TOPLEFT", 0, -7)
    f.note = H.Label(f, "GameFontHighlightSmall", "TOPLEFT", 0, -26)
    local guide = CreateFrame("Frame", nil, f)
    f.guide = guide
    guide:SetPoint("TOPLEFT", preview, "TOPLEFT", 858, -48)
    guide:SetSize(312, 630)
    H.UI.Section(guide, 0, 220, "BLOCKED AREAS")
    f.scope = H.Label(guide, "GameFontNormal", "TOPLEFT", 18, -38)
    local help = H.Label(guide, "GameFontHighlight", "TOPLEFT", 18, -71,
      "Pink blocks affect this route only. Red blocks affect every route in the zone.\n\nErase only the color you're editing. Save blocks separately from path points.")
    help:SetWidth(276)
    help:SetJustifyH("LEFT")
    H.UI.Section(guide, -230, 190, "MAP KEY")
    local key = H.Label(guide, "GameFontHighlight", "TOPLEFT", 18, -268,
      "H: herbs     M: minerals     +: both\n\nYellow squares mark path points. The line shows the path before you save blocks.\n\nScroll to zoom. Shift-drag to pan.")
    key:SetWidth(276)
    key:SetJustifyH("LEFT")
  else
    f = H.UI.Dialog(996, 738)
    f.title = H.Label(f, "GameFontNormalLarge", "TOPLEFT", 18, -15)
    H.UI.Window(f)
    local shade = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    shade:SetAllPoints(UIParent)
    shade:SetColorTexture(0, 0, 0, 0.65)
    f.map = H.CreateRouteMap(f, 960, 640)
    H.FindPlayerButton(f.map, f, -217, -698)
    f.map.view:SetPoint("TOPLEFT", 18, -44)
    f.map.controls:SetPoint("TOPRIGHT", -18, -698)
    f.note = H.Label(f, "GameFontHighlightSmall", "TOPRIGHT", -18, -18)
    f.redraw = function()
      H.ShowRouteArt(f.map, f.id)
      Paint(f)
    end
  end
  f.brushIndex = 6
  local map = f.map
  function f.Start(_, button)
    if InCombatLockdown() or map.painting or IsShiftKeyDown() or button ~= "LeftButton" and button ~= "RightButton" then return end
    map.painting = button
    f.x, f.y = nil, nil
    f.ink = button == "LeftButton" or nil
    Stroke(f)
    f:SetScript("OnUpdate", Continue)
  end
  function f.Finish(_, button)
    if not map.painting or button and button ~= map.painting then return end
    if not InCombatLockdown() then Stroke(f) end
    Stop(f)
  end
  map.stopStroke = f.Finish
  if not preview then
    map.view:SetScript("OnMouseDown", f.Start)
    map.view:SetScript("OnMouseUp", f.Finish)
  end
  f.paint = function() Paint(f) end
  local function Size(delta)
    R.BlockBrushSize(f, delta, "Brush width: ")
  end
  local y = preview and -44 or -698
  local left = (preview and 0 or 18) - f:GetWidth()
  f.size = H.Label(f, "GameFontNormal", "TOPLEFT", left + f:GetWidth() + 42, y - 6)
  Size(0)
  f.smaller = H.UI.Button(f, "-", left + 30, 30, function() Size(-1) end, y)
  f.larger = H.UI.Button(f, "+", left + 192, 30, function() Size(1) end, y)
  f.cancel = H.UI.Button(f, "Cancel", left + 309, 94, function() f:Hide() end, y)
  f.save = H.UI.Button(f, "Save blocks", left + 460, 140, function()
    if InCombatLockdown() then f.note:SetText("Leave combat before saving blocks."); return end
    local ok, err, reviews = R.SaveBlocks(f.id, f.route, f.localOnly, f.cells)
    if not ok then f.note:SetText(err); return end
    local done = f.done
    f:Hide()
    done()
    R.ShowBlockReviews(reviews)
  end, y, "primary")
  f:Hide()
  f:SetScript("OnHide", function()
    Stop(f)
    editor = nil
    f.route, f.cells, f.done = nil, nil, nil
    if preview then
      preview.toolbar:Show()
      preview.routeBlocks:Show()
      preview.zoneBlocks:Show()
      if preview:IsShown() then
        preview.planning:SetShown(preview.route.spawns ~= nil)
        preview.redraw()
      end
    else H.ResetRouteMap(map) end
  end)
  return f
end

function R.CloseBlocks()
  if editor then editor:Hide() end
end

function R.EditBlocks(id, route, localOnly, done, preview)
  R.CloseBlocks()
  if preview then
    preview.brush = preview.brush or Create(preview)
    editor = preview.brush
    preview.toolbar:Hide()
    preview.routeBlocks:Hide()
    preview.zoneBlocks:Hide()
    preview.planning:Hide()
    editor.guide:SetShown(route.spawns ~= nil)
    editor.scope:SetText(localOnly and "Editing this route (pink)" or "Editing the whole zone (red)")
  else
    standalone = standalone or Create()
    editor = standalone
    editor:SetScale(math.min(1, UIParent:GetWidth() / editor:GetWidth(), UIParent:GetHeight() / editor:GetHeight()))
  end
  local f = editor
  f.id, f.route, f.localOnly, f.done = id, route, localOnly, done
  local saved = R.ZoneBlocks(id)
  if localOnly then saved = route.blocked end
  f.cells = {}
  if saved then for key in pairs(saved) do f.cells[key] = true end end
  f.title:SetText(localOnly and "Route blocks (pink)  ·  Red zone blocks also apply." or "Zone blocks (red)  ·  All routes in this zone")
  f.note:SetText("Left-drag to paint. Right-drag to erase. Shift-drag to pan. " ..
    (localOnly and "Save reroutes this path." or "Save checks all routes for detours."))
  f:Show()
  if preview then preview.redraw() else f.redraw() end
  return f
end
