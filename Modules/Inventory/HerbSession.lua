local addonName, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("HerbSession")
Module.displayName = "Herb session"
Module.description = "Track gathered herbs or all personal loot and gold. Open with /fffharvest."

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
  if not profile.herbSession then profile.herbSession = {theme = "forest"} end
  return profile.herbSession
end

local function Money(copper, incomplete)
  if incomplete and copper == 0 then return "No price" end
  copper = math.floor(copper + 0.5)
  local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
  local text = (gold > 0 and gold .. "|cffffd36bg|r " or "")
    .. (silver > 0 and silver .. "|cffc6d4e3s|r " or "") .. copper % 100 .. "|cffe69b70c|r"
  return text .. (incomplete and " + ?" or "")
end

local function Label(parent, font, point, x, y, text)
  local label = parent:CreateFontString(nil, "OVERLAY", font)
  label:SetPoint(point, parent, point, x, y)
  label:SetText(text or "")
  return label
end

local function Fill(parent, height)
  local texture = parent:CreateTexture(nil, "BACKGROUND")
  texture:SetPoint("TOPLEFT")
  texture:SetPoint("TOPRIGHT")
  texture:SetHeight(height)
  return texture
end

local function Action(panel, text, x, width, click, y)
  local button = CreateFrame("Button", nil, panel)
  button:SetSize(width, 23)
  button:SetPoint("TOPRIGHT", x, y or -4)
  button:SetNormalFontObject(GameFontHighlightSmall)
  button:SetHighlightFontObject(GameFontNormalSmall)
  button:SetText(text)
  button:SetScript("OnClick", click)
  return button
end

