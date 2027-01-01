-- Refresh the tracker without rebuilding frames or rescanning bags on scroll.
local _, addonTable = ...
local H = addonTable.Harvest
local Module, SettingsForProfile, Money = H.module, H.settings, H.Money

local function UpdateEncounters(self)
  local row = self.panel.encounters
  if not row:IsShown() then return end
  local count, watched = H.Insights.EncounterTotals()
  local enabled = H.Insights.Enabled("record") and H.Insights.Enabled("players")
  local active = enabled and (watched > 0 or count > 0 or H.Insights.Nearby() ~= nil)
  if row.count == count and row.watched == watched and row.enabled == enabled and row.active == active then return end
  row.count, row.watched, row.enabled, row.active = count, watched, enabled, active
  row.total:SetText("Player encounters: " .. (active and count or enabled and "—" or "Off"))
  local rate = enabled and watched >= 1 and ("%.1f"):format(count * 3600 / watched) or "—"
  row.rate:SetText(rate .. " encounters/hr")
end

local function UpdateStats(panel, seconds)
  local rate = Module.session and H.RecentRate(seconds) or "—"
  panel.recent:SetText("15m/hr: " .. rate)
  local unit = Module.allLoot and " items/hr" or " nodes/hr"
  local count = Module.allLoot and Module.quantity or (Module.session and Module.session.nodes)
  panel.nodes:SetText((seconds >= 1 and ("%.1f"):format(count * 3600 / seconds) or "—") .. unit)
end

local function UpdateClock(self)
  local seconds = self:Seconds()
  local clock = self.paused and "Paused" or self.log and H.Clock(seconds) or "Stopped"
  if self.log and self.log.autoPause then clock = "Paused: " .. self.log.autoPause end
  if self.inCity == "loading" then clock = "Loading"
  elseif self.inCity then clock = self.log and "Paused (city)" or "In city" end
  self.panel.clock:SetText(clock)
  self.panel.rate:SetText(H.Rate(self.value, seconds, self.missing))
  UpdateStats(self.panel, seconds)
  UpdateEncounters(self)
  if self.panel.isCompact then self.panel.nodes:SetText(clock) end
  H.TickGoal(seconds)
  H.UpdateGuide(self.panel, seconds)
end

function Module:Tick()
  UpdateClock(self)
  H.TickJournal()
end

local shortcuts = {herbs = "Show herbs", mining = "Show mining", both = "Show both"}

local bagLabels = {herbs = "Herbs in bags", mining = "Minerals in bags", both = "Materials in bags", all = "Session value"}

local function ByItemName(a, b)
  if a.name == b.name then return a.id < b.id end
  return a.name < b.name
end

local function ByItemValue(a, b)
  if a.value == b.value then return ByItemName(a, b) end
  return a.value > b.value
end

local function Summarize(self, panel, byValue)
  local rows, byID = panel.summaryRows, panel.summaryByID
  if not rows then
    rows, byID = {}, {}
    panel.summaryRows, panel.summaryByID = rows, byID
  end
  wipe(byID)
  local used = 0
  -- Group variants into one item row, but value each variant with its own quote.
  for key, count in pairs(self.counts) do
    local entry = self.itemEntries[key]
    local row = byID[entry.id]
    if not row then
      used = used + 1
      row = rows[used] or {}
      rows[used], byID[entry.id] = row, row
      row.id, row.name, row.icon = entry.id, entry.name, entry.icon
      row.count, row.value, row.missing = 0, 0, false
    elseif entry.name < row.name then
      row.name, row.icon = entry.name, entry.icon
    end
    row.count = row.count + count
    local price = self.prices[key]
    if price then row.value = row.value + price * count else row.missing = true end
  end
  for i = #rows, used + 1, -1 do rows[i] = nil end
  table.sort(rows, byValue and ByItemValue or ByItemName)
  return rows
end

