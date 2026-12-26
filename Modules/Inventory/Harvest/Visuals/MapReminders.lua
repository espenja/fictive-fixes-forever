-- Mark a minimap location without pinging it to the group.
local _, addonTable = ...
local H = addonTable.Harvest
local R, M = H.Routes, H.module
local Q = {}
H.MapReminders = Q

local RADIUS, LIMIT, SEGMENTS = 25, 24, 32
local defaultColor = {1, 0.67, 0.15, 0.9}
local priorityColor = {1, 0.24, 0.2, 1}
local ringX, ringY = {[0] = 1}, {[0] = 0}
for i = 1, SEGMENTS - 1 do
  local angle = i * (2 * math.pi / SEGMENTS)
  ringX[i], ringY[i] = math.cos(angle), math.sin(angle)
end
ringX[SEGMENTS], ringY[SEGMENTS] = 1, 0
local revision = 0
local active, hooked, deferred, miniLayer
local function Color() return H.settings().mapReminderColor or defaultColor end
local function HighColor() return H.settings().mapPriorityReminderColor or priorityColor end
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

-- Arrival and guidance use the same yard distances. Turning in place only
-- changes the arrow angle, not the target or its distance.
local scan = {}
function Q.Sample(x, y, map)
  if not x then scan.map, scan.here, scan.bearing = nil, nil, nil; return end
  if scan.map == map and scan.x == x and scan.y == y and scan.revision == revision then return end
  local w, h = H.MapYards(map)
  if not w then scan.map, scan.here, scan.bearing = nil, nil, nil; return end
  local marks = Marks()
  local removed, here, target, best
  for i = #marks, 1, -1 do
    local mark = marks[i]
    if mark.map ~= map then
      mark.armed = true
    else
      local distance = Distance2(x, y, mark, w, h)
      if distance > RADIUS * RADIUS then
        mark.armed, here = true, true
        -- Reverse traversal makes the earlier mark win an exact tie.
        if not target or (mark.high and not target.high) or (mark.high == target.high and distance <= best) then
          target, best = mark, distance
        end
      elseif mark.armed then
        table.remove(marks, i)
        removed = true
      else
        here = true
      end
    end
  end
  if removed then Changed() end
  scan.x, scan.y, scan.map, scan.revision = x, y, map, revision
  scan.here, scan.bearing, scan.w, scan.h = here, nil, w, h
  if target then
    scan.bearing = math.atan2((x - target.x) * w, (y - target.y) * h)
    scan.yards, scan.high = math.floor(math.sqrt(best) + 0.5), target.high
  end
  -- Only the last local arrival changes the shared map timer.
  return removed and not here
end

function H.MinimapCursor(minimap)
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
  return mx, my, map, x, y, w, h
end

local function ToggleAtCursor(minimap, high)
  local mx, my, map, x, y, w, h = H.MinimapCursor(minimap)
  if not mx then return end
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
    local mark = {map = map, x = mx, y = my, high = high or nil}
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
    if active and button == "RightButton" and not InCombatLockdown() then
      local high = IsShiftKeyDown()
      if (high or IsAltKeyDown()) and ToggleAtCursor(self, high) then return end
    end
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
  Q.HideGuide()
  if deferred then deferred:UnregisterAllEvents() end
end

local function StopDrag(frame)
  if not frame.dragging then return end
  frame.dragging = nil
  frame:StopMovingOrSizing()
  local point, _, relative, x, y = frame:GetPoint()
  H.settings().guidePosition = {point, relative, x, y}
end

local function GuideLocked() return H.settings().lockGuide == true end

M.options.args.rings.args.lockGuide = {
  type = "toggle", name = "Lock arrow", order = 4.72,
  desc = "Let clicks pass through the reminder arrow. Turn off to left-drag the arrow or its text.",
  get = GuideLocked,
  set = function(_, locked)
    H.settings().lockGuide = locked
    if Q.guide then
      if locked then StopDrag(Q.guide) end
      Q.guide:EnableMouse(not locked)
    end
    local menu = M.panel and M.panel.quickSettings
    if menu and menu:IsShown() then menu.refresh() end
  end,
}

