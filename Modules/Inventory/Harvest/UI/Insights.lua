-- Show farming reports, filters, storage controls and recording preferences.
local _, addonTable = ...
local H = addonTable.Harvest
local M, I, UI, S = H.module, H.Insights, H.UI, H.Storage
local tabs = {"Best zones", "Schedule", "Live", "Competition", "Activity", "Sites", "Prices", "Data"}
local days = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}
local descriptions = {
  ["Best zones"] = "Comparable server hours and days. Estimates use current quotes, not a promise of future yields.",
  Schedule = "Current prices vs. saved pickup prices. Rates include dry time. Group by yield to compare rare finds.",
  Live = "Current session versus earlier observations. Refresh for the latest comparison.",
  Competition = "Sightings count visible players, not confirmed competitors. Both professions share the same observation time.",
  Activity = "Travel and combat are shared. Dry travel starts 90 seconds after any node. Actions count successful gathers.",
  Sites = "Observed yields, not guaranteed spawns. A missed pass does not prove a site was empty.",
  Prices = "Saved estimates vs. current market prices, not sales. Server-hour filters exclude daily averages.",
  Data = "Page 1: storage and growth. Page 2: estimated size by feature. Change recording and retention in Harvest options."
}
local rowsPerPage = 8
local window
local Work = addonTable.Work
local dynamic = {zone = true, sub = true, route = true, herb = true}
local emptyText = "No matching observations yet. Check your filters and Data & Privacy settings."