local function ListRows(self, panel, compact, summary, byValue)
  local session = summary and self.session or nil
  if panel.summarySession ~= session or panel.summarySort ~= byValue then
    panel.summarySession, panel.summarySort = session, byValue
    panel.summaryOffset, panel.summaryDirty = 0, true
  end
  if compact or not summary then
    panel:EnableMouseWheel(false)
    return self.history, 0, compact and 0 or #self.history
  end
  local entries = panel.summaryRows
  if panel.summaryDirty then
    entries = Summarize(self, panel, byValue)
    panel.summaryDirty = nil
  end
  local maxOffset = math.max(0, #entries - #panel.rows)
  panel.summaryOffset = math.min(panel.summaryOffset, maxOffset)
  panel:EnableMouseWheel(maxOffset > 0)
  return entries, panel.summaryOffset, math.min(#panel.rows, #entries)
end

local function DrawRows(panel, entries, rowOffset, count, summary)
  local theme, prices = panel.theme, Module.prices
  local accent = theme.accent
  for i, row in ipairs(panel.rows) do
    local entry = i <= count and entries[rowOffset + i]
    if entry then
      row.bg:SetColorTexture(accent[1], accent[2], accent[3], not summary and i == 1 and 0.14 or (i % 2 == 0 and 0.04 or 0))
      local price = not summary and (entry.id == 0 and entry.price or prices[entry.variant or entry.id])
      H.SetTrackerRow(row, entry, price, theme, summary)
    else
      row:Hide()
    end
  end
end

function H.ScrollSummary(panel, delta)
  local rows = panel.summaryRows
  local offset = math.max(0, math.min(panel.summaryOffset - delta, #rows - #panel.rows))
  if offset == panel.summaryOffset then return end
  panel.summaryOffset = offset
  DrawRows(panel, rows, offset, panel.visibleRows, true)
end

local function ApplyAppearance(panel, theme, key)
  H.ApplyCrest(panel, key)
  H.UpdateLights(panel.lights, theme.accent)
  if panel.theme == theme then return end
  panel.theme = theme
  local base, accent = theme.base, theme.accent
  local grey = theme.greyscale or false
  panel.bagIcon:SetDesaturated(grey)
  if grey then
    panel.bags:SetTextColor(1, 1, 1)
    panel.rate:SetTextColor(1, 1, 1)
  else
    panel.bags:SetTextColor(1, 0.82, 0)
    panel.rate:SetTextColor(1, 0.82, 0)
  end
  panel.bg:SetColorTexture(base[1], base[2], base[3], 0.94)
  panel.strip:SetColorTexture(unpack(accent))
  panel.header:SetColorTexture(accent[1], accent[2], accent[3], 0.09)
  panel.title:SetTextColor(unpack(accent))
  panel.clock:SetTextColor(unpack(accent))
  panel.statsDivider:SetColorTexture(accent[1], accent[2], accent[3], 0.55)
  panel.buttonDivider:SetColorTexture(accent[1], accent[2], accent[3], 0.55)
end

local function UpdateControls(self, panel, unit)
  local all, mode, compact = self.allLoot, self.mode, panel.isCompact
  panel.compact:SetText(compact and "Expand" or "Compact")
  panel.total:SetShown(not compact)
  panel.clock:SetShown(not compact)
  panel.title:SetText(mode == "both" and "Herbs + Mining" or H.modeNames[mode])
  panel.mode:SetText(all and shortcuts[SettingsForProfile().lastGatherMode or "herbs"] or "Show all")
  panel.bagLabel:SetText(compact and "Session value" or bagLabels[mode])
  panel.items:SetText(mode == "herbs" and "Herbs" or "Items")
  panel.session:SetText(not self.log and "Start" or self.paused and "Finish" or "Stop")
  panel.session:SetShown(self.log ~= nil or not self.inCity)
  if self.inCity == "loading" then
    panel.empty:SetText("Waiting for your zone.")
  elseif self.inCity then
    panel.empty:SetText("Tracking is off in cities.")
  elseif not self.log then
    panel.empty:SetText("Click Start to record a session.")
  else
    panel.empty:SetText(all and "No loot yet." or "No " .. unit .. " gathered yet.")
  end
  panel.pause:SetText(self.paused and "Resume" or "Pause")
  local reason = self.log and self.log.autoPause
  panel.pause:SetShown(self.started ~= nil and not self.inCity and (not reason or reason == "Idle"))
end

local function UpdateValues(self, panel, unit, grey)
  local all, compact = self.allLoot, panel.isCompact
  local free = self.freeSlots
  local space = free == 0 and "Bags full" or (free .. " free")
  if free <= 3 then
    if grey then space = free > 0 and ("Low: " .. free .. " free") or space
    else space = "|cffff715a" .. space .. "|r" end
  end
  panel.space:SetText(space)
  local value = Money(self.value, self.missing)
  if not compact then
    local detail = all and ("Cash: " .. Money(self.cash)) or value
    panel.total:SetText("Session: " .. self.quantity .. " " .. unit .. "   ·   " .. detail)
  end
  panel.bags:SetText((compact or all) and value or Money(self.bagValue, self.bagMissing))
end

local function Layout(panel, settings, count, extra)
  local compact = panel.isCompact
  local showEncounters = not compact and Module.log ~= nil and settings.showEncounters ~= false
  local showStats = settings.showStats ~= false
  panel.recent:SetShown(showStats)
  panel.nodes:SetShown(showStats or compact)
  panel.space:SetShown(showStats)
  panel.bagIcon:SetShown(showStats)
  panel.encounters:SetShown(showEncounters)
  panel.empty:SetShown(not compact and count == 0)
  panel.statsDivider:SetShown(count > 0 and (showStats or showEncounters))
  local guide = H.GuideHeight()
  panel.guideName:SetShown(guide > 0)
  panel.guidePace:SetShown(guide > 0)
  panel.stopGuide:SetShown(guide > 0)
  local encounterHeight = 0
  if showEncounters then
    encounterHeight = panel.encounters:GetHeight()
    panel.encounters:SetPoint("TOP", panel.footer, "TOP", 0, 0)
  end
  panel.recent:SetPoint("TOPLEFT", 10, -3 + encounterHeight)
  panel.nodes:SetPoint("TOP", 16, -3 + encounterHeight)
  panel.space:SetPoint("TOPRIGHT", -10, -3 + encounterHeight)
  -- Compact keeps its clock in the stats row even when the other counters are hidden.
  local offset = encounterHeight - ((showStats or compact) and 0 or 19)
  panel.statsDivider:ClearAllPoints()
  panel.statsDivider:SetPoint("BOTTOMLEFT", panel.footer, "TOPLEFT", 10, offset + 3)
  if guide > 0 then
    panel.guideName:SetPoint("BOTTOMLEFT", 12, 69 + offset)
    panel.guidePace:SetPoint("BOTTOMLEFT", 12, 53 + offset)
    panel.stopGuide:SetPoint("BOTTOMRIGHT", -6, 63 + offset)
  end
  panel:SetHeight(guide + offset + (compact and 127 or 157 + extra + math.max(1, count) * 24))
  if panel.extra ~= extra then
    panel.extra = extra
    panel.empty:SetPoint("TOP", 0, -105 - extra)
    for i, row in ipairs(panel.rows) do row:SetPoint("TOP", 0, -100 - extra - (i - 1) * 24) end
  end
end

function H.RefreshTrackerLayout()
  local panel = Module.panel
  if not panel or not panel:IsShown() then return end
  if panel.quickSettings and panel.quickSettings:IsShown() then panel.quickSettings.refresh() end
  Layout(panel, SettingsForProfile(), panel.visibleRows, panel.extra)
  UpdateEncounters(Module)
end

function Module:RedrawTracker(reason)
  local panel = self.panel
  if not panel:IsShown() then return end
  local settings, theme = SettingsForProfile(), H.Theme()
  local themeChanged = panel.theme ~= theme
  local compact, summary = settings.compact or false, settings.summary == true
  panel.isCompact = compact
  ApplyAppearance(panel, theme, settings.theme)
  if panel.quickSettings and panel.quickSettings:IsShown() then panel.quickSettings.refresh() end
  local unit = self.allLoot and "items" or self.mode == "herbs" and "herbs" or "materials"
  UpdateControls(self, panel, unit)
  UpdateValues(self, panel, unit, theme.greyscale)
  local extra = H.RefreshGoal(reason == nil)
  if compact then panel.goal:Hide(); extra = 0 end
  if reason and reason ~= "plan" then panel.summaryDirty = true end
  local entries, offset, count = ListRows(self, panel, compact, summary, settings.summaryByValue == true)
  panel.visibleRows = count
  Layout(panel, settings, count, extra)
  DrawRows(panel, entries, offset, count, summary)

  UpdateClock(self)
  if self.paused then H.StopClock() end
  if self.started and not self.paused and not self.timer then self.timer = self:ScheduleRepeatingTimer("Tick", 1) end
  local j = self.journal
  if not j or not j:IsShown() then return end
  if themeChanged or reason == "full" or (reason and j.tab == "Plan") then
    H.DrawJournal()
  elseif reason == "pickup" then
    H.UpdatePickupJournal(j)
  end
end

local function RefreshData(self, reason)
  if not self.panel:IsShown() then return end
  local perf = addonTable.Perf
  local start = perf and perf:Start()
  H.RefreshValues(self, SettingsForProfile().compact, reason == "prices")
  self:RedrawTracker(reason)
  if perf then perf:Finish("Harvest tracker refreshes", start) end
end

local function FlushRefresh()
  local reason = Module.refreshReason
  Module.refreshTimer, Module.refreshReason = nil, nil
  RefreshData(Module, reason)
end

local function QueueRefresh(self, reason)
  if not self.panel:IsShown() then return end
  -- An inventory refresh includes quotes, even if the price notification came first.
  if self.refreshReason ~= "bags" then self.refreshReason = reason end
  if not self.refreshTimer then self.refreshTimer = self:ScheduleTimer(FlushRefresh, 0.1) end
end

function Module:QueueBagRefresh()
  QueueRefresh(self, "bags")
end

function Module:QueuePriceRefresh()
  QueueRefresh(self, "prices")
end

function Module:CancelTrackerRefresh()
  if not self.refreshTimer then return end
  self:CancelTimer(self.refreshTimer)
  self.refreshTimer, self.refreshReason = nil, nil
end

function Module:Refresh()
  self:CancelTrackerRefresh()
  RefreshData(self, "full")
end
