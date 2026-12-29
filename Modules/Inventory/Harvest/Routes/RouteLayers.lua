-- Coordinate visible map layers and run one shared timer for selected routes.
local _, addonTable = ...
local H = addonTable.Harvest
local M, R, P, Q = H.module, H.Routes, H.MapPaint, H.MapReminders
local world, mini = {}, {}
local events, listening, timer, interval
local zone, ghost, overlay
local showBlocks
local worldCount, shared, visible = 0, 0, 0
local choices = {}

-- Keep temporary choices out of the saved visibility and layer settings.
function R.QuickChoice(map)
  return choices[map]
end

function R.SetQuickChoice(map, choice)
  if not map then return end
  local previous = R.QuickChoice(map)
  if previous == choice then return end
  if type(previous) == "table" then R.EndRunTracking(previous) end
  choices[map] = choice
  R.Changed()
end

function R.ResetQuickChoices()
  wipe(choices)
end

function R.LayerEnabled(route, map, gathering)
  if route.needsDetour then return false end
  local choice = R.QuickChoice(route.map)
  if choice then return choice == route or choice == "all" end
  local mode = route.visibility
  return mode == "always" or (mode == "zone" and route.map == map)
    or (mode == "gather" and not not gathering) or (mode == "manual" and route.enabled)
end

function R.VisibleCount()
  return visible
end

local function SetCount(count)
  if visible == count then return end
  visible = count
  R.UpdateCount()
end

-- Read the client's active tracking spells. A mixed route never changes them.
function R.GatherTracking()
  if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then return false end
  local spellName = C_Spell and C_Spell.GetSpellName
  local active = false
  for i = 1, C_Minimap.GetNumTrackingTypes() do
    local info = C_Minimap.GetTrackingInfo(i)
    if info and info.active then
      local lookup = not info.spellID and spellName and info.name
      local profession
      if info.spellID == 2383 or (lookup and info.name == spellName(2383)) then profession = "herbs"
      elseif info.spellID == 2580 or (lookup and info.name == spellName(2580)) then profession = "mining" end
      if profession then
        if active and active ~= profession then return "both" end
        active = profession
      end
    end
  end
  return active
end

local function HideWorld()
  if overlay and overlay.map then
    P.CancelWorld(overlay)
    overlay:Hide()
    overlay.map = nil
  end
  worldCount, shared = 0, 0
end

local showRange, showPaint, showReminders = false, false, false
local function DrawWorld(x, y, playerMap)
  local frame = WorldMapFrame
  if not frame or not frame:IsShown() then return HideWorld() end
  local map = frame:GetMapID()
  local canvas = frame.GetCanvas and frame:GetCanvas() or frame.ScrollContainer and frame.ScrollContainer.Child
  if not map or not canvas then return HideWorld() end
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  if w <= 0 or h <= 0 then return HideWorld() end
  if not overlay then
    overlay = CreateFrame("Frame", nil, canvas)
    overlay:EnableMouse(false)
    overlay.lines, overlay.used = {}, 0
    overlay.sites = {used = 0}
  end
  if overlay.canvas ~= canvas then
    if overlay.canvas then
      overlay:ClearAllPoints()
      overlay:SetParent(canvas)
    end
    overlay:SetAllPoints(canvas)
    overlay.canvas, overlay.map = canvas, nil
  end
  -- Map detail tiles can load after the first draw. Use the map's pin layer,
  -- and reapply it if the canvas resets its children's levels on reopening.
  local levels = frame.GetPinFrameLevelsManager and frame:GetPinFrameLevelsManager()
  local level = levels and levels:GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI") or canvas:GetFrameLevel() + 10
  if overlay:GetFrameLevel() ~= level then overlay:SetFrameLevel(level) end
  local cached = overlay.map == map and overlay.width == w and overlay.height == h
    and (not ghost or overlay.mode == M.mode)
  overlay.mode = M.mode
  overlay.map, overlay.width, overlay.height = map, w, h
  local ringVisible = R.DrawWorldRange(overlay, showRange and x, y, playerMap)
  local paintVisible = P.Draw(overlay, showPaint)
  local reminderVisible = (showReminders or overlay.reminders ~= nil) and Q.DrawWorld(overlay)
  if cached then
    overlay:SetShown(overlay.used > 0 or overlay.sites.used > 0 or ringVisible or paintVisible or reminderVisible)
    return
  end
  worldCount, shared = 0, 0
  local used, sites = 0, 0
  local showLetters = R.ShowSiteLetters()
  for _, route in ipairs(world) do
    if route.map == map then
      worldCount = worldCount + 1
      if map == zone and route.mini then shared = shared + 1 end
      local locations = showLetters and (route.spawns or route.trailSites)
      if locations then
        for _, p in ipairs(locations) do
          sites = sites + 1
          H.MapSite(overlay, overlay.sites, sites, p.x, p.y, p.profession, route.opacity)
        end
      end
      local points, color = route.points, route.color
      for i = 2, #points + (route.closed and 1 or 0) do
        local p, q = points[i - 1], points[i] or points[1]
        if not q.gap then
          used = used + 1
          H.RouteLine(overlay, overlay.lines, used, p.x, p.y, q.x, q.y,
            color[1], color[2], color[3], route.opacity, route.thickness)
        end
      end
    end
  end
  if ghost then
    used = H.DrawGhost(overlay, overlay.lines, ghost, map, 0.38, 0.87, 1, used)
    local log = showLetters and R.ghostLog
    if log then
      for _, entry in ipairs(log.pickups) do
        local point = entry.node and ghost[entry.point]
        local profession = point and point.map == map and H.Origin(entry, log)
        if profession and H.Includes(entry, log) then
          sites = sites + 1
          H.MapSite(overlay, overlay.sites, sites, point.x, point.y, profession, 0.85)
        end
      end
    end
  else
    for i = used + 1, overlay.used do overlay.lines[i]:Hide() end
  end
  overlay.used = used
  H.TrimMapSites(overlay.sites, sites)
  overlay:SetShown(used > 0 or sites > 0 or ringVisible or paintVisible or reminderVisible)
