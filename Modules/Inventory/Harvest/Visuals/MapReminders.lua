-- Mark a minimap location without pinging it to the group.
local _, addonTable = ...
local H = addonTable.Harvest
local R, M = H.Routes, H.module
local Q = {}
H.MapReminders = Q

local RADIUS, LIMIT, SEGMENTS = 25, 24, 32
local defaultColor = {1, 0.67, 0.15, 0.9}
local ringX, ringY = {[0] = 1}, {[0] = 0}
for i = 1, SEGMENTS - 1 do
  local angle = i * (2 * math.pi / SEGMENTS)
  ringX[i], ringY[i] = math.cos(angle), math.sin(angle)
end
ringX[SEGMENTS], ringY[SEGMENTS] = 1, 0
local revision = 0
local active, hooked, deferred, miniLayer
local function Color() return H.settings().mapReminderColor or defaultColor end
local function Marks() return addonTable.Addon.db.char.harvestReturnReminders end

function Q.Has(map)
  local marks = Marks()
  if not marks then return false end
  if not map then return #marks > 0 end
  for _, mark in ipairs(marks) do
    if mark.map == map then return true end
  end
  return false
end

local function Changed()
  revision = revision + 1
  local menu = M.panel and M.panel.quickSettings
  if menu and menu:IsShown() then menu.refreshReminders() end
end

function Q.Clear()
  addonTable.Addon.db.char.harvestReturnReminders = nil
  Changed()
  R.RefreshMaps()
end

local function Distance2(x, y, mark, w, h)
  local dx, dy = (x - mark.x) * w, (y - mark.y) * h
  return dx * dx + dy * dy
end

function Q.Sample(x, y, map)
  local marks = x and Marks()
  if not marks then return end
  local w, h = H.MapYards(map)
  if not w then return end
  local removed
  for i = #marks, 1, -1 do
    local mark = marks[i]
    if mark.map ~= map or Distance2(x, y, mark, w, h) > RADIUS * RADIUS then
      mark.armed = true
    elseif mark.armed then
      table.remove(marks, i)
      removed = true
    end
  end
  if removed then Changed() end
  return removed
end

