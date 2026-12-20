local _, addonTable = ...
local H = addonTable.Harvest
local R = H.Routes
local modes = {"Exact", "Conservative", "Balanced", "Aggressive", "Custom"}
local fraction = {Exact = 1, Conservative = 0.5, Balanced = 0.75, Aggressive = 0.95, Custom = 1}
local limit = 500

-- The minimap zoom radius does not tell us when the client reveals a herb.
local function DefaultRadius() return H.settings().detectionYards or 0 end
H.module.options.args.detectionYards = {type = "range", name = "Herb detection range (yards)",
  desc = "Set your observed tracking distance, not the minimap size. Zero keeps new routes exact.",
  order = 7, min = 0, max = limit, step = 1, get = DefaultRadius,
  set = function(_, value) H.settings().detectionYards = value end}

function R.DefaultPlan(map)
  local radius = DefaultRadius()
  return radius > 0 and H.MapYards(map) and "Balanced" or "Exact", radius
end

local function Validate(map, mode, radius)
  if not radius or radius < 0 or radius > limit or radius ~= math.floor(radius) then
    return "Enter a whole number from 0 to " .. limit .. " yards."
  end
  if mode ~= "Exact" then
    if radius == 0 then return "Enter a detection distance in yards or choose Exact." end
    if not H.MapYards(map) then return "Zone size unavailable. Choose Exact for this map." end
  end
end

local function Calculate(spawns, mode, radius)
  local width, height = H.MapYards(spawns[1].map)
  return R.OptimizeCoverage(spawns, width, height, mode == "Exact" and 0 or radius * fraction[mode])
end

function R.Plan(route, spawns, mode, radius)
  if not mode then mode, radius = R.DefaultPlan(route.map) end
  radius = radius or DefaultRadius()
  local err = Validate(route.map, mode, radius)
  if err then return nil, err end
  local points = Calculate(spawns, mode, radius)
  route.mode, route.radius, route.spawns = mode, radius, spawns
  route.points, route.closed = points, #points > 2
  return route
end

local function RadiusText(mode, radius)
  if not radius or radius <= 0 or radius > limit then return "Range not set" end
  local used = radius * fraction[mode]
  return ("%g yd (%d%%)"):format(used, fraction[mode] * 100)
end

-- Use the same inset edge on the map tools, planner buttons and numeric field.
local function Face(owner, shade)
  local edge = owner:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  local fill = owner:CreateTexture(nil, "BORDER")
  fill:SetPoint("TOPLEFT", 1, -1)
  fill:SetPoint("BOTTOMRIGHT", -1, 1)
  local function Paint()
    local theme = H.themes[H.settings().theme]
    local base, accent = theme.base, theme.accent
    local amount = shade == "primary" and 0.31 or shade == "input" and 0 or 0.105
    edge:SetColorTexture(accent[1], accent[2], accent[3], shade == "primary" and 0.85 or 0.36)
    fill:SetColorTexture(base[1] + (accent[1] - base[1]) * amount,
      base[2] + (accent[2] - base[2]) * amount, base[3] + (accent[3] - base[3]) * amount, 1)
  end
  Paint()
  owner:SetScript("OnShow", Paint)
end

function R.Button(parent, text, x, width, click, y, primary)
  local button = H.Action(parent, text, x, width, click, y)
  Face(button, primary and "primary")
  local hover = button:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(1, 1, 1, 0.16)
  return button
end

local function Section(parent, y, height, title)
  local block = parent:CreateTexture(nil, "BACKGROUND")
  block:SetPoint("TOPLEFT", 9, y)
  block:SetPoint("TOPRIGHT", -9, y)
  block:SetHeight(height)
  block:SetColorTexture(1, 1, 1, 0.055)
  local heading = H.Label(parent, "GameFontNormalSmall", "TOPLEFT", 18, y - 8, title)
  return heading
end

