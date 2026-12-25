-- Select seasonal crest artwork and animate the matching header effects.
local _, addonTable = ...
local H = addonTable.Harvest
local path = H.artPath
local classic, seasonal = path .. "HerbCrests", path .. "HerbSeasons"
local offsets = {forest = 0, dusk = 0.25, frost = 0.5, ember = 0.75}
local sin, pi = math.sin, math.pi

-- Positions use the same 322 x 76 header as the painted crests, with y measured down from the top.
local function Place(frame, i, x, y, alpha)
  local sprite = frame.motes[i]
  sprite:SetPoint("CENTER", frame, "TOP", x, -y)
  sprite:SetAlpha(alpha)
end

local function Moonwell(frame, t)
  for i = 1, 2 do
    local u = (t * 0.55 + i * 0.5) % 1
    frame.motes[i]:SetSize(9 + 40 * u, 2 + 6 * u)
    Place(frame, i, 0, 60, 0.65 * sin(pi * u))
  end
  for i = 3, 6 do
    local u = (t * 0.28 + i * 0.25) % 1
    local x = (i % 2 == 0 and 1 or -1) * (14 + 18 * u)
    Place(frame, i, x + 4 * sin(9 * u + i), 60 - 34 * u, sin(pi * u))
  end
end

local function Drift(frame, t)
  for i = 1, 6 do
    local u = (t * (0.17 + i * 0.015) + i / 6) % 1
    local x = (i - 3.5) * 15 + 9 * sin(7 * u + i)
    Place(frame, i, x, 26 + 44 * u, 0.9 * sin(pi * u))
  end
end

local function Dream(frame, t)
  local pulse = 0.5 + 0.45 * sin(2 * t)
  Place(frame, 1, -33, 51, pulse)
  Place(frame, 2, 33, 51, 1 - pulse)
  for i = 3, 6 do
    local x = (i % 2 == 0 and 27 or -27) + 16 * sin(1.4 * t + i)
    Place(frame, i, x, 45 + 14 * sin(t * 2 + 2 * i), 0.6 + 0.4 * sin(4 * t + i))
  end
end

local function Lotus(frame, t)
  for i = 1, 6 do
    local u = (t * 0.34 + i / 6) % 1
    Place(frame, i, (8 + 28 * u) * sin(6 * u + i), 64 - 37 * u, sin(pi * u))
  end
end

local function Celestial(frame, t)
  for i = 1, 2 do
    local u = (t * 0.3 + 0.5 * i) % 1
    if u < 0.32 then
      u = u / 0.32
      Place(frame, i, (i == 1 and 1 or -1) * (46 - 84 * u), 27 + 33 * u, sin(pi * u))
      frame.motes[i]:Show()
    else
      frame.motes[i]:Hide()
    end
  end
end

-- The atlas holds six full-width crests, then two rows of four square sprites.
local ripple, wisp, petal, rune, firefly, leaf, mote, meteor = 0, 1, 2, 3, 4, 5, 6, 7
local function Season(key, name, base, accent, row, animate, ...)
  H.themeNames[key] = name
  H.themes[key] = {base = base, accent = accent, top = row / 8, animate = animate, sprites = {...}}
end

Season("moonwell", "Moonwell", {0.035, 0.075, 0.145}, {0.54, 0.93, 1}, 0, Moonwell,
  ripple, ripple, wisp, wisp, wisp, wisp)
Season("garden", "Enchanted Garden", {0.115, 0.045, 0.09}, {1, 0.66, 0.8}, 1, Drift,
  petal, petal, petal, petal, petal, petal)
Season("dream", "Emerald Dream", {0.02, 0.11, 0.067}, {0.59, 1, 0.62}, 2, Dream,
  rune, rune, firefly, firefly, firefly, firefly)
Season("autumn", "Autumn", {0.135, 0.063, 0.03}, {1, 0.73, 0.31}, 3, Drift,
  leaf, leaf, leaf, leaf, leaf, leaf)
Season("lotus", "Black Lotus", {0.09, 0.025, 0.12}, {0.89, 0.67, 1}, 4, Lotus,
  mote, mote, mote, mote, mote, mote)
Season("celestial", "Celestial", {0.05, 0.05, 0.155}, {1, 0.94, 0.62}, 5, Celestial,
  meteor, meteor)

