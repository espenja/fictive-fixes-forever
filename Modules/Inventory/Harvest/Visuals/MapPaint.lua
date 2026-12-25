-- Sweep the ring along the path and draw each part of the map only once.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local P = {}
H.MapPaint = P

local RESOLUTION, CELL_LIMIT, COAT_LIMIT = 512, 32768, 8
local areas, oldest, newest, cellCount = {}, nil, nil, 0
local previousMap, previousX, previousY, previousTime, previousRadius
local defaultColor = {0.22, 0.9, 0.28, 0.22}
local MINI_CELLS = 64
local miniLayer

local function Color() return H.settings().mapPaintColor or defaultColor end
local function FadeMinutes() return H.settings().mapPaintFade or 0 end
local function ShowMini() return H.settings().showMinimapPaint ~= false end
local function MiniOpacity() return H.settings().minimapPaintOpacity or 12 end
function P.Enabled() return H.RangeVisible("mapPaint") end
function P.BreakStroke() previousMap = nil end

local function Unlink(cell)
  local before, after = cell.before, cell.after
  if before then before.after = after else oldest = after end
  if after then after.before = before else newest = before end
end

local function Remove(cell)
  Unlink(cell)
  local row, area = cell.row, cell.area
  row[cell.column] = nil
  row.count = row.count - 1
  if row.count == 0 then area.rows[cell.line] = nil end
  area.revision = area.revision + 1
  cellCount = cellCount - 1
end

