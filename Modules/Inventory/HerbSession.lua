local addonName, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("HerbSession")
Module.displayName = "Herb session"
Module.description = "Track gathered herbs and their Auctionator value. Open with /fffharvest."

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
  row.amount:SetText("+" .. entry.count)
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
  panel.title = Label(panel, "GameFontNormal", "TOPLEFT", 12, -10, "Herb session")
  Action(panel, "Reset", -86, 46, function() self:Reset() end)
  Action(panel, "Options", -28, 56, function() Settings.OpenToCategory(self.settingsCategoryID) end)
  Action(panel, "x", -4, 22, function() SettingsForProfile().hidden = true; panel:Hide() end)
  Label(panel, "GameFontHighlightSmall", "TOPLEFT", 12, -33, "Herbs in bags")
  Label(panel, "GameFontHighlightSmall", "TOPRIGHT", -12, -33, "Gold per hour")
  panel.bags = Label(panel, "GameFontNormal", "TOPLEFT", 12, -49)
  panel.rate = Label(panel, "GameFontNormal", "TOPRIGHT", -12, -49)
  panel.total = Label(panel, "GameFontHighlightSmall", "TOPLEFT", 12, -81)
  panel.clock = Label(panel, "GameFontHighlightSmall", "TOPRIGHT", -12, -81)
  H.CreateGoal(panel)
  panel.footer = CreateFrame("Frame", nil, panel)
  local footer = panel.footer
  footer:SetSize(322, 49)
  footer:SetPoint("BOTTOM")
  panel.recent = Label(footer, "GameFontHighlightSmall", "TOPLEFT", 10, -3)
  panel.nodes = Label(footer, "GameFontHighlightSmall", "TOP", 25, -3)
  panel.space = Label(footer, "GameFontHighlightSmall", "TOPRIGHT", -10, -3)
  panel.pause = Action(footer, "Pause", -256, 60, function() self:Pause() end, -20)
  Action(footer, "History", -190, 64, function() self:ShowJournal("Sessions") end, -20)
  Action(footer, "Pickups", -125, 64, function() self:ShowJournal("Pickups") end, -20)
  Action(footer, "Herbs", -66, 58, function() self:ShowJournal("Herbs") end, -20)
  Action(footer, "Plan", -6, 58, function() self:ShowJournal("Plan") end, -20)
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
  self.panel.clock:SetText(self.paused and "Paused" or H.Clock(seconds))
  self.panel.rate:SetText(H.Rate(self.value, seconds, self.missing))
  H.UpdateStats(seconds)
  H.TickGoal(seconds)
  local journal = self.journal
  if journal and journal:IsShown() and (journal.tab == "Sessions" or journal.tab == "Zones") then
    H.DrawJournal()
  end
end

local function AuctionPrice(id)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  local price = api and api.GetAuctionPriceByItemID(addonName, id)
  return price and price > 0 and price or false
