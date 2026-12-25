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

function H.MinimapRotation()
  if GetCVar("rotateMinimap") ~= "1" then return 0 end
  local facing = GetPlayerFacing()
  if not issecretvalue or not issecretvalue(facing) then return facing end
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
H.ClipMinimapLine = Clip

-- The player stays centered even on a rotating minimap. Turning only moves the
-- heading line; the ring doesn't need a route timer or an active session.
local DEFAULT_RADIUS, SEGMENTS = 185, 96
local ring

local function Radius()
  return H.settings().herbRangeRadius or DEFAULT_RADIUS
end
H.HerbRangeRadius = Radius

local function Color()
  local settings = H.settings()
  if settings.customHerbRangeColor and settings.herbRangeColor then return settings.herbRangeColor end
  return H.Theme().accent
end

local function Transparency()
  return H.settings().herbRangeTransparency or 15
end

local function WorldTransparency()
  local settings = H.settings()
  return settings.worldHerbRangeTransparency or settings.herbRangeTransparency or 15
end

-- Intersections at a square edge can round just outside the minimap.
local function Clamp(value)
  return math.max(0, math.min(1, value))
end

local function UpdateFacing(frame, elapsed)
  frame.elapsed = frame.elapsed + elapsed
  if frame.elapsed < 1 / 30 then return end
  frame.elapsed = 0
  -- North is zero and positive angles turn west. On a rotating map, forward is always up.
  local facing = GetCVar("rotateMinimap") == "1" and 0 or GetPlayerFacing()
  if (issecretvalue and issecretvalue(facing)) or not facing then
    frame.facing = nil
    frame.heading:Hide()
    return
  end
  if frame.facing == facing then return end
  frame.facing = facing
  local dx, dy = -math.sin(facing), math.cos(facing)
  local edge = frame.square and 1 / math.max(math.abs(dx), math.abs(dy)) or 1
  local distance = math.min(frame.rangeScale, edge) / 2
  frame.heading:SetEndPoint("CENTER", frame, dx * distance * frame:GetWidth(), dy * distance * frame:GetHeight())
  frame.heading:Show()
end

local function ConfigureFacing(frame, radius, square)
  if not radius or not H.settings().showHerbFacing or frame:GetWidth() <= 0 or frame:GetHeight() <= 0 then
    if frame.heading then
      frame:SetScript("OnUpdate", nil)
      frame.heading:Hide()
    end
    return
  end
  if not frame.heading then
    frame.heading = frame:CreateLine(nil, "ARTWORK")
    frame.heading:SetStartPoint("CENTER", frame, 0, 0)
    frame.heading:SetThickness(1.5)
  end
  local color = Color()
  frame.heading:SetColorTexture(color[1], color[2], color[3], 1 - Transparency() / 100)
  frame.rangeScale, frame.square = Radius() / radius, square
  frame.facing, frame.elapsed = nil, 0
  frame:SetScript("OnUpdate", UpdateFacing)
  UpdateFacing(frame, 1)
end

local function DrawRange(frame)
  local radius = H.MinimapRadius()
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  local width, height = frame:GetWidth(), frame:GetHeight()
  local count = 0
  local yards = Radius()
  if radius and width > 0 and height > 0 and (radius >= yards or square and radius * math.sqrt(2) >= yards) then
    local scale, color = yards / radius, Color()
    local alpha = 1 - Transparency() / 100
    local x, y = scale, 0
    for i = 1, SEGMENTS do
      local angle = i * (2 * math.pi / SEGMENTS)
      local u, v = scale * math.cos(angle), scale * math.sin(angle)
      local x1, y1, x2, y2
      if scale <= 1 then
        x1, y1, x2, y2 = (1 + x) / 2, (1 + y) / 2, (1 + u) / 2, (1 + v) / 2
      else
        x1, y1, x2, y2 = Clip(x, y, u, v, 1, true)
        if x1 then x1, y1, x2, y2 = Clamp(x1), Clamp(y1), Clamp(x2), Clamp(y2) end
      end
      if x1 then
        count = count + 1
        H.RouteLine(frame, frame.lines, count, x1, y1, x2, y2, color[1], color[2], color[3], alpha, 1.5)
      end
      x, y = u, v
    end
  end
  for i = count + 1, frame.drawn do frame.lines[i]:Hide() end
  frame.drawn = count
  ConfigureFacing(frame, radius, square)
end