local function Expire(now, duration)
  if duration <= 0 then return end
  local cutoff = now - duration
  while oldest and oldest[#oldest] <= cutoff do Remove(oldest) end
end

local function DropOldCoats(cell, cutoff)
  local count, kept = #cell, 0
  for i = 1, count do
    if cell[i] > cutoff then
      kept = kept + 1
      cell[kept] = cell[i]
    end
  end
  for i = kept + 1, count do cell[i] = nil end
end

local function Coat(area, row, column, line, cell, now)
  if cell then
    Unlink(cell)
    if #cell == COAT_LIMIT then
      for i = 1, COAT_LIMIT - 1 do cell[i] = cell[i + 1] end
      cell[COAT_LIMIT] = nil
    end
  else
    cell = {area = area, row = row, column = column, line = line}
    row[column] = cell
    row.count = row.count + 1
    row.first, row.last = math.min(row.first, column), math.max(row.last, column)
    cellCount = cellCount + 1
  end
  cell[#cell + 1] = now
  cell.before, cell.after = newest, nil
  if newest then newest.after = cell else oldest = cell end
  newest = cell
  area.revision = area.revision + 1
  if cellCount > CELL_LIMIT then Remove(oldest) end
end

local function Area(map, w, h)
  local area = areas[map]
  if not area then
    local step = math.max(w, h) / RESOLUTION
    local columns, lines = math.ceil(w / step), math.ceil(h / step)
    area = {rows = {}, columns = columns, lines = lines, dx = w / columns, dy = h / lines, revision = 0}
    areas[map] = area
  end
  return area
end

local function Sweep(area, sx, sy, x, y, radius, now, continuing)
  local dx, dy = x - sx, y - sy
  local length2 = dx * dx + dy * dy
  local radius2 = radius * radius
  local left = math.max(1, math.floor((math.min(sx, x) - radius) / area.dx) + 1)
  local right = math.min(area.columns, math.ceil((math.max(sx, x) + radius) / area.dx))
  local top = math.max(1, math.floor((math.min(sy, y) - radius) / area.dy) + 1)
  local bottom = math.min(area.lines, math.ceil((math.max(sy, y) + radius) / area.dy))
  for line = top, bottom do
    local row = area.rows[line]
    local v = (line - 0.5) * area.dy - sy
    for column = left, right do
      local cell = row and row[column]
      local u = (column - 0.5) * area.dx - sx
      -- A cell still inside the starting ring is part of the same coat.
      if not (continuing and cell and u * u + v * v <= radius2) then
        local t = length2 > 0 and math.max(0, math.min(1, (u * dx + v * dy) / length2)) or 0
        local a, b = u - t * dx, v - t * dy
        if a * a + b * b <= radius2 then
          if not row then
            row = {count = 0, first = column, last = column}
            area.rows[line] = row
          end
          Coat(area, row, column, line, cell, now)
        end
      end
    end
  end
end

function P.Sample(x, y, map)
  local now = GetTime()
  Expire(now, FadeMinutes() * 60)
  if not x then return P.BreakStroke() end
  if previousMap == map and x == previousX and y == previousY then
    previousTime = now
    return
  end
  local w, h = H.MapYards(map)
  if not w then return P.BreakStroke() end
  local radius = H.HerbRangeRadius()
  local area = Area(map, w, h)
  -- A brush smaller than a map cell still needs to leave a connected line.
  local coverage = math.max(radius, math.sqrt(area.dx * area.dx + area.dy * area.dy) / 2)
  local px, py = x * w, y * h
  local sx, sy, continuing = px, py, false
  if previousMap == map and previousRadius == radius then
    local elapsed = now - previousTime
    local dx, dy = (x - previousX) * w, (y - previousY) * h
    if elapsed <= 0.75 and dx * dx + dy * dy <= (5 + 200 * elapsed)^2 then
      sx, sy, continuing = previousX * w, previousY * h, true
    end
  end
  Sweep(area, sx, sy, px, py, coverage, now, continuing)
  previousMap, previousX, previousY, previousTime, previousRadius = map, x, y, now, radius
end

local function Trim(paint, count)
  for i = count + 1, paint.used do paint[i]:Hide() end
  paint.used = count
end

local function Opacity(cell, alpha, now, duration)
  if not cell then return 0 end
  if duration <= 0 then return 1 - (1 - alpha)^#cell end
  local clear = 1
  for i = 1, #cell do
    clear = clear * (1 - alpha * math.max(0, 1 - (now - cell[i]) / duration))
  end
  -- Round to a display alpha so adjacent cells can share a texture.
  return math.floor((1 - clear) * 255 + 0.5) / 255
end

local function DrawRun(overlay, paint, index, color, alpha, left, top, w, h)
  local strip = paint[index]
  if not strip then
    strip = overlay:CreateTexture(nil, "BACKGROUND")
    paint[index] = strip
  end
  if strip.left ~= left or strip.top ~= top or strip.w ~= w or strip.h ~= h then
    strip:SetPoint("TOPLEFT", overlay, "TOPLEFT", left, -top)
    strip:SetSize(w, h)
    strip.left, strip.top, strip.w, strip.h = left, top, w, h
  end
  if strip.color ~= color or strip.strength ~= alpha then
    strip:SetColorTexture(color[1], color[2], color[3], alpha)
    strip.color, strip.strength = color, alpha
  end
  if index > paint.used then strip:Show() end
end

function P.Draw(overlay, enabled)
  local paint = overlay.paint
  local area = enabled and areas[overlay.map]
  if not area then
    if paint then Trim(paint, 0); paint.area = nil end
    return false
  end
  local duration, now = FadeMinutes() * 60, GetTime()
  Expire(now, duration)
  if not paint then paint = {used = 0}; overlay.paint = paint end
  local color = Color()
  local step = duration > 0 and math.floor(now * 2)
  local width, height = overlay.width, overlay.height
  if paint.area == area and paint.revision == area.revision and paint.color == color
      and paint.duration == duration and paint.step == step and paint.width == width and paint.height == height then
    return paint.used > 0
  end
  local used, dx, dy = 0, width / area.columns, height / area.lines
  if color[4] > 0 then
    for line = 1, area.lines do
      local row = area.rows[line]
      if row then
        local start, alpha = row.first, 0
        for column = row.first, row.last + 1 do
          local nextAlpha = Opacity(row[column], color[4], now, duration)
          if nextAlpha ~= alpha then
            if alpha > 0 then
              used = used + 1
              DrawRun(overlay, paint, used, color, alpha, (start - 1) * dx, (line - 1) * dy, (column - start) * dx, dy)
            end
            start, alpha = column, nextAlpha
          end
        end
      end
    end
  end
  Trim(paint, used)
  paint.area, paint.revision, paint.color = area, area.revision, color
  paint.duration, paint.step, paint.width, paint.height = duration, step, width, height
  return used > 0
end

function P.HideMini()
  if miniLayer then miniLayer:Hide() end
end

-- Sample the shared paint grid in screen space. The rectangles stay inside
-- the minimap mask even when the map rotates and use no extra timers.
function P.DrawMini(x, y, map)
  local area = x and areas[map]
  if not area or not next(area.rows) or not Minimap or not Minimap:IsShown() or not ShowMini() then
    return P.HideMini()
  end
  local limit = MiniOpacity() / 100
  if limit == 0 then return P.HideMini() end
  local radius, facing = H.MinimapRadius(), H.MinimapRotation()
  local width, height = Minimap:GetWidth(), Minimap:GetHeight()
  if not radius or not facing or width <= 0 or height <= 0 then return P.HideMini() end
  if not miniLayer then
    miniLayer = CreateFrame("Frame", nil, Minimap)
    miniLayer:SetAllPoints(Minimap)
    miniLayer:EnableMouse(false)
    miniLayer.paint = {used = 0}
  end
  local paint = miniLayer.paint
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  local color, duration, now = Color(), FadeMinutes() * 60, GetTime()
  local step = duration > 0 and math.floor(now * 2)
  if paint.area == area and paint.revision == area.revision and paint.color == color
      and paint.duration == duration and paint.step == step and paint.limit == limit
      and paint.x == x and paint.y == y and paint.radius == radius and paint.facing == facing
      and paint.width == width and paint.height == height and paint.square == square then
    miniLayer:SetShown(paint.used > 0)
    return
  end

  local used, size, half = 0, MINI_CELLS, MINI_CELLS / 2
  local w, h = width / size, height / size
  local scale = radius / half
  local c, s = math.cos(facing) * scale, math.sin(facing) * scale
  local colStep, rowStep = c / area.dx, -s / area.dy
  local centerX, centerY = x * area.columns, y * area.lines
  for line = 1, size do
    local first, last, v = 1, size, line - half - 0.5
    if not square then
      local edge = math.abs(v) + 0.5
      local span = math.sqrt(half * half - edge * edge)
      first, last = math.ceil(half - span) + 1, math.floor(half + span)
    end
    -- Undo the same rotation the minimap uses for route points.
    local originX, originY = centerX + v * s / area.dx, centerY + v * c / area.dy
    local start, alpha, previous = first, 0, nil
    for column = first, last + 1 do
      local cell
      if column <= last then
        local u = column - half - 0.5
        local row = area.rows[math.floor(originY + u * rowStep) + 1]
        cell = row and row[math.floor(originX + u * colStep) + 1]
      end
      if cell ~= previous then
        local nextAlpha = Opacity(cell, 0.5, now, duration) * limit
        if alpha ~= nextAlpha then
          if alpha > 0 then
            used = used + 1
            DrawRun(miniLayer, paint, used, color, alpha, (start - 1) * w, (line - 1) * h, (column - start) * w, h)
          end
          start, alpha = column, nextAlpha
        end
        previous = cell
      end
    end
  end
  Trim(paint, used)
  paint.area, paint.revision, paint.color = area, area.revision, color
  paint.duration, paint.step, paint.limit = duration, step, limit
  paint.x, paint.y, paint.radius, paint.facing = x, y, radius, facing
  paint.width, paint.height, paint.square = width, height, square
  miniLayer:SetShown(used > 0)
end

local function Refresh()
  if H.module:IsEnabled() then R.RefreshMaps() end
end

local function ClearArea()
  local x, y, map = H.PlayerPosition()
  map = map or R.PlayerMapID()
  if not map then return end
  local area = areas[map]
  if area then
    for _, row in pairs(area.rows) do
      for column = row.first, row.last do
        local cell = row[column]
        if cell then Remove(cell) end
      end
    end
    areas[map] = nil
  end
  P.BreakStroke()
  if x and P.Enabled() then
    previousMap, previousX, previousY, previousTime = map, x, y, GetTime()
    previousRadius = H.HerbRangeRadius()
  end
  Refresh()
end

local options = H.module.options.args.rings.args
options.mapPaint = {
  type = "select", name = "Paint explored areas", order = 4.65, width = "full",
  values = {off = "Off", farming = "In session", always = "Always"}, sorting = {"off", "farming", "always"},
  desc = "Use the Harvest ring as a brush. In session hides paint and stops adding it when the session is paused or stopped.",
  get = function() return H.MapVisibilityMode("mapPaint") end,
  set = function(_, mode)
    H.settings().mapPaint = mode
    Refresh()
  end,
}
options.mapPaintColor = {
  type = "color", name = "Paint color", order = 4.66, hasAlpha = true,
  desc = "Set the paint color on both maps. The color picker's opacity applies only to the world map.",
  get = function() return unpack(Color()) end,
  set = function(_, r, g, b, a)
    H.settings().mapPaintColor = {r, g, b, a}
    Refresh()
  end,
}
options.mapPaintFade = {
  type = "range", name = "Paint fade (minutes, 0 = off)", order = 4.67, min = 0, max = 120, step = 1,
  desc = "Fade each coat to invisible over this many minutes. Zero turns fading off.",
  get = FadeMinutes,
  set = function(_, value)
    local now, oldDuration = GetTime(), FadeMinutes() * 60
    Expire(now, oldDuration)
    if oldDuration > 0 then
      local cell = oldest
      while cell do
        DropOldCoats(cell, now - oldDuration)
        cell = cell.after
      end
    end
    H.settings().mapPaintFade = value
    Expire(now, value * 60)
    Refresh()
  end,
}
options.showMinimapPaint = {
  type = "toggle", name = "Show paint on minimap", order = 4.685, width = "full",
  desc = "Show the same paint as the world map. Turn off to hide it only on the minimap.",
  get = ShowMini,
  set = function(_, value)
    H.settings().showMinimapPaint = value
    Refresh()
  end,
}
options.minimapPaintOpacity = {
  type = "range", name = "Minimap paint opacity limit (%)", order = 4.69, min = 0, max = 50, step = 1,
  desc = "Cap the opacity of overlapping paint so gathering nodes stay visible. A single pass uses half this value. Default: 12%.",
  get = MiniOpacity,
  set = function(_, value)
    H.settings().minimapPaintOpacity = value
    Refresh()
  end,
}
options.clearMapPaint = {
  type = "execute", name = "Clear paint in current area", order = 4.68,
  desc = "Remove paint from the map your character is on. Keep paint on other maps.",
  func = ClearArea,
}
