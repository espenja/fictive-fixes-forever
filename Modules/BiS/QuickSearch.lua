local _, addonTable = ...
local Addon = addonTable.Addon
local M = Addon:GetModule("BiS")
local B = addonTable.BiS
local Catalog, W = B.Catalog, B.Widgets
local COLOR = W.COLOR
local ROWS, HEIGHT = 7, 40
local SCOPE = {all = "All classes", class = "My class", tracked = "Tracked spec"}
local entries, byID = {}, {}
local fuzzyEntries, names

local function Normalize(text)
  return text:lower():gsub("[%s%p]", "")
end

local function TailMatches(name, pos, word, index)
  for i = index, #word do
    if name:byte(pos) ~= word:byte(i) then return false end
    pos = pos + 1
  end
  return true
end

-- Match part of a name with one missing, extra, replaced or swapped letter.
local function NearMatch(name, word)
  for start = 1, #name - #word + 2 do
    local i, pos = 1, start
    while i <= #word and name:byte(pos) == word:byte(i) do
      i, pos = i + 1, pos + 1
    end
    if i >= #word or TailMatches(name, pos, word, i + 1)
        or TailMatches(name, pos + 1, word, i + 1) or TailMatches(name, pos + 1, word, i)
        or (name:byte(pos) == word:byte(i + 1) and name:byte(pos + 1) == word:byte(i)
          and TailMatches(name, pos + 2, word, i + 2)) then return true end
  end
  return false
end

local function Priority(entry)
  local pack = entry.catalog.pack
  if M.trackedCatalog and pack == M.trackedCatalog.pack then return 1 end
  return pack.class == M.playerClass and 2 or 3
end

local function GuideBefore(a, b)
  local first, second = Priority(a), Priority(b)
  if first ~= second then return first < second end
  if a.guideName ~= b.guideName then return a.guideName < b.guideName end
  return a.slot < b.slot
end

local function ItemBefore(a, b)
  if a.priority ~= b.priority then return a.priority < b.priority end
  if a.match ~= b.match then return a.match < b.match end
  if a.name ~= b.name then return a.name < b.name end
  return a.id < b.id
end

