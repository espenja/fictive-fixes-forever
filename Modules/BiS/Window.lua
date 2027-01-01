-- Manage the guide window, embedded pages, guide selection and search controls.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local packs, GetCatalog = BiS.Catalog.packs, BiS.Catalog.GetCatalog
local GetPhaseCatalog = BiS.Catalog.GetPhaseCatalog
local Widgets = BiS.Widgets
local COLOR = Widgets.COLOR
local Paint, Panel, Text, Action = Widgets.Paint, Widgets.Panel, Widgets.Text, Widgets.Action
local CreateSurface, SizeSurface = Widgets.CreateSurface, Widgets.SizeSurface
local CreateScroll, UpdateScroll = Widgets.CreateScroll, Widgets.UpdateScroll
local CreateSelectionButton, SetSelected = Widgets.CreateSelectionButton, Widgets.SetSelected

local ESCAPE_FRAME = "FictiveFixesForeverBiSEscapeFrame"
local WINDOW_WIDTH, WINDOW_HEIGHT = 920, 600
local MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT = 900, 500
local CONTENT_SCALE_MIN, CONTENT_SCALE_MAX, CONTENT_SCALE_STEP = 80, 120, 5

table.insert(UISpecialFrames, ESCAPE_FRAME)

local function FitPage(module)
  local page = module.activePage
  if not page then return end
  local surface = module.surface
  local top = 101
  if page == module.journal then
    page:SetHeight(surface:GetHeight() - top - 16)
  end
  local scale = math.min(1, (surface:GetWidth() - 16) / page:GetWidth(),
    (surface:GetHeight() - top - 16) / page:GetHeight())
  page:SetScale(scale)
  page:ClearAllPoints()
  page:SetPoint("CENTER", surface, "CENTER", 0, -top / (2 * scale))
end

function Module:ClosePage()
  if self.activePage then self.activePage:Hide() end
end

function Module:ShowPage(page)
  local embedded = self.window and self.window:IsShown()
  if self.activePage ~= page then self:ClosePage() end
  if not page.pageInitialized then
    page.pageInitialized = true
    page:HookScript("OnHide", function()
      if self.activePage ~= page then return end
      self.activePage = nil
      if page.embedded then
        self.itemBody:Show()
        self.nav:Show()
        self.footer:Show()
      end
    end)
  end
  self.activePage = page
  if embedded then
    self:HideItemTooltip()
    self.searchBox:ClearFocus()
    self.url:ClearFocus()
    if self.guideMenu then self.guideMenu:Hide() end
    if self.exportPopup then self.exportPopup:Hide() end
    if self.details and not self.details.pinned then self.details:Hide() end
    self.itemBody:Hide()
    self.nav:Hide()
    self.footer:Hide()
    if not page.embedded then page:SetParent(self.surface) end
    page:SetFrameLevel(self.surface:GetFrameLevel() + 2)
    page:SetMovable(false)
    FitPage(self)
  else
    if page.embedded then
      page:SetParent(UIParent)
      page:ClearAllPoints()
      page:SetPoint("CENTER")
    end
    if page == self.journal then page:SetHeight(468) end
    page:SetMovable(true)
    page:SetScale(math.min(1, (UIParent:GetWidth() - 24) / page:GetWidth(), (UIParent:GetHeight() - 24) / page:GetHeight()))
  end
  page.embedded = embedded
  page:Show()
  page:Raise()
end

local function LayoutWindowContents(module)
  SizeSurface(module.surface, module.window, module.contentScale)
  module:LayoutItemList()
  FitPage(module)
  module:RefreshJournal()
end

local function ApplyContentScale(module, percent)
  module:HideItemTooltip()
  module.contentScale = percent
  Addon.db.char.bisContentScale = percent
  LayoutWindowContents(module)
  module:ScaleDetails(percent)
end