local function CreateRow(parent, notice)
  local row = CreateFrame("Frame", nil, parent)
  row:SetSize(notice and 366 or 310, notice and 36 or 24)
  if not notice then row.bg = Fill(row, row:GetHeight()) end
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(notice and 28 or 18, notice and 28 or 18)
  row.icon:SetPoint("LEFT", 8, 0)
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  row.amount = Label(row, notice and "GameFontNormalLarge" or "GameFontNormal", "LEFT", notice and 43 or 32, 0)
  row.value = Label(row, "GameFontHighlight", "RIGHT", -9, 0)
  row.name = row:CreateFontString(nil, "OVERLAY", notice and "GameFontHighlightLarge" or "GameFontHighlight")
  row.name:SetPoint("LEFT", row.amount, "RIGHT", 6, 0)
  row.name:SetPoint("RIGHT", row.value, "LEFT", -6, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row:Hide()
  return row
end

local function SetRow(row, entry, price, theme)
  row.icon:SetTexture(entry.icon)
  row.name:SetText(entry.name)
  row.amount:SetText(entry.id == 0 and "+" or "+" .. entry.count)
  row.amount:SetTextColor(unpack(theme.accent))
  row.value:SetText(price and Money(price * entry.count) or "No price")
  row:Show()
end

local function Animate(row, elapsed)
  row.age = row.age + elapsed
  if row.age >= 2.4 then row:Hide(); return end
  row:SetPoint("CENTER", UIParent, "TOP", 0, -UIParent:GetHeight() * 0.25 - row.age * 74)
  row:SetAlpha(math.min(1, (2.4 - row.age) / 0.9))
  H.AnimateNotice(row, row.age)
end

function Module:Notify(entry, price)
  local row
  local shift = math.max(0, 0.54 - (GetTime() - (self.lastNotice or -1)))
  self.lastNotice = GetTime()
  for _, other in ipairs(self.notices) do
    if not other:IsShown() then
      row = other
    elseif shift > 0 then
      -- Move the whole stack together when a node yields several herbs.
      Animate(other, shift)
    end
  end
  if not row then
    row = CreateRow(UIParent, true)
    row:SetFrameStrata("HIGH")
    row:SetScript("OnUpdate", Animate)
    self.notices[#self.notices + 1] = row
  end
  local theme = themes[SettingsForProfile().theme]
  SetRow(row, entry, price, theme)
  H.StyleNotice(row, entry, price)
  row.age = 0
  Animate(row, 0)
end

local function CreateCrest(panel)
  local art = panel:CreateTexture(nil, "ARTWORK")
  art:SetSize(322, 76)
  art:SetPoint("TOP")
  return art
end

local function Shimmer(panel, elapsed)
  panel.pulse = panel.pulse + elapsed
  if panel.pulse >= 0.8 then
    panel.glow:Hide()
    panel:SetScript("OnUpdate", nil)
    return
  end
  panel.glow:SetAlpha(math.sin(math.pi * panel.pulse / 0.8))
end

local function Light(parent, cell, size)
  local texture = parent:CreateTexture(nil, "ARTWORK")
  texture:SetTexture("Interface\\AddOns\\FictiveFixesForever\\Modules\\Inventory\\HerbLights")
  texture:SetTexCoord(cell / 4, (cell + 1) / 4, 0, 1)
  texture:SetSize(size, size)
  texture:SetBlendMode("ADD")
  return texture
end

H.settings, H.Money, H.Action, H.Label, H.Light = SettingsForProfile, Money, Action, Label, Light

local function SetMode(allLoot)
  SettingsForProfile().allLoot = allLoot
  if Module:IsEnabled() then Module:ProfileChanged() end
end

function Module:CreatePanel()
  local panel = CreateFrame("Frame", nil, UIParent)
  self.panel = panel
  panel:SetSize(322, 132)
  panel:SetClampedToScreen(true)
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton")
  panel:SetScript("OnDragStart", panel.StartMoving)
  panel:SetScript("OnDragStop", function(frame)
    frame:StopMovingOrSizing()
    local point, _, relative, x, y = frame:GetPoint()
    SettingsForProfile().position = {point, relative, x, y}
  end)
  panel.bg = panel:CreateTexture(nil, "BACKGROUND")
  panel.bg:SetAllPoints()
  panel.strip = Fill(panel, 2)
  panel.strip:SetDrawLayer("ARTWORK")
  panel.header = Fill(panel, 72)
  panel.header:SetDrawLayer("BORDER")
  panel.crest = CreateCrest(panel)
  panel.glow = CreateCrest(panel)
  panel.glow:SetBlendMode("ADD")
  panel.glow:Hide()
  panel.lights = H.CreateLights(panel)
  panel.mode = Action(panel, "", -248, 70, function() SetMode(not self.allLoot) end)
  panel.title = Label(panel, "GameFontNormalSmall", "TOPLEFT", 76, -10)
  Action(panel, "Reset", -86, 46, function() self:Reset() end)
  Action(panel, "Options", -28, 56, function() Settings.OpenToCategory(self.settingsCategoryID) end)
  Action(panel, "x", -4, 22, function() SettingsForProfile().hidden = true; panel:Hide() end)
  panel.bagLabel = Label(panel, "GameFontHighlightSmall", "TOPLEFT", 12, -33)
  Label(panel, "GameFontHighlightSmall", "TOPRIGHT", -12, -33, "Gold per hour")
  panel.bags = Label(panel, "GameFontNormal", "TOPLEFT", 12, -49)
  panel.rate = Label(panel, "GameFontNormal", "TOPRIGHT", -12, -49)
  panel.total = Label(panel, "GameFontHighlightSmall", "TOPLEFT", 12, -81)
  panel.clock = Label(panel, "GameFontHighlightSmall", "TOPRIGHT", -12, -81)
  H.CreateGoal(panel)
  H.CreateGuidePanel(panel)
  panel.footer = CreateFrame("Frame", nil, panel)
  local footer = panel.footer
  footer:SetSize(322, 49)
  footer:SetPoint("BOTTOM")
  panel.recent = Label(footer, "GameFontHighlightSmall", "TOPLEFT", 10, -3)
  panel.nodes = Label(footer, "GameFontHighlightSmall", "TOP", 25, -3)
  panel.space = Label(footer, "GameFontHighlightSmall", "TOPRIGHT", -10, -3)
  panel.pause = Action(footer, "Pause", -270, 51, function() self:Pause() end, -20)
  Action(footer, "History", -222, 48, function() self:ShowJournal("Sessions") end, -20)
  Action(footer, "Pickups", -173, 49, function() self:ShowJournal("Pickups") end, -20)
  panel.items = Action(footer, "Herbs", -133, 40, function() self:ShowJournal("Herbs") end, -20)
  Action(footer, "Plan", -101, 32, function() self:ShowJournal("Plan") end, -20)
  panel.routes = Action(footer, "Routes", -56, 45, function() H.Routes.Open() end, -20)
  panel.compact = Action(footer, "Compact", -1, 55, function()
    local settings = SettingsForProfile()
    settings.compact = not settings.compact
    self:Refresh()
  end, -20)
  panel.empty = Label(panel, "GameFontDisable", "TOP", 0, -105, "Gather a herb to start tracking.")
  panel.rows = {}
  for i = 1, 10 do
    local row = CreateRow(panel)
    row:SetPoint("TOP", 0, -100 - (i - 1) * 24)
    panel.rows[i] = row
  end
  panel:SetScript("OnShow", function() self:Refresh() end)
  panel:SetScript("OnHide", function()
    panel:SetScript("OnUpdate", nil)
    panel.lights:SetScript("OnUpdate", nil)
    panel.glow:Hide()
    if self.journal then self.journal:Hide() end
    if self.timer then self:CancelTimer(self.timer); self.timer = nil end
  end)
  panel:Hide()
end

local function IsHerb(id)
  local _, _, _, _, icon, class, subclass = C_Item.GetItemInfoInstant(id)
  return class == 7 and subclass == 9, icon
end

function Module:Tick()
  local seconds = self:Seconds()
  local clock = self.paused and "Paused" or H.Clock(seconds)
  self.panel.clock:SetText(clock)
  self.panel.rate:SetText(H.Rate(self.value, seconds, self.missing))
  H.UpdateStats(seconds)
  if self.panel.isCompact then self.panel.nodes:SetText(clock) end
  H.TickGoal(seconds)
  H.UpdateGuide(self.panel, seconds)
  local journal = self.journal
  if journal and journal:IsShown() and (journal.tab == "Sessions" or journal.tab == "Zones" or journal.tab == "Runs") then
    H.DrawJournal()
  end
end

local function AuctionPrice(id)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  local price = api and api.GetAuctionPriceByItemID(addonName, id)
  return price and price > 0 and price or false
end
H.Price = AuctionPrice

local function LootPrice(id)
  local _, _, quality, _, _, _, _, _, _, _, vendor, _, _, bind = C_Item.GetItemInfo(id)
  if not quality then return false end
  if bind == 1 or bind == 4 or quality == 0 then return vendor or false end
  local price = AuctionPrice(id)
  if price then return price end
  if vendor and vendor > 0 then return vendor, true end
  return false
end

H.LootPrice = LootPrice

function Module:Refresh()
  local panel = self.panel
  if not panel:IsShown() then return end
  local key = SettingsForProfile().theme
  local theme = themes[key]
  H.ApplyCrest(panel, key)
  local base, accent = theme.base, theme.accent
  H.UpdateLights(panel.lights, accent)
  panel.bg:SetColorTexture(base[1], base[2], base[3], 0.94)
  panel.strip:SetColorTexture(unpack(accent))
  panel.header:SetColorTexture(accent[1], accent[2], accent[3], 0.09)
  panel.title:SetTextColor(unpack(accent))
  panel.clock:SetTextColor(unpack(accent))
  local all = self.allLoot
  local compact = SettingsForProfile().compact or false
  panel.isCompact = compact
  panel.compact:SetText(compact and "Expand" or "Compact")
  panel.total:SetShown(not compact)
  panel.clock:SetShown(not compact)
  panel.title:SetText(all and "All loot" or "Herbs")
  panel.mode:SetText(all and "Show herbs" or "Show all")
  panel.bagLabel:SetText(compact and "Session value" or all and "Gold received" or "Herbs in bags")
  panel.items:SetText(all and "Items" or "Herbs")
  panel.empty:SetText(all and "Loot an item or earn gold to start." or "No herbs gathered yet.")
  local prices = {}
  self.prices = prices
  local quote = all and LootPrice or AuctionPrice
  local function Price(id)
    if prices[id] == nil then
      prices[id] = quote(id)
    end
    return prices[id]
  end
  local bags, unknown, free = 0, false, 0
  for bag = 0, NUM_BAG_SLOTS do
    local slots, family = C_Container.GetContainerNumFreeSlots(bag)
    if family == 0 or (not all and family == 32) then free = free + slots end
    for slot = 1, (all or compact) and 0 or C_Container.GetContainerNumSlots(bag) do
      local id = C_Container.GetContainerItemID(bag, slot)
      if id and IsHerb(id) and prices[id] == nil then
        local price = Price(id)
        if price then bags = bags + price * C_Item.GetItemCount(id) else unknown = true end
      end
    end
  end
  panel.space:SetText(free <= 3 and ("|cffff715aLow: " .. free .. " free|r") or (free .. " free"))
  panel.pause:SetText(self.paused and "Resume" or "Pause")
  panel.pause:SetShown(self.started ~= nil)
  self.value, self.missing = self.cash, false
  for id, count in pairs(self.counts) do
    local price = Price(id)
    if price then self.value = self.value + count * price else self.missing = true end
  end
  panel.total:SetText("Session: " .. self.quantity .. (all and " items" or " herbs") .. "   ·   " .. Money(self.value, self.missing))
  panel.bags:SetText(compact and Money(self.value, self.missing) or Money(all and self.cash or bags, unknown))
  local extra = H.RefreshGoal()
  if compact then panel.goal:Hide(); extra = 0 end
  self:Tick()
  if self.timer and self.paused then self:CancelTimer(self.timer); self.timer = nil end
  if self.started and not self.paused and not self.timer then self.timer = self:ScheduleRepeatingTimer("Tick", 1) end
  panel.empty:SetShown(not compact and #self.history == 0)
  local guide = H.GuideHeight()
  panel.guideName:SetShown(guide > 0)
  panel.guidePace:SetShown(guide > 0)
  panel.stopGuide:SetShown(guide > 0)
  panel:SetHeight(guide + (compact and 127 or 157 + extra + math.max(1, #self.history) * 24))
  if panel.extra ~= extra then
    panel.extra = extra
    panel.empty:SetPoint("TOP", 0, -105 - extra)
    for i, row in ipairs(panel.rows) do row:SetPoint("TOP", 0, -100 - extra - (i - 1) * 24) end
  end
  for i, row in ipairs(panel.rows) do
    local entry = not compact and self.history[i]
    if entry then
      row.bg:SetColorTexture(accent[1], accent[2], accent[3], i == 1 and 0.14 or (i % 2 == 0 and 0.04 or 0))
      SetRow(row, entry, entry.id == 0 and entry.price or prices[entry.id], theme)
    else
      row:Hide()
    end
  end
  local j = self.journal
  if j and j.tab ~= "Sessions" and j.tab ~= "Zones" and j.tab ~= "Runs" then H.DrawJournal() end
end

function Module:Reset()
  H.EndRun()
  H.CloseSession()
  H.ResetGoal()
  Addon.db.char.herbSessionActive = nil
  H.Filter()
  if self.timer then self:CancelTimer(self.timer); self.timer = nil end
  for _, row in ipairs(self.notices) do row:Hide() end
  self:Refresh()
end

-- Only accept personal loot from a gathering cast, never a bag count increase.
local gathering = {[2366] = true, [2368] = true, [3570] = true, [11993] = true}
function H.GatherSpell(spellID)
  if (issecretvalue and issecretvalue(spellID)) or not spellID then return false end
  if gathering[spellID] then return true end
  if not Module.herbalism then return false end
  local name = C_Spell.GetSpellName(spellID)
  return not (issecretvalue and issecretvalue(name)) and name == Module.herbalism
end

function Module:OnCast(_, unit, _, spellID)
  if unit ~= "player" or self.paused then return end
  if H.GatherSpell(spellID) then
    self.untilTime = GetTime() + 3
    self.newNode = true
  end
end

function Module:OnLootOpened()
  self.gathering = GetTime() <= self.untilTime
  self.untilTime = 0
end

function Module:OnLootClosed()
  if self.gathering then self.untilTime = GetTime() + 0.5 end
  self.gathering = false
end

local function LootPatterns()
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
  price = entry.price
  local settings = SettingsForProfile()
  if not settings.hidden and not self.panel:IsShown() then self.panel:Show() else self:Refresh() end
  if self.panel:IsShown() then
    self.panel.pulse = 0
    self.panel.glow:SetAlpha(0)
    self.panel.glow:Show()
    self.panel:SetScript("OnUpdate", Shimmer)
  end
  H.Reward(entry, price)
  H.AfterPickup(entry)
  if not settings.quiet then self:Notify(entry, price) end
end

function Module:OnLoot(_, text)
  if self.paused then return end
  if issecretvalue and issecretvalue(text) then return end
  local id, name = text:match("|Hitem:(%d+)[^|]*|h%[([^|]+)%]|h")
  if not id then return end
  id = tonumber(id)
  local herb, icon = IsHerb(id)
  local gathered = herb and (self.gathering or GetTime() <= self.untilTime)
  local count
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):gsub("|Hitem:[^|]*|h%[[^|]+%]|h", "@")
  for _, pattern in ipairs(self.patterns) do
    local match = text:match(pattern)
    if match then count = tonumber(match) or 1; break end
  end
  if not count then return end
  local entry = {id = id, name = name, icon = icon, count = count}
  local price, vendorOnly = LootPrice(id)
  if gathered then entry.gathered, entry.vendorOnly = true, vendorOnly end
  Pickup(self, entry, price)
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
  if self.paused or (issecretvalue and issecretvalue(text)) then return end
  local g, s, c = text:match(gold), text:match(silver), text:match(copper)
  Income(self, (tonumber(g) or 0) * 10000 + (tonumber(s) or 0) * 100 + (tonumber(c) or 0), "Looted coins")
end

function Module:OnQuest(_, _, _, reward)
  if not self.paused then Income(self, reward, "Quest gold") end
end

function Module:OnItemInfo(_, id, success)
  if self.allLoot and success and self.counts[id] and self.prices and not self.prices[id] then
    self:Refresh()
  end
end

function Module:Open()
  SettingsForProfile().hidden = false
  if self.panel:IsShown() then self:Refresh() else self.panel:Show() end
end

function Module:ProfileChanged()
  local settings = SettingsForProfile()
  H.UI.Refresh()
  H.Insights.Load()
  H.TrimRoutes()
  H.StartRoute()
  local all = settings.allLoot or false
  if self.allLoot ~= all then
    self.allLoot = all
    H.Filter()
    local w = self.playback
    if w and w.log then
      local seconds = w.time
      H.OpenPlayback(w.log)
      w.seek(seconds)
    end
    for _, row in ipairs(self.notices) do row:Hide() end
    self:Refresh()
  end
  local p = settings.position or {"TOPLEFT", "TOPLEFT", 28, -210}
  self.panel:ClearAllPoints()
  self.panel:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  if settings.hidden then self.panel:Hide() elseif #self.history > 0 or settings.hidden == false then self:Open() end
end

Module.options = {
  type = "group", name = "Herb session", inline = true,
  args = {
    tracker = {type = "header", name = "Tracking and appearance", order = 0},
    mode = {type = "select", name = "Tracking mode", order = 0.5,
      desc = "Filter the same session without resetting it. All loot includes coins and quest gold.",
      values = {herbs = "Herbs only", all = "All loot + gold"},
      get = function() return SettingsForProfile().allLoot and "all" or "herbs" end,
      set = function(_, value) SetMode(value == "all") end},
    theme = {type = "select", name = "Theme", order = 1,
      values = H.themeNames,
      get = function() return SettingsForProfile().theme end,
      set = function(_, value)
        SettingsForProfile().theme = value
        H.UI.Refresh()
        if Module.panel then Module:Refresh() end
      end},
    notices = {type = "toggle", name = "Show floating harvests", order = 2,
      get = function() return not SettingsForProfile().quiet end,
      set = function(_, value) SettingsForProfile().quiet = not value end},
    open = {type = "execute", name = "Show tracker", order = 3,
      disabled = function() return not Module:IsEnabled() end, func = function() Module:Open() end},
    lights = {type = "toggle", name = "Twinkling stars and fairy", order = 4,
      get = function() return not SettingsForProfile().stillHeader end,
      set = function(_, value)
        SettingsForProfile().stillHeader = not value
        if Module.panel then Module:Refresh() end
      end},
    recording = {type = "header", name = "Route recording and detection", order = 4.5},
  },
}

function Module:OnEnable()
  H.LoadLog()
  H.Routes.Load()
  if not self.panel then self:CreatePanel() end
  self.patterns, self.notices = LootPatterns(), self.notices or {}
  self.herbalism = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(2366)
  self.allLoot = SettingsForProfile().allLoot or false
  self.gathering, self.untilTime = false, 0
  H.ResetGoal()
  H.Filter()
  self:ProfileChanged()
  H.RestoreGuide()
  Addon:RegisterChatCommand("fffroutes", function() H.Routes.Open() end)
  Addon:RegisterChatCommand("fffinsights", H.Insights.Open)
  for _, event in ipairs({"UNIT_SPELLCAST_START", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED"}) do
    self:RegisterEvent(event, H.Insights.Cast)
  end
  self:RegisterEvent("PLAYER_DEAD", H.Insights.Death)
  Addon:RegisterChatCommand("fffharvest", function(input)
    local name = input:match("^name%s+(.+)$")
    if name and self.log then H.RenameSession(self.log, name) end
    self:Open()
  end)
  self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnCast")
  self:RegisterEvent("LOOT_OPENED", "OnLootOpened")
  self:RegisterEvent("LOOT_CLOSED", "OnLootClosed")
  self:RegisterEvent("CHAT_MSG_LOOT", "OnLoot")
  self:RegisterEvent("CHAT_MSG_MONEY", "OnMoney")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfo")
  self:RegisterEvent("QUEST_TURNED_IN", "OnQuest")
  self:RegisterEvent("BAG_UPDATE_DELAYED", "Refresh")
  self:RegisterEvent("AUCTION_HOUSE_CLOSED", "Refresh")
  self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "OnWorld")
  self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnWorld")
  self:RegisterEvent("PLAYER_LEAVING_WORLD", function() H.Insights.Stop(); H.StopRoute(true) end)
  self:RegisterEvent("PLAYER_LOGOUT", function() H.Insights.Stop(); H.StopRoute(); H.SaveLog() end)
  for _, event in ipairs({"OnProfileChanged", "OnProfileCopied", "OnProfileReset"}) do
    Addon.db.RegisterCallback(self, event, "ProfileChanged")
  end
end

function Module:OnDisable()
  H.CloseSession()
  H.StopGuide()
  H.Routes.ClosePreview()
  H.Routes.CloseCalibration()
  H.Routes.CloseBuilder()
  H.Routes.Close()
  Addon:UnregisterChatCommand("fffroutes")
  H.Insights.Close()
  Addon:UnregisterChatCommand("fffinsights")
  if self.playback then self.playback:Hide() end
  Addon:UnregisterChatCommand("fffharvest")
  self:UnregisterAllEvents()
  for _, event in ipairs({"OnProfileChanged", "OnProfileCopied", "OnProfileReset"}) do
    Addon.db.UnregisterCallback(self, event)
  end
  self.panel:Hide()
  for _, row in ipairs(self.notices) do row:Hide() end
end
