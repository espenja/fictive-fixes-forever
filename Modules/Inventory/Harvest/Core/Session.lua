-- Keep all tracker views on one session and classify personal loot events.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("HerbSession")
Module.displayName = "Herb session"
Module.description = "Track Herbalism, Mining, both professions or all personal loot and gold. Open with /fffharvest."

local DEFAULT_START_PROMPT_DELAY_MINUTES = 10

local themes = {
  forest = {base = {0.025, 0.075, 0.068}, accent = {0.45, 0.95, 0.69}},
  dusk = {base = {0.065, 0.048, 0.12}, accent = {0.81, 0.69, 1}},
  frost = {base = {0.025, 0.061, 0.11}, accent = {0.43, 0.84, 1}},
  ember = {base = {0.11, 0.048, 0.036}, accent = {1, 0.67, 0.38}},
}
local H = {module = Module, themes = themes,
  themeNames = {forest = "Forest", frost = "Frost", dusk = "Dusk", ember = "Ember"}}
addonTable.Harvest = H

local function SettingsForProfile()
  local profile = Addon.db.profile
  if not profile.herbSession then profile.herbSession = {} end
  if not profile.herbSession.theme then profile.herbSession.theme = "forest" end
  return profile.herbSession
end

-- Keep the original palette intact so switching profiles or turning greyscale off restores it.
local greyThemes = {}
local function Grey(color)
  local light = 0.2126 * color[1] + 0.7152 * color[2] + 0.0722 * color[3]
  return {light, light, light}
end

function H.Theme(key)
  local settings = SettingsForProfile()
  key = key or settings.theme or "forest"
  local theme = themes[key]
  if not settings.greyscale then return theme end
  if not greyThemes[key] then
    greyThemes[key] = {base = Grey(theme.base), accent = Grey(theme.accent), greyscale = true}
  end
  return greyThemes[key]
end

local function Money(copper, incomplete)
  if incomplete and copper == 0 then return "No price" end
  copper = math.floor(copper + 0.5)
  local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
  if SettingsForProfile().greyscale then
    return (gold > 0 and gold .. "g " or "") .. (silver > 0 and silver .. "s " or "")
      .. copper % 100 .. "c" .. (incomplete and " + ?" or "")
  end
  local text = (gold > 0 and gold .. "|cffffd36bg|r " or "")
    .. (silver > 0 and silver .. "|cffc6d4e3s|r " or "") .. copper % 100 .. "|cffe69b70c|r"
  return text .. (incomplete and " + ?" or "")
end

H.settings, H.Money = SettingsForProfile, Money
H.artPath = "Interface\\AddOns\\FictiveFixesForever\\Modules\\Inventory\\Harvest\\Visuals\\"

H.modeNames = {herbs = "Herbalism", mining = "Mining", both = "Herbalism + Mining", all = "All loot"}
H.modeOrder = {"herbs", "all", "mining", "both"}

function H.Mode()
  local settings = SettingsForProfile()
  if not H.modeNames[settings.mode] then settings.mode = settings.allLoot and "all" or "herbs" end
  return settings.mode
end

local function ChangeView(mode)
  if Module.mode == mode then return end
  Module.mode, Module.allLoot = mode, mode == "all"
  H.Filter()
  local w = Module.playback
  if w and w.log then
    local seconds = w.time
    H.OpenPlayback(w.log)
    w.seek(seconds)
  end
  for _, row in ipairs(Module.notices) do row:Hide() end
  H.Insights.RefreshMode()
  Module:Refresh()
end

function H.SetMode(mode)
  if not H.modeNames[mode] then return end
  local settings = SettingsForProfile()
  local previous = H.Mode()
  if previous ~= "all" then settings.lastGatherMode = previous end
  settings.mode = mode
  if Module:IsEnabled() then ChangeView(mode) end
end

