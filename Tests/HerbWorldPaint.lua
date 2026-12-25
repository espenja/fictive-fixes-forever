local H, R, addon, options, overlay, move, getMini, setView, profile, nextFrame = ...
local P, frame, canvas = H.MapPaint, WorldMapFrame, overlay.canvas
local oldMap, oldScale, hidden = frame.GetMapID, canvas.GetEffectiveScale, R.db.hidden
local radius, detail = options.herbRangeRadius, options.mapPaintDetail
local oldRadius, oldMode = radius.get(), options.mapPaint.get()
local scale = 1
function frame:GetMapID() return 17 end
function canvas:GetEffectiveScale() return scale end
R.db.hidden = true
setView(false, false, 100)
move(0.2, 0.1, 0.1, 17)
options.clearMapPaint.func()
radius.set(nil, 60)
options.mapPaint.set(nil, 'always')
move(0.2, 0.25, 0.25, 17)
local paint = overlay.paint
local function at(x, y)
  local px, py = x * overlay.width, y * overlay.height
  local found
  for _, pool in pairs(paint.chunks) do
    for i = 1, pool.used do
      local t = pool[i]
      if px >= t.x and px < t.x + t.width and py >= -t.y and py < -t.y + t.height then
        assert(not found and t.shown, 'Chunks must not double-paint a pixel')
        found = t
      end
    end
  end
  return found
end
local function report()
  addon.fffharvest('paintstats')
  return addon.lastMessage
end
local function checkBudget()
  local text = report()
  local visible, allocated = text:match('(%d+) visible, (%d+) allocated')
  local expected = frame:IsShown() and paint.used or 0
  assert(tonumber(visible) == expected and tonumber(allocated) <= 640, text)
  for _, t in ipairs(paint.free) do assert(not t.shown, 'Unused textures must stay hidden') end
end
assert(report():find('Resolution: 256', 1, true))
local center = assert(at(0.251, 0.251))
assert(center.width > 3 and center.height > 3, 'Merge neighboring runs in both dimensions')
move(0.1, 0.8, 0.5, 17)
assert(not at(0.8, 0.5) and getMini().shown, 'Do not delay the minimap for the world paint throttle')
move(0.1, 0.8, 0.5, 17)
assert(at(0.8, 0.5), 'Flush the pending sample even after stopping')
local count = report():match('(%d+) stored cells')
for _, view in ipairs({{2, 512}, {0.5, 128}, {1, 256}}) do
  scale = view[1]
  move(0.1, 0.8, 0.5, 17)
  local text = report()
  assert(text:find('Resolution: ' .. view[2], 1, true) and text:match('(%d+) stored cells') == count, text)
  assert(at(0.25, 0.25) and at(0.8, 0.5) and not at(0.5, 0.5))
end
options.showMinimapPaint.set(nil, false)
options.clearMapPaint.func()
radius.set(nil, 1)
detail.set(nil, 'detailed')
frame:Hide()
-- 720 isolated, single-cell marks exceed the budget even after merging.
local function dot(i, j)
  return (12.5 + i * 6) / 512, (12.5 + j * 6) / 342
end
for i = 0, 29 do
  for j = 0, 23 do
    local x, y = dot(i, j)
    P.BreakStroke()
    P.Sample(x, y, 17)
  end
end
local x, y = dot(29, 23)
for i = 1, 9 do P.BreakStroke(); P.Sample(x, y, 17) end
assert(report():find('0 visible', 1, true))
frame:Show()
move(0.3, x, y, 17)
local text = report()
assert(text:find('Budget 640 reached: yes', 1, true) and text:find('Last coverage:') and text:find('Last world draw:'), text)
assert(text:match('planning [%.%d]+ ms, textures [%.%d]+ ms, %d+ chunks rebuilt'), text)
for i = 0, 29 do
  for j = 0, 23 do
    assert(at(dot(i, j)), 'Coarsening must keep every isolated mark')
  end
