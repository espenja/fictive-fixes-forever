-- Sample movement and preserve pickup anchors across gaps in a recording.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module

local function CanLocate()
  return C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition
end

local function Public(value)
  return not issecretvalue or not issecretvalue(value)
end

local function ReadPosition()
  local map = C_Map.GetBestMapForUnit("player")
  if not Public(map) or type(map) ~= "number" or map <= 0 then return end
  local position = C_Map.GetPlayerMapPosition(map, "player")
  if not Public(position) or not position then return end
  local x, y
  if position.GetXY then x, y = position:GetXY() else x, y = position.x, position.y end
  if Public(x) and Public(y) and type(x) == "number" and type(y) == "number"
      and x >= 0 and x <= 1 and y >= 0 and y <= 1 and (x > 0 or y > 0) then
    return x, y, map
  end
end

function H.PlayerPosition()
  if not CanLocate() then return end
  -- Some maps restrict position queries instead of returning an empty position.
  local ok, x, y, map = pcall(ReadPosition)
  if ok then return x, y, map end
end

local sizes = {}
function H.MapYards(map)
  local size = sizes[map]
  if size then return size.width, size.height end
  local width, height
  if C_Map and C_Map.GetMapWorldSize then width, height = C_Map.GetMapWorldSize(map) end
  if not (width and height and width > 0 and height > 0) then
    if not C_Map or not C_Map.GetWorldPosFromMapPos or not CreateVector2D then return end
    local _, p = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(0.25, 0.25))
    local _, q = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(0.75, 0.75))
    if not p or not q then return end
    -- World positions are north/west, map positions are east/south.
    local x1, y1 = p:GetXY()
    local x2, y2 = q:GetXY()
    width, height = 2 * math.abs(y2 - y1), 2 * math.abs(x2 - x1)
    if width == 0 or height == 0 then return end
  end
  sizes[map] = {width = width, height = height}
  return width, height
end

local function RecordingEnabled() return H.settings().recordRoute ~= false end
local function RouteLimit() return H.settings().routeLimit or 20 end

function H.DropRoute(log)
  if not H.Storage.Has(log, "route") then return end
  if log == M.log then
    H.StopRoute(true)
    log.routeDeleted = true
    H.Routes.EndRunTracking()
  end
  local pickups, trail = log.pickups, log.route
  log.route, log.favorite = nil, nil
  for _, entry in ipairs(pickups) do
    local p = H.Origin(entry, log) and not entry.location and trail[entry.point]
    if p then entry.location = {map = p.map, x = p.x, y = p.y} end
    entry.point = nil
  end
  log.pickups = pickups
  if log ~= M.log then H.Storage.Optimize() end
  H.RouteRemoved(log)
end

function H.TrimRoutes()
  if not M.sessions then return end
  local remaining = RouteLimit()
  if M.log and M.log.route and not M.log.favorite then remaining = remaining - 1 end
  for i = #M.sessions, 1, -1 do
    local log = M.sessions[i]
    if log ~= M.log and H.Storage.Has(log, "route") and not log.favorite then
      if remaining > 0 then remaining = remaining - 1 else H.DropRoute(log) end
    end
  end
end

local timer, recording, zone, gap, anchored
local pendingX, pendingY, pendingTime

-- Remove a middle point only if playback would reach it at the same time.
local function Straight(first, middle, x, y, t)
  local start = first.stop or first.t
  if middle.t <= start or t <= middle.t then return false end
  local fraction = (middle.t - start) / (t - start)
  local dx = middle.x - first.x - (x - first.x) * fraction
  local dy = middle.y - first.y - (y - first.y) * fraction
  return dx * dx + dy * dy < 0.00001 ^ 2
end

local function Save(x, y, map, t, pickup)
  local route = recording.route
  if not route then
    route = {}
    recording.route = route
  end
  local n = #route
  local last = route[n]
  if not gap and last and x == last.x and y == last.y then
    if t > last.t then last.stop = t end
    if pickup then anchored = true end
    return n
  end
  if not gap and not anchored and n >= 2 and not last.gap and not last.stop
      and Straight(route[n - 1], last, x, y, t) then
    last.x, last.y, last.t = x, y, t
  else
    n = n + 1
    local point = {x = x, y = y, map = map, t = t}
    if gap or not last then
      point.zone = M.zone
      if last then point.gap = true end
    end
    route[n] = point
  end
  gap, anchored, zone = false, pickup, M.zone
  if n == 1 then H.TrimRoutes() end
  return n
