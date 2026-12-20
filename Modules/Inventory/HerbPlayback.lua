local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local Clock, Money, Label, Action = H.Clock, H.Money, H.Label, H.Action
local WIDTH, TRACK = 816, 780
local speeds = {1, 5, 10, 30, 60}

-- Last event at or before the playhead. Several pickups can have the same timestamp.
local function Find(list, field, seconds)
  local lo, hi = 0, #list
  while lo < hi do
    local mid = math.ceil((lo + hi) / 2)
    if list[mid][field] <= seconds then lo = mid else hi = mid - 1 end
  end
  return lo
end

function H.RoutePosition(route, seconds)
  if not route then return 0 end
  local i = Find(route, "t", seconds)
  local a, b = route[i], route[i + 1]
  if not a then return 0 end
  local start = a.stop or a.t
  if a.ended and seconds >= a.ended and seconds > start then return i end
  if seconds <= start or not b then return i, a.x, a.y, a.map end
  if b.gap or a.map ~= b.map then return i end
  local f = (seconds - start) / (b.t - start)
  return i, a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, a.map
end

function H.RarePickup(entry)
  return entry.id == 13468 or (entry.price and entry.price * entry.count >= (H.settings().burstCopper or 100000))
end

local function Stats(pickups)
  local totals = {[0] = {value = 0, count = 0, nodes = 0}}
  for i, entry in ipairs(pickups) do
    local prev = totals[i - 1]
    totals[i] = {value = prev.value + entry.count * (entry.price or 0), missing = prev.missing or not entry.price,
      count = prev.count + (entry.id == 0 and 0 or entry.count), nodes = prev.nodes + (entry.node and 1 or 0)}
  end
  return totals
end
H.PlaybackStats = Stats

local function Distances(route)
  if not route then return end
  local distances = {0}
  for i = 2, #route do
    local a, b = route[i - 1], route[i]
    local yards = 0
    if not b.gap and a.map == b.map then
      local width, height = H.MapYards(a.map)
      if not width then return end
      yards = math.sqrt(((b.x - a.x) * width)^2 + ((b.y - a.y) * height)^2)
    end
    distances[i] = distances[i - 1] + yards
  end
  return distances
end

local function Play(w, playing)
  w.playing = playing and w.duration > 0
  w.play:SetText(w.playing and "Pause" or "Play")
end

local function DrawStats(w, index)
  local stats = w.totals[index]
  local last = w.pickups[index]
  w.value:SetText(Money(stats.value, stats.missing))
  w.quantity:SetText(stats.count .. (w.all and " items" or " herbs") .. "   ·   " .. stats.nodes .. " nodes")
  w.zone:SetText(last and last.zone or "No pickups yet")
  for i, row in ipairs(w.recent) do
    local e = w.pickups[index + 1 - i]
    row:SetShown(e ~= nil)
    if e then
      row.at = e.elapsed
      row.name:SetText(Clock(e.elapsed) .. "  " .. e.name .. (e.id == 0 and "" or " x" .. e.count))
      row.price:SetText(e.price and Money(e.price * e.count) or "No price")
    end
  end
end

local function Seek(w, seconds)
  local t = math.max(0, math.min(seconds, w.duration))
  w.time = t
  if t >= w.duration then Play(w, false) end
  local index = Find(w.pickups, "elapsed", t)
  local changed = index ~= w.index
  if changed then
    w.index = index
    DrawStats(w, index)
  end
  if changed or math.floor(t) ~= w.second then
    w.second = math.floor(t)
    local stats, last = w.totals[index], w.pickups[index]
    w.clock:SetText(Clock(t) .. " / " .. Clock(w.duration))
    w.rate:SetText(H.Rate(stats.value, t, stats.missing) .. " / hr")
    w.since:SetText(last and ("Last pickup: " .. Clock(t - last.elapsed) .. " ago") or "")
    if w.distances then
      local i = Find(w.log.route, "t", t)
      local yards = w.distances[i] or 0
      w.distance:SetText(("Route: ~%.2f km"):format(yards * 0.0009144))
    end
  end
  local progress = w.duration > 0 and t / w.duration or 0
  w.thumb:SetPoint("CENTER", w.track, "LEFT", TRACK * progress, 0)
  w.progress:SetWidth(math.max(1, TRACK * progress))
  H.DrawAnalysis(w)
end

local function Step(w, direction)
  local i = w.index
  if direction < 0 then
    while i > 0 and w.pickups[i].elapsed >= w.time do i = i - 1 end
  else i = i + 1 end
  w.seek(w.pickups[i] and w.pickups[i].elapsed or (direction < 0 and 0 or w.duration))
end

local function Update(w, elapsed)
  if w.dragging then
    local x = GetCursorPosition() / w.track:GetEffectiveScale() - w.track:GetLeft()
    Seek(w, w.duration * x / TRACK)
  elseif w.playing then
    w.accum = w.accum + elapsed
    if w.accum < 1 / 30 then return end
    local dt = w.accum
    w.accum = 0
    Seek(w, w.time + dt * speeds[w.speedIndex])
  end