local function ToggleAtCursor(minimap)
  local x, y, map = H.PlayerPosition()
  if not x then return end
  local w, h = H.MapYards(map)
  local radius, facing = H.MinimapRadius(), H.MinimapRotation()
  local width, height = minimap:GetWidth(), minimap:GetHeight()
  local cx, cy = minimap:GetCenter()
  if not w or not radius or not facing or not cx or width <= 0 or height <= 0 then return end
  local px, py = GetCursorPosition()
  local scale = minimap:GetEffectiveScale()
  local u, v = 2 * (px / scale - cx) / width, 2 * (cy - py / scale) / height
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  if math.abs(u) > 1 or math.abs(v) > 1 or (not square and u * u + v * v > 1) then return end
  local c, s = math.cos(facing), math.sin(facing)
  local mx, my = x + (u * c + v * s) * radius / w, y + (v * c - u * s) * radius / h
  if mx < 0 or mx > 1 or my < 0 or my > 1 then return end
  local marks = Marks()
  if not marks then marks = {}; addonTable.Addon.db.char.harvestReturnReminders = marks end
  local nearest, best = nil, RADIUS * RADIUS
  for i, mark in ipairs(marks) do
    if mark.map == map then
      local distance = Distance2(mx, my, mark, w, h)
      if distance <= best then nearest, best = i, distance end
    end
  end
  if nearest then
    table.remove(marks, nearest)
  else
    if #marks == LIMIT then table.remove(marks, 1) end
    local mark = {map = map, x = mx, y = my}
    -- A mark placed underfoot must wait until the player leaves and returns.
    mark.armed = Distance2(x, y, mark, w, h) > RADIUS * RADIUS
    marks[#marks + 1] = mark
  end
  Changed()
  R.RefreshMaps()
  return true
end

local function Install()
  local frame = Minimap
  if not frame or frame == hooked then return end
  local original = frame:GetScript("OnMouseUp")
  frame:SetScript("OnMouseUp", function(self, button, ...)
    if active and button == "RightButton" and IsShiftKeyDown() and not InCombatLockdown() and ToggleAtCursor(self) then return end
    if original then return original(self, button, ...) end
  end)
  hooked = frame
end

function Q.Enable()
  active = true
  if not Minimap or hooked == Minimap then return end
  if not InCombatLockdown() then return Install() end
  if not deferred then
    deferred = CreateFrame("Frame")
    deferred:SetScript("OnEvent", function(self)
      self:UnregisterAllEvents()
      Install()
    end)
  end
  deferred:RegisterEvent("PLAYER_REGEN_ENABLED")
end

function Q.Disable()
  active = false
  if deferred then deferred:UnregisterAllEvents() end
end

local function Outline(frame, pool, used, x, y, rx, ry, edge, square, color)
  local ax, ay = math.abs(x), math.abs(y)
  if ax > edge + rx or ay > edge + ry then return used end
  local inside = ax + rx <= edge and ay + ry <= edge
  if not square then
    local distance = math.sqrt(x * x + y * y)
    if distance > edge + rx then return used end
    inside = distance + rx <= edge
  end
  local u, v = x + rx, y
  for i = 1, SEGMENTS do
    local a, b = x + ringX[i] * rx, y + ringY[i] * ry
    local x1, y1, x2, y2
    if inside then
      x1, y1, x2, y2 = (1 + u) / 2, (1 + v) / 2, (1 + a) / 2, (1 + b) / 2
    else
      x1, y1, x2, y2 = H.ClipMinimapLine(u, v, a, b, edge, square)
    end
    if x1 then
      used = used + 1
      H.RouteLine(frame, pool, used, x1, y1, x2, y2, color[1], color[2], color[3], color[4], 2)
    end
    u, v = a, b
  end
  return used
end

local function Trim(pool, used)
  for i = used + 1, pool.used do pool[i]:Hide() end
  pool.used = used
end

function Q.DrawWorld(overlay)
  local pool = overlay.reminders
  local map, w, h = overlay.map, overlay.width, overlay.height
  local color = Color()
  if pool and pool.map == map and pool.w == w and pool.h == h
      and pool.revision == revision and pool.color == color then return pool.used > 0 end
  if not Q.Has(map) then
    if pool then Trim(pool, 0); pool.map = nil end
    return false
  end
  local yardsX, yardsY = H.MapYards(map)
  if not yardsX then return false end
  if not pool then pool = {used = 0}; overlay.reminders = pool end
  local rx, ry = 2 * RADIUS / yardsX, 2 * RADIUS / yardsY
  local used = 0
  for _, mark in ipairs(Marks()) do
    if mark.map == map then
      used = Outline(overlay, pool, used, 2 * mark.x - 1, 2 * mark.y - 1, rx, ry, 1, true, color)
    end
  end
  Trim(pool, used)
  pool.map, pool.w, pool.h, pool.revision, pool.color = map, w, h, revision, color
  return used > 0
end

function Q.HideMini()
  if miniLayer then miniLayer:Hide() end
end

local function Direction(frame, pool, used, x, y, distance, edge, w, h, size, color)
  local wing = math.min(5, (size - 4) / 8)
  -- Leave room for the wings and line width at the edge, including corners.
  local scale = (edge - 2 * wing / size) / distance
  local tipX, tipY = (1 + x * scale) / 2, (1 + y * scale) / 2
  local dx, dy = x * w, y * h
  local length = math.sqrt(dx * dx + dy * dy)
  local ux, uy = dx / length, dy / length
  local baseX, baseY = tipX - 2 * wing * ux / w, tipY - 2 * wing * uy / h
  local wingX, wingY = -wing * uy / w, wing * ux / h
  local r, g, b, a = unpack(color)
  H.RouteLine(frame, pool, used + 1, baseX + wingX, baseY + wingY, tipX, tipY, r, g, b, a, 2)
  H.RouteLine(frame, pool, used + 2, baseX - wingX, baseY - wingY, tipX, tipY, r, g, b, a, 2)
  return used + 2
end

function Q.DrawMini(x, y, map)
  if not x or not Q.Has(map) or not Minimap or not Minimap:IsShown() then return Q.HideMini() end
  local radius, facing = H.MinimapRadius(), H.MinimapRotation()
  local w, h = Minimap:GetWidth(), Minimap:GetHeight()
  local size = math.min(w, h)
  if not radius or not facing or size <= 4 then return Q.HideMini() end
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  local color = Color()
  if not miniLayer then
    miniLayer = CreateFrame("Frame", nil, Minimap)
    miniLayer:SetAllPoints(Minimap)
    miniLayer:EnableMouse(false)
    miniLayer.reminders = {used = 0}
  end
  local pool = miniLayer.reminders
  if pool.map == map and pool.x == x and pool.y == y and pool.w == w and pool.h == h
      and pool.radius == radius and pool.facing == facing and pool.square == square
      and pool.revision == revision and pool.color == color then
    miniLayer:SetShown(pool.used > 0)
    return
  end
  local yardsX, yardsY = H.MapYards(map)
  if not yardsX then return Q.HideMini() end
  local sx, sy = yardsX / radius, yardsY / radius
  local c, s = math.cos(facing), math.sin(facing)
  local r, edge = RADIUS / radius, 1 - 4 / size
  local used = 0
  for _, mark in ipairs(Marks()) do
    if mark.map == map then
      local dx, dy = (mark.x - x) * sx, (mark.y - y) * sy
      local u, v = dx * c - dy * s, dx * s + dy * c
      local first = used
      used = Outline(miniLayer, pool, used, u, v, r, r, edge, square, color)
      if used == first then
        local distance = square and math.max(math.abs(u), math.abs(v)) or math.sqrt(u * u + v * v)
        if distance > edge then used = Direction(miniLayer, pool, used, u, v, distance, edge, w, h, size, color) end
      end
    end
  end
  Trim(pool, used)
  pool.map, pool.x, pool.y, pool.w, pool.h = map, x, y, w, h
  pool.radius, pool.facing, pool.square, pool.revision, pool.color = radius, facing, square, revision, color
  miniLayer:SetShown(used > 0)
end

H.module.options.args.rings.args.mapReminderColor = {
  type = "color", name = "Reminder circle color", order = 4.7, hasAlpha = true,
  desc = "Set the color and opacity of Shift-right-click reminders on both maps.",
  get = function() return unpack(Color()) end,
  set = function(_, r, g, b, a)
    H.settings().mapReminderColor = {r, g, b, a}
    if M:IsEnabled() and Q.Has() then R.RefreshMaps() end
  end,
}