local function Draw(w)
  local pages = math.max(1, math.ceil((w.results and #w.results or 0) / rowsPerPage))
  w.page = math.max(1,math.min(w.page,pages))
  w.pageText:SetText(w.page .. " / " .. pages)
  w.description:SetText(descriptions[w.tab])
  w.optimize:SetShown(w.tab == "Data")
  w.storageOptions:SetShown(w.tab == "Data")
  w.optimize:SetText(S.busy and "Optimizing..." or "Optimize storage")
  w.optimize:EnableMouse(not S.busy and not S.clearing)
  w.clear:SetShown(w.tab == "Data")
  w.clear:EnableMouse(not S.clearing)
  w.clear:SetText(w.confirm and "Confirm clear" or "Clear observations")
  if w.confirm then w.description:SetText("Clear all Insights data? Pickups, routes and movement recordings will remain. Click again to confirm.") end
  w.empty:SetShown(not w.results or #w.results == 0)
  w.empty:SetText(w.status or emptyText)
  for i, row in ipairs(w.rows) do
    local result = w.results and w.results[(w.page - 1) * rowsPerPage + i]
    row:SetShown(result ~= nil)
    if result then
      row.left:SetText(result.left)
      row.right:SetText(tostring(result.right))
      row.detail:SetText(result.detail)
    end
  end
  for key, control in pairs(w.filters) do
    local v = w.filter[key]
    local text = v and (control.labels and control.labels[v] or tostring(v)) or "All"
    control.button:SetText(control.title .. ": " .. text)
    local groupAllowed = key ~= "group" or w.tab == "Schedule" or w.tab == "Competition"
    local herbAllowed = key ~= "herb" or w.tab ~= "Activity"
    control.button:SetShown(w.tab ~= "Data" and groupAllowed and herbAllowed)
  end
  w.reset:SetShown(w.tab ~= "Data")
end

local function ReleaseChoices(w)
  w.names = nil
  for key in pairs(dynamic) do
    local control = w.filters[key]
    control.values, control.labels = nil, nil
  end
end

local function CollectChoices(w, check)
  local sets = {zone = {}, sub = {}, route = {}, herb = {}}
  local names = {}
  S.EachChoice(function(bucket)
    for key, values in pairs(sets) do
      if bucket[key] then values[bucket[key]] = true end
    end
  end, check)
  for _, log in ipairs(M.sessions) do
    if check then check() end
    for id, name in pairs(S.HerbNames(log, w.filter.mode, check)) do
      names[id], sets.herb[id] = name, true
      if check then check() end
    end
  end
  for key, set in pairs(sets) do
    local values = {}
    for value in pairs(set) do
      values[#values + 1] = value
      if check then check() end
    end
    Work:Sort(values, key == "herb" and function(a, b) return names[a] < names[b] end or nil, check)
    -- False represents "All" without leaving a hole in the array.
    table.insert(values, 1, false)
    if w.filter[key] and not set[w.filter[key]] then w.filter[key] = nil end
    sets[key] = values
  end
  for key, values in pairs(sets) do w.filters[key].values = values end
  w.names, w.filters.herb.labels = names, names
end

local function Publish(w, results, status)
  w.results, w.status = results, status
  Draw(w)
end

local function Prepare(w, renew)
  Work:Cancel(w, "report")
  if renew or w.tab == "Data" then ReleaseChoices(w) end
  if S.clearing then return Publish(w, nil, "Clearing observations...") end
  local function Build(check)
    if w.tab ~= "Data" and not w.names then CollectChoices(w, check) end
    return I.Report(w.tab, w.filter, w.names, check)
  end
  if w.tab ~= "Data" and I.SmallHistory() then return Publish(w, Build()) end
  Publish(w, nil, w.tab == "Data" and "Estimating storage and counting sites..." or "Preparing " .. w.tab .. "...")
  Work:Run(w, "report", Build, function(rows) Publish(w, rows) end, function(problem)
    Publish(w, nil, "Cannot prepare report: " .. tostring(problem))
  end)
end

function S.RefreshStats()
  if window and window.tab == "Data" and window:IsShown() then Prepare(window) end
end

local function Filter(w, key, title, x, y, values, labels)
  local control = {values = values, labels = labels or {}, title = title}
  w.filters[key] = control
  local function Next(step)
    local selected = w.filter[key] or false
    local choices = control.values
    if not choices then return end
    for i, value in ipairs(choices) do
      if value == selected then
        w.filter[key] = choices[(i - 1 + step) % #choices + 1] or nil
        break
      end
    end
    w.page = 1
    Prepare(w, key == "mode")
  end
  control.button = UI.Button(w, "", x, 183, function() Next(1) end, y)
  control.button:EnableMouseWheel(true)
  control.button:SetScript("OnMouseWheel", function(_, delta) Next(delta > 0 and -1 or 1) end)
end

local function Line(parent, anchor, x, y, width, font)
  local label = H.Label(parent,font,anchor,x,y)
  label:SetWidth(width)
  label:SetJustifyH(x<0 and "RIGHT" or "LEFT")
  label:SetWordWrap(false)
  return label
end

local function Refresh(w)
  w.confirm = false
  Prepare(w, true)
end

local function Reset(w)
  w.filter = {period = 0, group = "Zone", mode = M.allLoot and "both" or M.mode}
  w.page = 1
  Refresh(w)
end

function I.RefreshMode()
  if not window or not window:IsShown() then return end
  window.filter.mode = M.allLoot and "both" or M.mode
  if window.tab ~= "Data" then
    window.page = 1
    Refresh(window)
  end
end

local function Create()
  local w = H.UI.Dialog(784, 596)
  w:SetScript("OnHide", function()
    Work:Cancel(w, "report")
    w.results, w.filter, w.status = nil, nil, nil
    ReleaseChoices(w)
    S.Release()
  end)
  w.title = H.Label(w, "GameFontNormalLarge", "TOPLEFT", 16, -14, "Farming insights")
  UI.Window(w)
  UI.Section(w, -75, 63)
  UI.Button(w, "Close", -14, 65, function() w:Hide() end, -10)
  w.reset = UI.Button(w, "Reset filters", -211, 108, function() Reset(w) end, -10)
  w.refresh = UI.Button(w, "Refresh", -87, 110, function() Refresh(w) end, -10)
  w.optimize = UI.Button(w, "Optimize storage", -585, 183, function()
    if S.busy or S.clearing then return end
    w.confirm = false
    if S.Optimize() then
      Work:Cancel(w, "report")
      Publish(w, nil, "Optimizing storage...")
    end
  end, -95)
  w.storageOptions = UI.Button(w, "Harvest options", -395, 183, function() w:Hide(); Settings.OpenToCategory(M.settingsCategoryID) end, -95)
  w.clear = UI.Button(w, "Clear observations", -15, 183, function()
    if S.clearing then return end
    if not w.confirm then
      w.confirm = true
      Draw(w)
      return
    end
    w.confirm = false
    Work:Cancel(w, "report")
    I.Stop()
    S.ClearObservations(function(ok, problem)
      if ok then
        I.LoadEncounterTotals(nil)
        I.ResetSites()
      end
      if M:IsEnabled() then I.Start() end
      if not ok then print("Harvest: Could not clear observations: " .. tostring(problem)) end
      if w:IsShown() then Reset(w) end
    end)
    if S.clearing then Publish(w, nil, "Clearing observations...") end
  end, -95, "danger")
  w.rows, w.filters, w.tabs = {}, {}, {}
  for i, tab in ipairs(tabs) do
    local button = UI.Button(w, tab, -680+(i-1)*95, 92, function()
      w.tab, w.page, w.confirm = tab, 1, false
      w.title:SetText("Farming insights   ·   " .. tab)
      Prepare(w)
    end, -44)
    w.tabs[tab] = button
  end
  local hours = {false}
  local labels = {}
  for i = 0, 23 do hours[#hours+1] = i; labels[i] = ("%02d:00"):format(i) end
  local dayLabels = {unpack(days)}
  dayLabels.weekend, dayLabels.weekday = "Weekend", "Weekday"
  Filter(w, "period", "History", -585, -81, {0, 7, 30}, {[0] = "All retained", [7] = "7 days", [30] = "30 days"})
  Filter(w, "day", "Day", -395, -81, {false, "weekend", "weekday", 1, 2, 3, 4, 5, 6, 7}, dayLabels)
  Filter(w, "hour", "Server hour", -205, -81, hours, labels)
  Filter(w, "group", "Group", -15, -81, {"Zone", "Subzone", "Hour", "Weekday", "Route", "Herb", "Profession"}, {Herb = "Yield"})
  Filter(w, "mode", "View", -327, -10, {"herbs", "mining", "both"}, {herbs = "Herbalism", mining = "Mining", both = "Both professions"})
  Filter(w, "zone", "Zone", -585, -109)
  Filter(w, "sub", "Area", -395, -109)
  Filter(w, "route", "Route", -205, -109)
  Filter(w, "herb", "Yield", -15, -109)
  w.description = Line(w, "TOPLEFT", 16, -149, 752, "GameFontHighlightSmall")
  w.empty = H.Label(w, "GameFontNormal", "CENTER", 0, -30, emptyText)
  for i = 1, rowsPerPage do
    local row = CreateFrame("Frame", nil, w)
    row:SetPoint("TOPLEFT", 14, -173-(i-1)*46)
    row:SetSize(756, 44)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, i%2 == 0 and 0.04 or 0.08)
    row.left = Line(row, "TOPLEFT", 9, -5, 480, "GameFontHighlight")
    row.right = Line(row, "TOPRIGHT", -9, -5, 248, "GameFontNormal")
    row.detail = Line(row, "TOPLEFT", 9, -24, 734, "GameFontHighlightSmall")
    w.rows[i] = row
  end
  local function Page(delta)
    w.page = w.page + delta
    Draw(w)
  end
  w:EnableMouseWheel(true)
  w:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  UI.Button(w, "Previous", -431, 96, function() Page(-1) end, -555)
  UI.Button(w, "Next", -257, 96, function() Page(1) end, -555)
  w.pageText = H.Label(w, "GameFontHighlight", "TOP", 0, -560)
  return w
end

function I.Open(tab)
  if not window then window = Create() end
  window.tab = tab == "Data" and "Data" or "Best zones"
  window.title:SetText("Farming insights   ·   " .. window.tab)
  Reset(window)
  window:Show()
  return window
end

function I.Close() if window then window:Hide() end end

