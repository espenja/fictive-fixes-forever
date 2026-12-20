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

local function Summary(data, allLoot)
  local units = allLoot and " items" or (" herbs  ·  " .. data.nodes .. " nodes")
  return H.Clock(data.seconds) .. "  ·  " .. data.count .. units .. "  ·  " .. H.Rate(data.value, data.seconds, data.missing) .. "/hr"
end

local function Breakdown(session, tab, sortBy)
  local list = {}
  if not session then return list end
  if tab == "Zones" then
    for name, z in pairs(session.zones) do
      list[#list + 1] = {left = name, right = H.Money(z.value, z.missing), value = z.value, count = z.count,
        detail = Summary(z, session.allLoot)}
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
    if not j.report or j.reportMode ~= M.allLoot or last ~= j.lastRun or (last and last.done ~= j.finished) then
      j.report, j.reportMode = H.Report(j), M.allLoot
      j.lastRun, j.finished = last, last and last.done
    end
    count = #j.report
    for i = offset + 1, math.min(count, offset + PAGE) do
      local row = j.report[i]
      if row.run then H.RunDetail(row) end
      rows[#rows + 1] = row
    end
  elseif j.tab == "Sessions" then
    count = #M.sessions
    for i = count - offset, math.max(1, count - offset - PAGE + 1), -1 do
      local log = M.sessions[i]
      local s = H.Storage.Summary(log)
      local status = log == M.log and (M.paused and "Paused  ·  " or "Now  ·  ") or ""
      rows[#rows + 1] = {index = i, left = status .. H.FarmName(log), right = H.Money(s.value, s.missing),
        detail = date("%Y-%m-%d %H:%M", s.start) .. "  ·  " .. Summary(s, s.allLoot)}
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
  j.editing, j.deleting = nil, nil
  j.editor.box:ClearFocus()
  j.editor:Hide()
  j.context:Show()
  j.insights:SetShown(j.tab == "Sessions")
end

local function BeginEdit(j, index, deleting)
  CancelEdit(j)
  local log = M.sessions[index]
  j.editing, j.deleting = log, deleting and index or nil
  j.context:Hide()
  j.insights:Hide()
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
  local theme = H.themes[H.settings().theme]
  local all = j.tab == "Pickups" and j.all
  local summaryOnly = all or j.tab == "Sessions" or j.tab == "Compare" or j.tab == "Farms"
  local readSession = summaryOnly and H.Storage.Summary or H.View
  local s = readSession(M.sessions[j.index])
  local items = s and s.allLoot and "Items" or "Herbs"
  j.items:SetText(items)
  local heading = j.tab == "Herbs" and items or j.tab
  if j.tab == "Sessions" then heading = "Sessions   ·   Select a session to inspect it"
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
  if j.tab == "Runs" then context = "Dungeon visits in selected session  ·  Values at pickup"
  elseif j.tab == "Compare" and j.second then
    context = "A: " .. date("%Y-%m-%d %H:%M", M.sessions[j.first].start) .. "   ·   B: " .. date("%Y-%m-%d %H:%M", M.sessions[j.second].start)
  elseif j.tab == "Compare" then context = j.first and ("A: " .. H.FarmName(M.sessions[j.first])) or "Select two sessions to compare their rates."
  elseif j.tab == "Farms" then context = "Values at pickup  ·  Click Farms to refresh"
  elseif j.tab == "Plan" then context = "Craft targets"
  elseif not all and j.tab ~= "Sessions" then context = s and Best(s) or "No harvests yet" end
  j.context:SetText(context)
  j.insights:SetShown(j.tab == "Sessions" and not j.editing)
  j.reportAction:SetShown(j.tab == "Compare" or j.tab == "Farms")
  j.reportAction:SetText(j.tab == "Compare" and "Choose again" or farmActions[j.farms].label)
  j.sort:SetShown(j.tab == "Herbs" or j.tab == "Zones")
  j.sort:SetText(j.sortBy == "value" and "By value" or "By quantity")
  j.scope:SetShown(j.tab == "Pickups")
  j.scope:SetText(j.all and "Selected session" or "All sessions")
  local rows, count = Slice(j, s, (j.page - 1) * PAGE)
  j.pages = math.max(1, math.ceil(count / PAGE))
  if j.page > j.pages then j.page = j.pages; H.DrawJournal(); return end
  j.pageLabel:SetText(j.page .. " / " .. j.pages)
  for i, button in ipairs(j.rows) do
    local row = rows[i]
    button:SetShown(row ~= nil)
    if row then
      button.index = row.index
      button:EnableMouse(row.index ~= nil)
      button.rename:SetShown(j.tab == "Sessions")
      button.delete:SetShown(j.tab == "Sessions")
      button.playback:SetShown(j.tab == "Sessions")
      button.right:SetPoint("TOPRIGHT", button, "TOPRIGHT", j.tab == "Sessions" and -79 or -9, -5)
      button.detail:SetWidth(j.tab == "Sessions" and 352 or 470)
      button.left:SetWidth(row.middle and 117 or j.tab == "Sessions" and 244 or 285)
      button.right:SetWidth(row.middle and 168 or j.tab == "Sessions" and 156 or 180)
      button.middle:SetShown(row.middle ~= nil)
      if row.middle then button.middle:SetText(row.middle) end
      button.left:SetText(row.left)
      button.right:SetText(row.right)
      button.detail:SetText(row.detail)
      button.right:SetTextColor(unpack(theme.accent))
    end
  end
  j.empty:SetText(emptyMessages[j.tab] or "No pickups yet.")
  j.empty:SetShown(count == 0)
end

local function Page(j, delta)
  CancelEdit(j)
  j.page = math.min(j.pages, math.max(1, j.page + delta))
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
    local index = j.deleting
    CancelEdit(j)
    j.first, j.second, j.report, j.lastRun = nil, nil, nil, nil
    if j.index >= index then j.index = math.max(1, j.index - 1) end
    if #M.sessions == 1 then j.index = 0 end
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

local function CreateJournal()
  local j = H.UI.Dialog(520, 466, "DIALOG")
  j:EnableMouseWheel(true)
  j:SetScript("OnMouseWheel", function(_, delta) Page(j, -delta) end)
  j.title = H.Label(j, "GameFontNormalLarge", "TOPLEFT", 16, -13)
  H.UI.Window(j)
  H.UI.Button(j, "x", -9, 24, function() j:Hide() end, -8)
  j.markers = {}
  for i, tab in ipairs(tabs) do
    local button = H.UI.Button(j, tab, -450 + (i - 1) * 63, 60, function()
      j.tab, j.page, j.report = tab, 1, nil
      if tab == "Compare" then j.first, j.second = nil, nil end
      H.DrawJournal()
    end, -38)
    local marker = button:CreateTexture(nil, "ARTWORK")
    marker:SetSize(52, 2)
    marker:SetPoint("BOTTOM")
    j.markers[tab] = marker
    if tab == "Herbs" then j.items = button end
  end
  j.context = Line(j, "TOPLEFT", 17, -70, 356, "GameFontHighlightSmall")
  j.insights = H.UI.Button(j, "Insights", -12, 94, function() j:Hide(); H.Insights.Open() end, -63)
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
    row.left = Line(row, "TOPLEFT", 9, -5, 285)
    row.right = Line(row, "TOPRIGHT", -9, -5, 180)
    row.middle = Line(row, "TOPRIGHT", -187, -5, 176)
    row.detail = Line(row, "TOPLEFT", 9, -22, 470, "GameFontHighlightSmall")
    H.UI.Highlight(row)
    row.playback = H.UI.Button(row, "Playback", -3, 72, function()
      CancelEdit(j)
      H.OpenPlayback(M.sessions[row.index])
    end, -1, "primary")
    row.rename = H.UI.Button(row, "Rename", -63, 63, function() BeginEdit(j, row.index, false) end, -21)
    row.delete = H.UI.Button(row, "Delete", -3, 56, function() BeginEdit(j, row.index, true) end, -21, "danger")
    row.playback:SetHeight(18)
    row.rename:SetHeight(18)
    row.delete:SetHeight(18)
    row:SetScript("OnClick", function(button)
      if not button.index then return end
      if j.tab == "Compare" then
        if j.first then j.second = button.index else j.first = button.index end
        j.page, j.report = 1, nil
      else
        j.index, j.tab, j.page, j.all = button.index, "Pickups", 1, false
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