local function ConfigureSprite(frame, i, cell)
  local sprite = frame.motes[i]
  if not sprite then
    sprite = frame:CreateTexture(nil, "ARTWORK")
    sprite:SetTexture(seasonal)
    frame.motes[i] = sprite
  end
  local left, top = cell % 4 / 4, cell < 4 and 0.75 or 0.875
  local right = left + 0.25
  if i % 2 == 0 then left, right = right, left end
  sprite:SetTexCoord(left, right, top, top + 0.125)
  sprite:SetBlendMode((cell == petal or cell == leaf) and "BLEND" or "ADD")
  if cell == meteor then
    sprite:SetSize(30, 18)
  elseif cell == rune then
    sprite:SetSize(13, 13)
  else
    local size = 8 + i % 3 * 2
    sprite:SetSize(size, size)
  end
  sprite:Show()
end

-- Static previews sample the same atlas rows as the full tracker, without starting animations.
local function CrestRegion(key)
  local theme = H.themes[key]
  local top = theme.top or offsets[key]
  return theme.top and seasonal or classic, top, top + (theme.top and 0.125 or 0.25)
end

function H.PreviewCrest(button, key)
  local texture, top, bottom = CrestRegion(key)
  local art = button:CreateTexture(nil, "BACKGROUND", nil, -4)
  art:SetSize(54, 20)
  art:SetPoint("LEFT", 3, 0)
  art:SetTexture(texture)
  art:SetTexCoord(0.18, 0.82, top, bottom)
  return art
end

local function CreateCrest(panel)
  local art = panel:CreateTexture(nil, "ARTWORK")
  art:SetSize(322, 76)
  art:SetPoint("TOP")
  return art
end

-- Stretch the sides of a wide header, not the emblem or its animated stars.
local function CreateCrestWings(panel)
  local center = panel.crest
  center:SetWidth(161)
  center:SetPoint("TOP", 0, -2)
  local left = panel:CreateTexture(nil, "ARTWORK")
  left:SetPoint("TOPLEFT", 2, -2)
  left:SetPoint("BOTTOMRIGHT", center, "BOTTOMLEFT")
  local right = panel:CreateTexture(nil, "ARTWORK")
  right:SetPoint("TOPLEFT", center, "TOPRIGHT")
  right:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", -2, -78)
  panel.crestLeft, panel.crestRight = left, right
end

function H.CreateHeaderArt(panel, pickupGlow, wide)
  panel.crest = CreateCrest(panel)
  if wide then CreateCrestWings(panel) end
  if pickupGlow then
    panel.glow = CreateCrest(panel)
    panel.glow:SetBlendMode("ADD")
    panel.glow:Hide()
  end
  panel.lights = H.CreateLights(panel)
end

function H.ApplyCrest(panel, key)
  local grey = H.settings().greyscale or false
  if panel.crestKey == key and panel.crestGrey == grey then return end
  panel.crestKey, panel.crestGrey = key, grey
  local theme = H.themes[key]
  local texture, top, bottom = CrestRegion(key)
  local center = panel.crest
  center:SetTexture(texture)
  center:SetDesaturated(grey)
  if panel.crestLeft then
    local left, right = panel.crestLeft, panel.crestRight
    left:SetTexture(texture)
    center:SetTexCoord(0.25, 0.75, top, bottom)
    left:SetTexCoord(0, 0.25, top, bottom)
    right:SetTexture(texture)
    right:SetTexCoord(0.75, 1, top, bottom)
    left:SetDesaturated(grey)
    right:SetDesaturated(grey)
  else
    center:SetTexCoord(0, 1, top, bottom)
  end
  if panel.glow then
    panel.glow:SetTexture(texture)
    panel.glow:SetTexCoord(0, 1, top, bottom)
    panel.glow:SetDesaturated(grey)
  end

  local frame = panel.lights
  frame.season = theme.animate
  if theme.sprites then
    frame.motes = frame.motes or {}
    for i, cell in ipairs(theme.sprites) do
      ConfigureSprite(frame, i, cell)
      frame.motes[i]:SetDesaturated(grey)
    end
    frame.season(frame, frame.time)
  end
  if frame.motes then
    for i = (theme.sprites and #theme.sprites or 0) + 1, #frame.motes do frame.motes[i]:Hide() end
  end
end

function H.UpdateSeason(frame, t)
  if frame.season then frame.season(frame, t) end
end
