-- Render the main tracker, recent pickups and floating loot notices.
local _, addonTable = ...
local H = addonTable.Harvest
local Module, themes, SettingsForProfile, Money = H.module, H.themes, H.settings, H.Money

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
  local now = GetTime()
  local shift = math.max(0, 0.54 - (now - (self.lastNotice or -1)))
  self.lastNotice = now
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

local function PulseCrest(panel)
  panel.pulse = 0
  panel.glow:SetAlpha(0)
  panel.glow:Show()
  panel:SetScript("OnUpdate", Shimmer)
end

local function CreatePriceRefresh(panel)
  -- Only the center emblem is clickable. The rest of the artwork spans the entire header.
  local button = CreateFrame("Button", nil, panel)
  button:SetSize(52, 48)
  button:SetPoint("TOP", 0, -25)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetScript("OnClick", function(_, mouseButton)
    if mouseButton == "RightButton" then
      local debugFrame = panel.valueDebug
      if debugFrame and debugFrame:IsShown() then debugFrame:Hide(); return end
      if not debugFrame then
        debugFrame = addonTable.ValueDebug.Create(panel, "Harvest  ·  Bag herbs", function() Module:Refresh() end)
        panel.valueDebug = debugFrame
      end
      addonTable.ValueDebug.Anchor(debugFrame)
      debugFrame:Show()
      -- Inspect the displayed total without replacing a stale quote before it can be compared.
      if Module.allLoot or panel.isCompact then
        Module:Refresh()
      else
        H.DisplayBagHerbs(debugFrame, Module)
      end
      return
    end
    Module:Refresh()
    PulseCrest(panel)
  end)
  button:SetScript("OnEnter", function(frame)
    GameTooltip:SetOwner(frame, "ANCHOR_NONE")
    GameTooltip:SetText("Refresh prices")
    GameTooltip:AddLine("Click to refresh market values and vendor ceilings.", 1, 1, 1)
    GameTooltip:AddLine("Right-click to toggle the bag herb breakdown.", 1, 1, 1)
    GameTooltip:Show()

    -- Measure after layout. The tooltip and tracker can use different UI scales.
    local gap = 6
    local room = UIParent:GetTop() * UIParent:GetEffectiveScale() - panel:GetTop() * panel:GetEffectiveScale()
    GameTooltip:ClearAllPoints()
    if room >= (GameTooltip:GetHeight() + gap) * GameTooltip:GetEffectiveScale() then
      GameTooltip:SetPoint("BOTTOM", panel, "TOP", 0, gap)
    else
      GameTooltip:SetPoint("TOP", panel, "BOTTOM", 0, -gap)
    end
  end)
  button:SetScript("OnLeave", function(frame)
    if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
  end)
  return button
end

local function Light(parent, cell, size)
  local texture = parent:CreateTexture(nil, "ARTWORK")
  texture:SetTexture(H.artPath .. "HerbLights")
  texture:SetTexCoord(cell / 4, (cell + 1) / 4, 0, 1)
  texture:SetSize(size, size)
  texture:SetBlendMode("ADD")
  return texture
end

H.Action, H.Label, H.Light = Action, Label, Light

function H.StopClock()
  if not Module.timer then return end
  Module:CancelTimer(Module.timer)
  Module.timer = nil
end

function H.ShowStartPrompt(name)
  local prompt = Module.startPrompt
  if not prompt then
    prompt = H.UI.Dialog(320, 100)
    prompt.title = Label(prompt, "GameFontNormalLarge", "TOP", 0, -12, "Start a Harvest session?")
    H.UI.Window(prompt)
    prompt.detail = Label(prompt, "GameFontHighlightSmall", "TOP", 0, -39)
    prompt.start = H.UI.Button(prompt, "Start", -164, 140, function() Module:StartSession() end, -65, "primary")
    prompt.cancel = H.UI.Button(prompt, "Not now", -16, 140, H.DismissStart, -65)
    prompt:SetScript("OnUpdate", function(frame)
      if GetTime() >= frame.expires then H.DismissStart() end
    end)
    Module.startPrompt = prompt
  end
  prompt.detail:SetText("Include " .. name .. " and start tracking now.")
  prompt.expires = GetTime() + 30
  prompt:Show()
end

function H.DismissCityPrompt()
  if Module.cityPrompt then Module.cityPrompt:Hide() end
  Module.cityPromptOffered = nil
end