local function CreateScaleControls(module, footer)
  local increase = Action(footer, "+", 20, 17, 12)
  increase:SetPoint("TOPRIGHT", -19, -3)
  local reset, label = Action(footer, nil, 44, 17, 10)
  reset:SetPoint("RIGHT", increase, "LEFT", -3, 0)
  local decrease = Action(footer, "−", 20, 17, 12)
  decrease:SetPoint("RIGHT", reset, "LEFT", -3, 0)
  Text(footer, 10, COLOR.muted, "Content scale"):SetPoint("RIGHT", decrease, "LEFT", -7, 0)

  local function Refresh()
    local percent = module.contentScale
    label:SetText(percent .. "%")
    decrease:SetEnabled(percent > CONTENT_SCALE_MIN)
    decrease:SetAlpha(percent > CONTENT_SCALE_MIN and 1 or 0.45)
    increase:SetEnabled(percent < CONTENT_SCALE_MAX)
    increase:SetAlpha(percent < CONTENT_SCALE_MAX and 1 or 0.45)
  end
  local function Change(percent)
    if percent == module.contentScale then return end
    ApplyContentScale(module, percent)
    Refresh()
  end
  decrease:SetScript("OnClick", function() Change(module.contentScale - CONTENT_SCALE_STEP) end)
  reset:SetScript("OnClick", function() Change(100) end)
  increase:SetScript("OnClick", function() Change(module.contentScale + CONTENT_SCALE_STEP) end)
  Refresh()
end