end

-- Keep only the latest observation between two-second samples. Save it if the
-- player turns at least 30 degrees, stops, or leaves the map.
local function Turned(last, x, y)
  local ax, ay = pendingX - last.x, pendingY - last.y
  local bx, by = x - pendingX, y - pendingY
  local dot = ax * bx + ay * by
  return dot <= 0 or dot * dot <= 0.75 * (ax * ax + ay * ay) * (bx * bx + by * by)
end

local function Flush()
  if not pendingTime then return end
  local route = recording.route
  Save(pendingX, pendingY, route[#route].map, pendingTime)
  pendingX, pendingY, pendingTime = nil, nil, nil
end

local function Break(t)
  if gap then return end
  H.ClearSighting()
  Flush()
  local route = recording.route
  local last = route[#route]
  last.ended = math.max(t, last.stop or last.t)
  gap = true
end

local function Sample(t, force, pickup)
  local route = recording.route
  local last = route and route[#route]
  local since = last and (last.stop or last.t)
  if not force and not gap and not pendingTime and last and last.stop and t - since < 2 and GetUnitSpeed then
    local speed = GetUnitSpeed("player")
    if Public(speed) and speed == 0 then return end
  end
  local x, y, map = H.PlayerPosition()
  if not x then
    H.Routes.PauseTracking()
    Break(t)
    return
  end
  H.Routes.TrackPosition(x, y, map, t)
  if last then
    t = math.max(t, since)
    local dx, dy = x - (pendingX or last.x), y - (pendingY or last.y)
    -- A large jump between observations or a stalled timer can hide a teleport.
    if gap or map ~= last.map or M.zone ~= zone or t - (pendingTime or since) > 6
        or dx * dx + dy * dy > 0.1 ^ 2 then
      Break(t)
    elseif pendingTime and Turned(last, x, y) then
      Flush()
      last = route[#route]
      since = last.stop or last.t
    end
    if not force and not gap and t - since < 2 and (x ~= last.x or y ~= last.y) then
      pendingX, pendingY, pendingTime = x, y, t
      return
    end
  end
  pendingX, pendingY, pendingTime = nil, nil, nil
  return Save(x, y, map, t, pickup)
end

local function Tick()
  if recording and recording == M.log and not M.paused then Sample(M:Seconds()) end
end

function H.StopRoute(skipPosition)
  H.ClearSighting()
  if not timer then return end
  M:CancelTimer(timer)
  local t = recording == M.log and M:Seconds() or recording.seconds
  if not skipPosition and recording == M.log and not M.paused then Sample(t, true) end
  Break(t)
  timer, recording = nil, nil
end

function H.StartRoute()
  local log = M.log
  if not log or M.paused or log.routeDeleted or not RecordingEnabled() or not CanLocate() then
    H.StopRoute(true)
    return
  end
  if recording == log then return end
  H.StopRoute(true)
  recording, gap = log, true
  Sample(M:Seconds(), true)
  timer = M:ScheduleRepeatingTimer(Tick, 0.5)
end

function H.RoutePickup(entry)
  if recording and recording == M.log and not M.paused then
    entry.point = Sample(entry.elapsed, true, true)
  end
end

M.options.args.routes.args.recordRoute = {type = "toggle", name = "Record farming routes", order = 5,
  desc = "Save your position during a session. Turning this off keeps existing routes and pickup history.",
  get = RecordingEnabled,
  set = function(_, value)
    H.settings().recordRoute = value
    if not value then H.Routes.EndRunTracking() end
    H.StartRoute()
  end}
M.options.args.routes.args.routeLimit = {type = "range", name = "Routes to keep", order = 6, min = 1, max = 100, step = 1,
  desc = "Keep the newest routes plus favorites. Lowering this limit deletes older routes, not pickups or earnings.",
  get = RouteLimit,
  set = function(_, value)
    H.settings().routeLimit = value
    H.TrimRoutes()
  end}