function H.ShowHerbRange(enabled)
  if not enabled or not Minimap then
    if ring then
      ring:UnregisterAllEvents()
      ring:SetScript("OnUpdate", nil)
      ring:Hide()
    end
    return
  end
  if not ring then
    ring = CreateFrame("Frame", nil, Minimap)
    ring.lines, ring.drawn = {}, 0
    ring:SetAllPoints(Minimap)
    ring:SetScript("OnEvent", DrawRange)
    ring:SetScript("OnSizeChanged", DrawRange)
    ring:SetScript("OnShow", DrawRange)
  end
  ring:RegisterEvent("MINIMAP_UPDATE_ZOOM")
  ring:RegisterEvent("PLAYER_ENTERING_WORLD")
  ring:RegisterEvent("ZONE_CHANGED_NEW_AREA")
  ring:RegisterEvent("ZONE_CHANGED_INDOORS")
  if ring:IsShown() then DrawRange(ring) else ring:Show() end
end

-- Anchor one movable frame on the world map canvas. Walking moves only its center;
-- the canvas handles pan and zoom. X and Y have independent yard scales.
function R.DrawWorldRange(overlay, x, y, map)
  local world = overlay.range
  local width, height
  if x and overlay.map == map then width, height = H.MapYards(map) end
  if not width then
    if world then world:Hide() end
    return false
  end
  if not world then
    world = CreateFrame("Frame", nil, overlay)
    world.lines = {}
    overlay.range = world
  end
  local yards, color, alpha = Radius(), Color(), 1 - WorldTransparency() / 100
  local w, h = 2 * yards * overlay.width / width, 2 * yards * overlay.height / height
  if world.w ~= w or world.h ~= h or world.color ~= color or world.alpha ~= alpha then
    world.w, world.h, world.color, world.alpha = w, h, color, alpha
    world:SetSize(w, h)
    local u, v = 1, 0.5
    for i = 1, SEGMENTS do
      local angle = i * (2 * math.pi / SEGMENTS)
      local a, b = 0.5 + 0.5 * math.cos(angle), 0.5 + 0.5 * math.sin(angle)
      H.RouteLine(world, world.lines, i, u, v, a, b, color[1], color[2], color[3], alpha, 1.5)
      u, v = a, b
    end
  end
  local left, top = x * overlay.width, -y * overlay.height
  if world.left ~= left or world.top ~= top then
    world.left, world.top = left, top
    world:SetPoint("CENTER", overlay, "TOPLEFT", left, top)
  end
  world:Show()
  return true
end

local function MapVisibilityMode(key)
  local mode = H.settings()[key]
  -- Use the paint default for unset profiles and the old enabled checkbox.
  if key == "mapPaint" and (mode == nil or mode == true) then return "farming" end
  if mode == true then return "always" end
  return mode or "off"
end
H.MapVisibilityMode = MapVisibilityMode

function H.RangeVisible(key)
  local mode = MapVisibilityMode(key)
  return mode == "always" or (mode == "farming" and H.module.log ~= nil and not H.module.paused)
end

function H.SessionRangeChanged()
  if MapVisibilityMode("showHerbRange") == "farming" then H.ShowHerbRange(H.RangeVisible("showHerbRange")) end
  if MapVisibilityMode("showWorldHerbRange") == "farming" or MapVisibilityMode("mapPaint") == "farming" then
    R.RefreshMaps()
  end
end

function H.RefreshHerbRange()
  if ring and ring:IsShown() then DrawRange(ring) end
  if H.RangeVisible("showWorldHerbRange") and H.module:IsEnabled() then R.RefreshMaps() end
end

local options = H.module.options.args.rings.args
local modes = {off = "Off", farming = "Visible when farming", always = "Always visible"}
local function RangeOption(key, name, order)
  options[key] = {
    type = "select", name = name, order = order, values = modes,
    desc = "Visible when farming shows the ring only while a Harvest session is running. Pauses and city stops hide it.",
    get = function() return MapVisibilityMode(key) end,
    set = function(_, value)
      H.settings()[key] = value
      if not H.module:IsEnabled() then return end
      if key == "showHerbRange" then H.ShowHerbRange(H.RangeVisible(key)) else R.RefreshMaps() end
    end,
  }
end
RangeOption("showHerbRange", "Minimap ring", 4.6)
RangeOption("showWorldHerbRange", "World map ring", 4.605)
function R.ShowSiteLetters()
  -- Keep the saved choice from when this setting only covered the minimap.
  return H.settings().showMinimapSiteLetters == true
end

