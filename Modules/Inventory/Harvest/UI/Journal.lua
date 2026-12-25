-- Page through session history, drill into pickups and manage saved session names.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local PAGE = 8
local tabs = {"Sessions", "Pickups", "Herbs", "Zones", "Plan", "Runs", "Compare", "Farms"}
local farmActions = {
  Zones = {label = "By farm name", nextMode = "Names"},
  Names = {label = "Records", nextMode = "Records"},
  Records = {label = "By zone", nextMode = "Zones"},
}
local emptyMessages = {
  Plan = "Choose a craft list in Herb session options.",
  Runs = "No dungeon visits in this session.",
  Compare = "Save two sessions to compare them.",
}

local function Stamp(at)
  return date("%Y-%m-%d  %H:%M:%S", at)
end

local function Best(session)
  local entry = session.pickups[session.best]
  return entry and ("Best: " .. entry.name .. " x" .. entry.count .. "  ·  " .. H.Money(entry.count * entry.price)) or "Best: no quote"
end

local function Summary(data)
  local units = M.allLoot and " items" or ((M.mode == "herbs" and " herbs" or " materials") .. "  ·  " .. data.nodes .. " nodes")
  return H.Clock(data.seconds) .. "  ·  " .. data.count .. units
end

local function Rate(data)
  return H.Rate(data.value, data.seconds, data.missing) .. "/hr"
end

local function SessionDetail(s)
  return date("%Y-%m-%d %H:%M", s.start) .. "  ·  " .. Summary(s)
end

local function ZoneDetail(z)
  return Summary(z) .. "  ·  " .. Rate(z)
end