end
H.Price = AuctionPrice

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
  local prices = {}
  self.prices = prices
  local function Price(id)
    if prices[id] == nil then
      prices[id] = AuctionPrice(id)
    end
    return prices[id]
  end
  local bags, unknown, free = 0, false, 0
  for bag = 0, NUM_BAG_SLOTS do
    local slots, family = C_Container.GetContainerNumFreeSlots(bag)
    if family == 0 or family == 32 then free = free + slots end
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local id = C_Container.GetContainerItemID(bag, slot)
      if id and IsHerb(id) and prices[id] == nil then
        local price = Price(id)
        if price then bags = bags + price * C_Item.GetItemCount(id) else unknown = true end
      end
    end
  end
  panel.bags:SetText(Money(bags, unknown))
  panel.space:SetText(free <= 3 and ("|cffff715aLow: " .. free .. " free|r") or (free .. " free"))
  panel.pause:SetText(self.paused and "Resume" or "Pause")
  panel.pause:SetShown(self.started ~= nil)
  self.value, self.missing = 0, false
  for id, count in pairs(self.counts) do
    local price = Price(id)
    if price then self.value = self.value + count * price else self.missing = true end
  end
  panel.total:SetText("Session: " .. self.quantity .. " herbs   ·   " .. Money(self.value, self.missing))
  local extra = H.RefreshGoal()
  self:Tick()
  if self.timer and self.paused then self:CancelTimer(self.timer); self.timer = nil end
  if self.started and not self.paused and not self.timer then self.timer = self:ScheduleRepeatingTimer("Tick", 1) end
  panel.empty:SetShown(#self.history == 0)
  panel:SetHeight(157 + extra + math.max(1, #self.history) * 24)
  if panel.extra ~= extra then
    panel.extra = extra
    panel.empty:SetPoint("TOP", 0, -105 - extra)
    for i, row in ipairs(panel.rows) do row:SetPoint("TOP", 0, -100 - extra - (i - 1) * 24) end
  end
  for i, row in ipairs(panel.rows) do
    local entry = self.history[i]
    if entry then
      row.bg:SetColorTexture(accent[1], accent[2], accent[3], i == 1 and 0.14 or (i % 2 == 0 and 0.04 or 0))
      SetRow(row, entry, prices[entry.id], theme)
    else
      row:Hide()
    end
  end
  if self.journal and self.journal.tab ~= "Sessions" and self.journal.tab ~= "Zones" then H.DrawJournal() end
end

function Module:Reset()
  H.CloseSession()
  H.ResetGoal()
  self.started, self.quantity = nil, 0
  self.counts, self.history = {}, {}
  if self.timer then self:CancelTimer(self.timer); self.timer = nil end
  for _, row in ipairs(self.notices) do row:Hide() end
  self:Refresh()
end

-- Only accept personal loot from a gathering cast, never a bag count increase.
local gathering = {[2366] = true, [2368] = true, [3570] = true, [11993] = true}
function Module:OnCast(_, unit, _, spellID)
  if unit ~= "player" or self.paused then return end
  if gathering[spellID] or (self.herbalism and C_Spell.GetSpellName(spellID) == self.herbalism) then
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

function Module:OnLoot(_, text)
  if self.paused then return end
  if not self.gathering and GetTime() > self.untilTime then return end
  if issecretvalue and issecretvalue(text) then return end
  local id, name = text:match("|Hitem:(%d+)[^|]*|h%[([^|]+)%]|h")
  if not id then return end
  id = tonumber(id)
  local herb, icon = IsHerb(id)
  if not herb then return end
  local count
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):gsub("|Hitem:[^|]*|h%[[^|]+%]|h", "@")
  for _, pattern in ipairs(self.patterns) do
    local match = text:match(pattern)
    if match then count = tonumber(match) or 1; break end
  end
  if not count then return end
  self.quantity = self.quantity + count
  self.counts[id] = (self.counts[id] or 0) + count
  local entry = {id = id, name = name, icon = icon, count = count}
  local price = AuctionPrice(id)
  H.Record(entry, price)
  table.insert(self.history, 1, entry)
  self.history[11] = nil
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

function Module:Open()
  SettingsForProfile().hidden = false
  if self.panel:IsShown() then self:Refresh() else self.panel:Show() end
end

function Module:ProfileChanged()
  local settings = SettingsForProfile()
  local p = settings.position or {"TOPLEFT", "TOPLEFT", 28, -210}
  self.panel:ClearAllPoints()
  self.panel:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  if settings.hidden then self.panel:Hide() elseif self.started or settings.hidden == false then self:Open() end
end

Module.options = {
  type = "group", name = "Herb session", inline = true,
  args = {
    theme = {type = "select", name = "Theme", order = 1,
      values = H.themeNames,
      get = function() return SettingsForProfile().theme end,
      set = function(_, value) SettingsForProfile().theme = value; if Module.panel then Module:Refresh() end end},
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
  },
}

function Module:OnEnable()
  H.LoadLog()
  if not self.panel then self:CreatePanel() end
  self.patterns, self.notices = LootPatterns(), self.notices or {}
  self.herbalism = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(2366)
  self.untilTime, self.gathering = 0, false
  self:Reset()
  self:ProfileChanged()
  Addon:RegisterChatCommand("fffharvest", function() self:Open() end)
  self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnCast")
  self:RegisterEvent("LOOT_OPENED", "OnLootOpened")
  self:RegisterEvent("LOOT_CLOSED", "OnLootClosed")
  self:RegisterEvent("CHAT_MSG_LOOT", "OnLoot")
  self:RegisterEvent("BAG_UPDATE_DELAYED", "Refresh")
  self:RegisterEvent("AUCTION_HOUSE_CLOSED", "Refresh")
  self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "OnZone")
  self:RegisterEvent("PLAYER_LOGOUT", H.SaveLog)
  for _, event in ipairs({"OnProfileChanged", "OnProfileCopied", "OnProfileReset"}) do
    Addon.db.RegisterCallback(self, event, "ProfileChanged")
  end
end

function Module:OnDisable()
  H.CloseSession()
  Addon:UnregisterChatCommand("fffharvest")
  self:UnregisterAllEvents()
  for _, event in ipairs({"OnProfileChanged", "OnProfileCopied", "OnProfileReset"}) do
    Addon.db.UnregisterCallback(self, event)
  end
  self.panel:Hide()
  for _, row in ipairs(self.notices) do row:Hide() end
end