end
local _, _, _, alpha = options.mapPaintColor.get()
for _, mode in ipairs({'detailed', 'performance', 'normal', 'auto'}) do
  detail.set(nil, mode)
  checkBudget()
  assert(at(dot(0, 0)) and at(dot(15, 17)) and at(x, y), 'Keep both ends and the middle when simplifying')
  assert(math.abs(at(x, y).opacity - (1 - (1 - alpha)^8)) < 0.0001, 'Preserve the strongest eight coats')
  assert(not at(0.8, 0.5), 'Old rectangles must not survive clearing and changing detail')
end
-- Each timer read advances simulated CPU time. A map tick may overlap the
-- rebuild but must neither restart it nor consume the newly recorded stroke.
profile(0.25)
detail.set(nil, 'detailed')
local function advance()
  nextFrame()
  overlay.scripts.OnUpdate(overlay)
  checkBudget()
end
assert(overlay.scripts.OnUpdate and report():find('Rebuilding.', 1, true))
advance()
move(0.1, 0.75, 0.75, 17)
local frames = 0
while overlay.scripts.OnUpdate do
  advance()
  frames = frames + 1
  assert(frames < 300, 'The crowded plan must finish without restarting on movement')
end
assert(frames > 1 and report():find('frames, peak', 1, true))
profile(0)
move(0.3, 0.75, 0.75, 17)
assert(at(0.75, 0.75) and at(dot(0, 0)), 'Include movement recorded while planning')
profile(0.4)
detail.set(nil, 'performance')
assert(overlay.scripts.OnUpdate)
frame:Hide()
advance()
assert(not overlay.scripts.OnUpdate, 'Stop background drawing on close')
frame:Show()
move(0.3, 0.75, 0.75, 17)
assert(overlay.scripts.OnUpdate, 'Resume with fresh map geometry')
options.clearMapPaint.func()
assert(not overlay.scripts.OnUpdate and not overlay.shown and report():find('0 visible', 1, true))
profile(0)
do
  local yards = H.MapYards
  function H.MapYards() return 1000, 667 end
  local function stats()
    local msg = report()
    local cells, allocated, evicted = msg:match('(%d+) stored cells, (%d+) allocated cells total, (%d+) evictions')
    assert(cells and msg:find('Worst sample:', 1, true), msg)
    return tonumber(cells), tonumber(allocated), tonumber(evicted)
  end
  radius.set(nil, 300)
  detail.set(nil, 'normal')
  local before, _, dropped = stats()
  move(0.2, 0.5, 0.5, 17)
  local initial = stats()
  assert(initial - before < 16384 and at(0.5, 0.08) and at(0.5, 0.92) and at(0.21, 0.5) and at(0.79, 0.5),
    'Fit the whole 300-yard brush on a small map without trimming its edges')
  move(0.2, 0.505, 0.5, 17)
  local cells, _, evicted = stats()
  assert(evicted == dropped and cells - initial < 256 and math.abs(at(0.5, 0.5).opacity - alpha) < 0.001,
    'A small step adds only the exposed edge, not another full disk')
  checkBudget()
  frame:Hide()
  for _, minutes in ipairs({0, 120}) do
    options.mapPaintFade.set(nil, minutes)
    local last = minutes == 0 and 29 or 39
    for map = last - (minutes == 0 and 4 or 8), last - 1 do P.Sample(0.5, 0.5, map) end
    local full, allocated, previous = stats()
    P.Sample(0.5, 0.5, last)
    local nextCount, total, removed = stats()
    assert(full == (minutes == 0 and 32768 or 65536) and nextCount == full and removed > previous,
      'Bound cell storage across maps with or without fading')
    assert(total == allocated, 'Reuse evicted cells instead of allocating a fresh brush at capacity')
  end
  move(7201, 0.5, 0.5, 39)
  assert(stats() > 60000, 'A long pause must not free an entire timed history in one sample')
  options.mapPaintFade.set(nil, 0)
  for i = 1, 128 do P.Sample(0.5, 0.5, 39) end
  assert(stats() == 0, 'Reclaim the expired history in batches without repainting while stationary')
  H.MapYards = yards
  frame:Show()
end
options.mapPaint.set(nil, oldMode)
options.showMinimapPaint.set(nil, true)
radius.set(nil, oldRadius)
H.settings().mapPaintDetail = nil
frame.GetMapID, canvas.GetEffectiveScale, R.db.hidden = oldMap, oldScale, hidden
R.RefreshMaps()
