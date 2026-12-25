-- Keep a snapshot of the finished view; the tracker resets its counts on stop.
local _, addonTable = ...
local H = addonTable.Harvest
local M, UI, Label = H.module, H.UI, H.Label
local WIDTH, HEIGHT, PAGE_SIZE = 470, 486, 7

function H.CaptureRecap(module)
  local prices, items, seen = {}, {}, {}
  local value, missing = H.SessionValue(module, prices)
  local session = module.session
  for i = #session.pickups, 1, -1 do
    local entry = session.pickups[i]
    local key = entry.variant or entry.id
    if entry.id ~= 0 and not seen[key] then
      seen[key] = true
      local count = module.counts[key]
      local price = prices[key]
      items[#items + 1] = {name = entry.name, icon = entry.icon, count = count,
        key = key, value = price and price * count}
    end
  end
  table.sort(items, function(a, b)
    if a.count ~= b.count then return a.count > b.count end
    if a.name ~= b.name then return a.name < b.name end
    return tostring(a.key) < tostring(b.key)
  end)
  local zones = 0
  for _, zone in pairs(session.zones) do
    if zone.seconds > 0 or zone.count > 0 then zones = zones + 1 end
  end
  local encounters, watched = H.Insights.EncounterTotals()
  return {items = items, seconds = module:Seconds(), mode = module.mode, quantity = module.quantity,
    nodes = session.nodes, zones = zones, encounters = watched > 0 and encounters or nil,
    cash = module.allLoot and module.cash or nil, value = value, missing = missing,
    goal = H.GoalRecap(value, missing)}
end

local function DrawHeader(w, theme)
  H.ApplyCrest(w, H.settings().theme)
  H.UpdateLights(w.lights, theme.accent)
  w.strip:SetColorTexture(unpack(theme.accent))
  local r, g, b = unpack(theme.accent)
  w.header:SetColorTexture(r, g, b, 0.09)
end

local function Draw(w, theme)
  local recap = w.recap
  local accent = theme.accent
  local pages = math.max(1, math.ceil(#recap.items / PAGE_SIZE))
  w.subtitle:SetText(H.modeNames[recap.mode])
  w.active:SetText(H.Clock(recap.seconds))
  w.total:SetText(tostring(recap.quantity))
  w.value:SetText(H.Money(recap.value, recap.missing))
  w.rate:SetText(H.Rate(recap.value, recap.seconds, recap.missing))
  local stats = ("%d nodes gathered  ·  %d zones visited"):format(recap.nodes, recap.zones)
  if recap.encounters then stats = stats .. "  ·  " .. recap.encounters .. " player encounters" end
  w.activity:SetText(stats)
  w.cash:SetText(recap.cash and ("Gold received: " .. H.Money(recap.cash)) or "")
  w.goal:SetText(recap.goal or "")
  for i, row in ipairs(w.rows) do
    local item = recap.items[(w.page - 1) * PAGE_SIZE + i]
    if item then
      row.icon:SetTexture(item.icon or 134400)
      row.icon:SetDesaturated(theme.greyscale or false)
      row.name:SetText(item.name)
      row.amount:SetText(tostring(item.count))
      row.amount:SetTextColor(unpack(accent))
      row.value:SetText(item.value and H.Money(item.value) or "No price")
    end
    row:SetShown(item ~= nil)
  end
  w.empty:SetShown(#recap.items == 0)
  w.pageText:SetText(("%d / %d"):format(w.page, pages))
  w.pageText:SetShown(pages > 1)
  w.previous:SetShown(w.page > 1)
  w.next:SetShown(w.page < pages)
end

local function CreateWindow()
  local w = UI.Dialog(WIDTH, HEIGHT)
  w.title = Label(w, "GameFontNormalLarge", "TOPLEFT", 17, -16, "Harvest complete")
  UI.Window(w)
  w.strip = w:CreateTexture(nil, "ARTWORK")
  w.strip:SetPoint("TOPLEFT", 2, -2)
  w.strip:SetPoint("TOPRIGHT", -2, -2)
  w.strip:SetHeight(2)
  w.header = w:CreateTexture(nil, "BORDER")
  w.header:SetPoint("TOPLEFT", 2, -4)
  w.header:SetPoint("TOPRIGHT", -2, -4)
  w.header:SetHeight(73)
  H.CreateHeaderArt(w, false, true)
  w.lights:ClearAllPoints()
  w.lights:SetAllPoints(w.crest)
  w.subtitle = Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -38)
  w.close = UI.Button(w, "Close", -14, 66, function() w:Hide() end, -16)
  UI.Section(w, -85, 53)
  for i, stat in ipairs({{"active", "Active time"}, {"total", "Items"}, {"value", "Est. value"}, {"rate", "Est. value/hr"}}) do
    local x = 25 + (i - 1) * 112
    Label(w, "GameFontHighlightSmall", "TOPLEFT", x, -94, stat[2])
    w[stat[1]] = Label(w, "GameFontNormal", "TOPLEFT", x, -111)
  end
  w.activity = Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -149)
  w.cash = Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -169)
  w.goal = Label(w, "GameFontHighlightSmall", "TOPLEFT", 18, -188)
  w.goal:SetPoint("TOPRIGHT", -18, -188)
  w.goal:SetJustifyH("LEFT")
  w.goal:SetHeight(29)
  UI.Section(w, -221, 22)
  Label(w, "GameFontNormalSmall", "TOPLEFT", 18, -226, "YIELD")
  Label(w, "GameFontNormalSmall", "TOPRIGHT", -120, -226, "AMOUNT")
  Label(w, "GameFontNormalSmall", "TOPRIGHT", -18, -226, "EST. VALUE")
  w.empty = Label(w, "GameFontHighlight", "TOP", 0, -273, "No items collected in this view.")
  w.rows = {}
  for i = 1, PAGE_SIZE do
    local row = CreateFrame("Frame", nil, w)
    local y = -246 - (i - 1) * 28
    row:SetPoint("TOPLEFT", 9, y)
    row:SetPoint("TOPRIGHT", -9, y)
    row:SetHeight(26)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.035 or 0.065)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT", 8, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = Label(row, "GameFontHighlight", "LEFT", 36, 0)
    row.name:SetPoint("RIGHT", -169, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.amount = Label(row, "GameFontNormal", "RIGHT", -111, 0)
    row.value = Label(row, "GameFontHighlightSmall", "RIGHT", -9, 0)
    w.rows[i] = row
  end
  local function Page(delta)
    if not w.recap then return end
    local page = math.max(1, math.min(w.page + delta, math.ceil(#w.recap.items / PAGE_SIZE)))
    if page ~= w.page then w.page = page; Draw(w, H.Theme()) end
  end
  w.pageText = Label(w, "GameFontHighlightSmall", "TOP", 0, -458)
  w.previous = UI.Button(w, "Previous", -257, 80, function() Page(-1) end, -451)
  w.next = UI.Button(w, "Next", -133, 80, function() Page(1) end, -451)
  w:EnableMouseWheel(true)
  w:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  w:SetScript("OnHide", function()
    w.lights:SetScript("OnUpdate", nil)
    w.recap = nil
  end)
  return w
end

function H.ShowRecap(recap)
  local window = M.recapWindow or CreateWindow()
  M.recapWindow = window
  window.recap, window.page = recap, 1
  UI.RefreshRecap()
  window:Show()
end

function H.CloseRecap()
  if M.recapWindow then M.recapWindow:Hide() end
end

function UI.RefreshRecap()
  local window = M.recapWindow
  if not window or not window.recap then return end
  local theme = H.Theme()
  DrawHeader(window, theme)
  Draw(window, theme)
end
