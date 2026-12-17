local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local Catalog, Instances, Widgets = BiS.Catalog, BiS.Instances, BiS.Widgets
local COLOR, Text, Action = Widgets.COLOR, Widgets.Text, Widgets.Action
local FRAME_NAME = "FictiveFixesForeverBiSJournal"
local HISTORY_LIMIT = 100
local WIDTH, HEIGHT, ROW_HEIGHT, GROUP_HEIGHT = 704, 468, 46, 24
local TABS = {
  {"recent", "Recent loot"}, {"viewed", "Viewed"}, {"wishlist", "Wishlist"}, {"excluded", "Excluded"},
  {"progress", "Progress"}, {"instances", "Instances & sources"},
}
local FILTERS = {"All", "My class", "My spec", "Guide items", "Received", "Unowned"}
local SOURCES = {"Dungeons & raids", "Dungeons", "Raids", "Quests", "Crafting", "Reputation", "Vendors", "Other"}
local ALL_GUIDES, ALL_INSTANCES = "All guides", "All instances"

local viewed = {}
function Module:RememberViewed(entry)
  for index, previous in ipairs(viewed) do
    if previous == entry then table.remove(viewed, index); break end
  end
  table.insert(viewed, 1, entry)
  viewed[31] = nil
  if self.journal and self.journal.mode == "viewed" then self:RefreshJournal() end
end

function Module:GetRecentLoot()
  local char = Addon.db.char
  if not char.bisRecentLoot then char.bisRecentLoot = {} end
  return char.bisRecentLoot
end

function Module:RecordLoot(link, status, source)
  if (issecretvalue and issecretvalue(link)) or not link then return end
  local id = tonumber(link:match("|Hitem:(%d+)[:|]"))
  if not id then return end
  local records = self:GetRecentLoot()
  table.insert(records, 1, {link = link, status = status, time = time(), source = source, id = id})
  records[HISTORY_LIMIT + 1] = nil
  local window = self.journal
  if window and window.mode == "recent" then self:RefreshJournal() end
end

local function GuideLabel(guide)
  if type(guide) == "string" then return guide end
  return guide.phase and (guide.name .. " · " .. guide.phase) or guide.name
end