local function UpdateCatalogView(module)
  module:ClosePage()
  local catalog = module.browseCatalog
  local data, wowtbc = catalog.wowhead, catalog.wowtbc
  if module.exportPopup then module.exportPopup:Hide() end
  module.renderedCatalog = catalog
  module.selected, module.guideView = nil, catalog.phase and "wowhead" or "all"
  module.wowheadSet = data and data.sets and #data.slots == 0 and 1 or nil
  module.title:SetText(catalog.name .. (catalog.phase and (" · " .. catalog.phase) or "") .. " BiS")
  local credits = {"WoW Forever"}
  if data then
    credits[#credits + 1] = data.author and ("Wowhead / " .. data.author) or "Wowhead"
    if data.patch then credits[#credits + 1] = "Patch " .. data.patch end
    if data.ranksUpdated then
      credits[#credits + 1] = "Sets " .. data.updated .. " / Ranks " .. data.ranksUpdated
    elseif data.updated then
      credits[#credits + 1] = "Updated " .. data.updated
    end
  else
    credits[#credits + 1] = "WoWTBC.gg"
  end
  module.credits:SetText(table.concat(credits, "  ·  "))
  module.tracking:SetText(module.trackedCatalog and ("Tracking: " .. module.trackedCatalog.name) or "No guide tracked for this class")
  local hasPhase = catalog.pack.phase1 ~= nil
  module.phaseButton:SetShown(hasPhase)
  module.phaseLabel:SetText(catalog.phase and "Pre-raid" or "Phase 1")
  local variant = catalog.phase and catalog.preRaid.phaseCatalog.alternate
  module.variantButton:SetShown(not not variant)
  if variant then module.variantLabel:SetText((catalog.alternate or catalog.preRaid.phaseCatalog).phase) end
  module.tracking:ClearAllPoints()
  module.tracking:SetPoint("TOPRIGHT", variant and module.variantButton or hasPhase and module.phaseButton or module.exportButton, "TOPLEFT", -10, -4)
  module.wowheadLink:SetShown(data ~= nil)
  module.wowtbcLink:SetShown(wowtbc ~= nil)
  module.wowheadLink:ClearAllPoints()
  module.wowheadLink:SetPoint("RIGHT", wowtbc and module.wowtbcLink or module.guidePicker, "LEFT", -6, 0)
  local firstAction = data and module.wowheadLink or wowtbc and module.wowtbcLink or module.guidePicker
  module.title:ClearAllPoints()
  module.title:SetPoint("TOPLEFT", 20, -9)
  module.title:SetPoint("TOPRIGHT", firstAction, "TOPLEFT", -10, -1)
  module.url:SetText((data or wowtbc).guide)

  module:UpdateItemList()
end

local function SelectGuide(module, key)
  local catalog = GetCatalog(key)
  if catalog.pack == module.browseCatalog.pack then return end
  module.browseCatalog = catalog
  module:TrackGuide(key, catalog)
  if module.details then module.details:Hide() end
  UpdateCatalogView(module)
  module:ShowSlot(1)
end

local function TogglePhase(module, switchVariant)
  local current = module.browseCatalog
  local catalog
  if switchVariant then catalog = current.alternate or current.preRaid.phaseCatalog
  else catalog = current.preRaid or GetPhaseCatalog(current) end
  local slot = current.slots[module.selected or 1].label
  local selected = 1
  for index, candidate in ipairs(catalog.slots) do
    if candidate.label == slot then
      selected = index
      break
    end
  end
  module.browseCatalog = catalog
  if module.details then module.details:Hide() end
  if module.searchQuery then
    module:SetSearchText("")
    module.searchBox:ClearFocus()
  end
  UpdateCatalogView(module)
  module:ShowSlot(selected)
end

local function CreateGuideMenu(module, owner)
  local menu = Widgets.CreateMenu(owner, module.window)
  menu.owner = owner
  menu:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -4)

  local view = CreateFrame("Frame", nil, menu)
  view:SetPoint("TOPLEFT", 6, -6)
  local content = CreateFrame("Frame", nil, view)
  content:SetPoint("TOPLEFT")
  local class, y = nil, 0
  for _, key in ipairs(packs) do
    local pack = addonTable.BiSGuides[key]
    if class ~= pack.class then
      if class then y = y + 4 end
      class = pack.class
      Text(content, 10, COLOR.accent, pack.className):SetPoint("TOPLEFT", 10, -y - 5)
      y = y + 20
    end
    local button = CreateSelectionButton(content, function()
      menu:Hide()
      SelectGuide(module, key)
    end)
    button:SetPoint("TOPLEFT", 0, -y)
    button:SetPoint("TOPRIGHT", 0, -y)
    button:SetHeight(22)
    button.label:SetText(pack.spec)
    menu.buttons[key] = button
    y = y + 22
  end

  local width, height = 172, math.min(y, 340)
  local scrolling = y > height
  local right = scrolling and 18 or 6
  menu:SetSize(width, height + 12)
  view:SetPoint("BOTTOMRIGHT", -right, 6)
  content:SetSize(width - 6 - right, y)
  if scrolling then UpdateScroll(CreateScroll(menu, view, content, 66), y - height) end

  return menu
end

local function ToggleGuideMenu(module, owner)
  local menu = module.guideMenu
  if not menu then
    menu = CreateGuideMenu(module, owner)
    module.guideMenu = menu
  elseif menu:IsShown() then
    menu:Hide()
    return
  end
  local current = module.browseCatalog.pack
  for key, button in pairs(menu.buttons) do
    SetSelected(button, addonTable.BiSGuides[key] == current)
  end
  menu:Show()
end

local function FitWindow(window)
  local width, height = UIParent:GetSize()
  width, height = width - 24, height - 24
  local scale = math.min(1, width / WINDOW_WIDTH, height / WINDOW_HEIGHT)
  local maxWidth, maxHeight = width / scale, height / scale
  local size = Addon.db.char.bisWindowSize
  window:SetScale(scale)
  window:SetResizeBounds(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT, maxWidth, maxHeight)
  window:SetSize(math.min(size and size.width or WINDOW_WIDTH, maxWidth),
    math.min(size and size.height or WINDOW_HEIGHT, maxHeight))
end

local function CreateResizeHandle(module, window)
  local handle = CreateFrame("Frame", nil, window)
  handle:SetPoint("BOTTOMRIGHT", -2, 2)
  handle:SetSize(13, 13)
  handle:SetFrameLevel(window:GetFrameLevel() + 6)
  handle:EnableMouse(true)
  local grip = handle:CreateTexture(nil, "ARTWORK")
  grip:SetAllPoints()
  grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  handle:SetScript("OnEnter", function() grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight") end)
  handle:SetScript("OnLeave", function() grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up") end)

  local width, height
  handle:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    module:HideItemTooltip()
    width, height = window:GetSize()
    window:StartSizing("BOTTOMRIGHT")
  end)
  local function StopResize()
    if not width then return end
    window:StopMovingOrSizing()
    local newWidth, newHeight = window:GetSize()
    if newWidth ~= width or newHeight ~= height then
      Addon.db.char.bisWindowSize = {width = newWidth, height = newHeight}
      if window:IsShown() then module:PlaceDockedDetails() end
    end
    width, height = nil, nil
  end
  handle:SetScript("OnMouseUp", function(_, button)
    if button == "LeftButton" then StopResize() end
  end)
  return StopResize
end

local function CreateExportPopup(module)
  local popup = CreateFrame("Frame", nil, module.surface)
  popup:Hide()
  popup:SetPoint("CENTER")
  popup:SetSize(448, 108)
  popup:SetFrameLevel(module.window:GetFrameLevel() + 20)
  popup:EnableMouse(true)
  Panel(popup, COLOR.panel)

  popup.title = Text(popup, 16, COLOR.title)
  popup.title:SetPoint("TOPLEFT", 14, -12)
  Action(popup, "Close", 52, 22, 11, function() popup:Hide() end):SetPoint("TOPRIGHT", -12, -9)
  Text(popup, 11, COLOR.muted, "Ctrl+C to copy. Paste beside Add IDs in Baganator."):SetPoint("TOPLEFT", 14, -39)

  local box = CreateFrame("EditBox", nil, popup)
  box:SetPoint("TOPLEFT", 14, -62)
  box:SetPoint("TOPRIGHT", -14, -62)
  box:SetHeight(28)
  Panel(box, COLOR.canvas)
  box:SetFont(STANDARD_TEXT_FONT, 11, "")
  box:SetTextColor(unpack(COLOR.text))
  box:SetTextInsets(9, 9, 0, 0)
  box:SetAutoFocus(false)
  box:SetMaxLetters(0)
  box:SetScript("OnEscapePressed", function() popup:Hide() end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(popup.ids)
      self:HighlightText()
    end
  end)
  popup:SetScript("OnHide", function() box:ClearFocus() end)
  popup.box = box
  return popup
end

local function ShowItemExport(module)
  module:ClosePage()
  if module.guideMenu then module.guideMenu:Hide() end
  module:HideItemTooltip()
  local popup = module.exportPopup
  if not popup then
    popup = CreateExportPopup(module)
    module.exportPopup = popup
  end
  local catalog = module.browseCatalog
  local ids = {}
  for id in pairs(catalog.items) do ids[#ids + 1] = id end
  table.sort(ids)
  popup.ids = table.concat(ids, ",")
  local title = catalog.phase and (catalog.name .. " · " .. catalog.phase) or catalog.name
  popup.title:SetText(title .. " · " .. #ids .. " item IDs")
  popup.box:SetText(popup.ids)
  popup:Show()
  popup.box:SetFocus()
  popup.box:HighlightText()
end

local function UpdateSearchQuery(module, text)
  local query = text:match("^%s*(.-)%s*$")
  if query == "" then query = nil end
  if query == module.searchQuery then return false end
  module.searchQuery = query
  return true
end

function Module:SetSearchText(text)
  -- Slash commands already supply the query; don't wait for an edit box event.
  UpdateSearchQuery(self, text)
  self.searchBox:SetText(text)
end

local function CreateSearchBox(module, toolbar)
  local area = CreateFrame("Frame", nil, toolbar)
  area:SetSize(260, 24)
  area:SetPoint("LEFT", 15, 0)
  local box = CreateFrame("EditBox", nil, area)
  box:SetPoint("TOPLEFT")
  box:SetPoint("BOTTOMRIGHT", -46, 0)
  Panel(box, COLOR.canvas)
  box:SetFont(STANDARD_TEXT_FONT, 12, "")
  box:SetTextColor(unpack(COLOR.text))
  box:SetTextInsets(8, 8, 0, 0)
  box:SetAutoFocus(false)
  box:SetMaxLetters(0)

  local placeholder = Text(box, 12, COLOR.muted, "Item, boss, instance, ID or link")
  placeholder:SetPoint("LEFT", 8, 0)
  local function Clear()
    box:ClearFocus()
    if box:GetText() == "" then return end
    module:SetSearchText("")
    module:ShowSlot(module.selected or 1)
  end
  local clear = Action(area, "Clear", 42, 24, 11, Clear)
  clear:SetPoint("RIGHT")
  clear:Hide()
  box:SetScript("OnEditFocusGained", function() module:ClosePage() end)
  box:SetScript("OnEscapePressed", Clear)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnTextChanged", function(self, userInput)
    local text = self:GetText()
    placeholder:SetShown(text == "")
    clear:SetShown(text ~= "")
    if userInput and UpdateSearchQuery(module, text) then module:ShowSlot(module.selected or 1) end
  end)
  module.searchBox = box
end

local function CreateToolbar(module, header)
  local bar = CreateFrame("Frame", nil, module.surface)
  bar:SetPoint("TOPLEFT", header, "BOTTOMLEFT")
  bar:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT")
  bar:SetHeight(38)
  Paint(bar, COLOR.card)
  CreateSearchBox(module, bar)
  local previous
  local function Add(label, width, click)
    local button = Action(bar, label, width, 24, 11, click)
    if previous then button:SetPoint("RIGHT", previous, "LEFT", -5, 0)
    else button:SetPoint("RIGHT", -14, 0) end
    previous = button
  end
  Add("Settings", 59, function() Settings.OpenToCategory(module.settingsCategoryID) end)
  Add("Progress", 60, function() module:OpenJournal("progress") end)
  Add("Wishlist", 58, function() module:OpenJournal("wishlist") end)
  Add("Instances", 68, function() module:OpenJournal("instances") end)
  Add("Recent loot", 76, function() module:OpenJournal("recent") end)
  Add("Quick find", 70, function() module:OpenQuickSearch() end)
end

local function BuildWindow(module)
  local window = CreateFrame("Frame", ESCAPE_FRAME, UIParent)
  window:Hide()
  window:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetMovable(true)
  window:SetResizable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  Panel(window, COLOR.canvas)
  module.contentScale = Addon.db.char.bisContentScale or 100
  local surface = CreateSurface(window, module.contentScale)
  module.surface = surface

  local header = CreateFrame("Frame", nil, surface)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(61)
  Paint(header, COLOR.panel)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function() window:StartMoving() end)
  header:SetScript("OnDragStop", function()
    window:StopMovingOrSizing()
    module:PlaceDockedDetails()
  end)
  module.title = Text(header, 19, COLOR.title)
  module.title:SetMaxLines(1)
  module.credits = Text(header, 11, COLOR.muted)
  module.credits:SetPoint("TOPLEFT", 21, -39)
  module.credits:SetMaxLines(1)
  module.tracking = Text(header, 10, COLOR.muted)
  local export = Action(header, "Export IDs", 76, 22, 11, function() ShowItemExport(module) end)
  export:SetPoint("TOPRIGHT", -16, -35)
  module.exportButton = export
  module.phaseButton, module.phaseLabel = Action(header, "Phase 1", 72, 22, 11, function() TogglePhase(module) end)
  module.phaseButton:SetPoint("TOPRIGHT", export, "TOPLEFT", -6, 0)
  module.variantButton, module.variantLabel = Action(header, "", 108, 22, 11, function() TogglePhase(module, true) end)
  module.variantButton:SetPoint("RIGHT", module.phaseButton, "LEFT", -6, 0)
  module.credits:SetPoint("TOPRIGHT", module.tracking, "TOPLEFT", -12, 0)
  local close = Action(header, "×", 28, 28, 17, function() window:Hide() end)
  close:SetPoint("TOPRIGHT", -16, -6)
  local choose, chooseLabel = Action(header, "Class / Spec", 98, 24, 11, function(owner) ToggleGuideMenu(module, owner) end)
  choose:SetPoint("RIGHT", close, "LEFT", -8, 0)
  chooseLabel:SetPoint("CENTER", -6, 0)
  Text(choose, 10, COLOR.muted, "▾"):SetPoint("RIGHT", -8, 0)
  module.guidePicker = choose
  module.wowheadLink = Action(header, "Wowhead link", 86, 24, 11, function()
    module:ClosePage()
    module.url:SetText(module.browseCatalog.wowhead.guide)
  end)
  module.wowtbcLink = Action(header, "WoWTBC.gg link", 98, 24, 11, function()
    module:ClosePage()
    module.url:SetText(module.browseCatalog.wowtbc.guide)
  end)
  module.wowtbcLink:SetPoint("RIGHT", choose, "LEFT", -6, 0)

  local footer = CreateFrame("Frame", nil, surface)
  module.footer = footer
  footer:SetPoint("BOTTOMLEFT", 1, 1)
  footer:SetPoint("BOTTOMRIGHT", -1, 1)
  footer:SetHeight(58)
  Paint(footer, COLOR.panel)
  Text(footer, 10, COLOR.accent, "ITEM / GUIDE URL"):SetPoint("TOPLEFT", 19, -7)
  CreateToolbar(module, header)
  CreateScaleControls(module, footer)
  local url = CreateFrame("EditBox", nil, footer)
  url:SetPoint("TOPLEFT", 19, -23)
  url:SetPoint("TOPRIGHT", -19, -23)
  url:SetHeight(25)
  Panel(url, COLOR.canvas)
  url:SetFont(STANDARD_TEXT_FONT, 11, "")
  url:SetTextColor(unpack(COLOR.text))
  url:SetTextInsets(9, 9, 0, 0)
  url:SetAutoFocus(false)
  url:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  url:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  url:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local stopResize = CreateResizeHandle(module, window)
  window:SetScript("OnHide", function()
    module:ClosePage()
    stopResize()
    if module.guideMenu then module.guideMenu:Hide() end
    if module.exportPopup then module.exportPopup:Hide() end
    module:HideItemTooltip()
    if module.details and not module.details.pinned then module.details:Hide() end
    url:ClearFocus()
    module.searchBox:ClearFocus()
    module:SetSearchText("")
  end)

  module.window, module.url = window, url
  module:BuildItemList()
  window:SetScript("OnSizeChanged", function()
    if window:IsShown() then LayoutWindowContents(module) end
  end)
end

local function OpenWindow(module, query)
  if not module:IsAvailable() then
    Addon:Print("Best in Slot is available only on WoW Forever.")
    return
  end
  if not module.active then
    Addon:Print("Enable Best in Slot under /fff > Best in Slot first.")
    return
  end
  module:ClosePage()
  if not module.window then BuildWindow(module) end
  if module.window:IsShown() then
    if not query then return end
  else
    FitWindow(module.window)
    SizeSurface(module.surface, module.window, module.contentScale)
    if module.renderedCatalog ~= module.browseCatalog then
      UpdateCatalogView(module)
    else
      module:LayoutSlotList()
    end
    module.window:Show()
    module:PlaceDockedDetails()
  end
  if query then module:SetSearchText(query) end
  module:ShowSlot(module.selected or 1)
end

function Module:Open()
  OpenWindow(self)
end

function Module:OpenSearch(query)
  OpenWindow(self, query)
end

function Module:InspectEntry(entry)
  if not self.active then return end
  self:OpenSearch(tostring(entry.item[1]))
  local card = self.rows[entry.item[1]]
  while card and card.entry ~= entry do card = card.nextMatch end
  if card then
    self:SelectCard(card)
  else
    -- Phase and repeated picks may be collapsed in the cross-guide search.
    self:SelectCard({entry = entry, item = entry.item, suffix = entry.suffix})
  end
end