function Module:Reset()
  H.Routes.ReviewDiscoveries()
  H.EndRun()
  if self.log then self.log.dungeonStart = nil end
  H.CloseSession()
  H.SessionRangeChanged()
  H.ResetGoal()
  Addon.db.char.herbSessionActive = nil
  H.Storage.Optimize()
  H.Filter()
  H.StopClock()
  for _, row in ipairs(self.notices) do row:Hide() end
  self:Refresh()
end

function Module:FinishSession()
  if not self.log then return end
  local recap = H.CaptureRecap(self)
  self:Reset()
  H.ShowRecap(recap)
end

function H.LootPatterns()
  local patterns = {}
  for _, suffix in ipairs({"_SELF_MULTIPLE", "_PUSHED_SELF_MULTIPLE", "_SELF", "_PUSHED_SELF"}) do
    local template = _G["LOOT_ITEM" .. suffix]
    if template then
      local pattern = template:gsub("%p", "%%%0"):gsub("%%%%[%d%%$]*s", "@"):gsub("%%%%[%d%%$]*d", "(%%d+)")
      patterns[#patterns + 1] = "^" .. pattern .. "%.?$"
    end
  end
  return patterns
end

local function Pickup(self, entry, price)
  entry = H.Record(entry, price)
  if not entry then
    if not self.timer then self:Refresh() end
    return
  end
  H.ShowPickup(entry)
end

function H.DismissStart()
  if not Module.pendingHerbs then return end
  Module.pendingHerbs = nil
  Module.startPrompt:Hide()
end

function H.DeclineStart()
  if not Module.pendingHerbs then return end
  Module.startDeclinedAt = GetTime()
  H.DismissStart()
end

function H.CanOfferStart(profession)
  local settings = SettingsForProfile()
  if settings.calm or settings.askToStart == false
    or (Module.mode ~= "both" and Module.mode ~= "all" and Module.mode ~= profession) then return false end
  local declinedAt = Module.startDeclinedAt
  if declinedAt then
    local minutes = settings.startPromptDelayMinutes or DEFAULT_START_PROMPT_DELAY_MINUTES
    if minutes > 0 and GetTime() - declinedAt < minutes * 60 then return false end
    Module.startDeclinedAt = nil
  end
  return true
end

function Module:StartSession()
  self:CheckCity()
  if self.log or self.inCity then return end
  local pending = self.pendingHerbs
  if pending then
    self.pendingHerbs = nil
    self.startPrompt:Hide()
  else H.ClearGather(true) end
  H.BeginLog()
  if pending then
    for _, entry in ipairs(pending) do Pickup(self, entry, entry.price) end
  end
  self:Open()
end

local function OfferStart(self, entry, price)
  if not self.pendingHerbs then
    if not entry.firstAction then return end
    -- An earlier strike on this vein may have happened while prompts were off.
    entry.node = true
    self.pendingHerbs = {}
    H.DismissDungeonPrompt()
    H.ShowStartPrompt(entry.name)
  end
  entry.at, entry.price = entry.at or time(), price
  self.pendingHerbs[#self.pendingHerbs + 1] = entry
end

function Module:OnLoot(_, text)
  if self.inCity then return end
  if issecretvalue and issecretvalue(text) then return end
  local link, id, name = text:match("|H(item:(%d+)[^|]*)|h%[([^|]+)%]|h")
  if not id then return end
  id = tonumber(id)
  local count
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):gsub("|Hitem:[^|]*|h%[[^|]+%]|h", "@")
  for _, pattern in ipairs(self.patterns) do
    local match = text:match(pattern)
    if match then count = tonumber(match) or 1; break end
  end
  if not count then return end
  local entry = {id = id, name = name, count = count}
  local action = H.LootAction(entry, link)
  if action ~= false then H.ReceiveLoot(entry, link, action) end
end

local function ReceiveLoot(entry, link, action)
  local deferred = action and H.TagGather(entry, action, link)
  if Module.paused then return end
  if not Module.log and (not entry.gathered or not Module.pendingHerbs and not H.CanOfferStart(entry.profession)) then return end
  entry.icon = select(5, C_Item.GetItemInfoInstant(entry.id))
  local price, vendorOnly, variant = H.LootPrice(entry.id, link)
  entry.variant = variant
  if entry.gathered or deferred then entry.vendorOnly = vendorOnly end
  if not deferred and not price and not C_Item.GetItemInfo(entry.id) then C_Item.RequestLoadItemDataByID(entry.id) end
  if not Module.log then return OfferStart(Module, entry, price) end
  Pickup(Module, entry, price)
end

function H.ReceiveLoot(entry, link, action)
  local perf = addonTable.Perf
  if not perf then return ReceiveLoot(entry, link, action) end
  local started = perf:Start()
  ReceiveLoot(entry, link, action)
  perf:Finish("Harvest loot", started)
end

-- Use income events, not wallet changes: selling a tracked item isn't new loot.
local function Income(self, amount, name)
  if not amount or amount <= 0 then return end
  Pickup(self, {id = 0, name = name, icon = "Interface\\Icons\\INV_Misc_Coin_01", count = 1}, amount)
end

local function CoinPattern(template)
  return (template:gsub("%p", "%%%0"):gsub("%%%%[%d%%$]*d", "(%%d+)"))
end
local gold, silver, copper = CoinPattern(GOLD_AMOUNT), CoinPattern(SILVER_AMOUNT), CoinPattern(COPPER_AMOUNT)

function Module:OnMoney(_, text)
  if not self.log or self.paused or (issecretvalue and issecretvalue(text)) then return end
  local g, s, c = text:match(gold), text:match(silver), text:match(copper)
  Income(self, (tonumber(g) or 0) * 10000 + (tonumber(s) or 0) * 100 + (tonumber(c) or 0), "Looted coins")
end

function Module:OnQuest(_, _, _, reward)
  if self.log and not self.paused then Income(self, reward, "Quest gold") end
end

function Module:OnItemInfo(_, id, success)
  local resolved = H.RetryResource(id, success)
  if not success then return end
  local pendingHerb = self.bagCounts and self.bagCounts[id] and self.bagCounts[id] < 0
  local pendingLoot = self.counts[id] and self.prices and not self.prices[id]
  if resolved or pendingHerb or pendingLoot or self.pendingBagFamily and self.pendingBagFamily[id] then self:Refresh() end
end

function Module:Open()
  SettingsForProfile().hidden = false
  if self.panel:IsShown() then self:Refresh() else self.panel:Show() end
end

local function ApplyDisplaySettings()
  local settings = SettingsForProfile()
  if Module.notices then
    for _, row in ipairs(Module.notices) do row:Hide() end
  end
  if settings.calm then
    H.DismissStart()
    H.DismissCityPrompt()
    H.DismissDungeonPrompt()
    H.Routes.DismissOffer()
    if Module.panel then
      Module.panel:SetScript("OnUpdate", nil)
      Module.panel.glow:Hide()
    end
  end
  H.UI.Refresh()
  H.RefreshHerbRange()
end

function Module:ProfileChanged()
  local settings = SettingsForProfile()
  H.ConfigurePauseChecks()
  H.ShowHerbRange(H.RangeVisible("showHerbRange"))
  H.MapReminders.ApplyGuideSettings()
  H.Routes.RefreshMaps()
  ApplyDisplaySettings()
  H.Insights.Load()
  H.TrimRoutes()
  H.StartRoute()
  ChangeView(H.Mode())
  local p = settings.position or {"TOPLEFT", "TOPLEFT", 28, -210}
  self.panel:ClearAllPoints()
  self.panel:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  if settings.hidden then self.panel:Hide() elseif #self.history > 0 or settings.hidden == false then self:Open() end
end

local function DisplayRow(key, name, order, default)
  return {type = "toggle", name = name, order = order, width = "full",
    get = function()
      local value = SettingsForProfile()[key]
      if value == nil then return default end
      return value
    end,
    set = function(_, value)
      SettingsForProfile()[key] = value
      if key == "showStats" or key == "showEncounters" then
        H.RefreshTrackerLayout()
      elseif Module.panel then
        Module:RedrawTracker()
      end
    end}
end

Module.options = {
  type = "group", name = "Herb session", childGroups = "tab",
  args = {
    pauses = {type = "group", name = "Automatic pauses", order = 3, args = {}},
    routes = {type = "group", name = "Route recording and detection", order = 4, args = {}},
    rings = {type = "group", name = "Map rings", order = 5, args = {}},
    tracker = {type = "group", name = "Tracker and appearance", order = 2, args = {
    mode = {type = "select", name = "Tracking mode", order = 0.5,
      desc = "Filter the same session without resetting it. All loot includes coins and quest gold.",
      values = H.modeNames, sorting = H.modeOrder,
      get = H.Mode, set = function(_, value) H.SetMode(value) end},
    theme = {type = "select", name = "Theme", order = 1,
      values = H.themeNames,
      get = function() return SettingsForProfile().theme end,
      set = function(_, value)
        SettingsForProfile().theme = value
        H.UI.Refresh()
        H.RefreshHerbRange()
        if Module.panel then Module:RedrawTracker() end
      end},
    notices = {type = "toggle", name = "Show floating harvests", order = 2,
      get = function() return not SettingsForProfile().quiet end,
      set = function(_, value) SettingsForProfile().quiet = not value end},
    showEncounters = DisplayRow("showEncounters", "Show player encounters on the tracker", 1.3, true),
    showStats = DisplayRow("showStats", "Show 15m/hr, nodes or items per hour and bag space", 1.4, true),
    summary = DisplayRow("summary", "Show session summary instead of recent pickups", 1.5, false),
    summaryByValue = DisplayRow("summaryByValue", "Sort summary by total value", 1.6, false),
    greyscale = {type = "toggle", name = "Greyscale", order = 1.1,
      desc = "Remove color from the tracker and theme accents without changing your selected theme.",
      get = function() return SettingsForProfile().greyscale or false end,
      set = function(_, value)
        SettingsForProfile().greyscale = value
        ApplyDisplaySettings()
        if Module.panel then Module:RedrawTracker() end
      end},
    calm = {type = "toggle", name = "Calm mode", order = 1.2,
      desc = "Keep tracking quietly. Hide effects, reward sounds, floating pickups, suggestions and automatic prompts. Start sessions manually.",
      get = function() return SettingsForProfile().calm or false end,
      set = function(_, value)
        SettingsForProfile().calm = value
        ApplyDisplaySettings()
        if Module.panel then Module:RedrawTracker() end
      end},
    open = {type = "execute", name = "Show tracker", order = 3,
      disabled = function() return not Module:IsEnabled() end, func = function() Module:Open() end},
    lights = {type = "toggle", name = "Twinkling stars and fairy", order = 4,
      get = function() return not SettingsForProfile().stillHeader end,
      set = function(_, value)
        SettingsForProfile().stillHeader = not value
        H.UI.RefreshRecap()
        if Module.panel then Module:RedrawTracker() end
      end},
    askToStart = {type = "toggle", name = "Ask to start when gathering", order = 4.25, width = "full",
      get = function() return SettingsForProfile().askToStart ~= false end,
      set = function(_, value)
        SettingsForProfile().askToStart = value
        if not value then H.DismissStart() end
      end},
    askDungeon = {type = "toggle", name = "Ask to start and stop dungeon sessions", order = 4.27, width = "full",
      get = function() return SettingsForProfile().askDungeon ~= false end,
      set = function(_, value)
        SettingsForProfile().askDungeon = value
        if not value then H.DismissDungeonPrompt() end
      end},
    startPromptDelayMinutes = {type = "range", name = "Wait after Not now (minutes)", order = 4.26,
      min = 0, max = 60, step = 1, width = "full",
      desc = "Wait this long before offering to start another session. Set to 0 for no wait. You can still start a session by hand.",
      disabled = function() return SettingsForProfile().askToStart == false end,
      get = function() return SettingsForProfile().startPromptDelayMinutes or DEFAULT_START_PROMPT_DELAY_MINUTES end,
      set = function(_, value) SettingsForProfile().startPromptDelayMinutes = value end},
    }},
  },
}