function R.PlanControls(parent, y, changed)
  local c = CreateFrame("Frame", nil, parent)
  c:SetPoint("TOPLEFT", 16, y)
  c:SetSize(514, 26)
  local function Refresh()
    local value = tonumber(c.radius:GetText())
    c.mode:SetText(modes[c.index])
    c.range:SetText(RadiusText(modes[c.index], value))
    c.thumb:SetPoint("CENTER", c.slider, "LEFT", math.min(1, (value or 0) / limit) * 84, 0)
    if not c.loading then changed() end
  end
  c.mode = R.Button(c, "", -393, 121, function()
    c.index = c.index % #modes + 1
    Refresh()
  end, 0)
  H.Label(c, "GameFontHighlightSmall", "TOPLEFT", 131, -6, "Detection (yd)")
  c.range = H.Label(c, "GameFontNormalSmall", "TOPLEFT", 335, -6)
  local box = CreateFrame("EditBox", nil, c)
  c.radius = box
  box:SetPoint("TOPLEFT", 257, 0)
  box:SetSize(48, 22)
  box:SetFont(STANDARD_TEXT_FONT, 12, "")
  box:SetTextInsets(6, 6, 0, 0)
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(3)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  box:SetScript("OnEnterPressed", box.ClearFocus)
  Face(box, "input")
  c.index = 1
  c.slider = CreateFrame("Button", nil, c)
  c.slider:SetPoint("TOPLEFT", 428, 0)
  c.slider:SetSize(84, 22)
  local rail = c.slider:CreateTexture(nil, "BACKGROUND")
  rail:SetSize(84, 3)
  rail:SetPoint("CENTER")
  rail:SetColorTexture(1, 1, 1, 0.35)
  c.thumb = c.slider:CreateTexture(nil, "ARTWORK")
  c.thumb:SetSize(6, 14)
  c.thumb:SetColorTexture(0.36, 0.94, 0.66, 1)
  local function Slide(slider)
    local offset = GetCursorPosition() / slider:GetEffectiveScale() - slider:GetLeft()
    local value = math.floor(math.max(0, math.min(1, offset / slider:GetWidth())) * limit + 0.5)
    if tonumber(box:GetText()) ~= value then box:SetText(tostring(value)) end
  end
  local function Stop(slider) slider:SetScript("OnUpdate", nil) end
  c.slider:SetScript("OnMouseDown", function(slider)
    box:ClearFocus()
    Slide(slider)
    slider:SetScript("OnUpdate", Slide)
  end)
  c.slider:SetScript("OnMouseUp", Stop)
  c.slider:SetScript("OnHide", Stop)
  box:SetScript("OnTextChanged", Refresh)
  local function Adjust(delta)
    local value = tonumber(box:GetText()) or 0
    box:SetText(tostring(math.max(0, math.min(limit, value + delta))))
  end
  c.less = R.Button(c, "-", -261, 25, function() Adjust(-5) end, 0)
  c.more = R.Button(c, "+", -180, 25, function() Adjust(5) end, 0)
  function c:Set(mode, radius)
    self.loading = true
    for i, name in ipairs(modes) do if mode == name then self.index = i; break end end
    box:SetText(tostring(radius or 0))
    Refresh()
    self.loading = false
  end
  function c:Get() return modes[self.index], tonumber(box:GetText()) end
  return c
end

local function Travel(yards)
  return ("%.2f km  ·  %s"):format(yards * 0.0009144, H.Clock(math.floor(yards / 14 + 0.5)))
end

