local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local W, HEIGHT = R.gridWidth, R.gridHeight
local editor

local function Paint(f)
  local map, used = f.map, 0
  local w, h = map:GetWidth() / W, map:GetHeight() / HEIGHT
  local function Layer(cells, blue)
    if not cells then return end
    for key in pairs(cells) do
      local col = (key - 1) % W
      if col == 0 or not cells[key - 1] then
        local width = 1
        while col + width < W and cells[key + width] do width = width + 1 end
        used = used + 1
        local t = f.tiles[used] or map:CreateTexture(nil, "OVERLAY")
        f.tiles[used] = t
        t:SetColorTexture(1, 0.12, blue, 0.55)
        t:SetPoint("TOPLEFT", map, "TOPLEFT", col * w, -math.floor((key - 1) / W) * h)
        t:SetSize(width * w, h)
        t:Show()
      end
    end
  end
  if f.localOnly then Layer(R.ZoneBlocks(f.id), 0) end
  Layer(f.cells, f.localOnly and 1 or 0)
  for i = used + 1, f.used do f.tiles[i]:Hide() end
  f.used = used
end

local radii = {0, 1, 2, 3, 5, 9, 13, 17, 21, 25, 29, 33}
function R.BlockBrushSize(f, delta, label)
  f.brushIndex = math.max(1, math.min(#radii, f.brushIndex + delta))
  f.radius = radii[f.brushIndex]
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

local function Create()
  local f = H.UI.Dialog(546, 478)
  f.title = H.Label(f, "GameFontNormalLarge", "TOPLEFT", 18, -15)
  H.UI.Window(f)
  f.note = H.Label(f, "GameFontHighlightSmall", "TOPLEFT", 18, -399)
  f.note:SetWidth(510)
  f.map = H.CreateRouteMap(f)
  f.map.view:SetPoint("TOPLEFT", 18, -48)
  f.tiles, f.lines, f.used, f.brushIndex = {}, {}, 0, 5
  f.redraw = function()
    H.ShowRouteArt(f.map, f.id)
    local route, count = f.route, 0
    if route then
      local pts = route.points
      for i = 2, #pts + (route.closed and 1 or 0) do
        local a, b = pts[i - 1], pts[i] or pts[1]
        if not b.gap then
          count = count + 1
          H.RouteLine(f.map, f.lines, count, a.x, a.y, b.x, b.y, 1, 0.85, 0.2, 1, 2)
        end
      end
    end
    for i = count + 1, #f.lines do f.lines[i]:Hide() end
    Paint(f)
  end
  local function Stop()
    if f.x then Stroke(f) end
    f.x, f.y, f.map.painting = nil, nil, nil
    f:SetScript("OnUpdate", nil)
  end
  local view = f.map.view
  view:SetScript("OnMouseDown", function(_, button)
    if IsShiftKeyDown() or button ~= "LeftButton" and button ~= "RightButton" then return end
    f.map.painting = true
    f.ink = button == "LeftButton" or nil
    Stroke(f)
    f:SetScript("OnUpdate", Stroke)
  end)
  view:SetScript("OnMouseUp", Stop)
  local function Size(delta)
    R.BlockBrushSize(f, delta, "Brush ")
  end
  f.size = H.Label(f, "GameFontNormal", "TOPLEFT", 56, -446)
  Size(0)
  f.smaller = H.UI.Button(f, "-", -498, 30, function() Size(-1) end, -440)
  f.larger = H.UI.Button(f, "+", -392, 30, function() Size(1) end, -440)
  H.UI.Button(f, "Cancel", -307, 78, function() f:Hide() end, -440)
  f.save = H.UI.Button(f, "Save", -224, 76, function()
    local ok, err, reviews = R.SaveBlocks(f.id, f.route, f.localOnly, f.cells)
    if not ok then f.note:SetText(err); return end
    local done = f.done
    f:Hide()
    done()
    R.ShowBlockReviews(reviews)
  end, -440, "primary")
  f:SetScript("OnHide", function()
    Stop()
    H.ResetRouteMap(f.map)
    f.route, f.cells, f.done = nil, nil, nil
  end)
  return f
end

function R.CloseBlocks()
  if editor then editor:Hide() end
end

function R.EditBlocks(id, route, localOnly, done)
  editor = editor or Create()
  local f = editor
  f:Hide()
  f.id, f.route, f.localOnly, f.done = id, route, localOnly, done
  local saved = R.ZoneBlocks(id)
  if localOnly then saved = route.blocked end
  f.cells = {}
  if saved then for key in pairs(saved) do f.cells[key] = true end end
  f.title:SetText(localOnly and "Block this route only (pink)" or "Block all routes in this zone (red)")
  f.note:SetText("Left-drag to paint. Right-drag to erase. Shift-drag to pan. " ..
    (localOnly and "Save reroutes this path." or "Save opens a review for blocked routes."))
  f:Show()
  f.redraw()
  return f
end
