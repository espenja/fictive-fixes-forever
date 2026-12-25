-- Sweep the ring along the path and draw each part of the map only once.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local P = {}
H.MapPaint = P

local RESOLUTION, UNTIMED_CELL_LIMIT, COAT_LIMIT = 512, 32768, 8
P.coatLimit = COAT_LIMIT
local Now = GetTimePreciseSec and function() return GetTimePreciseSec() * 1000 end or debugprofilestop
local worldOverlay, sampleMS = nil, 0
local areas, oldest, newest, cellCount = {}, nil, nil, 0
local previousMap, previousX, previousY, previousTime, previousRadius
local defaultColor = {0.22, 0.9, 0.28, 0.22}
local MINI_CELLS = 64
local miniLayer
local roundInset, miniStrength = {}, {}
for line = 1, MINI_CELLS do
  local half = MINI_CELLS / 2
  local edge = math.abs(line - half - 0.5) + 0.5
  roundInset[line] = math.ceil(half - math.sqrt(half * half - edge * edge))
end
for i = 1, COAT_LIMIT do miniStrength[i] = 1 - 0.5^i end

local function Color() return H.settings().mapPaintColor or defaultColor end
local function FadeMinutes() return H.settings().mapPaintFade or 0 end
local function ShowMini() return H.settings().showMinimapPaint ~= false end
local function MiniOpacity() return H.settings().minimapPaintOpacity or 12 end
local function WorldOpacity() return H.settings().worldMapPaintOpacity or 100 end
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
  area.complete = false
  area.revision = area.revision + 1
  local chunk = cell.chunk
  chunk.count, chunk.revision = chunk.count - 1, area.revision
  if chunk.count == 0 then area.chunks[chunk.key] = nil end
  area.count = area.count - 1
  cellCount = cellCount - 1
end

-- Timed coats expire by age. Only paint without an expiry needs a count cap.
local function TrimUntimed()
  while cellCount > UNTIMED_CELL_LIMIT do Remove(oldest) end
end

