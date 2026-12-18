local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local PAGE = 8
local tabs = {"Sessions", "Pickups", "Herbs", "Zones", "Plan"}

local function Stamp(at)
  return date("%Y-%m-%d  %H:%M:%S", at)
end

local function Best(session)
  local entry = session.pickups[session.best]
  return entry and ("Best: " .. entry.name .. " x" .. entry.count .. "  ·  " .. H.Money(entry.count * entry.price)) or "Best: no quote"
end

local function Breakdown(session, tab, sortBy)
  local list = {}
  if not session then return list end
  if tab == "Zones" then
    for name, z in pairs(session.zones) do
      list[#list + 1] = {left = name, right = H.Money(z.value, z.missing), value = z.value, count = z.count,
        detail = H.Clock(z.seconds) .. "  ·  " .. z.count .. " herbs  ·  " .. z.nodes .. " nodes  ·  " .. H.Rate(z.value, z.seconds, z.missing) .. "/hr"}
    end
  else
    local herbs = {}
    for _, entry in ipairs(session.pickups) do
      local row = herbs[entry.id]
      if not row then
        row = {left = entry.name, value = 0, count = 0, pickups = 0}
        herbs[entry.id] = row
        list[#list + 1] = row
      end
      row.pickups = row.pickups + 1
      row.count = row.count + entry.count
      if entry.price then row.value = row.value + entry.count * entry.price else row.missing = true end
    end
    for _, row in ipairs(list) do
      row.right = H.Money(row.value, row.missing)
      row.detail = row.count .. " gathered  ·  " .. row.pickups .. " pickups"
    end
  end
  table.sort(list, function(a,b)
    if a[sortBy] == b[sortBy] then return a.left < b.left end
    return a[sortBy] > b[sortBy]
  end)
  return list
end

local function Slice(j, session, offset)
  local rows, count = {}, 0
  if j.tab == "Sessions" then
    count = #M.sessions
    for i = count - offset, math.max(1, count - offset - PAGE + 1), -1 do
      local s = M.sessions[i]
      local tag = s == M.session and (M.paused and "Paused" or "Now") or s.pickups[1].zone
      rows[#rows + 1] = {index = i, left = Stamp(s.start) .. "   ·   " .. tag,
        right = H.Money(s.value, s.missing), detail = H.Clock(s.seconds) .. "  ·  " .. s.count .. " herbs  ·  " .. s.nodes .. " nodes  ·  " .. H.Rate(s.value, s.seconds, s.missing) .. "/hr"}
    end
  elseif j.tab == "Pickups" then
    -- Walk sessions newest first. Skip whole sessions outside the visible page.
    for i = j.all and #M.sessions or j.index, j.all and 1 or j.index, -1 do
      local s = M.sessions[i]
      if s then
        local n = #s.pickups
        local first = math.min(n, n + count - offset)
        for k = first, math.max(1, n + count - offset - PAGE + 1), -1 do
          local e = s.pickups[k]
          rows[#rows + 1] = {left = e.name .. "  x" .. e.count, right = e.price and H.Money(e.count * e.price) or "No price",
            detail = Stamp(e.at) .. "  ·  " .. e.zone}
        end
        count = count + n
      end
    end
  else
    local list = j.tab == "Plan" and H.PlanRows() or Breakdown(session, j.tab, j.sortBy)
    count = #list
    for i = offset + 1, math.min(count, offset + PAGE) do rows[#rows + 1] = list[i] end
  end
  return rows, count
end

function H.DrawJournal()
  local j = M.journal
  if not j or not j:IsShown() then return end
  H.SaveLog()
  local theme = H.themes[H.settings().theme]
  local base = theme.base
  j.bg:SetColorTexture(base[1], base[2], base[3], 0.98)
  j.title:SetTextColor(unpack(theme.accent))
  local s = M.sessions[j.index]
  local all = j.tab == "Pickups" and j.all
  local heading = j.tab
  if j.tab == "Sessions" then heading = "Sessions   ·   Select a session to inspect it"
  elseif all then heading = "Pickups   ·   All sessions"
  elseif s and j.tab ~= "Plan" then heading = heading .. "   ·   " .. Stamp(s.start) end
  j.title:SetText(heading)
  for name, marker in pairs(j.markers) do
    marker:SetColorTexture(unpack(theme.accent))
    marker:SetShown(name == j.tab)
  end
  j.context:SetText(j.tab == "Plan" and "Craft targets" or (all or j.tab == "Sessions") and "Values at pickup" or s and Best(s) or "No harvests yet")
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
      button.left:SetText(row.left)
      button.right:SetText(row.right)
      button.detail:SetText(row.detail)
      button.right:SetTextColor(unpack(theme.accent))
    end
  end
  j.empty:SetText(j.tab == "Plan" and "Choose a craft list in Herb session options." or "No pickups yet.")
  j.empty:SetShown(count == 0)
end

local function Page(j, delta)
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

local function CreateJournal()
  local j = CreateFrame("Frame", nil, UIParent)
  j:SetSize(520, 466)
  j:SetFrameStrata("DIALOG")
  j:SetPoint("CENTER")
  j:SetMovable(true)
  j:SetClampedToScreen(true)
  j:EnableMouse(true)
  j:RegisterForDrag("LeftButton")
  j:SetScript("OnDragStart", j.StartMoving)
  j:SetScript("OnDragStop", j.StopMovingOrSizing)
  j:EnableMouseWheel(true)
  j:SetScript("OnMouseWheel", function(_, delta) Page(j, -delta) end)
  j.bg = j:CreateTexture(nil, "BACKGROUND")
  j.bg:SetAllPoints()
  j.title = H.Label(j, "GameFontNormalLarge", "TOPLEFT", 16, -13)
  H.Action(j, "x", -6, 24, function() j:Hide() end)
  j.markers = {}
  for i, tab in ipairs(tabs) do
    local button = H.Action(j, tab, -410 + (i - 1) * 99, 96, function()
      j.tab, j.page = tab, 1
      H.DrawJournal()
    end, -38)
    local marker = button:CreateTexture(nil, "ARTWORK")
    marker:SetSize(66, 2)
    marker:SetPoint("BOTTOM")
    j.markers[tab] = marker
  end
  j.context = Line(j, "TOPLEFT", 17, -70, 356, "GameFontHighlightSmall")
  j.sortBy = "value"
  j.sort = H.Action(j, "", -12, 124, function()
    j.sortBy = j.sortBy == "count" and "value" or "count"
    j.page = 1
    H.DrawJournal()
  end, -63)
  j.scope = H.Action(j, "", -12, 124, function() j.all, j.page = not j.all, 1; H.DrawJournal() end, -63)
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
    row.detail = Line(row, "TOPLEFT", 9, -22, 470, "GameFontHighlightSmall")
    row:SetScript("OnClick", function(button)
      if not button.index then return end
      j.index, j.tab, j.page, j.all = button.index, "Pickups", 1, false
      H.DrawJournal()
    end)
    j.rows[i] = row
  end
  j.pageLabel = H.Label(j, "GameFontHighlight", "TOP", 0, -439)
  H.Action(j, "Previous", -287, 88, function() Page(j, -1) end, -432)
  H.Action(j, "Next", -145, 88, function() Page(j, 1) end, -432)
  return j
end

function M:ShowJournal(tab)
  if not self.journal then self.journal = CreateJournal() end
  local j = self.journal
  j.tab, j.page, j.index, j.all = tab, 1, #self.sessions, tab == "Pickups"
  j:Show()
  H.DrawJournal()
end
