-- Transfer only portable preferences. Never copy account keys, character names,
-- merchant caches or the opt-in for deleting conversations.
local _, ns = ...
local Addon, H = ns.Addon, ns.Harvest
local S, T = H.Storage, H.Transfer
local Data = {}
ns.Database = Data

local function Assert(ok, message)
  if not ok then error(message, 0) end
end

local function Integer(n, max)
  return type(n) == "number" and n >= 1 and n <= max and n % 1 == 0
end

local function Name(value)
  return type(value) == "string" and #value <= 255 and value:find("%S") and not value:find("[%c|]")
end

local function ListCopy(list, check)
  Assert(type(list) == "table" and Name(list.id) and Name(list.name), "Invalid list name or ID.")
  local copy = {id = list.id, name = list.name, itemIDs = {}}
  local count = 0
  for index, id in pairs(list.itemIDs or {}) do
    Assert(Integer(index, 4096) and Integer(id, 9999999), "Invalid material ID.")
    copy.itemIDs[index], count = id, count + 1
    check()
  end
  for i = 1, count do Assert(copy.itemIDs[i], "Incomplete list.") end
  for _, key in ipairs({"targetCounts", "craftQuantities"}) do
    if list[key] then
      local values = {}
      for raw, value in pairs(list[key]) do
        local id, amount = tonumber(raw), tonumber(value)
        Assert(Integer(id, 9999999) and Integer(amount, key == "targetCounts" and 99999 or 9999)
          and not values[id], "Invalid or repeated target quantity.")
        values[id] = amount
        check()
      end
      copy[key] = values
    end
  end
  return copy
end

local function CopyLists(lists, check)
  local result, ids, names, count = {}, {}, {}, 0
  for i, list in pairs(lists) do
    Assert(Integer(i, 4096), "Invalid list number.")
    local copy = ListCopy(list, check)
    local name = copy.name:lower()
    Assert(not ids[copy.id] and not names[name], "Two lists share an ID or name.")
    result[i], ids[copy.id], names[name], count = copy, true, true, count + 1
    check()
  end
  for i = 1, count do Assert(result[i], "Missing list record.") end
  return result
end

local function Choices(words)
  local values = {}
  for key in words:gmatch("%S+") do values[key] = true end
  return function(value) return values[value] end
end
local function Range(low, high)
  return function(value) return type(value) == "number" and value >= low and value <= high end
end
local function Flags(keys, schema)
  for key in keys:gmatch("%S+") do schema[key] = function(value) return type(value) == "boolean" end end
  return schema
end
local function Settings(source, schema)
  local out = {}
  for key, test in pairs(schema) do
    local value = source[key]
    if value ~= nil then
      Assert(test(value), "Invalid setting: " .. key)
      out[key] = value
    end
  end
  return out
end
local mode = Choices("herbs mining both all")
local opacity = Range(0, 100)
local harvest = Flags([[compact summary summaryByValue calm greyscale showEncounters showStats hidden
  recordRoute showMinimapPaint showMinimapSiteLetters showHerbFacing askToStart autoResume
  goalRealm lockGuide rewardSound]], {
  mode = mode, lastGatherMode = Choices("herbs mining both"), theme = Choices("forest frost dusk ember"),
  startPromptDelayMinutes = Range(0, 60), idleMinutes = Range(1, 60), detectionYards = Range(0, 500),
  herbRangeRadius = Range(1, 300), herbRangeTransparency = opacity, worldHerbRangeTransparency = opacity,
  mapPaintFade = Range(0, 120), worldMapPaintOpacity = opacity, minimapPaintOpacity = Range(0, 50),
  goal = Choices("none gold herb nodes materials plan"), goalList = Name, goalHerb = Range(1, 9999999),
  goalCount = Range(1, 99999), goalGold = Range(1, 99999),
})
local insights = Flags("record positions players activity visits prices alerts", {})
local panel = Flags("showPanel showAllHerbs showRealmCounts collapsed", {panelScale = Range(0.5, 2)})
local alchemy = Flags("showPanel showHerbs favoritesOnTop sortDescending", {
  sortKey = Choices("name profit"), panelScale = Range(0.5, 2),
})
local herbSort = Flags("sortDescending", {sortKey = Choices("name source market")})
local general = {
  bisBadgeStyle = Choices("center topLeft bottomLeft"), bisSpecIconPlacement = Choices("topLeft topRight bottomLeft bottomRight"),
  bisTooltipMode = Choices("current summary all"),
  bisSpecIconSize = Range(6, 14), mbbButtonScale = Range(0.1, 1.5), whisperCleanupMinMessages = Range(0, 100),
}

local function Portable(profile, prices, check)
  local result = Settings(profile, general)
  local settings, herbs = profile.herbSession or {}, profile.herbPanel or {}
  result.modules = {WhisperCleanup = false}
  for name in Addon:IterateModules() do
    if name ~= "WhisperCleanup" and type(profile.modules[name]) == "boolean" then result.modules[name] = profile.modules[name] end
  end
  result.herbSession = Settings(settings, harvest)
  result.herbSession.insights = Settings(settings.insights or {}, insights)
  result.herbPanel = Settings(herbs, panel)
  result.herbPanel.lists = CopyLists(herbs.lists or {}, check)
  result.herbPanel.selectedList = herbs.selectedList or ""
  Assert(result.herbPanel.selectedList == "" or Name(result.herbPanel.selectedList), "Invalid selected list.")
  local sales = Settings(prices, alchemy)
  sales.herbSort = Settings(prices.herbSort or {}, herbSort)
  sales.favorites = {crafts = {}, herbs = {}}
  for key, favorites in pairs(sales.favorites) do
    for id, marked in pairs(prices.favorites and prices.favorites[key] or {}) do
      Assert(Integer(id, 9999999) and type(marked) == "boolean", "Invalid Alchemy favorite.")
      if marked then favorites[id] = true end
      check()
    end
  end
  return result, sales
