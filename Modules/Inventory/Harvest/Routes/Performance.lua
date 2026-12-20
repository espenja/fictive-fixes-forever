-- Measure only runs the player starts. A visible route is not evidence of a run.
local _, addonTable = ...
local H = addonTable.Harvest
local M, R = H.module, H.Routes
local run
local gates, dryAfter = 8, 90

-- Sample the path by distance once, rather than scanning all waypoints every tick.
-- A trail with breaks has no continuous lap to time.
local function Checkpoints(route, w, h)
  local points = route.points
  local last = #points + (route.closed and 1 or 0)
  local length = 0
  for i = 2, last do
    local a, b = points[i - 1], points[i] or points[1]
    if b.gap then return end
    local dx, dy = (b.x - a.x) * w, (b.y - a.y) * h
    length = length + math.sqrt(dx * dx + dy * dy)
  end
  if length == 0 then return end
  local checkpoints = {{x = points[1].x * w, y = points[1].y * h}}
  local step, covered = length / gates, 0
  for i = 2, last do
    local a, b = points[i - 1], points[i] or points[1]
    local dx, dy = (b.x - a.x) * w, (b.y - a.y) * h
    local leg = math.sqrt(dx * dx + dy * dy)
    while #checkpoints < gates and #checkpoints * step <= covered + leg do
      local t = (#checkpoints * step - covered) / leg
      checkpoints[#checkpoints + 1] = {x = a.x * w + dx * t, y = a.y * h + dy * t}
    end
    covered = covered + leg
  end
  local finish = points[last] or points[1]
  checkpoints[gates + 1] = {x = finish.x * w, y = finish.y * h}
  return checkpoints, math.min(40, step * 0.4) ^ 2
end

-- Check the segment between samples so fast movement cannot skip a checkpoint.
local function Lap(x, y)
  local points = run.checkpoints
  if not points then return end
  local ax, ay = run.x or x, run.y or y
  local dx, dy = x - ax, y - ay
  local squared, first = dx * dx + dy * dy, 0
  while true do
    local point = points[run.next]
    local px, py = point.x - ax, point.y - ay
    local t = squared > 0 and math.min(1, math.max(first, (px * dx + py * dy) / squared)) or 0
    local ex, ey = px - dx * t, py - dy * t
    if ex * ex + ey * ey > run.limit then return end
    local at = run.seconds - (1 - t) * run.delta
    if run.next == 1 then run.start = at end
    if run.next == #points then
      if at > run.start then
        run.laps = run.laps + 1
        run.lapSeconds = run.lapSeconds + at - run.start
      end
      run.next, run.start = run.route.closed and 2 or 1, at
      return
    end
    first, run.next = t, run.next + 1
  end
end

function R.ActiveRun()
  return run
end

function R.PauseTracking()
  if not run then return end
  run.last, run.x, run.y, run.next = nil, nil, nil, 1
end

function R.EndRunTracking(route)
  if not run or (route and run.route ~= route) then return end
  local finished = run
  run = nil
  if finished.seconds <= 0 then return end
  -- Keep totals separate from the route: copies, revisions and exports must not inherit them.
  local db, id, revision = R.db, finished.route.id, finished.revision
  db.performance = db.performance or {}
  local history = db.performance[id] or {}
  db.performance[id] = history
  local totals = history[revision]
  if not totals then
    totals = {runs = 0, seconds = 0, nodes = 0, value = 0, missing = 0, dry = 0, laps = 0, lapSeconds = 0}
    history[revision] = totals
  end
  totals.runs = totals.runs + 1
  totals.seconds = totals.seconds + finished.seconds
  totals.nodes = totals.nodes + finished.nodes
  totals.value = totals.value + finished.value
  totals.missing = totals.missing + finished.missing
  totals.dry = totals.dry + finished.dry
  totals.laps = totals.laps + finished.laps
  totals.lapSeconds = totals.lapSeconds + finished.lapSeconds
end

function R.ForgetPerformance(route)
  R.EndRunTracking(route)
  if R.db.performance then R.db.performance[route.id] = nil end
end

function R.TrackPosition(x, y, map, seconds)
  if not run then return end
  if M.log ~= run.log or run.route.trashed or (run.route.revision or 1) ~= run.revision
    or (map and map ~= run.route.map) then return R.EndRunTracking() end
  if M.paused or not x or not y or not map then return R.PauseTracking() end
  local dt = run.last and seconds - run.last or 0
  -- Use the recorder's gap limits. A teleport must not complete a lap.
  local dx, dy = 0, 0
  if run.x then dx, dy = x - run.x / run.width, y - run.y / run.height end
  if dt < 0 or dt > 6 or dx * dx + dy * dy > 0.1 ^ 2 then
    R.PauseTracking()
    dt = 0
  end
  run.last, run.delta = seconds, dt
  run.seconds = run.seconds + dt
  run.dry = run.dry + math.max(0, math.min(dt, run.seconds - run.lastNode - dryAfter))
  if run.checkpoints then
    x, y = x * run.width, y * run.height
    Lap(x, y)
    run.x, run.y = x, y
  end
end

function R.TrackPickup(entry)
  -- The recording anchors a pickup to a fresh position. Never use the previous
  -- sample for delayed loot, a missing position or a pickup before consent.
  if not run or M.log ~= run.log or M.paused or not entry.gathered or not entry.point
    or not run.last or run.last ~= entry.elapsed then return end
  if entry.node then
    run.nodes = run.nodes + 1
    run.lastNode = run.seconds
  end
  if entry.price and not entry.vendorOnly then
    run.value = run.value + entry.price * entry.count
  else
    run.missing = run.missing + 1
  end
end

function R.StartRunTracking(route)
  if not M.log or M.paused then return nil, "Start or resume a Harvest session first." end
  if M.log.routeDeleted or H.settings().recordRoute == false then return nil, "Enable route recording for this session first." end
  local x, y, map = H.PlayerPosition()
  if not x or map ~= route.map then return nil, "Your position must be available in this zone." end
  local saved
  for _, item in ipairs(R.items) do if item == route then saved = true; break end end
  if not saved or route.trashed then return nil, "Choose a saved route." end
  if run and run.route == route then return true end
  R.EndRunTracking()
  R.SetQuickChoice(map, route)
  local w, h = H.MapYards(map)
  run = {route = route, revision = route.revision or 1, log = M.log, width = w, height = h, next = 1,
    seconds = 0, nodes = 0, value = 0, missing = 0, dry = 0, lastNode = 0, laps = 0, lapSeconds = 0}
  if w then run.checkpoints, run.limit = Checkpoints(route, w, h) end
  R.TrackPosition(x, y, map, M:Seconds())
  return true
end
