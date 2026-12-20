local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local modes = {"Route", "Nodes", "Gold", "Travel time", "Gold / min", "Dry stretches", "Herb", "Compare"}
local cols, rows = 24, 16
local empty = {}

local function Cell(cells, x, y)
  local col, row = math.min(cols - 1, math.floor(x * cols)), math.min(rows - 1, math.floor(y * rows))
  local key = row * cols + col
  if not cells[key] then cells[key] = {x = col, y = row, seconds = 0, value = 0, count = 0} end
  return cells[key]
end

-- Split travel across cells. Standing still belongs to the recorded position;
-- unobserved time between maps or after a teleport doesn't belong to either.
local function Travel(cells, route, map)
  for i, p in ipairs(route) do
    if p.map == map then
      local start = p.stop or p.t
      if start > p.t then
        local cell = Cell(cells, p.x, p.y)
        cell.seconds = cell.seconds + start - p.t
      end
      local q = route[i + 1]
      if q and q.map == map and not q.gap and q.t > start then
        local dx, dy = q.x - p.x, q.y - p.y
        local n = math.max(1, math.ceil(2 * math.max(math.abs(dx) * cols, math.abs(dy) * rows)))
        for k = 1, n do
          local f = (k - 0.5) / n
          local cell = Cell(cells, p.x + f * dx, p.y + f * dy)
          cell.seconds = cell.seconds + (q.t - start) / n
        end
      end
    end
  end
end

local function Accumulate(a, log, cells, map, mode)
  if mode == 4 or mode == 5 then Travel(cells, log.route, map) end
  if mode == 4 then return end
  for _, e in ipairs(H.View(log).pickups) do
    local point = log.route[e.point]
    if point and point.map == map then
      local cell = Cell(cells, point.x, point.y)
      if mode == 2 and e.node then cell.count = cell.count + 1 end
      if mode == 7 and e.id == a.herb then cell.count = cell.count + e.count end
      if mode == 3 or mode == 5 then
        if e.price then cell.value = cell.value + e.count * e.price else cell.missing = true end
      end
    end
  end
end

local function PositionTile(map, tile)
  local cw, ch = map:GetWidth() / cols, map:GetHeight() / rows
  tile:SetSize(cw - 1, ch - 1)
  tile:SetPoint("TOPLEFT", map, "TOPLEFT", tile.col * cw, -tile.row * ch)
end

local function Heat(cells, a, mode)
  local peak, used = 0, 0
  for _, cell in pairs(cells) do
    if mode == 4 then cell.weight = cell.seconds
    elseif mode == 5 then cell.weight = cell.seconds > 0 and cell.value * 60 / cell.seconds or 0
    elseif mode == 3 then cell.weight = cell.value
    else cell.weight = cell.count end
    peak = math.max(peak, cell.weight)
  end
  for _, cell in pairs(cells) do
    if cell.weight > 0 then
      used = used + 1
      local tile = a.tiles[used]
      if not tile then
        tile = CreateFrame("Frame", nil, a.map)
        a.map.EnablePan(tile)
        tile.color = tile:CreateTexture(nil, "ARTWORK")
        tile.color:SetAllPoints()
        tile:SetScript("OnEnter", function(frame)
          GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
          GameTooltip:SetText(frame.detail)
          GameTooltip:Show()
        end)
        local function Leave(frame) if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end end
        tile:SetScript("OnLeave", Leave)
        tile:SetScript("OnHide", Leave)
        a.tiles[used] = tile
      end
      local f = math.sqrt(cell.weight / peak)
      tile.color:SetColorTexture(1, 0.93 - 0.8 * f, 0.06, 0.26 + 0.54 * f)
      tile.col, tile.row = cell.x, cell.y
      PositionTile(a.map, tile)
      if mode == 4 then tile.detail = H.Clock(cell.seconds) .. " recorded"
      elseif mode == 5 then tile.detail = H.Money(cell.weight, cell.missing) .. "/min  ·  " .. H.Clock(cell.seconds)
      elseif mode == 3 then tile.detail = H.Money(cell.value, cell.missing) .. " at pickup"
      else tile.detail = cell.count .. (mode == 2 and " nodes" or " gathered") end
      tile:Show()
    end
  end
  a.legend:SetText(used > 0 and "Yellow to red: low to high. Hover for values." or "No matching positions on this map.")
end

-- Reuse the same normalized trail renderer on the playback and world maps.
function H.DrawGhost(parent, pool, route, map, r, g, b, used)
  local n = used or 0
  for i = 2, #route do
    local p, q = route[i - 1], route[i]
    if p.map == map and q.map == map and not q.gap then
      n = n + 1
      H.RouteLine(parent, pool, n, p.x, p.y, q.x, q.y, r, g, b, 0.85, 2)
    end
  end
  for i = n + 1, #pool do pool[i]:Hide() end
  return n
end

