-- Shade the estimated detection area and distinguish covered sites from missed ones.
local _, addonTable = ...
local H = addonTable.Harvest

function H.MapDisk(map, layer, order)
  local dot = map:CreateTexture(nil, layer, nil, order)
  local mask = map:CreateMaskTexture()
  mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(dot)
  dot:AddMaskTexture(mask)
  return dot
end

local function Trim(pool, count)
  for i = count + 1, pool.used do pool[i]:Hide() end
  pool.used = count
end

function H.HideCorridor(map)
  local band = map.corridor
  if not band then return end
  Trim(band.caps, 0)
  Trim(band.legs, 0)
  Trim(band.markers, 0)
end

-- Find the perpendicular in units of the detection radius, then scale it back
-- to the map. This keeps both edges tangent even on a stretched map.
local function Leg(strip, p, q, rx, ry)
  local dx, dy = (q.x - p.x) / rx, (q.y - p.y) / ry
  local length = math.sqrt(dx * dx + dy * dy)
  if length == 0 then strip:Hide(); return end
  local nx, ny = -dy * rx / length, dx * ry / length
  local left = math.min(p.x, q.x) - math.abs(nx)
  local top = math.max(p.y, q.y) + math.abs(ny)
  local w = math.abs(q.x - p.x) + 2 * math.abs(nx)
  local h = math.abs(q.y - p.y) + 2 * math.abs(ny)
  strip:SetPoint("TOPLEFT", strip:GetParent(), "TOPLEFT", left, top)
  strip:SetSize(w, h)
  -- Offset the upper left, lower left, upper right and lower right corners.
  strip:SetVertexOffset(1, p.x + nx - left, p.y + ny - top)
  strip:SetVertexOffset(2, p.x - nx - left, p.y - ny - top + h)
  strip:SetVertexOffset(3, q.x + nx - left - w, q.y + ny - top)
  strip:SetVertexOffset(4, q.x - nx - left - w, q.y - ny - top + h)
  strip:Show()
end

local function Shade(map, band, points, width, height, rx, ry)
  local caps, legs = band.caps, band.legs
  local count = rx > 0 and #points or 0
  local resized = band.rx ~= rx or band.ry ~= ry
  band.rx, band.ry = rx, ry
  for i = 1, count do
    local cap, point = caps[i], points[i]
    if not cap then
      cap = H.MapDisk(map, "BORDER", 0)
      cap:SetColorTexture(0.12, 1, 0.6, 0.2)
      caps[i] = cap
    end
    local x, y = point.x * width, -point.y * height
    cap.changed = resized or cap.x ~= x or cap.y ~= y or i > caps.used
    if cap.changed then
      cap.x, cap.y = x, y
      cap:SetSize(2 * rx, 2 * ry)
      cap:SetPoint("CENTER", map, "TOPLEFT", x, y)
      cap:Show()
    end
  end

  -- A drag only changes one disk and the legs that touch it.
  local n = count > 2 and count or math.max(0, count - 1)
  for i = 1, n do
    local p, q = caps[i], caps[i == count and 1 or i + 1]
    if p.changed or q.changed or count ~= caps.used then
      local strip = legs[i]
      if not strip then
        strip = map:CreateTexture(nil, "BORDER")
        strip:SetColorTexture(0.12, 1, 0.6, 0.2)
        legs[i] = strip
      end
      Leg(strip, p, q, rx, ry)
    end
  end
  Trim(legs, n)
  Trim(caps, count)
end

local function Marker(map, markers, i, spawn, width, height)
  local dot = markers[i]
  if not dot then
    -- Leave a visible rim around an 8-pixel editing handle.
    dot = H.MapDisk(map, "ARTWORK", 1)
    dot:SetSize(14, 14)
    markers[i] = dot
  end
  local x, y = spawn.x * width, -spawn.y * height
  if dot.x ~= x or dot.y ~= y then
    dot.x, dot.y = x, y
    dot:SetPoint("CENTER", map, "TOPLEFT", x, y)
  end
  if i > markers.used then dot:Show() end
  return dot
end

local colors = {
  blocked = {0.72, 0.74, 0.78}, unreachable = {1, 0.52, 0.08}, pending = {0.18, 0.62, 1},
}

function H.DiscoveryMarker(map, pool, i, site, state)
  local dot = Marker(map, pool, i, site, map:GetWidth(), map:GetHeight())
  if dot.state ~= state then
    local color = colors[state]
    dot:SetColorTexture(color[1], color[2], color[3], 1)
    dot.state = state
  end
end

function H.DrawCorridor(map, spawns, points, widthYards, heightYards, radiusYards, flags, icons)
  local band = map.corridor
  if not band then
    band = {caps = {used = 0}, legs = {used = 0}, markers = {used = 0}}
    map.corridor = band
  end
  local width, height = map:GetWidth(), map:GetHeight()
  Shade(map, band, points, width, height, radiusYards * width / widthYards, radiusYards * height / heightYards)
  local markers = band.markers
  for i, spawn in ipairs(spawns) do
    local dot = Marker(map, markers, i, spawn, width, height)
    local covered = not not flags[i]
    dot:SetShown(not (covered and icons and icons[spawn]))
    if dot.covered ~= covered then
      dot.covered = covered
      if covered then dot:SetColorTexture(0.14, 1, 0.42, 1)
      else dot:SetColorTexture(1, 0.16, 0.14, 1) end
    end
  end
  Trim(markers, #spawns)
end
