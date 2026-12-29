-- The minimap edits the same grid as Zone blocks. Only capture clicks while armed.
local _, addonTable = ...
local H = addonTable.Harvest
local R, UI = H.Routes, H.UI
local W, HEIGHT = R.gridWidth, R.gridHeight
local panel
local SEGMENTS = 32

local function Enable(_, enabled)
  H.settings().drawingTools = enabled
  R.RefreshMaps()
  local menu = H.module.panel and H.module.panel.quickSettings
  if menu and menu:IsShown() then menu.refresh() end
end

H.module.options.args.rings.args.drawingTools = {
  type = "toggle", name = "Quick drawing tools", order = 4.73,
  desc = "Show the zone block brush and eraser below the minimap. Select the same tool again to stop drawing.",
  get = function() return H.settings().drawingTools == true end, set = Enable,
}

local function Cancel()
  panel:SetScript("OnUpdate", nil)
  panel.cells, panel.id, panel.x, panel.y = nil, nil, nil, nil
  panel.lastX = nil
end

local function Select(tool)
  Cancel()
  if panel.tool == tool then tool = nil end
  panel.tool = tool
  panel.brush.active:SetShown(tool == "brush")
  panel.eraser.active:SetShown(tool == "eraser")
  panel.canvas:EnableMouse(tool ~= nil)
end

local function Stroke()
  local f = panel
  if InCombatLockdown() or R.BlockEditorOpen() then return Cancel() end
  local x, y, map, px, py = H.MinimapCursor(Minimap)
  if not x then f.x, f.y = nil, nil; return end
  if map ~= f.id then return Cancel() end
  if R.BlockStroke(f, x, y) then
    f.lastX = nil
    R.DrawMiniBlocks(px, py, map)
  end
end

local function HidePreview(f)
  for i = 1, f.previewUsed do f.previewLines[i]:Hide() end
  f.previewUsed = 0
end

local function Preview(f)
  if not f.tool or InCombatLockdown() or R.BlockEditorOpen() then
    return HidePreview(f)
  end
  local x, y, map = H.MinimapCursor(Minimap)
  if not x or f.id and f.id ~= map then return HidePreview(f) end
  local radius, facing = H.MinimapRadius(), H.MinimapRotation()
  local w, h = H.MapYards(map)
  if not radius or not facing or not w then return HidePreview(f) end
  local sx, sy = (f.radius + 0.5) / W * radius / w, (f.radius + 0.5) / HEIGHT * radius / h
  local c, s = math.cos(facing), math.sin(facing)
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  local size = math.min(Minimap:GetWidth(), Minimap:GetHeight())
  local count = 0
  for i = 0, SEGMENTS - 1 do
    local a, b = i * 2 * math.pi / SEGMENTS, (i + 1) * 2 * math.pi / SEGMENTS
    local ax, ay, bx, by = math.cos(a) * sx, math.sin(a) * sy, math.cos(b) * sx, math.sin(b) * sy
    local x1, y1, x2, y2 = H.ClipMinimapLine(ax*c-ay*s, ax*s+ay*c, bx*c-by*s, bx*s+by*c,
      1 - 2 / size, square)
    if x1 then
      count = count + 1
      H.RouteLine(f.canvas, f.previewLines, count, x1, y1, x2, y2,
        f.tool == "brush" and 0.2 or 1, f.tool == "brush" and 1 or 0.3, 0.15, 0.95, 1)
    end
  end
  for i = count + 1, f.previewUsed do f.previewLines[i]:Hide() end
  f.previewUsed = count
end

local function Start(_, button)
  if button ~= "LeftButton" or not panel.tool or InCombatLockdown() or R.BlockEditorOpen() then return end
  local x, y, map, px, py = H.MinimapCursor(Minimap)
  if not x then return end
  local f = panel
  f.id, f.cells, f.ink = map, {}, f.tool == "brush" or nil
  local saved = R.ZoneBlocks(map)
  if saved then for key in pairs(saved) do f.cells[key] = true end end
  R.BlockStroke(f, x, y)
  f:SetScript("OnUpdate", Stroke)
  R.DrawMiniBlocks(px, py, map)
end

local function Finish(_, button)
  if not panel.cells or button ~= "LeftButton" then return end
  Stroke()
  local map, cells = panel.id, panel.cells
  Cancel()
  if not map then return end
  if panel.tool and panel.canvas:IsMouseOver() then panel:SetScript("OnUpdate", Preview) end
  local _, _, current = H.PlayerPosition()
  if current ~= map then return end
  local saved = R.ZoneBlocks(map)
  if saved and H.Storage.Equal(saved, cells) or not saved and not next(cells) then return end
  local _, _, reviews = R.SaveBlocks(map, nil, false, cells)
  R.ShowBlockReviews(reviews)
end