options.showRouteSiteLetters = {
  type = "toggle", name = "Show route site letters on maps", order = 4.607, width = "full",
  desc = "Mark herb sites with H, mining sites with M, and mixed sites with + on the minimap and world map. Route lines stay visible.",
  get = R.ShowSiteLetters,
  set = function(_, value)
    H.settings().showMinimapSiteLetters = value
    if H.module:IsEnabled() then R.RefreshMaps() end
  end,
}
options.showHerbFacing = {
  type = "toggle", name = "Show facing line on minimap", order = 4.606, width = "full",
  desc = "Draw a line from your player to the ring in the direction you face. Turn until it lines up with a node.",
  get = function() return H.settings().showHerbFacing or false end,
  set = function(_, value)
    H.settings().showHerbFacing = value
    if ring and ring:IsShown() then
      ConfigureFacing(ring, H.MinimapRadius(), GetMinimapShape and GetMinimapShape() == "SQUARE")
    end
  end,
}
options.herbRangeRadius = {
  type = "range", name = "Ring radius (yards)", order = 4.61, min = 1, max = 300, step = 1,
  desc = "Both professions share this radius on both maps. Default: 185 yards. Harvest does not switch Find Herbs or Find Minerals.",
  get = Radius,
  set = function(_, value)
    H.settings().herbRangeRadius = value
    H.RefreshHerbRange()
  end,
}
options.herbRangeTheme = {
  type = "toggle", name = "Use theme color", order = 4.62,
  get = function() return not H.settings().customHerbRangeColor end,
  set = function(_, value)
    local settings = H.settings()
    if not value and not settings.herbRangeColor then settings.herbRangeColor = {unpack(Color())} end
    settings.customHerbRangeColor = not value
    H.RefreshHerbRange()
  end,
}
options.herbRangeColor = {
  type = "color", name = "Ring color", order = 4.63,
  disabled = options.herbRangeTheme.get,
  get = function() return unpack(Color()) end,
  set = function(_, r, g, b)
    H.settings().herbRangeColor = {r, g, b}
    H.RefreshHerbRange()
  end,
}

options.herbRangeTransparency = {
  type = "range", name = "Minimap ring transparency (%)", order = 4.64, min = 0, max = 100, step = 1,
  desc = "0% is solid. 100% is invisible. Default: 15%.",
  get = Transparency,
  set = function(_, value)
    local settings = H.settings()
    -- Preserve the old shared value before the first minimap-only change.
    settings.worldHerbRangeTransparency = WorldTransparency()
    settings.herbRangeTransparency = value
    if ring and ring:IsShown() then DrawRange(ring) end
  end,
}

options.worldHerbRangeTransparency = {
  type = "range", name = "World map ring transparency (%)", order = 4.645, min = 0, max = 100, step = 1,
  desc = "0% is solid. 100% is invisible. Does not change the minimap ring or facing line.",
  get = WorldTransparency,
  set = function(_, value)
    H.settings().worldHerbRangeTransparency = value
    if H.RangeVisible("showWorldHerbRange") and H.module:IsEnabled() then R.RefreshMaps() end
  end,
}

local function Trim(count)
  for i = count + 1, shown do lines[i]:Hide() end
  shown = count
end

local function Clear()
  last.x = nil
  Trim(0)
  if layer then H.TrimMapSites(layer.sites, 0) end
end

-- The map controller clears this cache when the active routes or their styles change.
function R.DrawMini(routes, x, y, map)
  if not x or not Minimap or not Minimap:IsShown() then return Clear() end
  local width, height = H.MapYards(map)
  if not width then return Clear() end
  local radius = H.MinimapRadius()
  if not radius then return Clear() end
  local facing = H.MinimapRotation()
  if not facing then return Clear() end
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
    layer.sites = {used = 0}
  end
  local sx, sy = width / radius, height / radius
  local c, s = math.cos(facing), math.sin(facing)
  local count, sites = 0, 0
  -- Keep the entire label inside the mask, including the corners of the glyph.
  local margin = R.ShowSiteLetters() and 1 - (square and 16 or 22) / size or 0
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
    local locations = margin > 0 and (route.spawns or route.trailSites)
    if locations then
      for _, p in ipairs(locations) do
        local dx, dy = (p.x - x) * sx, (p.y - y) * sy
        local px, py = dx * c - dy * s, dx * s + dy * c
        if math.abs(px) <= margin and math.abs(py) <= margin and (square or px * px + py * py <= margin * margin) then
          sites = sites + 1
          H.MapSite(layer, layer.sites, sites, (1 + px) / 2, (1 + py) / 2, p.profession, route.opacity)
        end
      end
    end
  end
  H.TrimMapSites(layer.sites, sites)
  Trim(count)
  return true
end