end

local function ClearLayers()
  wipe(world)
  wipe(mini)
  ghost = nil
  HideWorld()
  P.HideMini()
  Q.HideMini()
  Q.HideGuide()
  R.DrawMini(nil)
end

local function Draw(x, y, map)
  if showReminders and Q.Sample(x, y, map) then return R.RefreshMaps() end
  if #world > 0 or ghost or showRange or showPaint or showReminders then DrawWorld(x, y, map) end
  if showPaint then P.DrawMini(x, y, map) end
  if showBlocks then R.DrawMiniBlocks(x, y, map) end
  if showReminders then
    Q.DrawGuide()
    Q.DrawMini(x, y, map)
  end
  local onMini = #mini > 0 and R.DrawMini(mini, x, y, map)
  -- Count each active route once, even when both maps show the same zone.
  SetCount(worldCount + (onMini and #mini - shared or 0))
end

local function Tick()
  if (showBlocks or showPaint or showReminders) and InCombatLockdown() then return R.RefreshMaps() end
  local x, y, map
  if showBlocks or showPaint or showReminders or #mini > 0 or (showRange and WorldMapFrame and WorldMapFrame:IsShown()) then
    x, y, map = H.PlayerPosition()
    if showPaint then P.Sample(x, y, map) end
    if map and map ~= zone then return R.RefreshMaps() end
  end
  Draw(x, y, map)
end

local function SetTimer(period)
  if period == interval then return end
  if timer then M:CancelTimer(timer) end
  interval = period
  timer = period and M:ScheduleRepeatingTimer(Tick, period)
end

function R.StopMaps()
  if listening then
    events:UnregisterAllEvents()
    listening = false
  end
  SetTimer(nil)
  P.BreakStroke()
  R.HideMiniBlocks()
  ClearLayers()
  SetCount(0)
end

-- HerbSession already handles some of these events. Don't replace its handlers.
local function Listen()
  if listening then return end
  if not events then
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", R.RefreshMaps)
  end
  events:RegisterEvent("PLAYER_ENTERING_WORLD")
  events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
  events:RegisterEvent("ZONE_CHANGED")
  events:RegisterEvent("ZONE_CHANGED_INDOORS")
  events:RegisterEvent("MINIMAP_UPDATE_TRACKING")
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
  events:RegisterEvent("PLAYER_REGEN_ENABLED")
  listening = true
end

-- Some maps expose the player's zone but not the precise coordinates.
function R.PlayerMapID()
  if not (C_Map and C_Map.GetBestMapForUnit) then return end
  local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
  if ok and not (issecretvalue and issecretvalue(id)) then return id end
end

function R.RefreshMaps(_, event)
  local db = R.db
  for map, choice in pairs(choices) do
    if type(choice) == "table" and (choice.trashed or choice.needsDetour) then choices[map] = nil end
  end
  local combat = event == "PLAYER_REGEN_DISABLED" or InCombatLockdown()
  local tools, paint, reminders = H.settings().drawingTools and Minimap ~= nil, P.Enabled(), Q.Has()
  -- Keep listening for combat end even when only paused layers are enabled.
  showBlocks, showReminders = not combat and tools, not combat and reminders
  if not showBlocks then R.HideMiniBlocks() end
  if showPaint and (combat or not paint) then P.BreakStroke() end
  showRange, showPaint = H.RangeVisible("showWorldHerbRange"), not combat and paint
  local routesEnabled = not db.hidden and (db.world or db.mini)
  local hasRoute = routesEnabled and (#R.items > 0 or (db.world and R.ghost))
  if not (tools or showRange or paint or reminders or hasRoute) then
    return R.StopMaps()
  end
  Listen()
  ClearLayers()
  local x, y, map = H.PlayerPosition()
  zone = map or R.PlayerMapID()
  if R.quick and R.quick.map ~= zone then R.quick:Hide() end
  local gathering
  for _, route in ipairs(R.items) do
    local mode = route.visibility
    local onWorld = routesEnabled and db.world and route.world
    local onMini = routesEnabled and db.mini and route.mini and route.map == zone
    if not route.trashed and (onWorld or onMini) then
      if mode == "gather" and gathering == nil then gathering = R.GatherTracking() end
      if R.LayerEnabled(route, zone, gathering) then
        if onWorld then world[#world + 1] = route end
        if onMini then mini[#mini + 1] = route end
      end
    end
  end
  ghost = routesEnabled and db.world and R.ghost
  if showBlocks or #mini > 0 or showRange or showPaint or (showReminders and zone and Q.Has(zone)) then SetTimer(0.1)
  elseif #world > 0 or ghost or showReminders then SetTimer(0.5)
  else SetTimer(nil) end
  Draw(x, y, map)
end