function Q.ApplyGuideSettings()
  local frame = Q.guide
  if not frame then return end
  -- A drag started under the old profile must not overwrite the new position.
  if frame.dragging then
    frame.dragging = nil
    frame:StopMovingOrSizing()
  end
  frame:EnableMouse(not GuideLocked())
  frame:ClearAllPoints()
  local position = H.settings().guidePosition
  if position then
    frame:SetPoint(position[1], UIParent, position[2], position[3], position[4])
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
  end
end

local function CreateGuide()
  local frame = CreateFrame("Frame", nil, UIParent)
  -- Include the distance label in the draggable frame, not just the artwork.
  frame:SetSize(132, 84)
  frame:SetFrameStrata("MEDIUM")
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    if GuideLocked() then return end
    self:StartMoving()
    self.dragging = true
  end)
  frame:SetScript("OnDragStop", StopDrag)
  frame:SetScript("OnHide", StopDrag)
  local function Pointer(name, layer)
    local texture = frame:CreateTexture(nil, layer)
    texture:SetSize(64, 64)
    texture:SetPoint("TOP", frame, "TOP", 0, 0)
    texture:SetTexture(H.artPath .. name .. ".tga")
    return texture
  end
  frame.arrow = Pointer("HarvestArrow", "ARTWORK")
  frame.gem = Pointer("HarvestArrowGem", "OVERLAY")
  frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  frame.label:SetPoint("CENTER", frame, "BOTTOM", 0, 10)
  frame.label:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
  frame.label:SetTextColor(1, 0.93, 0.76)
  return frame
end

function Q.HideGuide()
  if Q.guide and Q.guide:IsShown() then Q.guide:Hide() end
end

function Q.DrawGuide()
  if not scan.bearing then return Q.HideGuide() end
  local facing = GetPlayerFacing()
  if (issecretvalue and issecretvalue(facing)) or not facing then return Q.HideGuide() end
  if not Q.guide then
    Q.guide = CreateGuide()
    Q.ApplyGuideSettings()
  end
  local frame = Q.guide
  local angle = scan.bearing - facing
  if frame.angle ~= angle then
    frame.arrow:SetRotation(angle)
    frame.gem:SetRotation(angle)
    frame.angle = angle
  end
  local color = H.Theme().accent
  if frame.color ~= color then
    frame.gem:SetVertexColor(color[1], color[2], color[3])
    frame.color = color
  end
  if frame.yards ~= scan.yards or frame.high ~= scan.high then
    frame.label:SetText((scan.high and "High" or "Normal") .. "  ·  " .. scan.yards .. " yd")
    frame.yards, frame.high = scan.yards, scan.high
  end
  if not frame:IsShown() then frame:Show() end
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
  local color, high = Color(), HighColor()
  if pool and pool.map == map and pool.w == w and pool.h == h
      and pool.revision == revision and pool.color == color and pool.high == high then return pool.used > 0 end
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
      used = Outline(overlay, pool, used, 2 * mark.x - 1, 2 * mark.y - 1, rx, ry, 1, true, mark.high and high or color)
    end
  end
  Trim(pool, used)
  pool.map, pool.w, pool.h, pool.revision, pool.color, pool.high = map, w, h, revision, color, high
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