local function Create()
  local f = CreateFrame("Frame", nil, Minimap)
  panel, R.miniBlocks = f, f
  f:SetSize(124, 46)
  f:SetScale(math.min(1, UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()))
  f:SetFrameStrata("MEDIUM")
  UI.Window(f)
  f.canvas = CreateFrame("Frame", nil, Minimap)
  f.canvas:SetAllPoints(Minimap)
  f.canvas:SetFrameLevel(Minimap:GetFrameLevel() + 2)
  f.canvas:SetScript("OnMouseDown", Start)
  f.canvas:SetScript("OnMouseUp", Finish)
  f.canvas:SetScript("OnEnter", function()
    if f.tool then f:SetScript("OnUpdate", Preview) end
  end)
  f.canvas:SetScript("OnLeave", function() HidePreview(f); if not f.cells then f:SetScript("OnUpdate", nil) end end)
  f.lines, f.previewLines, f.used, f.previewUsed, f.brushIndex = {}, {}, 0, 0, 1
  f:SetFrameLevel(Minimap:GetFrameLevel() + 5)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f.handle = CreateFrame("Button", nil, f)
  f.handle:SetPoint("TOPLEFT", 29, -24)
  f.handle:SetSize(66, 18)
  UI.Highlight(f.handle)
  f.handle:RegisterForDrag("LeftButton")
  f.handle:SetScript("OnDragStart", function() if not InCombatLockdown() then f:StartMoving() end end)
  f.handle:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    local point, relative, relativePoint, x, y = f:GetPoint()
    if relative == Minimap then H.settings().miniBlocksPosition = {point, relativePoint, x, y} end
  end)
  local position = H.settings().miniBlocksPosition
  if position then f:SetPoint(position[1], Minimap, position[2], position[3], position[4])
  else f:SetPoint("TOP", Minimap, "BOTTOM", 0, -5) end
  local function Button(text, x, y, width, click)
    local button = UI.Button(f, text, x, width, click, y)
    button:SetHeight(18)
    return button
  end
  local function Tool(text, x, key, red, green)
    local button = Button(text, x, -4, 47, function() Select(key) end)
    local active = button:CreateTexture(nil, "ARTWORK")
    active:SetPoint("BOTTOMLEFT", 1, 1)
    active:SetPoint("BOTTOMRIGHT", -1, 1)
    active:SetHeight(2)
    active:SetColorTexture(red, green, 0.2, 1)
    button.active = active
    return button
  end
  f.brush = Tool("Brush", -73, "brush", 0.2, 1)
  f.eraser = Tool("Eraser", -24, "eraser", 1, 0.3)
  f.close = Button("x", -4, -4, 18, function() Enable(nil, false) end)
  f.size = H.Label(f.handle, "GameFontNormalSmall", "CENTER", 0, 0)
  local function Size(delta)
    R.BlockBrushSize(f, delta, "Size ")
  end
  f.less = Button("-", -97, -24, 23, function() Size(-1) end)
  f.more = Button("+", -4, -24, 23, function() Size(1) end)
  Size(0)
  Select(nil)
  f:SetScript("OnHide", function() Select(nil); HidePreview(f) end)
end

function R.HideMiniBlocks()
  if panel then panel:Hide(); panel.canvas:Hide() end
end

-- Clip thin strips of each visible row to the minimap, including when it rotates.
local function DrawCells(f, cells, x, y, w, h, radius, facing, square, size)
  local c, s = math.cos(facing), math.sin(facing)
  local sx, sy = w / radius, h / radius
  local reach = square and 1.415 or 1
  local left = math.max(0, math.floor((x - reach / sx) * W))
  local right = math.min(W - 1, math.floor((x + reach / sx) * W))
  local top = math.max(0, math.floor((y - reach / sy) * HEIGHT))
  local bottom = math.min(HEIGHT - 1, math.floor((y + reach / sy) * HEIGHT))
  local strips = math.max(1, math.ceil(sy * size / (HEIGHT * 6)))
  local thick = sy * size / (2 * HEIGHT * strips)
  local count = 0
  for row = top, bottom do
    local col = left
    while col <= right do
      if cells[row * W + col + 1] then
        local a = (col / W - x) * sx
        repeat col = col + 1 until col > right or not cells[row * W + col + 1]
        local b = (col / W - x) * sx
        for i = 1, strips do
          local d = ((row + (i - 0.5) / strips) / HEIGHT - y) * sy
          local x1, y1, x2, y2 = H.ClipMinimapLine(a*c-d*s, a*s+d*c, b*c-d*s, b*s+d*c, 1-(thick+1)/size, square)
          if x1 then
            count = count + 1
            H.RouteLine(f.canvas, f.lines, count, x1, y1, x2, y2, 1, 0.1, 0.05, 0.5, thick)
          end
        end
      else col = col + 1 end
    end
  end
  return count
end

function R.DrawMiniBlocks(x, y, map)
  if not x or not Minimap:IsShown() then return R.HideMiniBlocks() end
  local w, h = H.MapYards(map)
  local radius, facing = H.MinimapRadius(), H.MinimapRotation()
  local size = math.min(Minimap:GetWidth(), Minimap:GetHeight())
  if not w or not radius or not facing or size <= 0 then return R.HideMiniBlocks() end
  if not panel then Create() end
  local f = panel
  if f.id and f.id ~= map then Cancel() end
  f:Show()
  f.canvas:Show()
  Preview(f)
  local cells = f.cells or R.ZoneBlocks(map)
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  if f.lastX == x and f.lastY == y and f.lastMap == map and f.lastCells == cells and f.radiusYards == radius
      and f.facing == facing and f.square == square and f.lastSize == size then return end
  f.lastX, f.lastY, f.lastMap, f.lastCells = x, y, map, cells
  f.radiusYards, f.facing, f.square, f.lastSize = radius, facing, square, size
  local count = cells and DrawCells(f, cells, x, y, w, h, radius, facing, square, size) or 0
  for i = count + 1, f.used do f.lines[i]:Hide() end
  f.used = count
end