end

local function Strip(parent, layer, r, g, b, alpha)
  local texture = parent:CreateTexture(nil, layer)
  texture:SetColorTexture(r, g, b, alpha)
  return texture
end

local function Timeline(w)
  local track = CreateFrame("Button", nil, w)
  w.track = track
  track:SetPoint("TOPLEFT", 18, -413)
  track:SetSize(TRACK, 24)
  local rail = Strip(track, "BACKGROUND", 1, 1, 1, 0.2)
  rail:SetSize(TRACK, 5)
  rail:SetPoint("LEFT")
  w.progress = Strip(track, "BORDER", 0.35, 0.86, 0.64, 1)
  w.progress:SetHeight(5)
  w.progress:SetPoint("LEFT")
  w.thumb = Strip(track, "OVERLAY", 1, 1, 1, 1)
  w.thumb:SetSize(5, 19)
  w.ticks = {}
  track:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    Play(w, false)
    w.dragging = true
    Update(w, 0)
  end)
  track:SetScript("OnMouseUp", function() w.dragging = false end)
end

local function MarkPickups(w)
  local used, last = 0, -1
  for _, e in ipairs(w.pickups) do
    local x = w.duration > 0 and math.floor(TRACK * e.elapsed / w.duration) or 0
    if x > last then
      used, last = used + 1, x
      local tick = w.ticks[used]
      if not tick then
        tick = Strip(w.track, "ARTWORK", 1, 0.82, 0.4, 0.85)
        tick:SetSize(1, 9)
        w.ticks[used] = tick
      end
      tick:SetHeight(H.RarePickup(e) and 15 or 8)
      tick:SetPoint("BOTTOM", w.track, "LEFT", x, 1)
      tick:Show()
    end
  end
  for i = used + 1, #w.ticks do w.ticks[i]:Hide() end
end

-- Reserve room for the taller route comparison view even when it isn't open.
local function WindowScale(scale)
  return math.min(math.max(0.7, scale), UIParent:GetWidth() / WIDTH, UIParent:GetHeight() / 558)
end

local function CreateResizeHandle(w)
  local handle = CreateFrame("Frame", nil, w)
  w.resize = handle
  handle:SetSize(20, 20)
  handle:SetPoint("BOTTOMRIGHT", -2, 2)
  handle:SetFrameLevel(w:GetFrameLevel() + 6)
  handle:EnableMouse(true)
  local grip = handle:CreateTexture(nil, "ARTWORK")
  grip:SetAllPoints()
  local texture = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"
  grip:SetTexture(texture .. "Up")
  handle:SetScript("OnEnter", function() grip:SetTexture(texture .. "Highlight") end)
  handle:SetScript("OnLeave", function() grip:SetTexture(texture .. "Up") end)
  local start, x0, y0, left, top
  local function Resize()
    local x, y = GetCursorPosition()
    local dx, dy = (x - x0) / WIDTH, (y0 - y) / w:GetHeight()
    local delta = math.abs(dx) > math.abs(dy) and dx or dy
    local scale = WindowScale(start + delta / UIParent:GetEffectiveScale())
    if scale == w:GetScale() then return end
    w:SetScale(scale)
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left / scale, top / scale)
  end
  local function Stop()
    if not start then return end
    handle:SetScript("OnUpdate", nil)
    H.settings().playbackScale = w:GetScale()
    start = nil
  end
  handle:SetScript("OnMouseDown", function(_, button)
    if button == "RightButton" then
      H.settings().playbackScale = nil
      w:SetScale(WindowScale(1))
      return
    end
    if button ~= "LeftButton" then return end
    start = w:GetScale()
    left = w:GetLeft() * start - UIParent:GetLeft()
    top = w:GetTop() * start - UIParent:GetTop()
    x0, y0 = GetCursorPosition()
    handle:SetScript("OnUpdate", Resize)
  end)
  handle:SetScript("OnMouseUp", Stop)
  handle:SetScript("OnHide", Stop)
end