local function Dry(a, w, map)
  local used, last, k = 0, 0, 1
  local route = w.log.route
  for i = 2, #route do
    local p, q = route[i - 1], route[i]
    while w.pickups[k] and w.pickups[k].elapsed <= p.t do
      last = w.pickups[k].elapsed
      k = k + 1
    end
    if p.map == map and q.map == map and not q.gap then
      used = used + 1
      local dry = (p.stop or p.t) - last >= 90
      H.RouteLine(a.map, a.lines, used, p.x, p.y, q.x, q.y, dry and 1 or 0.25, dry and 0.18 or 1, 0.3, 0.95, 2)
    end
  end
  a.legend:SetText("Red: at least 90 seconds since a pickup.")
end

local function DrawLoop(w, a, map)
  local indexes = a.loops[map]
  if not indexes then
    a.legend:SetText("No herb loop on this map.")
    a.first:SetText("A loop needs at least two distinct herb locations with recorded coordinates in the same zone.")
    a.second:SetText(next(a.loops) and "Move the timeline to a zone with a loop." or "Gather herbs with route recording enabled, then try again.")
    return
  end
  local draft = a.drafts[map]
  local points = draft.points
  local width, height = H.MapYards(map)
  local distance, n = 0, 0
  local prev = draft.closed and points[#points]
  for _, p in ipairs(points) do
    if prev then
      n = n + 1
      H.RouteLine(a.map, a.lines, n, prev.x, prev.y, p.x, p.y, 1, 0.78, 0.18, 0.85, 2)
      if width then distance = distance + math.sqrt(((p.x - prev.x) * width)^2 + ((p.y - prev.y) * height)^2) end
    end
    prev = p
  end
  for i, p in ipairs(draft.spawns) do
    local dot = a.stops[i]
    if not dot then
      dot = a.map:CreateTexture(nil, "OVERLAY")
      dot:SetSize(6, 6)
      dot:SetColorTexture(0.35, 1, 0.55, 1)
      a.stops[i] = dot
    end
    dot:SetPoint("CENTER", a.map, "TOPLEFT", p.x * a.map:GetWidth(), -p.y * a.map:GetHeight())
    dot:Show()
  end
  local length = width and ("  ·  ~%.2f km"):format(distance * 0.0009144) or ""
  a.legend:SetText("Green: gathered herbs. Gold: suggested trail.")
  a.first:SetText(draft.mode .. "  ·  " .. #points .. " waypoints" .. length .. (#points == 2 and " one way" or " loop") .. "  ·  Does not account for terrain.")
  a.second:SetText("Save to Routes creates a separate trail for each zone. Choose which maps show it there.")
end

local function Clear(a)
  for _, tile in ipairs(a.tiles) do tile:Hide() end
  for _, dot in ipairs(a.stops) do dot:Hide() end
  for _, line in ipairs(a.lines) do line:Hide() end
  a.legend:SetText("")
  a.mapID = nil
end

local function Metrics(pickups, seconds)
  local last, longest, count, nodes, value, missing = 0, 0, 0, 0, 0, false
  for _, e in ipairs(pickups) do
    longest, last = math.max(longest, e.elapsed - last), e.elapsed
    if e.node then nodes = nodes + 1 end
    if e.id ~= 0 then count = count + e.count end
    if e.price then value = value + e.price * e.count else missing = true end
  end
  return H.Clock(seconds) .. "  ·  " .. nodes .. " nodes  ·  " .. count .. " items  ·  " .. H.Rate(value, seconds, missing)
    .. "/hr  ·  Longest dry: " .. H.Clock(math.max(longest, seconds - last))
end

local function Comparison(w, a, map)
  local n = H.DrawGhost(a.map, a.lines, w.log.route, map, 0.15, 1, 0.53)
  local other = a.other
  if not other then a.legend:SetText("Record another route to compare."); return end
  local total = H.DrawGhost(a.map, a.lines, other.route, map, 0.46, 0.65, 1, n)
  local s = H.View(other)
  a.legend:SetText(total > n and "Green: this route. Blue: comparison." or "Comparison route not on this map.")
  a.first:SetText("|cff54ff95A|r  " .. Metrics(w.pickups, w.duration))
  a.second:SetText("|cff80acffB|r  " .. Metrics(s.pickups, s.seconds))
end

local function Refresh(w)
  local a = w.analysis
  Clear(a)
  a.first:SetText("")
  a.second:SetText("")
  local mode = a.mode
  w:SetHeight(mode >= 8 and 558 or 514)
  a.toggle:SetShown(mode ~= 9)
  if mode ~= 9 then a.toggle:SetText("Overlay: " .. modes[mode]) end
  a.useLoop:SetShown(mode == 9 and next(a.loops) ~= nil)
  a.rebuild:SetShown(mode == 9)
  a.optimize:SetShown(mode == 9)
  H.UpdateGuideButtons(w)
  a.scope:SetShown(mode >= 2 and mode <= 5 or mode == 7)
  a.scope:SetText(a.all and "All sessions" or "This session")
  a.select:SetShown(mode == 7 or mode == 8)
  if mode == 7 then a.select:SetText(a.herbName or "No herbs")
  elseif mode == 8 then
    a.select:SetText(a.other and (date("%m-%d %H:%M", a.other.start) .. "  " .. H.FarmName(a.other)) or "No second route")
  end
  w.route:SetShown(mode == 1 and w.log.route ~= nil)
  w.redraw()
end

local function Cycle(w)
  local a = w.analysis
  if a.mode == 7 then
    local choices, found = {}, {}
    for _, log in ipairs(M.sessions) do
      if log.route and (a.all or log == w.log) then
        for _, e in ipairs(log.pickups) do
          if e.gathered and e.point and not found[e.id] then
            choices[#choices + 1] = e
            found[e.id] = #choices
          end
        end
      end
    end
    local e = choices[(found[a.herb] or 0) + 1] or choices[1]
    a.herb, a.herbName = e and e.id, e and e.name
  elseif a.mode == 8 then
    local first, nextLog, passed = nil, nil, not a.other
    for i = #M.sessions, 1, -1 do
      local log = M.sessions[i]
      if log ~= w.log and log.route then
        first = first or log
        if passed then nextLog = log; break end
        if log == a.other then passed = true end
      end
    end
    a.other = nextLog or first
  end
  Refresh(w)
end

local function Plan(w)
  local a = w.analysis
  a.mode = 9
  a.loops = H.BuildHerbLoops(w.log)
  a.drafts = H.Routes.LoopDrafts(w.log, a.loops)
  local seconds = w.time
  if not a.loops[w.map.mapID] then
    for _, point in ipairs(w.log.route) do
      if a.loops[point.map] then seconds = point.t; break end
    end
  end
  Refresh(w)
  w.seek(seconds)
end

function H.CreateAnalysis(w)
  local a = {map = w.map, tiles = {}, lines = {}, stops = {}, mode = 1}
  w.analysis = a
  a.plan = H.Action(w, "Plan herb loop", -30, 170, function()
    if a.mode == 9 then
      a.mode, a.loops, a.drafts = 1, nil, nil
      Refresh(w)
    else Plan(w) end
  end, -474)
  a.rebuild = H.Action(w, "Rebuild loop", -642, 157, function() Plan(w) end, -474)
  a.optimize = H.Action(w, "Optimize zone", -342, 143, function()
    local draft = a.drafts[w.map.mapID]
    if draft then H.Routes.Preview(draft, true, function() Refresh(w) end) end
  end, -474)
  a.toggle = H.Action(w, "Overlay: Route", -642, 157, function()
    a.mode = a.mode % #modes + 1
    Cycle(w)
  end, -474)
  a.scope = H.Action(w, "This session", -510, 126, function()
    a.all = not a.all
    if a.mode == 7 then a.herb = nil; Cycle(w) else Refresh(w) end
  end, -474)
  a.select = H.Action(w, "", -256, 250, function() Cycle(w) end, -474)
  a.legend = H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 546, -378)
  a.legend:SetWidth(252)
  a.legend:SetJustifyH("LEFT")
  a.first = H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 20, -509)
  a.second = H.Label(w, "GameFontHighlightSmall", "TOPLEFT", 20, -529)
end

function H.ResetAnalysis(w)
  local a = w.analysis
  Clear(a)
  a.mode, a.other, a.herb, a.all = 1, nil, nil, false
  a.loops, a.drafts = nil, nil
  a.optimize:Hide()
  a.plan:SetShown(w.log and w.log.route ~= nil or false)
  a.useLoop:Hide()
  a.rebuild:Hide()
  a.first:SetText("")
  a.second:SetText("")
  a.toggle:SetText("Overlay: Route")
  a.toggle:SetShown(w.log and w.log.route ~= nil or false)
  a.scope:Hide()
  a.select:Hide()
  w:SetHeight(514)
end

function H.DrawAnalysis(w)
  local a = w.analysis
  local mode = a.mode
  if mode == 1 then
    H.DrawRouteMap(w.map, w.log, w.pickups, w.time, w.full, w.seek)
    return
  end
  H.DrawRouteMap(w.map, w.log, empty, w.time, true, w.seek, true)
  local map = w.map.mapID
  if not map then return end
  if map == a.mapID then
    if a.level == w.map.level then return end
    if mode ~= 6 and mode ~= 8 and mode ~= 9 then
      for _, tile in ipairs(a.tiles) do
        if tile:IsShown() then PositionTile(w.map, tile) end
      end
      a.level = w.map.level
      return
    end
  end
  a.level = w.map.level
  Clear(a)
  a.mapID = map
  if mode == 6 then Dry(a, w, map)
  elseif mode == 8 then Comparison(w, a, map)
  elseif mode == 9 then DrawLoop(w, a, map)
  else
    local cells = {}
    if a.all then
      for _, log in ipairs(M.sessions) do
        if log.route then Accumulate(a, log, cells, map, mode) end
      end
    else Accumulate(a, w.log, cells, map, mode) end
    Heat(cells, a, mode)
  end
end
