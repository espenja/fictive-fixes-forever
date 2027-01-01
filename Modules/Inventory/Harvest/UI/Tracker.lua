-- Build the tracker and handle its controls, prompts and floating notices.
local addonName, addonTable = ...
local H = addonTable.Harvest
local Module, SettingsForProfile, Money = H.module, H.settings, H.Money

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

function H.SetTrackerRow(row, entry, price, theme, summary)
  row.icon:SetTexture(entry.icon)
  row.icon:SetDesaturated(theme.greyscale or false)
  row.name:SetText(entry.name)
  row.amount:SetText(summary and tostring(entry.count) or entry.id == 0 and "+" or "+" .. entry.count)
  row.amount:SetTextColor(unpack(theme.accent))
  row.value:SetText(summary and Money(entry.value, entry.missing) or price and Money(price * entry.count) or "No price")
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
      -- Move the whole stack together when a node yields several items.
      Animate(other, shift)
    end
  end
  if not row then
    row = CreateRow(UIParent, true)
    row:SetFrameStrata("HIGH")
    row:SetScript("OnUpdate", Animate)
    self.notices[#self.notices + 1] = row
  end
  local theme = H.Theme()
  H.SetTrackerRow(row, entry, price, theme)
  H.StyleNotice(row, entry, price)
  row.age = 0
  Animate(row, 0)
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
  if SettingsForProfile().calm then return end
  panel.pulse = 0
  panel.glow:SetAlpha(0)
  panel.glow:Show()
  panel:SetScript("OnUpdate", Shimmer)
end

local function ToggleBreakdown(panel)
  if panel.quickSettings then panel.quickSettings:Hide() end
  local debugFrame = panel.valueDebug
  if debugFrame and debugFrame:IsShown() then debugFrame:Hide(); return end
  if not debugFrame then
    debugFrame = addonTable.ValueDebug.Create(panel, "Harvest", function() Module:Refresh() end)
    panel.valueDebug = debugFrame
  end
  addonTable.ValueDebug.Anchor(debugFrame)
  debugFrame:Show()
  -- Inspect the displayed total without replacing a stale quote before it can be compared.
  if Module.allLoot or panel.isCompact then Module:Refresh()
  else H.DisplayBagResources(debugFrame, Module) end
end

local function AnchorSettings(panel)
  local menu = panel.quickSettings
  local right = (panel:GetCenter() + panel:GetWidth() / 2) * panel:GetEffectiveScale()
  local room = UIParent:GetWidth() * UIParent:GetEffectiveScale() - right
  menu:ClearAllPoints()
  if room >= (menu:GetWidth() + 6) * menu:GetEffectiveScale() then
    menu:SetPoint("TOPLEFT", panel, "TOPRIGHT", 6, 0)
  else
    menu:SetPoint("TOPRIGHT", panel, "TOPLEFT", -6, 0)
  end
end

local function RefreshFullSettings()
  if Module.settingsPanel and Module.settingsPanel:IsVisible() then
    LibStub("AceConfigRegistry-3.0"):NotifyChange(addonName .. "_" .. Module:GetName())
  end
end

local function CreateQuickSettings(panel)
  local ui = H.UI
  local menu = ui.Dialog(244, 1)
  menu:SetScript("OnDragStart", nil)
  menu.title = Label(menu, "GameFontNormal", "TOPLEFT", 12, -12, "Quick settings")
  ui.Window(menu)
  ui.Button(menu, "x", -9, 24, function() menu:Hide() end, -7)
  local pages = Module.options.args
  local tracker, rings = pages.tracker.args, pages.rings.args
  local main = CreateFrame("Frame", nil, menu)
  main:SetAllPoints(menu)
  local controls = {}
  local goal, theme, mode = pages.goals.args.goal, tracker.theme, tracker.mode
  local function Draw()
    menu.mode:SetText("Tracking: " .. mode.values[mode.get()])
    menu.stats.caption = Module.allLoot and "15m/hr · items · bags" or "15m/hr · nodes · bags"
    menu.goal:SetText("Session goal: " .. goal.values[goal.get()])
    menu.theme:SetText("Theme: " .. theme.values[theme.get()])
    for _, control in ipairs(controls) do
      local option = control.option
      local value = option.get()
      local state = option.values and option.values[value] or (value and "On" or "Off")
      control:SetText(control.caption .. ": " .. state)
    end
    menu.refreshReminders()
  end
  local rowHeight = 25
  local rowY, rowParent = -35, main
  local function Heading(text)
    local heading = Label(main, "GameFontNormalSmall", "TOPLEFT", 12, rowY, text)
    heading:SetHeight(16)
    rowY = rowY - 22
    return heading
  end
  local function Row(text, click, style)
    local button = ui.Button(rowParent, text, -10, 224, click, rowY, style)
    rowY = rowY - rowHeight
    return button
  end
  local function Add(key, caption, option)
    local button = Row("", function()
      local value = option.get()
      if option.values then
        value = value == "off" and "farming" or value == "farming" and "always" or "off"
      else
        value = not value
      end
      option.set(nil, value)
      RefreshFullSettings()
      Draw()
    end)
    button.caption, button.option = caption, option
    controls[#controls + 1] = button
    menu[key] = button
  end

  local function Back()
    if menu.picker then menu.picker:Hide(); menu.picker = nil end
    menu.title:SetText("Quick settings")
    main:Show()
    Draw()
  end
  local function MarkSelection(picker, option)
    local current = option.get()
    for value, button in pairs(picker.choices) do
      button:SetText((value == current and "[x] " or "") .. option.values[value])
    end
  end
  local function Picker(key, title, option, keys)
    local function Open()
      local picker = menu[key .. "Picker"]
      if not picker then
        picker = CreateFrame("Frame", nil, menu)
        picker:SetAllPoints(menu)
        picker.choices, picker.option = {}, option
        for index, value in ipairs(keys) do
          picker.choices[value] = ui.Button(picker, option.values[value], -10, 224, function()
            option.set({key}, value)
            RefreshFullSettings()
            if key == "theme" then MarkSelection(picker, option) else Back() end
          end, -39 - (index - 1) * 28, nil, key == "theme" and value or nil)
        end
        picker.back = ui.Button(picker, "Back", -10, 224, Back, -39 - #keys * 28)
        menu[key .. "Picker"] = picker
      end
      MarkSelection(picker, option)
      menu.picker = picker
      menu.title:SetText(title)
      main:Hide()
      picker:Show()
    end
    menu[key] = Row("", Open)
    return Open
  end
  local keys = {}
  for key in pairs(theme.values) do keys[#keys + 1] = key end
  table.sort(keys, function(a, b) return theme.values[a] < theme.values[b] end)
  menu.trackerHeading = Heading("Tracker")
  menu.openMode = Picker("mode", "Tracking", mode, H.modeOrder)
  Add("summary", "Session summary", tracker.summary)
  Add("summaryByValue", "Sort summary by total value", tracker.summaryByValue)
  Add("encounters", "Player encounters", tracker.showEncounters)
  Add("stats", nil, tracker.showStats)
  Picker("goal", "Session goal", goal, {"none", "gold", "herb", "nodes", "materials", "plan"})

  menu.appearanceHeading = Heading("Appearance")
  Add("calm", "Calm mode", tracker.calm)
  Add("greyscale", "Greyscale", tracker.greyscale)
  Add("lights", "Fairy and stars", tracker.lights)
  Add("notices", "Floating pickups", tracker.notices)
  Picker("theme", "Theme", theme, keys)

  menu.mapsHeading = Heading("Maps")
  Add("minimap", "Minimap ring", rings.showHerbRange)
  Add("world", "World map ring", rings.showWorldHerbRange)
  Add("facing", "Facing line", rings.showHerbFacing)
  Add("lockGuide", rings.lockGuide.name, rings.lockGuide)
  Add("drawingTools", "Quick drawing tools", rings.drawingTools)
  Add("paint", "Map paint", rings.mapPaint)
  menu.clearPaint = Row(rings.clearMapPaint.name, rings.clearMapPaint.func)
  local reminders = H.MapReminders
  menu.clearReminders = ui.Button(main, "Clear all reminder circles", -10, 224, reminders.Clear, rowY)
  menu.clearReminders:Hide()

  local lower = CreateFrame("Frame", nil, main)
  lower:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", 0, 0)
  lower:SetPoint("TOPRIGHT", main, "TOPRIGHT", 0, 0)
  rowParent = lower
  rowY = rowY - 6
  menu.breakdown = Row("Bag value breakdown", function() ToggleBreakdown(panel) end)
  menu.options = Row("All settings", function()
    menu:Hide()
    Settings.OpenToCategory(Module.settingsCategoryID)
  end, "primary")
  local normalHeight = -rowY + 13
  menu:SetHeight(normalHeight)
  menu.refreshReminders = function()
    local shown = reminders.Has()
    if menu.picker or menu.clearReminders:IsShown() == shown then return end
    local extra = shown and rowHeight or 0
    menu.clearReminders:SetShown(shown)
    lower:SetPoint("TOPRIGHT", main, "TOPRIGHT", 0, -extra)
    menu:SetHeight(normalHeight + extra)
  end
  menu.back = Back
  menu.refresh = function()
    if menu.picker then MarkSelection(menu.picker, menu.picker.option) else Draw() end
  end
  return menu
end

local function ToggleSettings(panel, tracking)
  local menu = panel.quickSettings
  if not tracking and menu and menu:IsShown() then menu:Hide(); return end
  if panel.valueDebug then panel.valueDebug:Hide() end
  if not menu then
    menu = CreateQuickSettings(panel)
    panel.quickSettings = menu
  end
  AnchorSettings(panel)
  menu.back()
  if tracking then menu.openMode() end
  menu:Show()
end

local function CreatePriceRefresh(panel)
  -- Only the center emblem is clickable. The rest of the artwork spans the entire header.
  local button = CreateFrame("Button", nil, panel)
  button:SetSize(52, 48)
  button:SetPoint("TOP", 0, -25)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetScript("OnClick", function(_, mouseButton)
    if mouseButton == "RightButton" then
      GameTooltip:Hide()
      if IsShiftKeyDown() then return ToggleBreakdown(panel) end
      return ToggleSettings(panel)
    end
    Module:Refresh()
    PulseCrest(panel)
  end)
  button:SetScript("OnEnter", function(frame)
    GameTooltip:SetOwner(frame, "ANCHOR_NONE")
    GameTooltip:SetText("Refresh prices")
    GameTooltip:AddLine("Click to refresh market values and vendor ceilings.", 1, 1, 1)
    GameTooltip:AddLine("Right-click for quick settings.", 1, 1, 1)
    GameTooltip:AddLine("Shift-right-click for the bag value breakdown.", 1, 1, 1)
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
    prompt.onEscape = H.DeclineStart
    prompt.cancel = H.UI.Button(prompt, "Not now", -16, 140, H.DeclineStart, -65)
    prompt:SetScript("OnUpdate", function(frame)
      if GetTime() >= frame.expires then H.DismissStart() end
    end)
    Module.startPrompt = prompt
  end
  prompt.detail:SetText("Include " .. name .. " and start tracking now.")
  prompt.expires = GetTime() + 30
  prompt:Show()
end

function H.DismissDungeonPrompt()
  if Module.dungeonPrompt then Module.dungeonPrompt:Hide() end
end

function H.ShowDungeonPrompt(starting)
  local settings = SettingsForProfile()
  if settings.calm or settings.askDungeon == false then return end
  local prompt = Module.dungeonPrompt
  if not prompt then
    prompt = H.UI.Dialog(320, 100)
    prompt.title = Label(prompt, "GameFontNormalLarge", "TOP", 0, -12)
    H.UI.Window(prompt)
    prompt.detail = Label(prompt, "GameFontHighlightSmall", "TOP", 0, -39)
    prompt.accept = H.UI.Button(prompt, "Start", -164, 140, function()
      prompt:Hide()
      if prompt.starting then Module:StartSession() else Module:FinishSession() end
    end, -65, "primary")
    prompt.cancel = H.UI.Button(prompt, "Not now", -16, 140, H.DismissDungeonPrompt, -65)
    Module.dungeonPrompt = prompt
  end
  prompt.starting = starting
  prompt.title:SetText(starting and "Start a dungeon session?" or "Stop this dungeon session?")
  prompt.detail:SetText(starting and "Switch to All loot and track this run." or "You left the dungeon. Save this session in History?")
  prompt.accept:SetText(starting and "Start" or "Stop session")
  prompt.cancel:SetText(starting and "Not now" or "Keep session")
  prompt:Show()
end

function H.DismissCityPrompt()
  if Module.cityPrompt then Module.cityPrompt:Hide() end
  Module.cityPromptOffered = nil
end

function H.UpdateCityPrompt()
  if not Module.log or Module.inCity ~= true or SettingsForProfile().calm then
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
    prompt.stop = H.UI.Button(prompt, "Stop session", -188, 164, function() Module:FinishSession() end, -85, "primary")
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
    if panel.quickSettings and panel.quickSettings:IsShown() then AnchorSettings(panel) end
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
  H.CreateHeaderArt(panel, true)
  panel.refreshPrices = CreatePriceRefresh(panel)
  AllowDrag(panel.refreshPrices)
  panel.mode = Action(panel, "", -248, 70, function(_, mouse)
    if mouse == "RightButton" then return ToggleSettings(panel, true) end
    H.SetMode(self.allLoot and (SettingsForProfile().lastGatherMode or "herbs") or "all")
    RefreshFullSettings()
  end)
  panel.mode:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  panel.mode:SetScript("OnEnter", function(button)
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText("Tracking: " .. H.modeNames[self.mode])
    local target = self.allLoot and (SettingsForProfile().lastGatherMode or "herbs") or "all"
    GameTooltip:AddLine("Click to show " .. H.modeNames[target] .. ".", 1, 1, 1)
    GameTooltip:AddLine("Right-click to choose any tracking view.", 1, 1, 1)
    GameTooltip:Show()
  end)
  panel.mode:SetScript("OnLeave", function() GameTooltip:Hide() end)
  panel.title = Label(panel, "GameFontNormalSmall", "TOPLEFT", 76, -10)
  panel.pause = Action(panel, "Pause", -72, 58, function() self:Pause() end)
  panel.session = Action(panel, "Start", -26, 46, function()
    if self.log then self:FinishSession() else self:StartSession() end
  end)
  Action(panel, "x", -4, 22, function() SettingsForProfile().hidden = true; panel:Hide() end)
  panel.bagLabel = Label(panel, "GameFontHighlightSmall", "TOPLEFT", 12, -33)
  Label(panel, "GameFontHighlightSmall", "TOPRIGHT", -12, -33, "Gold per hour")
  panel.bags = Label(panel, "GameFontNormal", "TOPLEFT", 12, -49)
  panel.rate = Label(panel, "GameFontNormal", "TOPRIGHT", -12, -49)
  panel.total = Label(panel, "GameFontHighlightSmall", "TOPLEFT", 12, -81)
  panel.clock = Label(panel, "GameFontHighlightSmall", "TOPRIGHT", -12, -81)
  panel.total:SetPoint("TOPRIGHT", panel.clock, "TOPLEFT", -5, 0)
  panel.total:SetJustifyH("LEFT")
  panel.total:SetWordWrap(false)
  H.CreateGoal(panel)
  AllowDrag(panel.goal)
  H.CreateGuidePanel(panel)
  local encounters = CreateFrame("Frame", nil, panel)
  encounters:SetSize(322, 19)
  panel.encounters = encounters
  encounters.total = Label(encounters, "GameFontHighlightSmall", "LEFT", 10, 0)
  encounters.rate = Label(encounters, "GameFontHighlightSmall", "RIGHT", -10, 0)
  panel.footer = CreateFrame("Frame", nil, panel)
  local footer = panel.footer
  footer:SetSize(322, 49)
  footer:SetPoint("BOTTOM")
  panel.recent = Label(footer, "GameFontHighlightSmall", "TOPLEFT", 10, -3)
  panel.statsDivider = footer:CreateTexture(nil, "ARTWORK")
  panel.statsDivider:SetSize(302, 1)
  panel.nodes = Label(footer, "GameFontHighlightSmall", "TOP", 25, -3)
  panel.space = Label(footer, "GameFontHighlightSmall", "TOPRIGHT", -10, -3)
  local bagIcon = footer:CreateTexture(nil, "ARTWORK")
  panel.bagIcon = bagIcon
  bagIcon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
  bagIcon:SetSize(14, 14)
  bagIcon:SetPoint("RIGHT", panel.space, "LEFT", -3, 0)
  bagIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  panel.buttonDivider = footer:CreateTexture(nil, "ARTWORK")
  panel.buttonDivider:SetSize(302, 1)
  panel.buttonDivider:SetPoint("TOP", footer, "TOP", 0, -19)
  Action(footer, "Options", -270, 51, function() Settings.OpenToCategory(self.settingsCategoryID) end, -20)
  Action(footer, "History", -222, 48, function() self:ShowJournal("Sessions") end, -20)
  Action(footer, "Pickups", -173, 49, function() self:ShowJournal("Pickups") end, -20)
  panel.items = Action(footer, "Herbs", -133, 40, function() self:ShowJournal("Herbs") end, -20)
  Action(footer, "Plan", -101, 32, function() self:ShowJournal("Plan") end, -20)
  panel.routes = Action(footer, "Routes", -56, 45, function(button, mouse)
    if mouse == "RightButton" then return H.Routes.ShowQuickRoutes(button) end
    if H.Routes.quick then H.Routes.quick:Hide() end
    H.Routes.Open()
  end, -20)
  panel.routes:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  panel.routes:SetScript("OnEnter", function(button)
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText("Routes")
    GameTooltip:AddLine("Left-click to manage routes. Right-click to switch routes in this zone.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  panel.routes:SetScript("OnLeave", function() GameTooltip:Hide() end)
  panel.compact = Action(footer, "Compact", -1, 55, function()
    local settings = SettingsForProfile()
    settings.compact = not settings.compact
    if not settings.compact and not self.allLoot and self.bagValue == nil then self:Refresh()
    else self:RedrawTracker() end
  end, -20)
  panel.summaryOffset = 0
  panel:SetScript("OnMouseWheel", H.ScrollSummary)
  panel.empty = Label(panel, "GameFontDisable", "TOP", 0, -105)
  panel.rows = {}
  for i = 1, 10 do
    local row = CreateRow(panel)
    row:SetPoint("TOP", 0, -100 - (i - 1) * 24)
    panel.rows[i] = row
  end
  panel:SetScript("OnShow", function() self:Refresh() end)
  panel:SetScript("OnHide", function()
    self:CancelTrackerRefresh()
    panel:SetScript("OnUpdate", nil)
    panel.lights:SetScript("OnUpdate", nil)
    panel.glow:Hide()
    if self.journal then self.journal:Hide() end
    if panel.valueDebug then panel.valueDebug:Hide() end
    if panel.quickSettings then panel.quickSettings:Hide() end
    if H.Routes.quick then H.Routes.quick:Hide() end
    H.StopClock()
  end)
  panel:Hide()
end

function H.ShowPickup(entry)
  local self, price = Module, entry.price
  local settings = SettingsForProfile()
  if self.panel:IsShown() then
    H.AddPickupValue(self, entry)
    self:RedrawTracker("pickup")
  elseif not settings.calm and not settings.hidden then
    self.panel:Show()
  end
  H.AfterPickup(entry)
  if settings.calm then return end
  if self.panel:IsShown() then PulseCrest(self.panel) end
  H.Reward(entry, price)
  if not settings.quiet then self:Notify(entry, price) end
end