local sourceLabels = {}
local function Collect(list, scope, results, word)
  for _, entry in ipairs(list) do
    local item = entry.item
    local priority = Priority(entry)
    if (scope == "all" or priority == 1 or (scope == "class" and priority == 2))
        and (not word or NearMatch(names[item[2]], word)) then
      local id = item[1]
      local group = byID[id]
      if not group then
        group = {id = id}
        byID[id] = group
        results[#results + 1] = group
      end
      group[#group + 1] = entry
      group.source = group.source or sourceLabels[entry]
    end
  end
end

local function Find(query, scope, results)
  wipe(results)
  wipe(byID)
  Catalog.FindItems(query, entries, sourceLabels)
  Collect(entries, scope, results)
  -- Never turn an unknown ID or a link with the wrong roll into a name match.
  if #results == 0 and not query:find("|H", 1, true) and not query:match("^%d+$") then
    local word = Normalize(query)
    if #word >= 4 then
      if not fuzzyEntries then
        fuzzyEntries, names = {}, {}
        Catalog.FindItems("", fuzzyEntries)
        for _, entry in ipairs(fuzzyEntries) do
          local name = entry.item[2]
          if not names[name] then names[name] = Normalize(name) end
        end
      end
      Collect(fuzzyEntries, scope, results, word)
      results.fuzzy = #results > 0
    end
  end
  local lower = query:lower()
  for _, group in ipairs(results) do
    if #group > 1 then table.sort(group, GuideBefore) end
    group.priority = Priority(group[1])
    group.name = group[1].item[2]
    local name = group.name:lower()
    group.match = name == lower and 1 or name:find(lower, 1, true) == 1 and 2 or 3
  end
  if #results > 1 then table.sort(results, ItemBefore) end
  return results
end

B.QuickSearch = {Find = Find}

local function ResolveItem(row)
  local _, link, quality = C_Item.GetItemInfo(row.id)
  row.link = row.exactLink or link
  local color = quality and ITEM_QUALITY_COLORS[quality]
  if color then row.label:SetTextColor(color.r, color.g, color.b)
  else row.label:SetTextColor(unpack(COLOR.title)) end
  row.icon:SetTexture(select(5, C_Item.GetItemInfoInstant(row.id)) or 134400)
end

local tooltipOwner
local function HideTooltip()
  if tooltipOwner and not GameTooltip:IsForbidden() and GameTooltip:IsOwned(tooltipOwner) then GameTooltip:Hide() end
  tooltipOwner = nil
end

local function ShowTooltip(row, link, entry)
  if GameTooltip:IsForbidden() or (issecretvalue and issecretvalue(link)) then return end
  tooltipOwner = row
  GameTooltip:SetOwner(row, row.icon and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
  if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetText(row.label:GetText()) end
  if entry then
    GameTooltip:AddLine(entry.guideName, unpack(COLOR.accent))
    for i = 1, #Catalog.GUIDE_BADGES do
      local label = entry.badgeLabels[i]
      if label then GameTooltip:AddLine(label, unpack(Catalog.GUIDE_BADGES[i].color)) end
    end
    if entry.suffix then GameTooltip:AddLine("Guide rolls: " .. Catalog.SuffixLabel(entry.suffix), 1, 0.78, 0.36, true) end
    local comparison = M:Comparison(entry)
    if comparison then GameTooltip:AddLine(comparison, 0.8, 0.86, 0.91, true) end
  end
  GameTooltip:Show()
end

local function Inspect(window, entry)
  if entry then
    window:Hide()
    M:InspectEntry(entry)
  elseif window.recent and window.selected then
    local loot = window.items[window.selected]
    M:OpenQuickSearch(loot.link or tostring(loot.id))
  end
end

local function Click(window, entry)
  if IsModifiedClick("CHATLINK") then
    local link = window.rows[window.selected - window.offset].link
    local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
    if link then insert(link) end
  else
    Inspect(window, entry)
  end
end

local function CreateGuideRow(window, index)
  local row = W.CreateSelectionButton(window.guideContent, function(self) Click(window, self.entry) end)
  row:SetPoint("TOPLEFT", 0, -(index - 1) * HEIGHT)
  row:SetPoint("TOPRIGHT", 0, -(index - 1) * HEIGHT)
  row:SetHeight(HEIGHT)
  row.label:ClearAllPoints()
  row.label:SetPoint("TOPLEFT", 9, -5)
  row.rank = W.Text(row, 11, COLOR.text)
  row.rank:SetPoint("BOTTOMLEFT", 9, 5)
  row.rank:SetPoint("BOTTOMRIGHT", -5, 5)
  row.rank:SetMaxLines(1)
  row:SetScript("OnEnter", function(self)
    ShowTooltip(self, window.rows[window.selected - window.offset].link, self.entry)
  end)
  row:SetScript("OnLeave", HideTooltip)
  return row
end

local function ShowGuides(window, item)
  if item and window.recent then
    item = Find(item.link or tostring(item.id), window.scope, window.recentMatches)[1]
  end
  local count = item and #item or 0
  window.primary = item and item[1]
  window.noGuide:SetShown(count == 0 and window.selected ~= nil)
  for i = 1, count do
    local entry = item[i]
    local row = window.guides[i] or CreateGuideRow(window, i)
    window.guides[i] = row
    row.entry = entry
    row.label:SetText(entry.guideName)
    local color = W.RANK_COLOR[entry.rank]
    local rank = color and ("|cff" .. color .. entry.rank .. "|r") or entry.rank
    row.rank:SetText(rank .. "  ·  " .. entry.slot)
    W.SetSelected(row, i == 1)
    row:Show()
  end
  for i = count + 1, #window.guides do window.guides[i]:Hide() end
  window.guideContent:SetHeight(math.max(1, count * HEIGHT))
  W.UpdateScroll(window.guideScroll, (count - ROWS) * HEIGHT)
end

local function SelectItem(window, index)
  local items = window.items
  index = math.max(1, math.min(#items, index))
  if index == window.selected then return end
  HideTooltip()
  local offset = math.max(index - ROWS, math.min(index - 1, window.offset or 0))
  local refresh = offset ~= window.offset
  window.offset = offset
  window.selected = items[index] and index or nil
  window.position:SetText(items[index] and (index .. " / " .. #items) or "")
  for i, row in ipairs(window.rows) do
    local position = i + offset
    local item = items[position]
    row.selection:SetShown(position == index)
    row.marker:SetShown(position == index)
    if refresh then
      if item then
        row.id, row.exactLink = item.id, item.link or window.queryLink
        row.label:SetText(item.name or Catalog.LinkName(item.link or "") or ("Item " .. item.id))
        row.note:SetText(window.recent and item.status or item.source or ("#" .. item.id .. "  ·  " .. item[1].slot))
        ResolveItem(row)
        row:Show()
      else
        row:Hide()
      end
    end
  end
  ShowGuides(window, items[index])
end

local function Search(window, text)
  local query = text:match("^%s*(.-)%s*$")
  window.query, window.recent = query, query == ""
  window.queryLink = query:find("|Hitem:", 1, true) and query:gsub("||", "|") or nil
  window.items = window.recent and M:GetRecentLoot() or Find(query, window.scope, window.results)
  window.heading:SetText(window.recent and "Recent loot" or window.items.fuzzy and "Similar names" or "Matching items")
  window.empty:SetText(window.recent and "No recent loot." or "No matching items in this scope.")
  window.empty:SetShown(#window.items == 0)
  window.placeholder:SetShown(text == "")
  window.offset, window.selected = nil, nil
  SelectItem(window, 1)
end

local function CreateItemRow(window, index)
  local row = W.CreateSelectionButton(window, function()
    SelectItem(window, window.offset + index)
    Click(window, window.primary)
  end)
  row:SetPoint("TOPLEFT", 12, -98 - (index - 1) * HEIGHT)
  row:SetSize(301, HEIGHT)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(30, 30)
  row.icon:SetPoint("LEFT", 8, 0)
  row.label:ClearAllPoints()
  row.label:SetPoint("TOPLEFT", 46, -5)
  row.label:SetPoint("TOPRIGHT", -5, -5)
  row.label:SetMaxLines(1)
  row.note = W.Text(row, 11, COLOR.muted)
  row.note:SetPoint("BOTTOMLEFT", 46, 5)
  row.note:SetPoint("BOTTOMRIGHT", -5, 5)
  row.note:SetMaxLines(1)
  row:SetScript("OnEnter", function(self, motion)
    if motion == false then return end
    SelectItem(window, window.offset + index)
    ShowTooltip(self, self.link, window.primary)
  end)
  row:SetScript("OnLeave", HideTooltip)
  return row
end

local function BuildWindow()
  local name = "FictiveFixesForeverQuickSearch"
  local window = CreateFrame("Frame", name, UIParent)
  table.insert(UISpecialFrames, name)
  window:Hide()
  window:SetSize(588, 416)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function(self) if not self.embedded then self:StartMoving() end end)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  W.Panel(window, COLOR.canvas)
  window.rows, window.guides, window.results, window.recentMatches = {}, {}, {}, {}
  W.Text(window, 16, COLOR.title, "Loot search"):SetPoint("TOPLEFT", 14, -13)
  W.Action(window, "Close", 54, 22, 11, function() window:Hide() end):SetPoint("TOPRIGHT", -12, -10)
  W.Action(window, "Full guide", 80, 22, 11, function()
    window:Hide()
    if window.recent then M:Open()
    else M:OpenSearch(window.items.fuzzy and window.primary.item[2] or window.query) end
  end):SetPoint("TOPRIGHT", -72, -10)

  local box = CreateFrame("EditBox", nil, window)
  window.box = box
  box:SetPoint("TOPLEFT", 12, -40)
  box:SetSize(396, 26)
  W.Panel(box, COLOR.panel)
  box:SetFont(STANDARD_TEXT_FONT, 13, "")
  box:SetTextColor(unpack(COLOR.text))
  box:SetTextInsets(8, 8, 0, 0)
  box:SetAutoFocus(false)
  box:SetAltArrowKeyMode(false)
  box:SetMaxLetters(0)
  window.placeholder = W.Text(box, 12, COLOR.muted, "Item, boss, instance, quest, ID or link")
  window.placeholder:SetPoint("LEFT", 8, 0)
  local function CycleScope()
    local scope = window.scope == "all" and "class" or window.scope == "class" and M.trackedCatalog and "tracked" or "all"
    Addon.db.char.bisQuickScope = scope
    window.scope = scope
    window.scopeLabel:SetText(SCOPE[scope])
    Search(window, box:GetText())
    box:SetFocus()
  end
  local scopeButton, scopeLabel = W.Action(window, "", 110, 26, 11, CycleScope)
  scopeButton:SetPoint("TOPRIGHT", -12, -40)
  window.scopeLabel = scopeLabel
  W.Action(window, "Clear", 46, 26, 11, function() M:OpenQuickSearch() end):SetPoint("TOPRIGHT", -128, -40)
  local function Move(delta) SelectItem(window, (window.selected or 1) + delta) end
  window:EnableMouseWheel(true)
  window:SetScript("OnMouseWheel", function(_, delta) Move(-delta) end)
  box:SetScript("OnTextChanged", function(self, userInput) if userInput then Search(window, self:GetText()) end end)
  box:SetScript("OnEscapePressed", function() window:Hide() end)
  box:SetScript("OnEnterPressed", function() Inspect(window, window.primary) end)
  box:SetScript("OnTabPressed", CycleScope)
  box:SetScript("OnArrowPressed", function(_, key)
    if key == "UP" then Move(-1) elseif key == "DOWN" then Move(1) end
  end)

  window.heading = W.Text(window, 12, COLOR.accent)
  window.heading:SetPoint("TOPLEFT", 14, -77)
  window.position = W.Text(window, 11, COLOR.muted)
  window.position:SetPoint("TOPRIGHT", -280, -78)
  window.empty = W.Text(window, 12, COLOR.muted)
  window.empty:SetPoint("TOPLEFT", 14, -109)
  W.Text(window, 12, COLOR.accent, "Matching guides"):SetPoint("TOPLEFT", 324, -77)
  window.noGuide = W.Text(window, 12, COLOR.muted, "No matching guide in this scope.")
  window.noGuide:SetPoint("TOPLEFT", 324, -109)
  for i = 1, ROWS do window.rows[i] = CreateItemRow(window, i) end
  local view = CreateFrame("Frame", nil, window)
  view:SetPoint("TOPLEFT", 323, -98)
  view:SetSize(241, ROWS * HEIGHT)
  local content = CreateFrame("Frame", nil, view)
  content:SetWidth(view:GetWidth())
  content:SetPoint("TOPLEFT")
  window.guideContent, window.guideScroll = content, W.CreateScroll(window, view, content, HEIGHT)
  W.Text(window, 11, COLOR.muted, "Up/Down: select     Enter: inspect     Tab: change scope     Esc: close"):SetPoint("BOTTOMLEFT", 14, 13)
  window:SetScript("OnShow", function(self) self:RegisterEvent("GET_ITEM_INFO_RECEIVED") end)
  window:SetScript("OnEvent", function(self, _, id, success)
    if success then
      for _, row in ipairs(self.rows) do
        if row:IsShown() and row.id == id then ResolveItem(row) end
      end
    end
  end)
  window:SetScript("OnHide", function(self)
    HideTooltip()
    self:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
    box:ClearFocus()
    self:StopMovingOrSizing()
  end)
  local function InsertLink(link)
    if issecretvalue and issecretvalue(link) then return end
    if window:IsShown() and box:HasFocus() and link:find("|Hitem:", 1, true) then M:OpenQuickSearch(link) end
  end
  if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", InsertLink) end
  if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", InsertLink) end
  return window
end

function M:OpenQuickSearch(query)
  if not self:IsAvailable() or not self.active then self:Open(); return end
  if not self.quickSearch then self.quickSearch = BuildWindow() end
  local window = self.quickSearch
  local scope = Addon.db.char.bisQuickScope
  window.scope = SCOPE[scope] and scope or "all"
  window.scopeLabel:SetText(SCOPE[window.scope])
  window.box:SetText(query or "")
  Search(window, query or "")
  self:ShowPage(window)
  window.box:SetFocus()
  window.box:HighlightText()
end

function M:EnableQuickSearch()
  if self:IsAvailable() then Addon:RegisterChatCommand("fffloot", function(input) self:OpenQuickSearch(input) end) end
end

function M:DisableQuickSearch()
  Addon:UnregisterChatCommand("fffloot")
  if self.quickSearch then self.quickSearch:Hide() end
end

_G.BINDING_HEADER_FICTIVEFIXESFOREVER = "Fictive Fixes Forever"
_G.BINDING_NAME_FFFLOOT = "Toggle loot search"
_G.BINDING_NAME_FFFLOOTHOVER = "Look up the hovered item"
function _G.FictiveFixesForever_LootSearch(hovered)
  if not M:IsAvailable() or not M.active then M:OpenQuickSearch(); return end
  if hovered then
    if not GameTooltip:IsForbidden() and GameTooltip:IsShown() then
      local _, link = GameTooltip:GetItem()
      if not (issecretvalue and issecretvalue(link)) and link then M:OpenQuickSearch(link); return end
    end
    Addon:Print("Point at an item to look it up.")
  elseif M.quickSearch and M.quickSearch:IsShown() then
    M.quickSearch:Hide()
  else
    M:OpenQuickSearch()
  end
end