function H.UpdateCityPrompt()
  if not Module.log or Module.inCity ~= true then
    H.DismissCityPrompt()
    return
  end
  -- World entry and zone changes can fire together. Ask only once per visit.
  if Module.cityPromptOffered then return end
  Module.cityPromptOffered = true
  local prompt = Module.cityPrompt
  if not prompt then
    prompt = H.UI.Dialog(368, 120)
    prompt.title = Label(prompt, "GameFontNormalLarge", "TOP", 0, -12, "Harvest paused in the city")
    H.UI.Window(prompt)
    Label(prompt, "GameFontHighlightSmall", "TOP", 0, -39, "Stop this session and keep it in History?")
    prompt.detail = Label(prompt, "GameFontHighlightSmall", "TOP", 0, -57)
    prompt.stop = H.UI.Button(prompt, "Stop session", -188, 164, function() Module:Reset() end, -85, "primary")
    prompt.keep = H.UI.Button(prompt, "Keep session", -16, 164, function() prompt:Hide() end, -85)
    Module.cityPrompt = prompt
  end
  prompt.detail:SetText(Module.log.paused and "If kept, it stays paused until you click Resume."
    or "If kept, it resumes when you leave the city.")
  prompt:Show()
end

function Module:CreatePanel()
  local panel = CreateFrame("Frame", nil, UIParent)
  self.panel = panel
  panel:SetSize(322, 132)
  panel:SetClampedToScreen(true)
  panel:SetMovable(true)
  panel:EnableMouse(true)
  local function StartDrag() panel:StartMoving() end
  local function StopDrag()
    panel:StopMovingOrSizing()
    local point, _, relative, x, y = panel:GetPoint()
    SettingsForProfile().position = {point, relative, x, y}
    if panel.valueDebug and panel.valueDebug:IsShown() then addonTable.ValueDebug.Anchor(panel.valueDebug) end
  end
  local function AllowDrag(frame)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", StartDrag)
    frame:SetScript("OnDragStop", StopDrag)
  end
  AllowDrag(panel)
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
  panel.refreshPrices = CreatePriceRefresh(panel)
  AllowDrag(panel.refreshPrices)
  panel.mode = Action(panel, "", -248, 70, function() H.SetMode(not self.allLoot) end)
  panel.title = Label(panel, "GameFontNormalSmall", "TOPLEFT", 76, -10)
  panel.session = Action(panel, "Start", -86, 46, function()
    if self.log then self:Reset() else self:StartSession() end
  end)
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
  panel.empty = Label(panel, "GameFontDisable", "TOP", 0, -105)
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
    if panel.valueDebug then panel.valueDebug:Hide() end
    H.StopClock()
  end)
  panel:Hide()
end

function Module:Tick()
  local seconds = self:Seconds()
  local clock = self.paused and "Paused" or self.log and H.Clock(seconds) or "Stopped"
  if self.inCity == "loading" then clock = "Loading"
  elseif self.inCity then clock = self.log and "Paused (city)" or "In city" end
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
  panel.session:SetText(not self.log and "Start" or self.paused and "Finish" or "Stop")
  panel.session:SetShown(self.log ~= nil or not self.inCity)
  if self.inCity == "loading" then
    panel.empty:SetText("Waiting for your zone.")
  elseif self.inCity then
    panel.empty:SetText("Tracking is off in cities.")
  elseif not self.log then
    panel.empty:SetText("Click Start to record a session.")
  else
    panel.empty:SetText(all and "No loot yet." or "No herbs gathered yet.")
  end
  local bags, unknown, free = H.RefreshValues(self, compact)
  local prices = self.prices
  panel.space:SetText(free <= 3 and ("|cffff715aLow: " .. free .. " free|r") or (free .. " free"))
  panel.pause:SetText(self.paused and "Resume" or "Pause")
  panel.pause:SetShown(self.started ~= nil and not self.inCity)
  panel.total:SetText("Session: " .. self.quantity .. (all and " items" or " herbs") .. "   ·   " .. Money(self.value, self.missing))
  panel.bags:SetText(compact and Money(self.value, self.missing) or Money(all and self.cash or bags, unknown))
  local extra = H.RefreshGoal()
  if compact then panel.goal:Hide(); extra = 0 end
  self:Tick()
  if self.paused then H.StopClock() end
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
      SetRow(row, entry, entry.id == 0 and entry.price or prices[entry.variant or entry.id], theme)
    else
      row:Hide()
    end
  end
  local j = self.journal
  if j and j.tab ~= "Sessions" and j.tab ~= "Zones" and j.tab ~= "Runs" then H.DrawJournal() end
end

function H.ShowPickup(entry)
  local self, price = Module, entry.price
  local settings = SettingsForProfile()
  if not settings.hidden and not self.panel:IsShown() then self.panel:Show() else self:Refresh() end
  if self.panel:IsShown() then PulseCrest(self.panel) end
  H.Reward(entry, price)
  H.AfterPickup(entry)
  if not settings.quiet then self:Notify(entry, price) end
end