local function Guides(module, includeAll)
  local guides = {}
  if includeAll then guides[1] = ALL_GUIDES end
  local function Add(guide)
    guides[#guides + 1] = guide
    local phase = Catalog.GetPhaseCatalog(guide)
    if phase and phase ~= guide then guides[#guides + 1] = phase end
  end
  local tracked = module.trackedCatalog
  if tracked then Add(tracked) end
  for pass = 1, 2 do
    for _, key in ipairs(Catalog.packs) do
      local pack = addonTable.BiSGuides[key]
      if (pack.class == module.playerClass) == (pass == 1) and (not tracked or pack ~= tracked.pack) then
        Add(Catalog.GetCatalog(key))
      end
    end
  end
  return guides
end

local function AddRow(window, entry, record, label, complete)
  local index = window.count + 1
  local row = window.rows[index]
  if not row then row = {}; window.rows[index] = row end
  row.entry, row.record, row.label, row.complete = entry, record, label, complete
  row.offset = window.height
  row.heading = not entry and not record and complete == nil
  window.height = window.height + (row.heading and GROUP_HEIGHT or ROW_HEIGHT)
  window.count = index
end

local function MatchLoot(module, record)
  local first, class
  Catalog.FindItems(record.link, module.journal.matches)
  for _, entry in ipairs(module.journal.matches) do
    first = first or entry
    if entry.catalog.pack.class == module.playerClass then
      if module.trackedCatalog and entry.catalog.pack == module.trackedCatalog.pack then return entry, true, true end
      class = class or entry
    end
  end
  return class or first, class ~= nil, false
end

local function Recent(module, window)
  local filter = window.filter
  for _, record in ipairs(module:GetRecentLoot()) do
    if filter ~= "Received" or record.status == "Received" then
      local entry, class, spec = MatchLoot(module, record)
      if filter == "All" or filter == "Received" or (filter == "My class" and class)
          or (filter == "My spec" and spec) or (filter == "Guide items" and entry)
          or (filter == "Unowned" and ((entry and not module:IsOwned(entry))
            or (not entry and C_Item.GetItemCount(record.id, true) == 0))) then
        AddRow(window, entry, record)
      end
    end
  end
end

local function SavedItems(module, window)
  local selected = window.listGuide
  local check = window.mode == "wishlist" and module.IsWanted or module.IsExcluded
  local guides = selected == ALL_GUIDES and Guides(module) or {selected}
  local seen, pack
  for _, guide in ipairs(guides) do
    if pack ~= guide.pack then pack, seen = guide.pack, {} end
    for _, slot in ipairs(guide.slots) do
      for _, entry in ipairs(slot.all) do
        if check(module, entry) then
          local key = entry.item[1] .. ":" .. (entry.suffix and Catalog.SuffixLabel(entry.suffix) or "")
          if not seen[key] then
            seen[key] = true
            AddRow(window, entry)
          end
        end
      end
    end
  end
end

local function Progress(module, window)
  local guide = window.guide
  local completed, total, bySlot = module:Progress(guide)
  window.summary:SetText(("%d / %d slots complete"):format(completed, total))
  window.progress:SetShown(completed > 0)
  if completed > 0 then window.progress:SetWidth(162 * completed / total) end
  for _, slot in ipairs(guide.slots) do
    if bySlot[slot.label] ~= nil then
      local pick
      for _, entry in ipairs(slot.all) do
        if not module:IsExcluded(entry) then
          if module:IsOwned(entry) == "Equipped" then pick = entry; break end
          if not pick or module:IsWanted(entry) then pick = entry end
        end
      end
      AddRow(window, pick, nil, slot.label, bySlot[slot.label])
    end
  end
end

local function BySource(module, window)
  local category, location = window.source, window.location
  local group, locations = nil, window.locations
  wipe(locations)
  locations[1] = ALL_INSTANCES
  local seen = {}
  for _, item in ipairs(Instances.Sources(window.guide)) do
    if item.category == category or (category == SOURCES[1] and (item.category == "Dungeons" or item.category == "Raids")) then
      if item.zone and not seen[item.zone] then
        seen[item.zone] = true
        locations[#locations + 1] = item.zone
      end
      if (location == ALL_INSTANCES or item.zone == location) and not module:IsExcluded(item.entry) then
        if group ~= item.group then
          group = item.group
          AddRow(window, nil, nil, group)
        end
        AddRow(window, item.entry)
      end
    end
  end
  if location ~= ALL_INSTANCES and not seen[location] then locations[#locations + 1] = location end
  window.place:SetShown(#locations > 1)
end

local function ShowTooltip(button)
  local row = button.row
  local entry, record = row.entry, row.record
  if not entry and not record then return end
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetHyperlink(record and record.link or ("item:" .. entry.item[1]))
  if entry then
    GameTooltip:AddLine(entry.guideName .. " · " .. entry.slot, 1, 0.78, 0.36)
    GameTooltip:AddLine(entry.guides, 0.78, 0.88, 1, true)
    GameTooltip:AddLine(entry.acquisition.instructions, 1, 1, 1, true)
    local comparison = Module:Comparison(entry)
    if comparison then GameTooltip:AddLine(comparison, 0.56, 0.89, 0.69, true) end
  end
  GameTooltip:Show()
end

local function HideTooltip(button)
  if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

local function ClickRow(button)
  local row = button.row
  local entry, record = row.entry, row.record
  if not entry and not record then return end
  HideTooltip(button)
  if IsModifiedClick("CHATLINK") then
    local link = record and record.link or select(2, C_Item.GetItemInfo(entry.item[1]))
    local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
    if link then insert(link) end
  elseif entry then
    Module.journal:Hide()
    Module:InspectEntry(entry)
  else
    SetItemRef(record.link:match("|H(.-)|h"), record.link, "LeftButton")
  end
end

local function CreateRow(window)
  local button = CreateFrame("Button", nil, window.content)
  button:SetWidth(WIDTH - 36)
  button.back = Widgets.Paint(button, COLOR.card)
  Widgets.Paint(button, COLOR.hover, "HIGHLIGHT")
  button.heading = Text(button, 12, COLOR.accent)
  button.heading:SetPoint("LEFT", 6, 0)
  button.heading:SetPoint("RIGHT", -6, 0)
  button.heading:SetMaxLines(1)
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetPoint("LEFT", 6, 0)
  button.icon:SetSize(32, 32)
  button.title = Text(button, 13, COLOR.title)
  button.detail = Text(button, 11, COLOR.muted)
  for _, text in ipairs({button.title, button.detail}) do
    local y = text == button.title and 8 or -9
    text:SetPoint("LEFT", 46, y)
    text:SetPoint("RIGHT", -146, y)
    text:SetMaxLines(1)
  end
  button.want, button.wantLabel = Action(button, "Want", 62, 24, 11, function() Module:ToggleWanted(button.row.entry) end)
  button.want:SetPoint("RIGHT", -74, 0)
  button.exclude, button.excludeLabel = Action(button, "Exclude", 62, 24, 11, function() Module:ToggleExcluded(button.row.entry) end)
  button.exclude:SetPoint("RIGHT", -6, 0)
  button:SetScript("OnEnter", ShowTooltip)
  button:SetScript("OnLeave", HideTooltip)
  button:SetScript("OnHide", HideTooltip)
  button:SetScript("OnClick", ClickRow)
  return button
end

local function BindRow(button, row, mode)
  HideTooltip(button)
  button.row = row
  button:SetPoint("TOPLEFT", 0, -row.offset)
  button:SetHeight((row.heading and GROUP_HEIGHT or ROW_HEIGHT) - 2)
  button:EnableMouse(not row.heading)
  button.heading:SetShown(row.heading)
  button.back:SetShown(not row.heading)
  button.title:SetShown(not row.heading)
  button.detail:SetShown(not row.heading)
  local entry, record = row.entry, row.record
  button.icon:SetShown(entry ~= nil or record ~= nil)
  button.want:SetShown(entry ~= nil)
  button.exclude:SetShown(entry ~= nil)
  button:Show()
  if row.heading then button.heading:SetText(row.label); return end
  if entry then
    button.wantLabel:SetText(Module:IsWanted(entry) and "Remove" or "Want")
    button.excludeLabel:SetText(Module:IsExcluded(entry) and "Restore" or "Exclude")
  end
  local id = record and record.id or (entry and entry.item[1])
  if id then button.icon:SetTexture(select(5, C_Item.GetItemInfoInstant(id)) or 134400) end
  local title, detail
  if record then
    title = record.link .. "  ·  " .. record.status
    detail = date("%m/%d %H:%M", record.time) .. (record.source and (" · " .. record.source) or "")
    if entry then detail = detail .. " · " .. entry.guideName .. " · " .. entry.rank end
  elseif mode == "progress" then
    title = row.label .. (row.complete and "  ·  |cff8ee4acComplete|r" or "  ·  Missing")
    detail = entry and (entry.item[2] .. "  ·  " .. entry.rank) or "All picks excluded"
  else
    title = entry.item[2] .. (Module:IsOwned(entry) and "  |cff8ee4acOwned|r" or "")
    local context = mode == "instances" and entry.acquisition.instructions or entry.guideName
    detail = entry.slot .. " · " .. entry.rank .. " · " .. context
  end
  button.title:SetText(title)
  button.detail:SetText(detail)
end

-- A full guide can have hundreds of items. Only create buttons for the visible rows.
local function Draw(window, offset, force)
  local rows, buttons = window.rows, window.buttons
  if not force and not window.first then return end
  local first = window.first or 1
  while first > 1 and (first > window.count or rows[first].offset > offset) do first = first - 1 end
  while first < window.count and rows[first + 1].offset <= offset do first = first + 1 end
  if not force and window.first == first then return end
  window.first = first
  local count, bottom = 0, rows[first] and rows[first].offset or 0
  bottom = bottom + window.view:GetHeight() + ROW_HEIGHT
  for i = first, window.count do
    if rows[i].offset >= bottom then break end
    count = count + 1
    if not buttons[count] then buttons[count] = CreateRow(window) end
    BindRow(buttons[count], rows[i], window.mode)
  end
  for i = count + 1, #buttons do buttons[i]:Hide() end
end

local function Render(window, reset)
  local mode = window.mode
  if reset then window.menu:Hide() end
  for key, tab in pairs(window.tabs) do Widgets.SetSelected(tab, key == mode) end
  for filter, button in pairs(window.filters) do
    button:SetShown(mode == "recent")
    Widgets.SetSelected(button, filter == window.filter)
  end
  window.choose:SetShown(mode ~= "recent" and mode ~= "viewed")
  window.kind:SetShown(mode == "instances")
  window.place:Hide()
  window.summary:SetShown(mode == "progress")
  window.progress:Hide()
  local lists = mode == "wishlist" or mode == "excluded"
  window.chooseLabel:SetText(GuideLabel(lists and window.listGuide or window.guide) .. "  >")
  window.kindLabel:SetText(window.source .. "  >")
  window.placeLabel:SetText(window.location .. "  >")
  window.count, window.height = 0, 0
  if mode == "recent" then Recent(Module, window)
  elseif mode == "viewed" then
    for _, entry in ipairs(viewed) do AddRow(window, entry) end
  elseif lists then SavedItems(Module, window)
  elseif mode == "progress" then Progress(Module, window)
  else BySource(Module, window) end
  window.empty:SetShown(window.count == 0)
  window.content:SetHeight(math.max(1, window.height))
  window.first = nil
  Widgets.UpdateScroll(window.scroll, window.height - window.view:GetHeight(), reset and 0 or window.scroll:GetValue())
  Draw(window, window.scroll:GetValue(), true)
end

function Module:RefreshJournal()
  if self.journal and self.journal:IsShown() then Render(self.journal) end
end

local function CreateMenu(window)
  local menu = CreateFrame("Frame", nil, window)
  menu:Hide()
  menu:SetFrameLevel(window:GetFrameLevel() + 16)
  menu:EnableMouse(true)
  Widgets.Panel(menu, COLOR.panel)
  menu.buttons = {}
  local view = CreateFrame("Frame", nil, menu)
  view:SetPoint("TOPLEFT", 4, -4)
  view:SetPoint("BOTTOMRIGHT", -18, 4)
  menu.content = CreateFrame("Frame", nil, view)
  menu.content:SetPoint("TOPLEFT")
  menu.scroll = Widgets.CreateScroll(menu, view, menu.content, 66)
  menu:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnEvent", function(self)
    if not self:IsMouseOver() and not self.owner:IsMouseOver() then self:Hide() end
  end)
  return menu
end

local function ShowMenu(window, owner, key, choices)
  local menu = window.menu
  if menu:IsShown() and menu.owner == owner then menu:Hide(); return end
  menu.owner = owner
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
  local height = math.min(286, #choices * 22)
  menu:SetSize(owner:GetWidth(), height + 8)
  menu.content:SetSize(owner:GetWidth() - 22, #choices * 22)
  for index, choice in ipairs(choices) do
    local button = menu.buttons[index]
    if not button then
      button = Widgets.CreateSelectionButton(menu.content, function(self)
        window[self.key] = self.choice
        if self.key == "source" then window.location = ALL_INSTANCES end
        Render(window, true)
      end)
      button:SetPoint("TOPLEFT", 0, -(index - 1) * 22)
      button:SetPoint("TOPRIGHT", 0, -(index - 1) * 22)
      button:SetHeight(22)
      menu.buttons[index] = button
    end
    button.key, button.choice = key, choice
    button.label:SetText(GuideLabel(choice))
    Widgets.SetSelected(button, choice == window[key])
    button:Show()
  end
  for i = #choices + 1, #menu.buttons do menu.buttons[i]:Hide() end
  Widgets.UpdateScroll(menu.scroll, #choices * 22 - height)
  menu:Show()
end

local function BuildJournal(module)
  local window = CreateFrame("Frame", FRAME_NAME, UIParent)
  table.insert(UISpecialFrames, FRAME_NAME)
  window:Hide()
  window:SetSize(WIDTH, HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function(self) if not self.embedded then self:StartMoving() end end)
  window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  Widgets.Panel(window, COLOR.canvas)
  Text(window, 17, COLOR.title, "Best in Slot  ·  Journal"):SetPoint("TOPLEFT", 14, -12)
  local close = Action(window, "Close", 60, 22, 11, function() window:Hide() end)
  close:SetPoint("TOPRIGHT", -12, -10)
  window.tabs, window.filters, window.matches = {}, {}, {}
  window.rows, window.buttons, window.locations = {}, {}, {}
  window.filter, window.listGuide = FILTERS[1], ALL_GUIDES
  window.source, window.location = SOURCES[1], module.journalInstance or ALL_INSTANCES
  for index, tab in ipairs(TABS) do
    local button = Widgets.CreateSelectionButton(window, function(self) module:OpenJournal(self.mode) end)
    button:SetPoint("TOPLEFT", 12 + (index - 1) * 104, -40)
    button:SetSize(index == #TABS and WIDTH - 24 - 5 * 104 or 102, 26)
    button.label:SetText(tab[2])
    button.mode = tab[1]
    window.tabs[tab[1]] = button
  end
  for index, filter in ipairs(FILTERS) do
    local button = Widgets.CreateSelectionButton(window, function(self)
      window.filter = self.filter
      Render(window, true)
    end)
    button:SetPoint("TOPLEFT", 12 + (index - 1) * 113, -72)
    button:SetSize(111, 24)
    button.label:SetText(filter)
    button.filter = filter
    window.filters[filter] = button
  end
  window.choose, window.chooseLabel = Action(window, nil, 250, 24, 12, function(owner)
    local lists = window.mode == "wishlist" or window.mode == "excluded"
    ShowMenu(window, owner, lists and "listGuide" or "guide", Guides(module, lists))
  end)
  window.choose:SetPoint("TOPLEFT", 12, -72)
  window.kind, window.kindLabel = Action(window, nil, 148, 24, 12, function(owner) ShowMenu(window, owner, "source", SOURCES) end)
  window.kind:SetPoint("TOPLEFT", 268, -72)
  window.place, window.placeLabel = Action(window, nil, WIDTH - 434, 24, 12, function(owner) ShowMenu(window, owner, "location", window.locations) end)
  window.place:SetPoint("TOPLEFT", 422, -72)
  window.summary = Text(window, 13, COLOR.equipped)
  window.summary:SetPoint("LEFT", window.choose, "RIGHT", 16, 0)
  window.progress = window:CreateTexture(nil, "ARTWORK")
  window.progress:SetPoint("LEFT", window.summary, "RIGHT", 12, 0)
  window.progress:SetHeight(5)
  window.progress:SetColorTexture(unpack(COLOR.equipped))
  window.view = CreateFrame("Frame", nil, window)
  window.view:SetPoint("TOPLEFT", 12, -104)
  window.view:SetPoint("BOTTOMRIGHT", -24, 12)
  window.content = CreateFrame("Frame", nil, window.view)
  window.content:SetPoint("TOPLEFT")
  window.content:SetSize(WIDTH - 36, 1)
  window.scroll = Widgets.CreateScroll(window, window.view, window.content, ROW_HEIGHT * 2)
  window.scroll:HookScript("OnValueChanged", function(_, offset) Draw(window, offset) end)
  window.empty = Text(window.view, 13, COLOR.muted, "No items match this view.")
  window.empty:SetPoint("CENTER")
  window.menu = CreateMenu(window)
  window:SetScript("OnHide", function(self)
    self.menu:Hide()
    self:StopMovingOrSizing()
  end)
  return window
end

function Module:OpenJournal(mode)
  if not self.active then Addon:Print("Enable Best in Slot under /fff > Best in Slot first."); return end
  if not self.journal then self.journal = BuildJournal(self) end
  local window = self.journal
  if not window.guide or window.browserGuide ~= self.browseCatalog then
    window.guide = self.browseCatalog or self.trackedCatalog
    window.browserGuide = self.browseCatalog
  end
  window.mode = mode or "recent"
  self:ShowPage(window)
  Render(window, true)
end

function Module:UpdateJournalInstance()
  local current = Instances.CurrentInstance()
  if self.journalInstance == current then return end
  local window, previous = self.journal, self.journalInstance
  self.journalInstance = current
  if window and (current or window.location == previous) then
    window.location = current or ALL_INSTANCES
    if current then window.source = SOURCES[1] end
    if window.mode == "instances" and window:IsShown() then Render(window, true) end
  end
end

function Module:EnableJournal()
  self:RegisterEvent("PLAYER_ENTERING_WORLD", "UpdateJournalInstance")
  self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "UpdateJournalInstance")
  self:UpdateJournalInstance()
end

function Module:DisableJournal()
  self:UnregisterEvent("PLAYER_ENTERING_WORLD")
  self:UnregisterEvent("ZONE_CHANGED_NEW_AREA")
  if self.journal then self.journal:Hide() end
end
