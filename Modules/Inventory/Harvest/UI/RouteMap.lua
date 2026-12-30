-- Draw zoomable zone maps with recorded trails, pickup icons and playback markers.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local WIDTH, HEIGHT = 510, 340
local levels = {1, 1.5, 2, 3, 4, 6, 8}

local function Cursor(view)
  local x, y = GetCursorPosition()
  local scale = view:GetEffectiveScale()
  return x / scale - view:GetLeft(), view:GetTop() - y / scale
end

function H.RouteCursor(map)
  local x, y = Cursor(map.view)
  return map.panX + math.max(0, math.min(map.view:GetWidth(), x)),
    map.panY + math.max(0, math.min(map.view:GetHeight(), y))
end

local function Pan(frame, x, y)
  frame.panX = math.max(0, math.min(x, frame:GetWidth() - frame.view:GetWidth()))
  frame.panY = math.max(0, math.min(y, frame:GetHeight() - frame.view:GetHeight()))
  frame:SetPoint("TOPLEFT", frame.view, "TOPLEFT", -frame.panX, frame.panY)
end

local function StopPan(frame)
  frame.view:SetScript("OnUpdate", nil)
end

local function SetZoom(frame, level, x, y)
  level = math.max(1, math.min(#levels, level))
  if frame.level == level then return end
  StopPan(frame)
  local zoom = levels[level]
  local ratio = zoom / (levels[frame.level] or 1)
  frame.level = level
  frame:SetSize(frame.view:GetWidth() * zoom, frame.view:GetHeight() * zoom)
  Pan(frame, (frame.panX + x) * ratio - x, (frame.panY + y) * ratio - y)
  frame.percent:SetText(("%.0f%%"):format(zoom * 100))
  frame.routeCount = nil
  return true
end

local function Navigation(frame, parent)
  local view = frame.view
  frame.panX, frame.panY = 0, 0
  frame.controls = CreateFrame("Frame", nil, parent)
  frame.controls:SetSize(184, 23)
  frame.controls:SetPoint("TOPRIGHT", -18, -440)
  frame.percent = H.Label(frame.controls, "GameFontHighlightSmall", "TOPLEFT", 46, -6)
  local function Zoom(level, x, y)
    if frame.mapID and not frame.dragPoint and not frame.painting and SetZoom(frame, level, x, y) then parent.redraw() end
  end
  local function CenterZoom(delta)
    Zoom(frame.level + delta, view:GetWidth() / 2, view:GetHeight() / 2)
  end
  H.UI.Button(frame.controls, "-", -146, 30, function() CenterZoom(-1) end, 0)
  H.UI.Button(frame.controls, "+", -62, 30, function() CenterZoom(1) end, 0)
  frame.fit = H.UI.Button(frame.controls, "Fit", 0, 54, function() Zoom(1, 0, 0) end, 0)
  local function Wheel(_, delta)
    Zoom(frame.level + (delta > 0 and 1 or -1), Cursor(view))
  end
  local function Drag()
    local x, y = Cursor(view)
    Pan(frame, frame.dragX - x, frame.dragY - y)
  end
  local function Start()
    if frame.level == 1 or frame.dragPoint or frame.painting then return end
    local x, y = Cursor(view)
    frame.dragX, frame.dragY = frame.panX + x, frame.panY + y
    view:SetScript("OnUpdate", Drag)
  end
  local function Stop()
    StopPan(frame)
    if frame.dragPoint then frame.finishDrag() end
    if frame.painting == "LeftButton" then frame.stopStroke() end
  end
  function frame.EnablePan(surface)
    surface:EnableMouse(true)
    surface:EnableMouseWheel(true)
    surface:SetScript("OnMouseWheel", Wheel)
    surface:RegisterForDrag("LeftButton")
    surface:SetScript("OnDragStart", Start)
    surface:SetScript("OnDragStop", Stop)
  end
  frame.EnablePan(view)
end

-- The map and the world map use the same top-left origin, with y increasing down.
function H.RouteLine(parent, pool, index, x1, y1, x2, y2, r, g, b, a, thickness)
  local line = pool[index]
  if not line then
    line = parent:CreateLine(nil, "ARTWORK")
    pool[index] = line
  end
  if x1 == x2 and y1 == y2 then
    line:Hide()
    return line
  end
  local width, height = parent:GetWidth(), parent:GetHeight()
  line:SetStartPoint("TOPLEFT", parent, x1 * width, -y1 * height)
  line:SetEndPoint("TOPLEFT", parent, x2 * width, -y2 * height)
  line:SetThickness(thickness)
  line:SetColorTexture(r, g, b, a)
  line:Show()
  return line
end

-- Keep site labels separate from the trail color and from editable waypoints.
local letters = {herbs = "H", mining = "M", both = "+"}
local function SiteLabel(parent)
  local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
  return label
end

local function Style(label, profession, missed)
  if label.profession == profession and label.missed == missed then return end
  label.profession, label.missed = profession, missed
  label:SetText(letters[profession] .. (missed and "!" or ""))
  if profession == "mining" then label:SetTextColor(1, 0.81, 0.2)
  elseif profession == "both" then label:SetTextColor(1, 1, 1)
  else label:SetTextColor(0.32, 1, 0.56) end
end

-- Prefer the resource itself over secondary drops such as seeds and stones.
function H.SiteIcon(cache, id, profession)
  local icon = cache[id]
  if icon == nil then
    local kind, texture = addonTable.Resources.Kind(id, profession)
    icon = (kind == "herb" or kind == "ore") and texture or false
    cache[id] = icon
  end
  return icon
end

function H.IconButton(parent, x, y, redraw)
  local button
  local function Refresh()
    button:SetText(H.settings().resourceIcons and "Resource icons [x]" or "Resource icons [ ]")
  end
  button = H.UI.Button(parent, "", x, 148, function()
    local settings = H.settings()
    settings.resourceIcons = not settings.resourceIcons
    Refresh()
    redraw()
  end, y)
  button:SetScript("OnShow", Refresh)
  Refresh()
  return button
end

local function CreateResourceIcon(map)
  local icon = H.MapDisk(map, "ARTWORK", 4)
  icon:SetSize(18, 18)
  icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
  local rim = H.MapDisk(map, "ARTWORK", 3)
  rim:SetSize(20, 20)
  rim:SetPoint("CENTER", icon)
  rim:SetColorTexture(1, 0.81, 0.38, 1)
  local outline = H.MapDisk(map, "ARTWORK", 2)
  outline:SetSize(22, 22)
  outline:SetPoint("CENTER", icon)
  outline:SetColorTexture(0.1, 0.06, 0.02, 1)
  icon.rim, icon.outline = rim, outline
  return icon
end

local function ShowResourceIcon(icon, visible)
  icon:SetShown(visible)
  icon.rim:SetShown(visible)
  icon.outline:SetShown(visible)
end

function H.MapSite(map, pool, index, x, y, profession, opacity, offset, missed, icon)
  local label = pool[index]
  if not label then
    label = SiteLabel(map)
    pool[index] = label
  end
  if icon then
    if not label.icon then label.icon = CreateResourceIcon(map) end
    label.icon:SetTexture(icon)
    label.icon:SetPoint("CENTER", map, "TOPLEFT", map:GetWidth() * x, -map:GetHeight() * y)
    ShowResourceIcon(label.icon, true)
    label:Hide()
    return
  end
  if label.icon then ShowResourceIcon(label.icon, false) end
  Style(label, profession or "herbs", missed)
  if label.opacity ~= opacity then
    label.opacity = opacity
    label:SetAlpha(opacity)
  end
  local left, top = map:GetWidth() * x, -map:GetHeight() * y + (offset or 0)
  if label.left ~= left or label.top ~= top then
    label.left, label.top = left, top
    label:SetPoint("CENTER", map, "TOPLEFT", left, top)
  end
  label:Show()
end

function H.TrimMapSites(pool, count)
  for i = count + 1, pool.used do
    pool[i]:Hide()
    if pool[i].icon then ShowResourceIcon(pool[i].icon, false) end
  end
  pool.used = count
end

local function FileTileSize(size)
  local file = 16
  while file < size do file = file * 2 end
  return file
end

local function ExplorationArt(frame, mapID, layer)
  local api = C_MapExplorationInfo
  if not api or not api.GetExploredMapTextures then return end
  local overlays = api.GetExploredMapTextures(mapID)
  if not overlays then return end
  local tileW, tileH = layer.tileWidth, layer.tileHeight
  local canvasW, canvasH = layer.layerWidth, layer.layerHeight
  local screenW, screenH = frame:GetWidth(), frame:GetHeight()
  local used = 0
  for _, info in ipairs(overlays) do
    if not info.isShownByMouseOver and info.fileDataIDs then
      local cols = math.ceil(info.textureWidth / tileW)
      local rows = math.ceil(info.textureHeight / tileH)
      for row = 1, rows do
        local pixelH = math.min(tileH, info.textureHeight - (row - 1) * tileH)
        local fileH = row < rows and tileH or FileTileSize(pixelH)
        for col = 1, cols do
          local pixelW = math.min(tileW, info.textureWidth - (col - 1) * tileW)
          local fileW = col < cols and tileW or FileTileSize(pixelW)
          local file = info.fileDataIDs[(row - 1) * cols + col]
          if file and file ~= 0 then
            used = used + 1
            local tile = frame.exploredTiles[used]
            if not tile then
              tile = frame:CreateTexture(nil, "BACKGROUND", nil, info.isDrawOnTopLayer and 3 or 2)
              frame.exploredTiles[used] = tile
            end
            tile:SetTexture(file)
            tile:SetTexCoord(0, pixelW / fileW, 0, pixelH / fileH)
            tile:SetPoint("TOPLEFT", frame, "TOPLEFT",
              screenW * (info.offsetX + (col - 1) * tileW) / canvasW,
              -screenH * (info.offsetY + (row - 1) * tileH) / canvasH)
            tile:SetSize(screenW * pixelW / canvasW, screenH * pixelH / canvasH)
            tile:Show()
          end
        end
      end
    end
  end
  for i = used + 1, frame.exploredCount or 0 do frame.exploredTiles[i]:Hide() end
  frame.exploredCount = used
end

local function MapArt(frame, mapID)
  for _, tile in ipairs(frame.tiles) do tile:Hide() end
  for i = 1, frame.exploredCount or 0 do frame.exploredTiles[i]:Hide() end
  frame.exploredCount = 0
  if not C_Map.GetMapArtLayers or not C_Map.GetMapArtLayerTextures then return end
  local layers = C_Map.GetMapArtLayers(mapID)
  local layer = layers and layers[1]
  if not layer then return end
  local w, h = layer.layerWidth, layer.layerHeight
  local tw, th = layer.tileWidth, layer.tileHeight
  if w <= 0 or h <= 0 or tw <= 0 or th <= 0 then return end
  local files = C_Map.GetMapArtLayerTextures(mapID, 1)
  local cols, rows = math.ceil(w / tw), math.ceil(h / th)
  local width, height = frame:GetWidth(), frame:GetHeight()
  if not files then return end
  for i = 1, cols * rows do
    if not files[i] or files[i] == 0 then return end
  end
  for i = 1, cols * rows do
    local x, y = (i - 1) % cols * tw, math.floor((i - 1) / cols) * th
    -- The final row and column can include padding outside the map.
    local dx, dy = math.min(tw, w - x), math.min(th, h - y)
    local tile = frame.tiles[i]
    if not tile then
      tile = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
      tile:SetAlpha(1)
      frame.tiles[i] = tile
    end
    tile:SetTexture(files[i])
    tile:SetTexCoord(0, dx / tw, 0, dy / th)
    tile:SetPoint("TOPLEFT", frame, "TOPLEFT", width * x / w, -height * y / h)
    tile:SetSize(width * dx / w, height * dy / h)
    tile:Show()
  end
  ExplorationArt(frame, mapID, layer)
  return true
end

local function Value(entry, price)
  return price and H.Money(price * entry.count) or "No price"
end

local function ShowPickup(pin)
  local entry, point = pin.entry, pin.point
  GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
  GameTooltip:SetText(entry.name .. " x" .. entry.count)
  if pin.profession then GameTooltip:AddLine(H.modeNames[pin.profession], 1, 1, 1) end
  GameTooltip:AddLine(("%s  ·  %.1f, %.1f"):format(entry.zone, point.x * 100, point.y * 100), 1, 1, 1)
  GameTooltip:AddLine("Session time: " .. H.Clock(entry.elapsed), 1, 1, 1)
  if pin.since then GameTooltip:AddLine("Since previous node: " .. H.Clock(pin.since), 1, 1, 1) end
  GameTooltip:AddLine("Value at pickup: " .. Value(entry, entry.price), 1, 1, 1)
  if entry.id ~= 0 then
    local quote = M.allLoot and H.LootPrice or H.Price
    GameTooltip:AddLine("Current value: " .. Value(entry, quote(entry.id, entry.variant)), 1, 1, 1)
  end
  GameTooltip:AddLine("Click to jump to this pickup.", 0.5, 1, 0.75)
  GameTooltip:Show()
end

local function HidePickup(pin)
  if GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
end

local function SeekPickup(pin)
  pin:GetParent().seek(pin.entry.elapsed)
end

local function NewPin(frame)
  local pin = CreateFrame("Button", nil, frame)
  pin:SetSize(14, 14)
  frame.EnablePan(pin)
  pin.glow = H.Light(pin, 3, 40)
  pin.glow:SetDrawLayer("BACKGROUND")
  pin.glow:SetVertexColor(1, 0.68, 0.08)
  pin.glow:SetPoint("CENTER")
  pin.border = pin:CreateTexture(nil, "BORDER")
  pin.border:SetAllPoints()
  pin.icon = pin:CreateTexture(nil, "ARTWORK")
  pin.icon:SetSize(12, 12)
  pin.icon:SetPoint("CENTER")
  pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pin:SetScript("OnEnter", ShowPickup)
  pin:SetScript("OnLeave", HidePickup)
  pin:SetScript("OnHide", HidePickup)
  pin:SetScript("OnClick", SeekPickup)
  pin:Hide()
  return pin
end

local function ClearPins(frame)
  for i = 1, frame.pinCount do
    local pin = frame.pins[i]
    pin:Hide()
    pin.entry, pin.point = nil, nil
  end
  frame.pinCount, frame.visible = 0, 0
end

local function PreparePins(frame, log, pickups)
  ClearPins(frame)
  frame.pickups, frame.pickupCount = pickups, #pickups
  local previous
  for _, entry in ipairs(pickups) do
    local point = frame.route[entry.point]
    if point and point.map == frame.mapID then
      local i = frame.pinCount + 1
      local pin = frame.pins[i] or NewPin(frame)
      frame.pins[i], frame.pinCount = pin, i
      pin.entry, pin.point = entry, point
      pin.since = entry.node and previous and entry.elapsed - previous
      pin.icon:SetTexture(entry.icon)
      pin.profession = H.Origin(entry, log)
      if pin.profession then
        if not pin.site then
          pin.site = SiteLabel(pin)
          pin.site:SetPoint("BOTTOM", pin, "TOP", 0, 0)
        end
        Style(pin.site, pin.profession)
        pin.site:Show()
      elseif pin.site then pin.site:Hide() end
      local rare = H.RarePickup(entry)
      pin.glow:SetShown(rare)
      if rare then pin.border:SetColorTexture(1, 0.78, 0.16) else pin.border:SetColorTexture(0.2, 1, 0.55) end
      pin:SetPoint("CENTER", frame, "TOPLEFT", frame:GetWidth() * point.x, -frame:GetHeight() * point.y)
    end
    if entry.node then previous = entry.elapsed end
  end
end

local function Endpoint(frame, label, point, offset)
  if point.map ~= frame.mapID then label:Hide(); return end
  local width, height = frame:GetWidth(), frame:GetHeight()
  local x = math.max(20, math.min(width - 20, point.x * width))
  local y = math.max(8, math.min(height - 8, point.y * height + offset))
  label:SetPoint("CENTER", frame, "TOPLEFT", x, -y)
  label:Show()
end

local function PrepareRoute(frame, route, mapID)
  frame.route, frame.routeCount = route, #route
  Endpoint(frame, frame.start, route[1], -14)
  Endpoint(frame, frame.finish, route[#route], 14)
  local count = 0
  for i = 2, #route do
    local p, q = route[i - 1], route[i]
    if p.map == mapID and q.map == mapID and not q.gap and (p.x ~= q.x or p.y ~= q.y) then
      count = count + 1
      local line = H.RouteLine(frame, frame.lines, count, p.x, p.y, q.x, q.y, 1, 1, 1, 0.38, 2)
      line.finish = i
    end
  end
  for i = count + 1, frame.lineCount do frame.lines[i]:Hide() end
  frame.lineCount, frame.elapsed = count, 0
end

-- Only recolor segments and show or hide pickups crossed since the last draw.
local function Progress(frame, index, seconds)
  local lines, pins = frame.lines, frame.pins
  while frame.elapsed < frame.lineCount and lines[frame.elapsed + 1].finish <= index do
    frame.elapsed = frame.elapsed + 1
    lines[frame.elapsed]:SetColorTexture(0.15, 1, 0.52, 1)
  end
  while frame.elapsed > 0 and lines[frame.elapsed].finish > index do
    lines[frame.elapsed]:SetColorTexture(1, 1, 1, 0.38)
    frame.elapsed = frame.elapsed - 1
  end
  while frame.visible < frame.pinCount and pins[frame.visible + 1].entry.elapsed <= seconds do
    frame.visible = frame.visible + 1
    pins[frame.visible]:Show()
  end
  while frame.visible > 0 and pins[frame.visible].entry.elapsed > seconds do
    pins[frame.visible]:Hide()
    frame.visible = frame.visible - 1
  end
end

local function ClearTrail(frame)
  ClearPins(frame)
  for i = 1, frame.lineCount do frame.lines[i]:Hide() end
  if frame.partial[1] then frame.partial[1]:Hide() end
  frame.lineCount = 0
  frame.route, frame.pickups, frame.seek = nil, nil, nil
  frame.coords:SetText("")
  frame.marker:Hide()
  frame.start:Hide()
  frame.finish:Hide()
end

-- The player pin belongs to the zoomed canvas, unlike the coordinate readout.
-- Let the view clip it when panning; only Find me moves the map.
local function UpdatePlayer(frame, elapsed)
  frame.playerElapsed = frame.playerElapsed + elapsed
  if frame.playerElapsed < 0.1 then return end
  frame.playerElapsed = 0
  local pin = frame.player
  local x, y, map = H.PlayerPosition()
  if not x or map ~= frame.mapID then
    pin:Hide()
    frame.liveCoords:Hide()
    if frame.findMe then frame.findMe:Hide() end
    return
  end
  local px, py = x * frame:GetWidth(), y * frame:GetHeight()
  if not pin:IsShown() or px ~= pin.px or py ~= pin.py then
    pin.px, pin.py = px, py
    pin:SetPoint("CENTER", frame, "TOPLEFT", px, -py)
    frame.liveCoords:SetFormattedText("You: %.1f, %.1f", x * 100, y * 100)
    frame.liveCoords:Show()
    if frame.findMe then frame.findMe:Show() end
    pin:Show()
  end
  local angle = GetPlayerFacing and GetPlayerFacing()
  if issecretvalue and issecretvalue(angle) then angle = nil end
  if pin.angle ~= angle then
    pin.angle = angle
    pin.arrow:SetShown(angle ~= nil)
    if angle then pin.arrow:SetRotation(angle) end
  end
end

local function CreatePlayer(frame, labels)
  local pin = CreateFrame("Frame", nil, frame)
  frame.player = pin
  pin:SetSize(65, 65)
  pin:SetFrameLevel(frame:GetFrameLevel() + 4)
  local halo = H.Light(pin, 3, 105)
  halo:SetPoint("CENTER")
  halo:SetVertexColor(0.2, 0.9, 1)
  local center = H.Light(pin, 1, 35)
  center:SetPoint("CENTER")
  pin.arrow = pin:CreateTexture(nil, "OVERLAY", nil, 7)
  pin.arrow:SetAllPoints(pin)
  pin.arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
  pin.arrow:Hide()
  frame.liveCoords = H.Label(labels, "GameFontHighlight", "TOPRIGHT", -9, -9)
  frame.liveCoords:SetTextColor(0.4, 0.95, 1)
end

function H.FindPlayerButton(frame, parent, x, y)
  frame.findMe = H.UI.Button(parent, "Find me", x, 80, function()
    if frame.painting or frame.dragPoint then return end
    UpdatePlayer(frame, 1)
    if frame.player:IsShown() then
      StopPan(frame)
      if frame.level == 1 then
        SetZoom(frame, 3, frame.player.px, frame.player.py)
        parent.redraw()
      end
      Pan(frame, frame.player.px - frame.view:GetWidth()/2, frame.player.py - frame.view:GetHeight()/2)
    end
  end, y)
  frame.findMe:Hide()
end

function H.ResetRouteMap(frame)
  frame:SetScript("OnUpdate", nil)
  frame.player:Hide()
  frame.liveCoords:Hide()
  if frame.findMe then frame.findMe:Hide() end
  ClearTrail(frame)
  StopPan(frame)
  SetZoom(frame, 1, 0, 0)
  frame.controls:Hide()
  frame.artLevel = nil
  for _, tile in ipairs(frame.tiles) do tile:Hide() end
  frame.mapID = nil
  frame.zone:SetText("")
  frame.missingArt:Hide()
  frame.empty:Show()
end

function H.ShowRouteArt(frame, display)
  local changed = frame.mapID ~= display
  if changed then
    StopPan(frame)
    SetZoom(frame, 1, 0, 0)
    frame.controls:Show()
    frame.mapID = display
    frame.playerElapsed = 0
    frame:SetScript("OnUpdate", UpdatePlayer)
    local info = C_Map.GetMapInfo(display)
    frame.zone:SetText(info and info.name or ("Map " .. display))
    frame.empty:Hide()
  end
  if changed or frame.artLevel ~= frame.level then
    frame.artLevel = frame.level
    frame.missingArt:SetShown(not MapArt(frame, display))
    UpdatePlayer(frame, 1)
  end
  return changed
end

function H.DrawRouteMap(frame, log, pickups, seconds, full, seek, hideTrail)
  local route = log.route
  if not route or not route[1] then
    if frame.mapID then H.ResetRouteMap(frame) end
    return
  end
  local index, x, y, mapID = H.RoutePosition(route, seconds)
  -- During a gap keep the last recorded map, but never invent a position.
  local point = route[index] or route[1]
  local display = mapID or point.map
  local changed = H.ShowRouteArt(frame, display)
  if hideTrail then
    if frame.route then ClearTrail(frame) end
    return
  end
  changed = changed or frame.route ~= route or frame.routeCount ~= #route
  if changed then PrepareRoute(frame, route, display) end
  if changed or frame.pickups ~= pickups or frame.pickupCount ~= #pickups then PreparePins(frame, log, pickups) end
  frame.seek = seek
  Progress(frame, full and #route or index, full and math.huge or seconds)
  local nextLine = frame.lines[frame.elapsed + 1]
  if not full and x and frame.elapsed < frame.lineCount and nextLine.finish == index + 1 then
    H.RouteLine(frame, frame.partial, 1, point.x, point.y, x, y, 0.15, 1, 0.52, 1, 2)
  elseif frame.partial[1] then
    frame.partial[1]:Hide()
  end
  if x then
    frame.marker:SetPoint("CENTER", frame, "TOPLEFT", frame:GetWidth() * x, -frame:GetHeight() * y)
    frame.marker:Show()
    frame.coords:SetFormattedText("%.1f, %.1f", x * 100, y * 100)
  else
    frame.marker:Hide()
    frame.coords:SetText("No recorded position at this time.")
  end
end

function H.CreateRouteMap(parent, width, height)
  local view = CreateFrame("Frame", nil, parent)
  view:SetSize(width or WIDTH, height or HEIGHT)
  view:SetClipsChildren(true)
  local frame = CreateFrame("Frame", nil, view)
  frame.view = view
  Navigation(frame, parent)
  frame.tiles, frame.exploredTiles, frame.lines, frame.partial, frame.pins = {}, {}, {}, {}, {}
  frame.lineCount, frame.pinCount = 0, 0
  local bg = frame:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.025, 0.05, 0.06, 1)
  local labels = CreateFrame("Frame", nil, view)
  labels:SetAllPoints(view)
  labels:SetFrameLevel(frame:GetFrameLevel() + 3)
  frame.zone = H.Label(labels, "GameFontNormal", "TOPLEFT", 8, -8)
  frame.coords = H.Label(labels, "GameFontHighlightSmall", "TOPLEFT", 8, -24)
  frame.missingArt = H.Label(labels, "GameFontNormalSmall", "BOTTOMLEFT", 8, 8, "Map art unavailable. Showing recorded coordinates only.")
  frame:RegisterEvent("MAP_EXPLORATION_UPDATED")
  frame:SetScript("OnEvent", function(self)
    if self.mapID and self.artLevel then self.missingArt:SetShown(not MapArt(self, self.mapID)) end
  end)
  frame.empty = H.Label(labels, "GameFontHighlight", "CENTER", 0, 0, "No positions recorded for this session.")
  frame.start = H.Label(frame, "GameFontNormalSmall", "CENTER", 0, 0, "|cff57ff93Start|r")
  frame.finish = H.Label(frame, "GameFontNormalSmall", "CENTER", 0, 0, "|cffffaa65Finish|r")
  local marker = CreateFrame("Frame", nil, frame)
  marker:SetFrameLevel(frame:GetFrameLevel() + 2)
  marker:SetSize(16, 16)
  local halo = H.Light(marker, 3, 42)
  halo:SetPoint("CENTER")
  halo:SetVertexColor(0.32, 0.88, 1)
  local wings = H.Light(marker, 2, 22)
  wings:SetPoint("CENTER", 0, 1)
  local seed = H.Light(marker, 1, 15)
  seed:SetPoint("CENTER")
  frame.marker = marker
  CreatePlayer(frame, labels)
  H.ResetRouteMap(frame)
  return frame
end