local function Expire(now, duration)
  if duration <= 0 then return TrimUntimed() end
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
    P.AddToChunk(area, cell)
    area.count = area.count + 1
    row.count = row.count + 1
    row.first, row.last = math.min(row.first, column), math.max(row.last, column)
    cellCount = cellCount + 1
  end
  cell[#cell + 1] = now
  cell.before, cell.after = newest, nil
  if newest then newest.after = cell else oldest = cell end
  newest = cell
  area.revision = area.revision + 1
  cell.chunk.revision = area.revision
end

local function Area(map, w, h)
  local area = areas[map]
  if not area then
    local step = math.max(w, h) / RESOLUTION
    local columns, lines = math.ceil(w / step), math.ceil(h / step)
    area = {rows = {}, chunks = {}, count = 0, columns = columns, lines = lines,
      dx = w / columns, dy = h / lines, revision = 0}
    areas[map] = area
  end
  return area
end

local function Sweep(area, sx, sy, x, y, radius, now, continuing)
  local dx, dy = x - sx, y - sy
  local length2 = dx * dx + dy * dy
  local radius2 = radius * radius
  local minX, maxX = math.min(sx, x), math.max(sx, x)
  local minY, maxY = math.min(0, dy), math.max(0, dy)
  -- Expiry and eviction can punch holes in the previous brush footprint.
  local solid = continuing and area.complete
  area.complete = true
  local top = math.max(1, math.floor((math.min(sy, y) - radius) / area.dy) + 1)
  local bottom = math.min(area.lines, math.ceil((math.max(sy, y) + radius) / area.dy))
  for line = top, bottom do
    local row = area.rows[line]
    local v = (line - 0.5) * area.dy - sy
    -- Restrict each scanline to the swept disk, not its bounding box.
    local gap = math.max(0, minY - v, v - maxY)
    local span = math.sqrt(math.max(0, radius2 - gap * gap))
    local column = math.max(1, math.floor((minX - span) / area.dx) + 1)
    local right = math.min(area.columns, math.ceil((maxX + span) / area.dx))
    local skip, resume
    if solid and v * v < radius2 then
      local inner = math.sqrt(radius2 - v * v)
      -- Leave the two boundary cells to the exact distance check below.
      skip = math.max(column, math.ceil((sx - inner) / area.dx) + 1)
      resume = math.min(right, math.floor((sx + inner) / area.dx))
    end
    while column <= right do
      if column == skip and resume > column and area.complete then column = resume end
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
      column = column + 1
    end
  end
end

function P.Sample(x, y, map)
  local started, now = Now(), GetTime()
  local duration = FadeMinutes() * 60
  Expire(now, duration)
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
  if duration == 0 then TrimUntimed() end
  sampleMS = Now() - started
  previousMap, previousX, previousY, previousTime, previousRadius = map, x, y, now, radius
end

local function Trim(paint, count)
  local free = paint.free
  for i = count + 1, paint.used do
    local strip = paint[i]
    strip:Hide()
    if free then
      free[#free + 1] = strip
      paint[i] = nil
    end
  end
  paint.used = count
end

local function FadedOpacity(cell, alpha, now, duration)
  local clear = 1
  for i = 1, #cell do
    clear = clear * (1 - alpha * math.max(0, 1 - (now - cell[i]) / duration))
  end
  return 1 - clear
end
P.FadedOpacity = FadedOpacity

local function DrawRun(overlay, paint, index, color, alpha, left, top, w, h)
  local strip = paint[index]
  if not strip then
    local free = paint.free
    strip = free and table.remove(free) or overlay:CreateTexture(nil, "BACKGROUND")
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

-- Yield only at safe boundaries: a finished chunk or a small texture batch.
-- GetTimePreciseSec/debugprofilestop measures actual work within a frame.
local SLICE_MS = 1.5
function P.CheckWorldBudget(paint)
  if Now() >= paint.job.deadline then coroutine.yield() end
end

-- Release excess textures before growing any pool. This keeps allocated
-- textures within the same limit as visible ones, even across map changes.
local function Render(overlay, paint, area, color, repaint)
  local dx, dy = overlay.width / area.columns, overlay.height / area.lines
  local coarsest = paint.step
  for key, pool in pairs(paint.chunks) do
    while pool.used > pool.count do
      local n = math.min(16, pool.used - pool.count)
      Trim(pool, pool.used - n)
      paint.used = paint.used - n
      P.CheckWorldBudget(paint)
    end
    if not pool.chunk then paint.chunks[key] = nil end
  end
  for _, pool in pairs(paint.chunks) do
    coarsest = math.max(coarsest, pool.step)
    if pool.dirty or repaint then
      local rects = pool.rects
      for index = 1, pool.count do
        local i = index * 5 - 4
        local x, y = rects[i], rects[i + 1]
        DrawRun(overlay, pool, index, color, rects[i + 4] * paint.opacity, x * dx, y * dy,
          (rects[i + 2] - x) * dx, (rects[i + 3] - y) * dy)
        if index > pool.used then
          pool.used = index
          paint.used = paint.used + 1
        end
        if index % 8 == 0 then P.CheckWorldBudget(paint) end
      end
      pool.dirty = false
      P.CheckWorldBudget(paint)
    end
  end
  paint.coarsest = coarsest
end

local function Cancel(overlay)
  local paint = overlay.paint
  if not paint or not paint.job then return end
  overlay:SetScript("OnUpdate", nil)
  paint.job, paint.revision = nil, -1
  paint.step = nil -- Replan any partially updated chunks on the next draw.
end
P.CancelWorld = Cancel

local function Rebuild(overlay, paint, job)
  P.PlanWorld(paint, job.area, job.step, job.now, job.reset, paint.fade ~= job.fade)
  job.planMS = job.total + Now() - job.started
  Render(overlay, paint, job.area, job.color, job.repaint)
end

local function Advance(overlay)
  local paint = overlay.paint
  local job = paint.job
  if not WorldMapFrame:IsShown() or WorldMapFrame:GetMapID() ~= job.map or InCombatLockdown() then
    return Cancel(overlay)
  end
  local now = GetTime()
  if job.frame == now then return end
  job.frame, job.started = now, Now()
  job.deadline = job.started + SLICE_MS
  local ok, message = coroutine.resume(job.thread, overlay, paint, job)
  if not ok then Cancel(overlay); error(message) end
  local elapsed = Now() - job.started
  job.total, job.slices = job.total + elapsed, job.slices + 1
  job.peak = math.max(job.peak, elapsed)
  if coroutine.status(job.thread) ~= "dead" then
    if job.slices == 1 then overlay:SetScript("OnUpdate", Advance) end
    return
  end
  if job.slices > 1 then overlay:SetScript("OnUpdate", nil) end
  paint.job = nil
  if job.reset or paint.coarsest == job.step then paint.limitedAt = nil end
  if paint.coarsest > job.step then paint.limitedAt = math.max(paint.limitedAt or 0, job.area.count) end
  -- Commit the starting revision, not the live one: movement during this
  -- rebuild must be picked up by the next regular map tick.
  paint.area, paint.revision, paint.color = job.area, job.revision, job.color
  paint.fade, paint.width, paint.height = job.fade, job.width, job.height
  paint.nextDraw = job.now + 0.2
  paint.planMS, paint.renderMS = job.planMS, job.total - job.planMS
  paint.drawTime, paint.slices, paint.peak, paint.rebuiltLast = now, job.slices, job.peak, paint.rebuilt
end

function P.Draw(overlay, enabled)
  local paint = overlay.paint
  local area = enabled and areas[overlay.map]
  local color = area and Color()
  local opacity = area and WorldOpacity() / 100
  if not area or color[4] == 0 or opacity == 0 then
    Cancel(overlay)
    if paint then
      for _, pool in pairs(paint.chunks) do Trim(pool, 0) end
      wipe(paint.chunks)
      paint.area, paint.used = nil, 0
    end
    return false
  end
  if not paint then
    paint = {chunks = {}, free = {}, strengths = {}, used = 0}
    overlay.paint, worldOverlay = paint, overlay
  end
  local duration, now = FadeMinutes() * 60, GetTime()
  local step = P.WorldStep(overlay)
  local fade = duration > 0 and math.floor(now * 2)
  local job = paint.job
  if job then
    if job.area == area and job.color == color and job.duration == duration and job.step == step and paint.opacity == opacity
        and job.width == overlay.width and job.height == overlay.height then return true end
    Cancel(overlay)
  end
  if paint.area and paint.area ~= area then
    for _, pool in pairs(paint.chunks) do Trim(pool, 0) end
    wipe(paint.chunks)
    paint.area, paint.used = nil, 0
  end
  local repaint = paint.width ~= overlay.width or paint.height ~= overlay.height or paint.opacity ~= opacity
  local reset = paint.area ~= area or paint.color ~= color or paint.duration ~= duration or paint.step ~= step
  if not reset and not repaint then
    if paint.revision == area.revision and paint.fade == fade then return paint.used > 0 end
    -- The shared 10 Hz timer still samples every movement and updates guidance.
    if now + 0.0001 < paint.nextDraw then return paint.used > 0 end
    if paint.limitedAt and area.count < paint.limitedAt / 2 then reset = true end
  end
  Expire(now, duration)
  if reset then
    paint.strengths[1] = color[4]
    for i = 2, COAT_LIMIT do paint.strengths[i] = 1 - (1 - color[4])^i end
  end
  paint.duration, paint.step, paint.opacity = duration, step, opacity
  paint.area = area
  paint.job = {thread = coroutine.create(Rebuild), area = area, revision = area.revision,
    now = now, map = overlay.map, color = color, step = step, duration = duration, fade = fade,
    width = overlay.width, height = overlay.height, reset = reset, repaint = repaint,
    total = 0, slices = 0, peak = 0}
  Advance(overlay)
  return paint.job ~= nil or paint.used > 0
end

function P.PrintStats()
  local paint = worldOverlay and worldOverlay.paint
  local visible = paint and paint.area and worldOverlay:IsShown() and WorldMapFrame:IsShown()
  local allocated = paint and paint.used + #paint.free or 0
  local detail, budget = "hidden", "no"
  if visible and paint.step then
    detail = tostring(math.floor(RESOLUTION / paint.step))
    if paint.coarsest and paint.coarsest > paint.step then
      detail = detail .. " (down to " .. math.floor(RESOLUTION / paint.coarsest) .. ")"
      budget = "yes, reduced detail"
    elseif paint.used == P.worldBudget then budget = "yes" end
  end
  local timing = "Last world draw: none."
  if paint and paint.drawTime then
    timing = ("Last world draw: %.3f ms (%.1fs ago; planning %.3f ms, textures %.3f ms, %d chunks rebuilt). " ..
      "%d frames, peak %.3f ms."):format(paint.planMS + paint.renderMS, GetTime() - paint.drawTime,
        paint.planMS, paint.renderMS, paint.rebuiltLast, paint.slices, paint.peak)
  end
  if paint and paint.job then
    timing = timing .. " Rebuilding."
  end
  addonTable.Addon:Print(("Harvest paint: %d stored cells. World: %d visible, %d allocated textures. " ..
    "Resolution: %s. Budget %d reached: %s. Last coverage: %.3f ms. %s")
    :format(cellCount, visible and paint.used or 0, allocated, detail, P.worldBudget, budget, sampleMS, timing))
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
  -- North-up maps use the same source columns on every line.
  local columns
  if facing == 0 then
    columns = paint.columns or {}
    paint.columns = columns
    for column = 1, size do
      columns[column] = math.floor(centerX + (column - half - 0.5) * colStep) + 1
    end
  end
  for line = 1, size do
    local inset = square and 0 or roundInset[line]
    local first, last, v = 1 + inset, size - inset, line - half - 0.5
    -- Undo the same rotation the minimap uses for route points.
    local originX, originY = centerX + v * s / area.dx, centerY + v * c / area.dy
    local sourceRow = columns and area.rows[math.floor(originY) + 1]
    if columns and not sourceRow then last = first - 1 end
    local start, alpha, previous = first, 0, nil
    for column = first, last + 1 do
      local cell
      if column <= last then
        if sourceRow then
          cell = sourceRow[columns[column]]
        else
          local u = column - half - 0.5
          local row = area.rows[math.floor(originY + u * rowStep) + 1]
          cell = row and row[math.floor(originX + u * colStep) + 1]
        end
      end
      if cell ~= previous then
        local nextAlpha = 0
        if cell then
          local strength = duration == 0 and miniStrength[#cell]
            or math.floor(FadedOpacity(cell, 0.5, now, duration) * 255 + 0.5) / 255
          nextAlpha = strength * limit
        end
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
options.mapPaintDetail = {
  type = "select", name = "World map paint detail", order = 4.655, width = "full",
  values = {auto = "Automatic", performance = "Performance (128)", normal = "Normal (256)", detailed = "Detailed (512)"},
  sorting = {"auto", "performance", "normal", "detailed"},
  desc = "Automatic follows map size and zoom. Crowded areas may use less detail. This does not change the minimap or stored coverage.",
  get = function() return H.settings().mapPaintDetail or "auto" end,
  set = function(_, value)
    H.settings().mapPaintDetail = value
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
  desc = "Each coat fades over the selected time. Longer times use more memory. Zero stops fading and keeps only the newest 32,768 cells.",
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
options.worldMapPaintOpacity = {
  type = "range", name = "World map paint opacity (%)", order = 4.688, min = 0, max = 100, step = 1,
  desc = "Dim the entire world map trail, including overlaps. 100% keeps the original colors. 0% hides paint without stopping recording.",
  get = WorldOpacity,
  set = function(_, value)
    H.settings().worldMapPaintOpacity = value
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