function R.DrawCoverage(frame)
  local p, route = frame.planning, frame.route
  if not route.spawns then H.HideCorridor(frame.map); return end
  local mode, radius = p.settings:Get()
  local width, height = H.MapYards(route.map)
  local err = Validate(route.map, mode, radius)
  p.note:SetText(err or (route.legacy and "Older route: saved waypoints stand in for original locations."
    or "Estimate at 100% mount speed (14 yd/s), without gathering or terrain."))
  if err or not width then
    H.HideCorridor(frame.map)
    p.count:SetText(err and "" or "Map scale unavailable. Distances and coverage are unknown.")
    p.exact:SetText("")
    p.current:SetText("")
    p.saved:SetText("")
    return
  end
  local range = radius * fraction[mode]
  local spawns, points = route.spawns, frame.points
  local count, distance = R.MeasureCoverage(spawns, points, width, height, range, p.flags)
  if not p.baseline then
    local _, exact = R.MeasureCoverage(spawns, spawns, width, height, 0)
    p.baseline = exact
  end
  local baseline = p.baseline
  p.count:SetText(("%d known   ·   |cff6aff90%d covered|r   ·   |cffff7060%d missed|r   ·   %.1f%%"):format(
    #spawns, count, #spawns - count, count * 100 / #spawns))
  p.exact:SetText(("Exact: %d points  ·  %s  ·  100%%"):format(#spawns, Travel(baseline)))
  p.current:SetText(("Preview: %d points  ·  %s  ·  %.1f%%"):format(#points, Travel(distance), count * 100 / #spawns))
  local delta = baseline - distance
  if baseline <= 0 then
    p.saved:SetText("")
  elseif math.abs(delta) < baseline * 0.0005 then
    p.saved:SetText("Same distance")
  else
    p.saved:SetText(("%.1f%% %s"):format(math.abs(delta) * 100 / baseline, delta > 0 and "shorter" or "longer"))
  end
  if p.show then H.DrawCorridor(frame.map, spawns, points, width, height, range, p.flags)
  else H.HideCorridor(frame.map) end
end

function R.CreatePlanning(frame, beginEdit)
  local p = CreateFrame("Frame", nil, frame)
  frame.planning = p
  p:SetPoint("TOPLEFT", 0, -473)
  p:SetSize(546, 208)
  p.flags = {}
  p.settingsTitle = Section(p, 0, 87, "ROUTE SETTINGS")
  p.settings = R.PlanControls(p, -25, function() R.DrawCoverage(frame) end)
  p.coverageTitle = Section(p, -94, 86, "COVERAGE")
  p.count = H.Label(p, "GameFontHighlight", "TOPLEFT", 18, -119)
  p.exact = H.Label(p, "GameFontHighlightSmall", "TOPLEFT", 18, -141)
  p.current = H.Label(p, "GameFontHighlightSmall", "TOPLEFT", 18, -160)
  p.saved = H.Label(p, "GameFontNormal", "TOPRIGHT", -19, -159)
  p.note = H.Label(p, "GameFontHighlightSmall", "TOPLEFT", 18, -187)
  p.note:SetTextColor(0.78, 0.82, 0.83)
  p.toggle = R.Button(p, "", -18, 121, function()
    p.show = not p.show
    p.toggle:SetText(p.show and "Hide coverage" or "Show coverage")
    R.DrawCoverage(frame)
  end, -99)
  p.recommended = R.Button(p, "Use recommended", -367, 161, function()
    local radius = R.RecommendedRadius()
    if not radius then
      p.note:SetText("No recommendation yet. Open Routes > Calibrate range to collect sightings.")
      return
    end
    local mode = p.settings:Get()
    if mode == "Exact" then mode = "Balanced" end
    local err = Validate(frame.route.map, mode, radius)
    if err then p.note:SetText(err); return end
    if not frame.undoStack then beginEdit() end
    if mode ~= frame.mode or radius ~= frame.radius then
      table.insert(frame.undoStack, {settingsOnly = true, mode = frame.mode, radius = frame.radius})
    end
    frame.mode, frame.radius = mode, radius
    p.settings:Set(mode, radius)
    frame.redraw()
    p.note:SetText(radius .. " yd  ·  " .. mode .. ". Save points to keep this path, or Recalculate first.")
  end, -56)
  p.rebuild = R.Button(p, "Recalculate", -18, 154, function()
    local mode, radius = p.settings:Get()
    if Validate(frame.route.map, mode, radius) then return end
    if not frame.undoStack then beginEdit() end
    table.insert(frame.undoStack, {points = frame.points, mode = frame.mode, radius = frame.radius})
    frame.points = Calculate(frame.route.spawns, mode, radius)
    frame.mode, frame.radius = mode, radius
    frame.redraw()
  end, -56, true)
  p.default = R.Button(p, "Set default range", -198, 161, function()
    local _, radius = p.settings:Get()
    local err = Validate(frame.route.map, "Exact", radius)
    if err then p.note:SetText(err); return end
    H.settings().detectionYards = radius
    p.note:SetText(radius > 0 and "New routes will use Balanced with this detection distance." or "New routes will use Exact.")
  end, -56)
end

function R.ResetPlanning(frame)
  local p, route = frame.planning, frame.route
  local enabled = route.spawns ~= nil
  local height = enabled and 681 or 478
  frame:SetHeight(height)
  frame:SetScale(math.min(1, UIParent:GetHeight() / height, UIParent:GetWidth() / frame:GetWidth()))
  p:SetShown(enabled)
  if enabled then
    local accent = H.themes[H.settings().theme].accent
    p.settingsTitle:SetTextColor(unpack(accent))
    p.coverageTitle:SetTextColor(unpack(accent))
    p.baseline, p.show = nil, true
    p.toggle:SetText("Hide coverage")
    p.settings:Set(route.mode, route.radius or DefaultRadius())
  end
end