local function Breakdown(session, tab, sortBy)
  local list = {}
  if not session then return list end
  if tab == "Zones" then
    for name, z in pairs(session.zones) do
      list[#list + 1] = {left = name, right = H.Money(z.value, z.missing), value = z.value, count = z.count,
        detail = ZoneDetail(z)}
    end
  else
    local items = {}
    for _, entry in ipairs(session.pickups) do
      local key = entry.id == 0 and entry.name or entry.id
      local row = items[key]
      if not row then
        row = {left = entry.name, value = 0, count = 0, pickups = 0, cash = entry.id == 0}
        items[key] = row
        list[#list + 1] = row
      end
      row.pickups = row.pickups + 1
      if not row.cash then row.count = row.count + entry.count end
      if entry.price then row.value = row.value + entry.count * entry.price else row.missing = true end
    end
    for _, row in ipairs(list) do
      row.right = H.Money(row.value, row.missing)
      row.detail = row.cash and (row.pickups .. " payments") or (row.count .. " gathered  ·  " .. row.pickups .. " pickups")
    end
  end
  table.sort(list, function(a,b)
    if a[sortBy] == b[sortBy] then return a.left < b.left end
    return a[sortBy] > b[sortBy]
  end)
  return list
end

local function PickupPage(j, offset)
  local rows, count = {}, 0
  local newest = j.all and #M.sessions or j.index
  local oldest = j.all and 1 or j.index
  for i = newest, oldest, -1 do
    local log = M.sessions[i]
    local summary = H.Storage.Summary(log)
    if summary then
      -- Count every session for pagination, but unpack only those that overlap this page.
      local size = summary.total or H.Storage.Count(summary, "pickups")
      count = count + size
      local first = math.min(size, count - offset)
      local last = math.max(1, count - offset - PAGE + 1)
      if first >= last then
        local pickups = H.View(log).pickups
        for index = first, last, -1 do
          local entry = pickups[index]
          rows[#rows + 1] = {
            left = entry.id == 0 and entry.name or entry.name .. "  x" .. entry.count,
            right = entry.price and H.Money(entry.count * entry.price) or "No price",
            detail = Stamp(entry.at) .. "  ·  " .. entry.zone,
          }
        end
      end
    end
  end
  return rows, count
end

local function Slice(j, session, offset)
  if j.tab == "Pickups" then return PickupPage(j, offset) end
  local rows, count = {}, 0
  if j.tab == "Compare" or j.tab == "Farms" or j.tab == "Runs" then
    local log = M.sessions[j.index]
    local runs = j.tab == "Runs" and log and log.runs
    local last = runs and runs[#runs]
    if not j.report or j.reportMode ~= M.mode or last ~= j.lastRun or (last and last.done ~= j.finished) then
      j.report, j.reportMode = H.Report(j), M.mode
      j.lastRun, j.finished = last, last and last.done
    end
    count = #j.report
    for i = offset + 1, math.min(count, offset + PAGE) do
      local row = j.report[i]
      if row.run then
        if not row.run.done then row.stats = H.RunStats(row.run, M.mode) end
        H.RunDetail(row)
      end
      rows[#rows + 1] = row
    end
  elseif j.tab == "Sessions" then
    count = #M.sessions
    for i = count - offset, math.max(1, count - offset - PAGE + 1), -1 do
      local log = M.sessions[i]
      local s = H.Storage.Summary(log)
      local status = log == M.log and (M.paused and "Paused  ·  " or "Now  ·  ") or ""
      rows[#rows + 1] = {index = i, left = status .. H.FarmName(log), right = H.Money(s.value, s.missing),
        detail = SessionDetail(s), rate = Rate(s)}
    end
  else
    local list = j.tab == "Plan" and H.PlanRows() or Breakdown(session, j.tab, j.sortBy)
    count = #list
    for i = offset + 1, math.min(count, offset + PAGE) do rows[#rows + 1] = list[i] end
  end
  return rows, count
end

function H.RenameSession(log, text)
  local name = text:gsub("|", ""):match("^%s*(.-)%s*$")
  log.name = name ~= "" and name or nil
  if M.journal then M.journal.report = nil end
end

local function CancelEdit(j)
  if not j.editing then return end
  j.editing = nil
  j.editor.box:ClearFocus()
  j.editor:Hide()
  j.context:Show()
  j.actions:SetShown(j.tab == "Sessions" and #M.sessions > 0)
end

local function BeginEdit(j, deleting)
  local log = M.sessions[j.index]
  j.editing = log
  j.context:Hide()
  j.actions:Hide()
  local editor = j.editor
  editor.stamp:SetText(date("%Y-%m-%d %H:%M", log.start))
  editor.box:SetShown(not deleting)
  editor.warning:SetShown(deleting)
  editor.save:SetShown(not deleting)
  editor.confirm:SetShown(deleting)
  editor:Show()
  if deleting then
    local prompt = log == M.log and "Delete and reset? " or "Permanently delete? "
    editor.warning:SetText(prompt .. H.FarmName(log))
  else
    editor.box:SetText(H.FarmName(log))
    editor.box:SetFocus()
    editor.box:HighlightText()
  end
end

function H.DrawJournal()
  local j = M.journal
  if not j or not j:IsShown() then return end
  if j.tab ~= "Sessions" then CancelEdit(j) end
  H.SaveLog()
  local theme = H.Theme()
  local all = j.tab == "Pickups" and j.all
  local summaryOnly = all or j.tab == "Sessions" or j.tab == "Compare" or j.tab == "Farms"
  local readSession = summaryOnly and H.Storage.Summary or H.View
  local s = readSession(M.sessions[j.index])
  local items = M.mode == "herbs" and "Herbs" or "Items"
  j.items:SetText(items)
  local heading = j.tab == "Herbs" and items or j.tab
  if j.tab == "Sessions" then heading = "History   ·   " .. H.modeNames[M.mode]
  elseif all then heading = "Pickups   ·   All sessions"
  elseif j.tab == "Compare" then heading = "Compare   ·   " .. (j.second and "Session A and B" or j.first and "Select session B" or "Select session A")
  elseif j.tab == "Farms" then heading = "Farms   ·   " .. j.farms
  elseif s and j.tab ~= "Plan" then heading = heading .. "   ·   " .. Stamp(s.start) end
  j.title:SetText(heading)
  for name, marker in pairs(j.markers) do
    marker:SetColorTexture(unpack(theme.accent))
    marker:SetShown(name == j.tab)
  end
  local context = "Values at pickup"
  if j.tab == "Sessions" then context = #M.sessions > 0 and "Double-click a session to see pickups." or ""
  elseif j.tab == "Runs" then context = "Dungeon visits in selected session  ·  Values at pickup"
  elseif j.tab == "Compare" and j.second then
    context = "A: " .. date("%Y-%m-%d %H:%M", M.sessions[j.first].start) .. "   ·   B: " .. date("%Y-%m-%d %H:%M", M.sessions[j.second].start)
  elseif j.tab == "Compare" then context = j.first and ("A: " .. H.FarmName(M.sessions[j.first])) or "Select two sessions to compare their rates."
  elseif j.tab == "Farms" then context = "Values at pickup  ·  Click Farms to refresh"
  elseif j.tab == "Plan" then context = "Craft targets"
  elseif not all and j.tab ~= "Sessions" then context = s and Best(s) or "No harvests yet" end
  j.context:SetText(context)
  j.insights:SetShown(j.tab == "Sessions")
  j.reportAction:SetShown(j.tab == "Compare" or j.tab == "Farms")
  j.reportAction:SetText(j.tab == "Compare" and "Choose again" or farmActions[j.farms].label)
  j.sort:SetShown(j.tab == "Herbs" or j.tab == "Zones")
  j.sort:SetText(j.sortBy == "value" and "By value" or "By quantity")
  j.scope:SetShown(j.tab == "Pickups")
  j.scope:SetText(j.all and "Selected session" or "All sessions")
  local sessions = j.tab == "Sessions"
  j.actions:SetShown(sessions and not j.editing and #M.sessions > 0)
  j.context:SetWidth(sessions and 245 or 356)
  if sessions then j.all = false end
  if sessions and #M.sessions > 0 then
    j.index = math.max(1, math.min(j.index, #M.sessions))
    j.page = math.floor((#M.sessions - j.index) / PAGE) + 1
  end
  local rows, count = Slice(j, s, (j.page - 1) * PAGE)
  j.pages = math.max(1, math.ceil(count / PAGE))
  if j.page > j.pages then j.page = j.pages; H.DrawJournal(); return end
  j.pageLabel:SetText(j.page .. " / " .. j.pages)
  j.liveButton, j.liveRun = nil, nil
  local selectedLive = M.log and M.sessions[j.index] == M.log
  j.liveZone = selectedLive and j.tab == "Zones" and M.zone or nil
  for i, button in ipairs(j.rows) do
    local row = rows[i]
    button:SetShown(row ~= nil)
    if row then
      if sessions and M.log and M.sessions[row.index] == M.log then
        j.liveButton = button
      elseif j.liveZone and row.left == j.liveZone then
        j.liveButton = button
      elseif selectedLive and row.run and not row.run.done then
        j.liveButton, j.liveRun = button, row
      end
      button.index = row.index
      button:EnableMouse(row.index ~= nil)
      local selected = sessions and row.index == j.index
      button.selection:SetShown(selected)
      button.stripe:SetShown(selected)
      if selected then
        local accent = theme.accent
        button.selection:SetColorTexture(accent[1], accent[2], accent[3], 0.14)
        button.stripe:SetColorTexture(unpack(accent))
      end
      button.rate:SetShown(sessions)
      if sessions then button.rate:SetText(row.rate) end
      button.detail:SetWidth(sessions and 336 or 470)
      button.left:SetWidth(row.middle and 117 or sessions and 336 or 285)
      button.right:SetWidth(row.middle and 168 or sessions and 136 or 180)
      button.middle:SetShown(row.middle ~= nil)
      if row.middle then button.middle:SetText(row.middle) end
      button.left:SetText(row.left)
      button.right:SetText(row.right)
      button.detail:SetText(row.detail)
      button.right:SetTextColor(unpack(theme.accent))
    end
  end
  j.empty:SetText(sessions and "No saved sessions yet." or emptyMessages[j.tab] or "No pickups yet.")
  j.empty:SetShown(count == 0)
end

-- The clock changes only one visible row. Sorting and pagination depend on pickups, not time.
function H.TickJournal()
  local j = M.journal
  if not j or not j:IsShown() or not M.log or M.paused then return end
  if j.liveZone and j.liveZone ~= M.zone then return H.DrawJournal() end
  local button = j.liveButton
  if not button then return end
  H.SaveLog()
  if j.liveZone then
    button.detail:SetText(ZoneDetail(M.session.zones[j.liveZone]))
  elseif j.liveRun then
    H.RunDetail(j.liveRun)
    button.detail:SetText(j.liveRun.detail)
  else
    button.detail:SetText(SessionDetail(M.session))
    button.rate:SetText(Rate(M.session))
  end
end

function H.UpdatePickupJournal(j)
  local button = j.liveButton
  if j.tab == "Sessions" then
    if not button then return end
    button.left:SetText("Now  ·  " .. H.FarmName(M.log))
    button.right:SetText(H.Money(M.session.value, M.session.missing))
    button.detail:SetText(SessionDetail(M.session))
    button.rate:SetText(Rate(M.session))
  elseif j.liveRun then
    j.liveRun.stats = H.RunStats(j.liveRun.run, M.mode)
    H.RunDetail(j.liveRun)
    button.right:SetText(j.liveRun.right)
    button.detail:SetText(j.liveRun.detail)
  elseif j.tab == "Pickups" and j.all then
    H.DrawJournal()
  elseif M.sessions[j.index] == M.log and (j.tab == "Pickups" or j.tab == "Herbs" or j.tab == "Zones") then
    H.DrawJournal()
  end
end

local function Page(j, delta)
  local page = math.min(j.pages, math.max(1, j.page + delta))
  if page == j.page then return end
  CancelEdit(j)
  j.page = page
  if j.tab == "Sessions" then j.index = #M.sessions - (page - 1) * PAGE end
  H.DrawJournal()
end

local function Line(parent, point, x, y, width, font)
  local label = H.Label(parent, font or "GameFontHighlight", point, x, y)
  label:SetWidth(width)
  label:SetWordWrap(false)
  label:SetJustifyH(point == "TOPRIGHT" and "RIGHT" or "LEFT")
  return label
end

local function CreateEditor(j)
  local editor = CreateFrame("Frame", nil, j)
  editor:SetSize(496, 26)
  editor:SetPoint("TOPLEFT", 12, -63)
  editor.stamp = Line(editor, "TOPLEFT", 5, -7, 117, "GameFontHighlightSmall")
  local box = H.UI.Input(editor, 126, -1, 252)
  editor.box = box
  editor.warning = Line(editor, "TOPLEFT", 126, -7, 249, "GameFontNormalSmall")
  local function Save()
    H.RenameSession(j.editing, box:GetText())
    CancelEdit(j)
    H.DrawJournal()
  end
  local function Delete()
    local index = j.index
    CancelEdit(j)
    j.first, j.second, j.report, j.lastRun = nil, nil, nil, nil
    j.index = math.min(index, #M.sessions - 1)
    H.DeleteSession(index)
    H.DrawJournal()
  end
  local function Cancel() CancelEdit(j) end
  box:SetScript("OnEnterPressed", Save)
  box:SetScript("OnEscapePressed", Cancel)
  editor.save = H.UI.Button(editor, "Save", -64, 50, Save, -1, "primary")
  editor.confirm = H.UI.Button(editor, "Delete", -64, 50, Delete, -1, "danger")
  editor.cancel = H.UI.Button(editor, "Cancel", -2, 58, Cancel, -1)
  editor:Hide()
  return editor
end

local function CreateActions(j)
  local bar = CreateFrame("Frame", nil, j)
  bar:SetSize(236, 23)
  bar:SetPoint("TOPRIGHT", -12, -63)
  bar.playback = H.UI.Button(bar, "Playback", -156, 80, function() H.OpenPlayback(M.sessions[j.index]) end, 0, "primary")
  bar.rename = H.UI.Button(bar, "Rename", -80, 70, function() BeginEdit(j, false) end, 0)
  bar.delete = H.UI.Button(bar, "Delete", 0, 62, function() BeginEdit(j, true) end, 0)
  return bar
end

local function Inspect(j, row)
  if j.tab ~= "Sessions" then return end
  j.index, j.tab, j.page, j.all = row.index, "Pickups", 1, false
  H.DrawJournal()
end

local function CreateJournal()
  local j = H.UI.Dialog(520, 466)
  j:EnableMouseWheel(true)
  j:SetScript("OnMouseWheel", function(_, delta) Page(j, -delta) end)
  j.title = H.Label(j, "GameFontNormalLarge", "TOPLEFT", 16, -13)
  H.UI.Window(j)
  H.UI.Button(j, "x", -9, 24, function() j:Hide() end, -8)
  j.markers = {}
  for i, tab in ipairs(tabs) do
    local button = H.Action(j, tab, -450 + (i - 1) * 63, 60, function()
      CancelEdit(j)
      j.tab, j.page, j.report = tab, 1, nil
      if tab == "Compare" then j.first, j.second = nil, nil end
      H.DrawJournal()
    end, -38)
    H.UI.Highlight(button)
    local marker = button:CreateTexture(nil, "ARTWORK")
    marker:SetSize(52, 2)
    marker:SetPoint("BOTTOM")
    j.markers[tab] = marker
    if tab == "Herbs" then j.items = button end
    if tab == "Pickups" then j.pickups = button end
  end
  j.context = Line(j, "TOPLEFT", 17, -70, 356, "GameFontHighlightSmall")
  j.insights = H.UI.Button(j, "Insights", -41, 78, function() j:Hide(); H.Insights.Open() end, -8)
  j.actions = CreateActions(j)
  j.editor = CreateEditor(j)
  j:SetScript("OnHide", function() CancelEdit(j); H.Storage.Release() end)
  j.sortBy = "value"
  j.farms = "Zones"
  j.reportAction = H.UI.Button(j, "", -12, 124, function()
    if j.tab == "Compare" then
      j.first, j.second = nil, nil
    else
      j.farms = farmActions[j.farms].nextMode
    end
    j.page, j.report = 1, nil
    H.DrawJournal()
  end, -63)
  j.sort = H.UI.Button(j, "", -12, 124, function()
    j.sortBy = j.sortBy == "count" and "value" or "count"
    j.page = 1
    H.DrawJournal()
  end, -63)
  j.scope = H.UI.Button(j, "", -12, 124, function() j.all, j.page = not j.all, 1; H.DrawJournal() end, -63)
  j.empty = H.Label(j, "GameFontDisable", "CENTER", 0, 0)
  j.rows = {}
  for i = 1, PAGE do
    local row = CreateFrame("Button", nil, j)
    row:SetSize(496, 40)
    row:SetPoint("TOP", 0, -92 - (i - 1) * 42)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, i % 2 == 1 and 0.08 or 0.035)
    row.selection = row:CreateTexture(nil, "BORDER")
    row.selection:SetAllPoints()
    row.stripe = row:CreateTexture(nil, "ARTWORK")
    row.stripe:SetSize(3, 40)
    row.stripe:SetPoint("LEFT")
    row.rate = Line(row, "TOPRIGHT", -9, -22, 136, "GameFontHighlightSmall")
    row.left = Line(row, "TOPLEFT", 9, -5, 285)
    row.right = Line(row, "TOPRIGHT", -9, -5, 180)
    row.middle = Line(row, "TOPRIGHT", -187, -5, 176)
    row.detail = Line(row, "TOPLEFT", 9, -22, 470, "GameFontHighlightSmall")
    H.UI.Highlight(row)
    row:SetScript("OnDoubleClick", function(button) Inspect(j, button) end)
    row:SetScript("OnClick", function(button)
      if not button.index then return end
      if j.tab == "Compare" then
        if j.first then j.second = button.index else j.first = button.index end
        j.page, j.report = 1, nil
      else
        CancelEdit(j)
        j.index = button.index
      end
      H.DrawJournal()
    end)
    j.rows[i] = row
  end
  j.pageLabel = H.Label(j, "GameFontHighlight", "TOP", 0, -439)
  H.UI.Button(j, "Previous", -287, 88, function() Page(j, -1) end, -432)
  H.UI.Button(j, "Next", -145, 88, function() Page(j, 1) end, -432)
  return j
end

function M:ShowJournal(tab)
  if not self.journal then self.journal = CreateJournal() end
  local j = self.journal
  CancelEdit(j)
  j.tab, j.page, j.index, j.all = tab, 1, #self.sessions, tab == "Pickups"
  j.first, j.second, j.report = nil, nil, nil
  j:Show()
  H.DrawJournal()
end