local function CreateWindow()
  local w = CreateFrame("Frame", nil, UIParent)
  w:SetSize(WIDTH, 514)
  w:SetPoint("CENTER")
  -- Keep the whole window above History, including its nested row buttons.
  w:SetFrameStrata("FULLSCREEN_DIALOG")
  w:SetClampedToScreen(true)
  w:SetMovable(true)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", w.StartMoving)
  w:SetScript("OnDragStop", w.StopMovingOrSizing)
  CreateResizeHandle(w)
  w.bg = Strip(w, "BACKGROUND", 0, 0, 0, 1)
  w.bg:SetAllPoints()
  w.title = Label(w, "GameFontNormalLarge", "TOPLEFT", 18, -14)
  w.title:SetWidth(350)
  w.title:SetJustifyH("LEFT")
  w.title:SetWordWrap(false)
  Action(w, "x", -8, 25, function() w:Hide() end, -9)
  w.map = H.CreateRouteMap(w)
  w.map.view:SetPoint("TOPLEFT", 18, -48)
  w.seek = function(seconds) Play(w, false); Seek(w, seconds) end
  w.redraw = function() Seek(w, w.time) end
  H.CreateAnalysis(w)
  H.CreateGuideButtons(w)
  w.zone = Label(w, "GameFontNormal", "TOPLEFT", 546, -51)
  w.value = Label(w, "GameFontNormalLarge", "TOPLEFT", 546, -75)
  w.rate = Label(w, "GameFontHighlight", "TOPLEFT", 546, -100)
  w.quantity = Label(w, "GameFontHighlight", "TOPLEFT", 546, -126)
  w.since = Label(w, "GameFontHighlightSmall", "TOPLEFT", 546, -149)
  w.distance = Label(w, "GameFontHighlightSmall", "TOPLEFT", 546, -169)
  Label(w, "GameFontNormal", "TOPLEFT", 546, -199, "Recent pickups")
  w.recent = {}
  for i = 1, 5 do
    local row = CreateFrame("Button", nil, w)
    row:SetSize(252, 30)
    row:SetPoint("TOPLEFT", 546, -217 - (i - 1) * 31)
    row.price = Label(row, "GameFontNormalSmall", "RIGHT", 0, 0)
    row.name = Label(row, "GameFontHighlightSmall", "LEFT", 0, 0)
    row.name:SetPoint("RIGHT", row.price, "LEFT", -5, 0)
    row.name:SetWordWrap(false)
    row.name:SetJustifyH("LEFT")
    row:SetScript("OnClick", function() w.seek(row.at) end)
    w.recent[i] = row
  end
  w.clock = Label(w, "GameFontHighlight", "TOP", 0, -395)
  Timeline(w)
  w.prev = Action(w, "Previous", -713, 85, function() Step(w, -1) end, -440)
  w.play = Action(w, "Play", -649, 62, function()
    if w.time == w.duration then Seek(w, 0) end
    Play(w, not w.playing)
  end, -440)
  w.next = Action(w, "Next", -587, 60, function() Step(w, 1) end, -440)
  w.speedIndex = 3
  w.speed = Action(w, "Speed: 10x", -456, 111, function(button)
    w.speedIndex = w.speedIndex % #speeds + 1
    button:SetText("Speed: " .. speeds[w.speedIndex] .. "x")
  end, -440)
  w.route = Action(w, "Show full route", -285, 151, function()
    w.full = not w.full
    w.route:SetText(w.full and "Follow player" or "Show full route")
    Seek(w, w.time)
  end, -440)
  w.remove = Action(w, "Trash trail", -115, 124, function()
    if w.confirming then
      local log = w.log
      w:Hide()
      H.Routes.TrashRecording(log)
    else
      w.confirming = true
      w.remove:SetText("Move to trash?")
      w.cancel:Show()
    end
  end, -9)
  w.cancel = Action(w, "Cancel", -38, 73, function()
    w.confirming = false
    w.remove:SetText("Trash trail")
    w.cancel:Hide()
  end, -9)
  w:SetScript("OnUpdate", Update)
  w:SetScript("OnHide", function()
    w.dragging, w.playing = false, false
    w.log, w.pickups, w.totals, w.distances = nil, nil, nil, nil
    H.ResetAnalysis(w)
    H.ResetRouteMap(w.map)
  end)
  w:Hide()
  return w
end

function H.OpenPlayback(log)
  H.SaveLog()
  local w = M.playback or CreateWindow()
  M.playback = w
  if w:IsShown() then w:Hide() end
  w:SetScale(WindowScale(H.settings().playbackScale or 1))
  local session = H.View(log)
  w.log, w.all, w.duration = log, session.allLoot, log.seconds
  -- Freeze the active pickup list while the live tracker keeps appending to it.
  if log == M.log then
    w.pickups = {}
    for i, e in ipairs(session.pickups) do w.pickups[i] = e end
  else w.pickups = session.pickups end
  w.totals, w.distances = Stats(w.pickups), Distances(log.route)
  w.index, w.second, w.accum = nil, nil, 0
  w.full, w.confirming = false, false
  H.ResetAnalysis(w)
  w.cancel:Hide()
  w.remove:SetText("Trash trail")
  w.remove:SetShown(log.route ~= nil)
  H.UpdateGuideButtons(w)
  w.route:SetText("Show full route")
  w.route:SetShown(log.route ~= nil)
  w.distance:SetText("")
  w.title:SetText("Playback  ·  " .. H.FarmName(log))
  local theme = H.themes[H.settings().theme]
  w.bg:SetColorTexture(theme.base[1], theme.base[2], theme.base[3], 1)
  w.title:SetTextColor(unpack(theme.accent))
  MarkPickups(w)
  w:Show()
  w.seek(0)
end