end

local function AlchemyDB() return Addon:GetModule("AlchemyProfits").db end

function Data.Export(kind, check)
  if kind == "harvest" then return T.Export(check) end
  local profile = Addon.db.profile
  local value = {kind = kind, version = 1}
  if kind == "lists" then
    value.lists = CopyLists(profile.herbPanel.lists, check)
  elseif kind == "settings" then
    value.profile, value.alchemy = Portable(profile, AlchemyDB().profile, check)
  else error("Unknown export type.") end
  return T.Encode(value, check)
end

local function UniqueName(profiles, namespaces)
  local i = 1
  while true do
    local name = "Imported " .. i
    if not profiles[name] and not namespaces[name] then return name end
    i = i + 1
  end
end

local function Missing(lists, existing)
  local ids, names, add = {}, {}, {}
  for _, list in ipairs(existing) do ids[list.id], names[list.name:lower()] = true, true end
  for _, list in ipairs(lists) do
    if not ids[list.id] and not names[list.name:lower()] then add[#add + 1] = list end
  end
  return add
end

function Data.Preview(text, check)
  local value = T.Decode(text, check)
  if value.kind == "harvest" then return {harvest = T.PreviewValue(value, check)} end
  Assert(value.version == 1, "Unsupported export version.")
  if value.kind == "lists" then
    local lists = CopyLists(value.lists, check)
    local panelSettings = Addon.db.profile.herbPanel
    local add = Missing(lists, panelSettings.lists)
    return {panel = panelSettings, add = add, summary = ("Add %d lists. Skip %d matching names or IDs. Existing lists stay unchanged."):format(#add, #lists - #add)}
  end
  Assert(value.kind == "settings", "Unknown export type.")
  local profile, sales = Portable(value.profile, value.alchemy, check)
  local name = UniqueName(Addon.db.sv.profiles, AlchemyDB().sv.profiles or {})
  return {profile = profile, sales = sales, name = name, summary = ("Create profile %s with %d lists and Alchemy favorites. Your active profile stays selected. Whisper cleanup stays off."):format(name, #profile.herbPanel.lists)}
end

function Data.Apply(plan)
  if plan.harvest then return T.Apply(plan.harvest) end
  if plan.add then
    local owner = Addon.db.profile.herbPanel
    if owner ~= plan.panel or #Missing(plan.add, owner.lists) ~= #plan.add then return nil, "Lists changed. Preview again." end
    for _, list in ipairs(plan.add) do owner.lists[#owner.lists + 1] = list end
    return true, ("Added %d lists."):format(#plan.add)
  end
  local profiles, sales = Addon.db.sv.profiles, AlchemyDB().sv
  if profiles[plan.name] or sales.profiles and sales.profiles[plan.name] then return nil, "Profile name taken. Preview again." end
  sales.profiles = sales.profiles or {}
  sales.profiles[plan.name], profiles[plan.name] = plan.sales, plan.profile
  return true, "Created " .. plan.name .. ". Select it in /fff > Profiles."
end

-- The estimate covers the active character and profile only. It reads the
-- printable archives directly, never the expanded pickup and route caches.
function Data.Report(check)
  local char, profile = Addon.db.char, Addon.db.profile
  local store = type(char.herbStorage) == "table" and char.herbStorage or {}
  if H.module.loadProblem then return {H.module.loadProblem, "Use Validate to check the original data."} end
  local lines = {("Database v%d   /   Harvest v%s   /   Current character and profile"):format(ns.schema, tostring(store.version or "not initialized"))}
  local left = 64
  local function tick()
    left = left - 1
    if left == 0 then left = 64; check() end
  end
  local function Size(label, ...)
    local total = 0
    for i = 1, select("#", ...) do
      local value = select(i, ...)
      if value then total = total + S.Size(value, tick) end
    end
    lines[#lines + 1] = ("%s: %.1f KiB"):format(label, total / 1024)
  end
  local routes = char.herbRoutes or {}
  Size(("Harvest sessions (%d)"):format(#(char.herbSessions or {})), char.herbSessions)
  Size(("Routes (%d) and saved discoveries"):format(#(routes.items or {})), routes)
  Size("Harvest settings, learned materials and indexes", profile.herbSession, char.harvestResources, store)
  Size("Herb Panel and Alchemy", profile.herbPanel, AlchemyDB().profile)
  Size("BiS history, alerts and preferences", char.bisRecentLoot, char.bisAlerts, char.bisPreferences)
  Size("Gear Deals and vendor prices", Addon:GetModule("GearDeals").db.char.cart, char.merchantPrices)
  local days = S.Days()
  lines[#lines + 1] = ("Detail in days: activity %d, encounters %d, sites %d, prices %d. Zero means unlimited."):format(days.activity, days.encounters, days.sites, days.prices)
  lines[#lines + 1] = "Last optimization: " .. (store.lastOptimized and date("%Y-%m-%d %H:%M", store.lastOptimized) or "not yet")
  lines[#lines + 1] = H.module.loadProblem or store.problem or "Estimates only. Use Validate to check archives."
  return lines
end

function Data.Validate(check)
  local errors = S.Validate(check)
  local lists = Addon.db.profile.herbPanel.lists
  CopyLists(lists, check)
  if #errors == 0 then return {"Harvest archives and Herb Panel lists passed validation."} end
  return errors
end
