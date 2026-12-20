-- Project and clip nearby saved trails using minimap zoom, shape and rotation.
local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local outdoor = {[0] = 700 / 3, 200, 500 / 3, 400 / 3, 100, 200 / 3}
local indoor = {[0] = 150, 120, 90, 60, 40, 25}
local layer, lines, shown = nil, {}, 0
local last = {}

function H.MinimapRadius()
  if C_Minimap and C_Minimap.GetViewRadius then
    local radius = C_Minimap.GetViewRadius()
    if (not issecretvalue or not issecretvalue(radius)) and radius and radius > 0 then return radius end
    return
  end
  if not Minimap then return end
  local zoom = Minimap:GetZoom()
  -- When both zoom settings match, use the player's location rather than changing the zoom to probe it.
  local inside = zoom ~= tonumber(GetCVar("minimapZoom"))
    or (zoom == tonumber(GetCVar("minimapInsideZoom")) and IsIndoors and IsIndoors())
  return (inside and indoor or outdoor)[zoom], true
end

-- Coordinates are in minimap radii from the center. Both ends can be outside a visible crossing.
local function Clip(x, y, u, v, edge, square)
  if (x < -edge and u < -edge) or (x > edge and u > edge)
    or (y < -edge and v < -edge) or (y > edge and v > edge) then return end
  local dx, dy = u - x, v - y
  if dx == 0 and dy == 0 then return end
  local first, final = 0, 1
  if square then
    if dx ~= 0 then
      local a, b = (-edge - x) / dx, (edge - x) / dx
      first, final = math.max(first, math.min(a, b)), math.min(final, math.max(a, b))
    end
    if dy ~= 0 then
      local a, b = (-edge - y) / dy, (edge - y) / dy
      first, final = math.max(first, math.min(a, b)), math.min(final, math.max(a, b))
    end
  else
    -- Intersect the segment with the circle around the player.
    local length2 = dx * dx + dy * dy
    local cross = x * dy - y * dx
    local disc = edge * edge * length2 - cross * cross
    if disc <= 0 then return end
    local center, span = -(x * dx + y * dy), math.sqrt(disc)
    first, final = math.max(0, (center - span) / length2), math.min(1, (center + span) / length2)
  end
  if first >= final then return end
  return (1 + x + first * dx) / 2, (1 + y + first * dy) / 2,
    (1 + x + final * dx) / 2, (1 + y + final * dy) / 2
end

local function Trim(count)
  for i = count + 1, shown do lines[i]:Hide() end
  shown = count
end

local function Clear()
  last.x = nil
  Trim(0)
end

-- The map controller clears this cache when the active routes or their styles change.
function R.DrawMini(routes, x, y, map)
  if not x or not Minimap or not Minimap:IsShown() then return Clear() end
  local width, height = H.MapYards(map)
  if not width then return Clear() end
  local radius = H.MinimapRadius()
  if not radius then return Clear() end
  local facing = 0
  if GetCVar("rotateMinimap") == "1" then
    facing = GetPlayerFacing()
    if (issecretvalue and issecretvalue(facing)) or not facing then return Clear() end
  end
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  local w, h = Minimap:GetWidth(), Minimap:GetHeight()
  -- Leave room for the stroke and its antialiased edge inside the mask.
  local size = math.min(w, h)
  if size <= 0 then return Clear() end
  if last.x == x and last.y == y and last.radius == radius and last.facing == facing
    and last.square == square and last.w == w and last.h == h then return true end
  last.x, last.y = x, y
  last.radius, last.facing, last.square, last.w, last.h = radius, facing, square, w, h

  if not layer then
    layer = CreateFrame("Frame", nil, Minimap)
    layer:SetAllPoints(Minimap)
  end
  local sx, sy = width / radius, height / radius
  local c, s = math.cos(facing), math.sin(facing)
  local count = 0
  for _, route in ipairs(routes) do
    local points, color = route.points, route.color
    local edge = 1 - (route.thickness + 2) / size
    local prevX, prevY
    for i = 1, #points + (route.closed and 1 or 0) do
      local point = points[i] or points[1]
      local dx, dy = (point.x - x) * sx, (point.y - y) * sy
      local px, py = dx * c - dy * s, dx * s + dy * c
      if prevX and not point.gap and edge > 0 then
        local x1, y1, x2, y2 = Clip(prevX, prevY, px, py, edge, square)
        if x1 then
          count = count + 1
          H.RouteLine(layer, lines, count, x1, y1, x2, y2,
            color[1], color[2], color[3], route.opacity, route.thickness)
        end
      end
      prevX, prevY = px, py
    end
  end
  Trim(count)
  return true
end