-- One texture replaces 32 moving lines for a complete ring. Each atlas row
-- has a different stroke width to keep the outline near two screen pixels.
local function DrawRing(pool, index, u, v, w, h, radius, color)
  local ring = pool[index]
  if not ring then
    ring = miniLayer:CreateTexture(nil, "ARTWORK")
    ring:SetTexture(H.artPath .. "ReminderRings.tga")
    pool[index] = ring
  end
  if ring.radius ~= radius or ring.w ~= w or ring.h ~= h then
    local pixels = math.min(w, h) * radius / 2
    local row = pixels < 10 and 1 or pixels < 15 and 2 or pixels < 22 and 3 or pixels < 32 and 4
      or pixels < 47 and 5 or pixels < 70 and 6 or 7
    ring:SetTexCoord(0, 1, row / 8, (row + 1) / 8)
    ring:SetSize(w * radius * 64 / 56, h * radius * 64 / 56)
    ring.radius, ring.w, ring.h = radius, w, h
  end
  if ring.color ~= color then
    ring:SetVertexColor(unpack(color))
    ring.color = color
  end
  ring:SetPoint("CENTER", miniLayer, "CENTER", u * w / 2, -v * h / 2)
  if index > pool.used then ring:Show() end
end

function Q.DrawMini(x, y, map)
  if not scan.here or not Minimap or not Minimap:IsShown() then return Q.HideMini() end
  local radius, facing = H.MinimapRadius(), H.MinimapRotation()
  local w, h = Minimap:GetWidth(), Minimap:GetHeight()
  local size = math.min(w, h)
  if not radius or not facing or size <= 4 then return Q.HideMini() end
  local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
  local normal, high = Color(), HighColor()
  if not miniLayer then
    miniLayer = CreateFrame("Frame", nil, Minimap)
    miniLayer:SetAllPoints(Minimap)
    miniLayer:EnableMouse(false)
    miniLayer.reminders = {used = 0}
    miniLayer.rings = {used = 0}
  end
  local pool = miniLayer.reminders
  if pool.map == map and pool.x == x and pool.y == y and pool.w == w and pool.h == h
      and pool.radius == radius and pool.facing == facing and pool.square == square
      and pool.revision == revision and pool.color == normal and pool.high == high then
    miniLayer:SetShown(pool.used > 0 or miniLayer.rings.used > 0)
    return
  end
  local sx, sy = scan.w / radius, scan.h / radius
  local c, s = math.cos(facing), math.sin(facing)
  local r, edge = RADIUS / radius, 1 - 4 / size
  local used, rings = 0, 0
  for _, mark in ipairs(Marks()) do
    if mark.map == map then
      local dx, dy = (mark.x - x) * sx, (mark.y - y) * sy
      local u, v = dx * c - dy * s, dx * s + dy * c
      local color = mark.high and high or normal
      local distance = square and math.max(math.abs(u), math.abs(v)) or math.sqrt(u * u + v * v)
      if distance + r <= edge and size * r >= 16 then
        rings = rings + 1
        DrawRing(miniLayer.rings, rings, u, v, w, h, r, color)
      else
        local first = used
        if distance <= edge + r then
          used = Outline(miniLayer, pool, used, u, v, r, r, edge, square, color)
        end
        if used == first and distance > edge then
          used = Direction(miniLayer, pool, used, u, v, distance, edge, w, h, size, color)
        end
      end
    end
  end
  Trim(pool, used)
  Trim(miniLayer.rings, rings)
  pool.map, pool.x, pool.y, pool.w, pool.h = map, x, y, w, h
  pool.radius, pool.facing, pool.square = radius, facing, square
  pool.revision, pool.color, pool.high = revision, normal, high
  miniLayer:SetShown(used > 0 or rings > 0)
end

local function ColorOption(key, name, order, click, getColor)
  M.options.args.rings.args[key] = {
    type = "color", name = name, order = order, hasAlpha = true,
    desc = click .. " on the minimap. The arrow guides you to high-priority circles first. Opacity applies to the maps.",
    get = function() return unpack(getColor()) end,
    set = function(_, r, g, b, a)
      H.settings()[key] = {r, g, b, a}
      if M:IsEnabled() and Q.Has() then R.RefreshMaps() end
    end,
  }
end
ColorOption("mapPriorityReminderColor", "High-priority circle color", 4.7, "Shift-right-click", HighColor)
ColorOption("mapReminderColor", "Normal circle color", 4.71, "Alt-right-click", Color)
