-- Display the prices each module actually used. Never fetch a new price while paging.
local _, addonTable = ...
local H = addonTable.Harvest
local UI = H.UI
local Debug = {}
addonTable.ValueDebug = Debug
local PAGE, WIDTH = 12, 600
local filters = {"All", "Capped", "Vendor only", "Missing", "Herbs", "Minerals", "Resources", "Trade goods", "Gear", "Other"}
local sorts = {"ID", "Count", "Unit", "Total"}

local function Label(parent, x, y, width, right, font)
  local text = H.Label(parent, font or "GameFontHighlightSmall", "TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(right and "RIGHT" or "LEFT")
  text:SetWordWrap(false)
  return text
end

local function ItemName(item)
  return item.name or C_Item.GetItemInfo(item.id) or "Unknown item"
end

local function Draw(frame)
  local pages = math.max(1, math.ceil(#frame.items / PAGE))
  frame.page = math.max(1, math.min(pages, frame.page))
  frame.pageText:SetText(frame.page .. " / " .. pages)
  for i, row in ipairs(frame.rows) do
    local item = frame.items[(frame.page - 1) * PAGE + i]
    row:SetShown(item ~= nil)
    if item then
      row.item = item
      row.source:SetText(item.source)
      row.id:SetText(tostring(item.id))
      row.name:SetText(ItemName(item))
      row.count:SetText(tostring(item.count))
      row.price:SetText(item.price and H.Money(item.price) or item.reason)
      row.total:SetText(item.price and H.Money(item.price * item.count) or "--")
    end
  end
end

local function Compare(a, b)
  if a.id ~= b.id then return a.id < b.id end
  if a.price ~= b.price then return (a.price or -1) < (b.price or -1) end
  return (a.reason or "") < (b.reason or "")
end

function Debug.ResourceCategory(herbs, minerals)
  return herbs and (minerals and "Both" or "Herbs") or minerals and "Minerals"
end

function Debug.Add(items, id, name, count, price, reason, raw, buy, category, sell, link)
  local source = "Missing"
  if price then
    if buy and raw and raw > buy and price == buy then source = "Capped"
    elseif buy and not raw and price == buy then source = "Vendor only"
    elseif price == raw then source = "Auctionator"
    else source = "Vendor sell" end
  end
  items[#items + 1] = {id = id, name = name, count = count, price = price or nil,
    raw = raw, buy = buy, sell = sell, category = category, link = link, source = source,
    reason = not price and (reason or "No quote") or nil}
end

local function SortValue(item, sort)
  if sort == "Count" then return item.count end
  if not item.price then return -1 end
  if sort == "Total" then return item.price * item.count end
  return item.price
end

local function Apply(frame)
  local filter, sort = filters[frame.filter], sorts[frame.sort]
  local items = {}
  for _, item in ipairs(frame.snapshot) do
    local category = item.category
    local shared = category == "Both" and (filter == "Herbs" or filter == "Minerals")
    local gathered = filter == "Resources" and (category == "Herbs" or category == "Minerals" or category == "Both")
    if filter == "All" or filter == item.source or filter == category or shared or gathered then items[#items + 1] = item end
  end
  if sort ~= "ID" then
    table.sort(items, function(a, b)
      local x, y = SortValue(a, sort), SortValue(b, sort)
      if x == y then return Compare(a, b) end
      return x > y
    end)
  end
  frame.filterButton:SetText("Filter: " .. filter)
  frame.sortButton:SetText("Sort: " .. sort)
  frame.items = items
  Draw(frame)
end

function Debug.Display(frame, items, note)
  table.sort(items, Compare)
  local kept, count, total, missing = 0, 0, 0, 0
  -- Equivalent links can have different text. Never average away a price discrepancy.
  for _, item in ipairs(items) do
    count = count + item.count
    if item.price then total = total + item.price * item.count else missing = missing + item.count end
    local previous = items[kept]
    if previous and previous.id == item.id and previous.price == item.price and previous.reason == item.reason
        and previous.raw == item.raw and previous.buy == item.buy and previous.sell == item.sell then
      previous.count = previous.count + item.count
    else
      kept = kept + 1
      items[kept] = item
    end
  end
  for i = #items, kept + 1, -1 do items[i] = nil end
  frame.snapshot = items
  frame.itemCount, frame.totalCopper, frame.missing = count, total, missing
  frame.count:SetText(tostring(count))
  frame.total:SetText(H.Money(total, missing > 0))
  if missing > 0 then note = note .. "  ·  " .. missing .. " not valued" end
  frame.note:SetText(note)
  Apply(frame)
end

-- Export the same snapshot as the rows, including off-screen pages. Use plain copper, not UI markup.
local function Report(frame)
  local title = frame.title:GetText()
  if frame.scopeButton then
    title = title .. " | " .. frame.scopeButton:GetText() .. " | " .. frame.columnButton:GetText()
  end
  local lines = {title, frame.note:GetText(), "Item ID\tItem\tCount\tUnit (copper)\tTotal (copper)\tAH\tVendor buy\tVendor sell\tSource\tCategory"}
  for _, item in ipairs(frame.snapshot) do
    local unit = item.price and ("%.0f"):format(item.price) or item.reason
    local total = item.price and ("%.0f"):format(item.price * item.count) or "--"
    lines[#lines + 1] = table.concat({item.id, ItemName(item), item.count, unit, total,
      item.raw or "--", item.buy or "--", item.sell or "--", item.source, item.category or "--"}, "\t")
  end
  lines[#lines + 1] = ("All pages: %d items | %.0f copper | %d not valued"):format(
    frame.itemCount, frame.totalCopper, frame.missing)
  return table.concat(lines, "\n")
end

local function CopyText(frame)
  local view = frame.copyView
  if not view then
    view = CreateFrame("Frame", nil, frame)
    view:SetAllPoints(frame)
    view:SetFrameLevel(frame:GetFrameLevel() + 5)
    view:EnableMouse(true)
    view.title = H.Label(view, "GameFontNormal", "TOPLEFT", 14, -14, "Press Ctrl+C to copy all pages")
    UI.Window(view)
    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -44)
    scroll:SetPoint("BOTTOMRIGHT", -34, 18)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetWidth(WIDTH - 52)
    scroll:SetScrollChild(box)
    local function Back() view:Hide() end
    view.back = UI.Button(view, "Back", -12, 70, Back, -9)
    box:SetScript("OnEscapePressed", Back)
    view:SetScript("OnHide", function()
      box:ClearFocus()
      box:SetText("")
    end)
    view.box, frame.copyView = box, view
  end
  -- Freeze the selection even if a bag event refreshes the table while the player copies it.
  view:Show()
  view.box:SetText(Report(frame))
  view.box:SetFocus()
  view.box:SetCursorPosition(0)
  view.box:HighlightText()
end

function Debug.Anchor(frame)
  local parent = frame.owner
  local left = parent:GetCenter() * parent:GetEffectiveScale() < UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2
  frame:ClearAllPoints()
  if left then frame:SetPoint("TOPLEFT", parent, "TOPRIGHT", 6, 0)
  else frame:SetPoint("TOPRIGHT", parent, "TOPLEFT", -6, 0) end
end

local function Explain(row)
  local item = row.item
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  if item.link then GameTooltip:SetHyperlink(item.link) else GameTooltip:SetItemByID(item.id) end
  GameTooltip:AddLine("Auctionator: " .. (item.raw and H.Money(item.raw) or "No quote"), 1, 1, 1)
  if item.buy then GameTooltip:AddLine("Vendor purchase: " .. H.Money(item.buy), 1, 1, 1) end
  if item.sell then GameTooltip:AddLine("Vendor sell: " .. H.Money(item.sell), 1, 1, 1) end
  if item.source == "Capped" then GameTooltip:AddLine("Vendor purchase ceiling applied.", 1, 0.82, 0)
  elseif item.source == "Vendor only" then GameTooltip:AddLine("Replacement cost only. No auction quote.", 1, 0.82, 0) end
  GameTooltip:Show()
end

local function HideTooltip(row)
  if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

function Debug.Create(owner, title, refresh)
  local frame = CreateFrame("Frame", nil, owner)
  frame.owner, frame.page = owner, 1
  UI.StackWindow(frame)
  frame:SetSize(WIDTH, 438)
  frame.filter, frame.sort = 1, 1
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:EnableMouseWheel(true)
  frame.title = H.Label(frame, "GameFontNormal", "TOPLEFT", 12, -12, title)
  UI.Window(frame)
  frame.close = UI.Button(frame, "x", -8, 24, function() frame:Hide() end, -7)
  UI.Section(frame, -39, 23)
  local function Columns(row, font)
    row.id = Label(row, 14, -4, 48, false, font)
    row.name = Label(row, 64, -4, 147, false, font)
    row.count = Label(row, 214, -4, 46, true, font)
    row.price = Label(row, 265, -4, 98, true, font)
    row.total = Label(row, 368, -4, 106, true, font)
    row.source = Label(row, 484, -4, 104, false, font)
  end
  local header = CreateFrame("Frame", nil, frame)
  header:SetPoint("TOPLEFT", 0, -40)
  header:SetSize(WIDTH, 20)
  Columns(header, "GameFontNormalSmall")
  header.id:SetText("ID")
  header.name:SetText("Item")
  header.count:SetText("Count")
  header.price:SetText("Unit")
  header.total:SetText("Total")
  header.source:SetText("Price source")
  frame.rows = {}
  for i = 1, PAGE do
    local row = CreateFrame("Frame", nil, frame)
    row:SetSize(WIDTH, 20)
    row:SetPoint("TOPLEFT", 0, -64 - (i - 1) * 20)
    Columns(row)
    row:EnableMouse(true)
    row:SetScript("OnEnter", Explain)
    row:SetScript("OnLeave", HideTooltip)
    frame.rows[i] = row
  end
  UI.Section(frame, -306, 24, "Full total (all filters)")
  frame.count = Label(frame, 210, -312, 50, true, "GameFontNormalSmall")
  frame.total = Label(frame, 270, -312, 204, true, "GameFontNormalSmall")
  frame.note = Label(frame, 14, -339, WIDTH - 28)
  local function Page(delta)
    frame.page = frame.page + delta
    Draw(frame)
  end
  frame:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  frame.filterButton = UI.Button(frame, "", -420, 166, function()
    frame.filter, frame.page = frame.filter % #filters + 1, 1
    Apply(frame)
  end, -363)
  frame.sortButton = UI.Button(frame, "", -283, 124, function()
    frame.sort, frame.page = frame.sort % #sorts + 1, 1
    Apply(frame)
  end, -363)
  frame.refresh = UI.Button(frame, "Refresh", -140, 122, refresh, -363)
  frame.copy = UI.Button(frame, "Copy text", -14, 114, function() CopyText(frame) end, -363, "primary")
  frame.previous = UI.Button(frame, "Previous", -340, 84, function() Page(-1) end, -398)
  frame.next = UI.Button(frame, "Next", -176, 84, function() Page(1) end, -398)
  frame.pageText = H.Label(frame, "GameFontHighlightSmall", "TOP", 0, -404)
  frame:SetScript("OnHide", function()
    if frame.copyView then frame.copyView:Hide() end
    frame.items, frame.snapshot = nil, nil
    for _, row in ipairs(frame.rows) do row.item = nil end
  end)
  frame:Hide()
  return frame
end
