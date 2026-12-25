-- Plan world-map rectangles before touching textures. The minimap always reads
-- the original cells, even when a crowded chunk needs a coarser display.
local _, addonTable = ...
local H = addonTable.Harvest
local P = H.MapPaint
local SIZE, BUDGET, SHADES = 32, 640, 32
P.worldBudget = BUDGET

-- Track occupied chunks only. Cell coordinates are one-based; rectangle
-- edges are zero-based so adjacent rectangles share an exact boundary.
function P.AddToChunk(area, cell)
  local x = math.floor((cell.column - 1) / SIZE) * SIZE
  local y = math.floor((cell.line - 1) / SIZE) * SIZE
  local key = y * area.columns + x
  local chunk = area.chunks[key]
  if not chunk then
    chunk = {key = key, x = x, y = y, count = 0}
    area.chunks[key] = chunk
  end
  chunk.count = chunk.count + 1
  cell.chunk = chunk
end

function P.WorldStep(overlay, area)
  local detail = H.settings().mapPaintDetail
  local target = 256
  if detail == "performance" then target = 128
  elseif detail == "detailed" then return 1
  elseif detail ~= "normal" then
    local scale = overlay.canvas:GetEffectiveScale() / WorldMapFrame:GetEffectiveScale()
    local span = math.max(overlay.width, overlay.height) * scale
    if scale >= 1.6 or span >= 1200 then return 1 end
    if span < 400 then target = 128 end
  end
  local resolution = math.max(area.columns, area.lines)
  return resolution > target * 2 and 4 or resolution > target and 2 or 1
end

-- Scratch space is shared by all chunks. Each run stores its four edges and
-- opacity in a flat array, not a new table for every rectangle on every draw.
local peaks, previous, candidates, reduced = {}, {}, {}, {}

-- Taking the maximum twice gives the same result as sampling the larger
-- block directly. Project the last plan onto the coarser grid before reusing
-- its rectangle array. No cell timestamps or fade calculations are needed.
local function Coarsen(pool, chunk, step)
  local rects = pool.rects
  for i = 1, pool.count * 5, 5 do
    local left = math.floor((rects[i] - chunk.x) / step)
    local right = math.floor((rects[i + 2] - 1 - chunk.x) / step)
    local top = math.floor((rects[i + 1] - chunk.y) / step)
    local bottom = math.floor((rects[i + 3] - 1 - chunk.y) / step)
    local alpha = rects[i + 4]
    for y = top, bottom do
      local offset = y * SIZE
      for slot = offset + left, offset + right do
        if alpha > (reduced[slot] or 0) then reduced[slot] = alpha end
      end
    end
  end
end

local function Build(pool, area, chunk, paint, step, now, coarsen)
  local rects, used = pool.rects, 0
  local left, top = chunk.x, chunk.y
  local right = math.min(left + SIZE, area.columns)
  local bottom = math.min(top + SIZE, area.lines)
  local duration, strengths = paint.duration, paint.strengths
  local shade = duration > 0 and not coarsen and strengths[P.coatLimit] / SHADES
  if coarsen then Coarsen(pool, chunk, step) end
  local slots = math.ceil((right - left) / step)
  local samples = coarsen and reduced or peaks
  local offset = 0
  wipe(previous)
  for y = top, bottom - 1, step do
    local edge = math.min(y + step, bottom)
    -- Keep the strongest sample in each display block. Averaging with empty
    -- cells would erase narrow paths and gaps between movement samples.
    if not coarsen then
      for line = y + 1, edge do
        local row = area.rows[line]
        if row then
          for column = math.max(left + 1, row.first), math.min(right, row.last) do
            local cell = row[column]
            if cell then
              local slot = math.floor((column - left - 1) / step)
              local value = duration == 0 and (strengths[P.LiveCoats(cell)] or 0) or P.FadedOpacity(cell, strengths[1], now, duration)
              if value > (peaks[slot] or 0) then peaks[slot] = value end
            end
          end
        end
      end
    end
    local start, alpha = 0, 0
    for slot = 0, slots do
      local value = samples[offset + slot] or 0
      samples[offset + slot] = nil
      if shade and value > 0 then
        value = math.max(1, math.floor(value / shade + 0.5)) * shade
      end
      if value ~= alpha then
        local x = math.min(left + slot * step, right)
        if alpha > 0 then
          local i = previous[start]
          if i and rects[i + 3] == y and rects[i + 2] == x and rects[i + 4] == alpha then
            rects[i + 3] = edge
          else
            i = used * 5 + 1
            rects[i], rects[i + 1], rects[i + 2], rects[i + 3], rects[i + 4] = start, y, x, edge, alpha
            previous[start] = i
            used = used + 1
          end
        end
        start, alpha = x, value
      end
    end
    if coarsen then offset = offset + SIZE end
  end
  pool.count, pool.step, pool.dirty = used, step, true
end

local function Busiest(a, b)
  if a.count == b.count then return a.key < b.key end
  return a.count > b.count
end

local function Reduce(paint, area, count, now)
  -- Leave headroom for movement. Even a checkerboard fits: at the coarsest
  -- level each occupied chunk needs just one rectangle (at most 16 x 16).
  local target = math.floor(BUDGET * 0.9)
  while count > target do
    wipe(candidates)
    for _, pool in pairs(paint.chunks) do
      if pool.count > 1 then candidates[#candidates + 1] = pool end
    end
    table.sort(candidates, Busiest)
    for _, pool in ipairs(candidates) do
      local old = pool.count
      Build(pool, area, pool.chunk, paint, pool.step * 2, now, true)
      count = count - old + pool.count
      P.CheckWorldBudget(paint)
      if count <= target then break end
    end
  end
  wipe(candidates)
  return count
end

function P.PlanWorld(paint, area, step, now, reset, fadeChanged)
  local count, rebuilt = 0, 0
  -- Snapshot membership before yielding. Sampling can add or evict chunks
  -- between frames, so never suspend an iterator over the live coverage grid.
  for key, pool in pairs(paint.chunks) do
    if not area.chunks[key] then pool.count, pool.dirty, pool.chunk = 0, true, nil end
  end
  for key, chunk in pairs(area.chunks) do
    local pool = paint.chunks[key]
    if not pool then
      pool = {key = key, used = 0, rects = {}, free = paint.free}
      paint.chunks[key] = pool
    end
    pool.chunk = chunk
  end
  for _, pool in pairs(paint.chunks) do
    local chunk = pool.chunk
    if chunk and (reset or fadeChanged or chunk.revision > paint.revision) then
      Build(pool, area, chunk, paint, reset and step or pool.step or step, now)
      rebuilt = rebuilt + 1
      P.CheckWorldBudget(paint)
    end
    count = count + pool.count
  end
  if count > BUDGET then count = Reduce(paint, area, count, now) end
  paint.rebuilt = rebuilt
end
