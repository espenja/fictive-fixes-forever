-- Manage saved route visibility, appearance, restoration and permanent deletion.
local _, addonTable = ...
local H = addonTable.Harvest
local M, R = H.module, H.Routes
local WIDTH, HEIGHT, PAGE = 760, 466, 5
local modes = {always = "Always", zone = "In zone", gather = "While gathering", manual = "Manual", off = "Disabled"}
local nextMode = {always = "zone", zone = "gather", gather = "manual", manual = "off", off = "always"}
local palette = {
  {0.38, 1, 0.58, "Mint"}, {0.25, 0.9, 1, "Sky"}, {0.4, 0.56, 1, "Blue"}, {0.8, 0.5, 1, "Violet"},
  {1, 0.43, 0.64, "Rose"}, {1, 0.47, 0.15, "Orange"}, {1, 0.87, 0.25, "Gold"}, {1, 1, 1, "White"},
}

local function Line(parent, x, y, width, font, text)
  local label = H.Label(parent, font or "GameFontHighlightSmall", "TOPLEFT", x, y, text)
  label:SetWidth(width)
  label:SetWordWrap(false)
  label:SetJustifyH("LEFT")
  return label
end

local function Input(parent, x, y, width)
  local box = H.UI.Input(parent, x, y, width, 24, 6)
  box:SetText("")
  return box
end

local function Toggle(on)
  return on and "|cff80eeaaOn|r" or "|cffaaaaaaOff|r"
end

local function Status(w, message)
  w.options:Hide()
  w.status:Show()
  w.status:SetText(message)
end

local function ShowList(w)
  w.editor.box:ClearFocus()
  w.editing, w.deleting = nil, nil
  w.editor:Hide()
  w.confirm:Hide()
  w.list:Show()
end

local function Sample(e)
  e.sample:SetColorTexture(e.color[1], e.color[2], e.color[3], e.opacity)
  e.sample:SetHeight(e.thickness)
  e.opacityLabel:SetText(math.floor(e.opacity * 100 + 0.5) .. "%")
  e.thicknessLabel:SetText(tostring(e.thickness))
end

local function BeginEdit(w, route)
  local e = w.editor
  w.editing = route
  w.list:Hide()
  e.heading:SetText("Edit route   ·   " .. R.ProfessionName(route.profession) .. "   ·   " .. R.ZoneName(route.map))
  e.color, e.opacity, e.thickness = route.color, route.opacity, route.thickness
  e.box:SetText(route.name)
  e.error:SetText("")
  Sample(e)
  e:Show()
  e.box:SetFocus()
  e.box:HighlightText()
end

local function CreateEditor(w)
  local e = CreateFrame("Frame", nil, w)
  e:SetAllPoints()
  H.UI.Section(e, -56, 81)
  H.UI.Section(e, -145, 132)
  H.UI.Section(e, -285, 42)
  e.heading = Line(e, 64, -67, 632, "GameFontNormalLarge")
  H.Label(e, "GameFontNormal", "TOPLEFT", 64, -108, "Name")
  e.box = Input(e, 124, -103, 572)
  H.Label(e, "GameFontNormal", "TOPLEFT", 64, -155, "Line color")
  e.colors = {}
  for i, color in ipairs(palette) do
    local button = H.UI.Button(e, color[4], -64 - (8 - i) * 80, 72, function()
      e.color = color
      Sample(e)
    end, -176)
    local swatch = button:CreateTexture(nil, "ARTWORK")
    swatch:SetSize(64, 6)
    swatch:SetPoint("BOTTOM", 0, -6)
    swatch:SetColorTexture(color[1], color[2], color[3])
    e.colors[i] = button
  end
  H.Label(e, "GameFontNormal", "TOPLEFT", 64, -246, "Opacity")
  H.Label(e, "GameFontNormal", "TOPLEFT", 414, -246, "Thickness")
  e.opacityLabel = H.Label(e, "GameFontHighlight", "TOP", -162, -246)
  e.thicknessLabel = H.Label(e, "GameFontHighlight", "TOP", 202, -246)
  local function Opacity(delta)
    e.opacity = math.min(1, math.max(0.1, e.opacity + delta))
    Sample(e)
  end
  local function Thickness(delta)
    e.thickness = math.min(6, math.max(1, e.thickness + delta))
    Sample(e)
  end
  e.fade = H.UI.Button(e, "-", -580, 32, function() Opacity(-0.1) end, -240)
  e.brighten = H.UI.Button(e, "+", -472, 32, function() Opacity(0.1) end, -240)
  e.thinner = H.UI.Button(e, "-", -216, 32, function() Thickness(-1) end, -240)
  e.thicker = H.UI.Button(e, "+", -108, 32, function() Thickness(1) end, -240)
  e.sample = e:CreateTexture(nil, "ARTWORK")
  e.sample:SetPoint("TOPLEFT", 64, -305)
  e.sample:SetWidth(632)
  e.error = H.Label(e, "GameFontNormal", "TOP", 0, -343)
  local function Save()
    local route = w.editing
    local name = e.box:GetText():gsub("|", ""):match("^%s*(.-)%s*$")
    if name == "" then e.error:SetText("Enter a route name."); return end
    local ok, err = R.Remember(route, "Edit appearance")
    if not ok then e.error:SetText(err); return end
    route.name, route.opacity, route.thickness = name, e.opacity, e.thickness
    R.Touch(route)
    route.color = {e.color[1], e.color[2], e.color[3]}
    ShowList(w)
    R.Changed()
    Status(w, "Saved changes to " .. name)
  end
  local function Cancel() ShowList(w) end
  e.box:SetScript("OnEscapePressed", Cancel)
  e.box:SetScript("OnEnterPressed", Save)
  e.save = H.UI.Button(e, "Save", -388, 95, Save, -382, "primary")
  e.cancel = H.UI.Button(e, "Cancel", -277, 95, Cancel, -382)
  e.filters = H.UI.Button(e, "Edit filters", -500, 110, function()
    local route = w.editing
    R.Close()
    R.CreateWindow(route, e)
  end, -382)
  e.points = H.UI.Button(e, "Edit points", -156, 110, function()
    e.box:ClearFocus()
    R.Preview(w.editing, true)
  end, -382)
  e:Hide()
  return e
end

local function CreateConfirmation(w)
  local c = CreateFrame("Frame", nil, w)
  c:SetAllPoints()
  H.Label(c, "GameFontNormalLarge", "TOP", 0, -135, "Permanently delete this route?")
  c.name = H.Label(c, "GameFontHighlightLarge", "TOP", 0, -173)
  c.name:SetSize(640, 56)
  c.detail = H.Label(c, "GameFontHighlight", "TOP", 0, -238)
  H.Label(c, "GameFontNormal", "TOP", 0, -266, "You cannot undo this. Your session history will stay intact.")
  c.cancel = H.UI.Button(c, "Cancel", -394, 95, function() ShowList(w) end, -310)
  c.delete = H.UI.Button(c, "Delete permanently", -222, 150, function()
    local route = w.deleting
    ShowList(w)
    R.Delete(route)
    Status(w, "Permanently deleted " .. route.name)
  end, -310, "danger")
  c:Hide()
  return c
end

local function CreateRow(w, i)
  local row = CreateFrame("Frame", nil, w.list)
  row:SetSize(WIDTH - 28, 52)
  row:SetPoint("TOP", 0, -102 - (i - 1) * 55)
  local bg = row:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(1, 1, 1, i % 2 == 1 and 0.08 or 0.04)
  row.color = row:CreateTexture(nil, "ARTWORK")
  row.color:SetSize(5, 34)
  row.color:SetPoint("LEFT", 7, 0)
  row.name = Line(row, 21, -7, 164, "GameFontHighlight")
  row.zone = Line(row, 21, -22, 164, "GameFontHighlightSmall")
  row.profession = Line(row, 21, -36, 164, "GameFontHighlightSmall")
  row.points = Line(row, 191, -7, 50)
  row.points:SetJustifyH("CENTER")
  local actions = CreateFrame("Frame", nil, row)
  actions:SetAllPoints()
  row.actions = actions
  row.tools = H.UI.Button(actions, "Tools", -491, 50, function() R.ShowTools(row.route) end, -27)
  local function Flip(key)
    local route = row.route
    route[key] = not route[key]
    R.Changed()
  end
  row.world = H.UI.Button(actions, "", -424, 60, function() Flip("world") end, -14)
  row.mini = H.UI.Button(actions, "", -355, 66, function() Flip("mini") end, -14)
  row.visibility = H.UI.Button(actions, "", -232, 120, function()
    local route = row.route
    route.visibility = nextMode[route.visibility]
    R.Changed()
  end, -14)
  row.manual = H.UI.Button(actions, "", -232, 120, function() Flip("enabled") end, -27)
  row.view = H.UI.Button(actions, "View", -157, 64, function() R.Preview(row.route) end, -2)
  row.edit = H.UI.Button(actions, "Edit", -89, 64, function() BeginEdit(w, row.route) end, -2)
  row.duplicate = H.UI.Button(actions, "Duplicate", -4, 81, function()
    local copy, err = R.Duplicate(row.route)
    if not copy then Status(w, err); return end
    Status(w, "Created a copy: " .. copy.name)
  end, -2)
  row.update = H.UI.Button(actions, "Review update", -89, 132, function()
    local route = row.route
    if route.needsDetour then R.ShowReview({R.BlockReview(route)}); return end
    local draft, err = R.UpdateDraft(route)
    if not draft then Status(w, err); return end
    R.ShowReview({R.ReviewEntry(route, R.Master(route), draft)})
  end, -27)
  row.recorded = Line(actions, 511, -33, 132, "GameFontDisableSmall", "Recorded · no updates")
  row.trash = H.UI.Button(actions, "Trash", -4, 81, function()
    local route = row.route
    R.Trash(route)
    Status(w, "Moved to Trash: " .. route.name)
  end, -27, "danger")
  row.restore = H.UI.Button(row, "Restore", -164, 90, function()
    local route = row.route
    local ok, err = R.Restore(route)
    if not ok then Status(w, err); return end
    Status(w, "Restored: " .. route.name)
  end, -14, "primary")
  row.delete = H.UI.Button(row, "Delete permanently", -4, 150, function()
    local route = row.route
    w.deleting = route
    w.list:Hide()
    w.confirm.name:SetText(route.name)
    w.confirm.detail:SetText(R.ZoneName(route.map) .. "   ·   Route #" .. route.id)
    w.confirm:Show()
  end, -14, "danger")
  return row
end

local function DrawRow(row, route, trashed)
  row.route = route
  row:SetShown(route ~= nil)
  if not route then return end
  row.color:SetColorTexture(unpack(route.color))
  row.name:SetText(route.name)
  local prefix = route.needsDetour and "Blocked · " or route.pendingUpdate and "Update · " or route.parentID and "Linked · " or ""
  row.zone:SetText(R.ZoneName(route.map))
  row.profession:SetText(prefix .. R.ProfessionName(route.profession))
  row.points:SetText(tostring(H.Storage.Count(route, "points")))
  row.actions:SetShown(not trashed)
  row.restore:SetShown(trashed)
  row.delete:SetShown(trashed)
  if trashed then return end
  row.world:SetText(Toggle(route.world))
  row.mini:SetText(Toggle(route.mini))
  row.visibility:SetText(modes[route.visibility])
  local manual = route.visibility == "manual"
  row.visibility:SetPoint("TOPRIGHT", -232, manual and -2 or -14)
  row.manual:SetShown(manual)
  row.manual:SetText(Toggle(route.enabled))
  row.update:SetShown(not route.recorded or route.needsDetour == true)
  row.recorded:SetShown(route.recorded and not route.needsDetour)
end

function R.UpdateCount()
  local w = R.manager
  if not w or not w:IsShown() then return end
  local count = R.VisibleCount()
  if count == w.visible then return end
  w.visible = count
  w.count:SetText(count .. (count == 1 and " route visible" or " routes visible"))
end

function R.RefreshManager()
  local w = R.manager
  if not w or not w:IsShown() then return end
  local theme = H.Theme()
  R.UpdateCount()
  local search, zone = w.search:GetText():lower(), w.zone:GetText():lower()
  local matches, n, trash = w.matches, 0, 0
  for i = #R.items, 1, -1 do
    local route = R.items[i]
    if route.trashed then trash = trash + 1 end
    if (route.trashed or false) == w.trashed and (search == "" or route.name:lower():find(search, 1, true))
        and (zone == "" or R.ZoneName(route.map):lower():find(zone, 1, true)) then
      n = n + 1
      matches[n] = route
    end
  end
  for i = n + 1, #matches do matches[i] = nil end
  w.saved:SetText("Saved (" .. (#R.items - trash) .. ")")
  w.trash:SetText("Trash (" .. trash .. ")")
  w.marker:SetPoint("TOP", w.trashed and w.trash or w.saved, "BOTTOM", 0, 0)
  w.marker:SetColorTexture(unpack(theme.accent))
  w.columns:SetShown(not w.trashed)
  w.pages = math.max(1, math.ceil(n / PAGE))
  w.page = math.min(w.page, w.pages)
  w.pageLabel:SetText(w.page .. " / " .. w.pages)
  for i, row in ipairs(w.rows) do DrawRow(row, matches[(w.page - 1) * PAGE + i], w.trashed) end
  w.empty:SetShown(n == 0)
  w.empty:SetText((search ~= "" or zone ~= "") and "No routes match these filters." or w.trashed and "Trash is empty." or "No saved routes. Click Create route to get started.")
  w.hideAll:SetText(R.db.hidden and "Show routes" or "Hide all routes")
  w.settings:SetText(w.options:IsShown() and "Done" or "Settings")
  w.world:SetText("World map: " .. Toggle(R.db.world))
  w.mini:SetText("Minimap: " .. Toggle(R.db.mini))
  if not w.options:IsShown() then
    local hint = "Click a visibility mode to cycle. While gathering uses Find Herbs or Find Minerals."
    if w.trashed then hint = "Routes in Trash stay off both maps until restored."
    elseif R.db.hidden then hint = "All routes are hidden. Click Show routes to use your map settings."
    elseif not R.db.world or not R.db.mini then hint = "Settings   ·   World map: " .. Toggle(R.db.world) .. "   ·   Minimap: " .. Toggle(R.db.mini) end
    Status(w, hint)
  end
end

local function CreateManager()
  local w = H.UI.Dialog(WIDTH, HEIGHT)
  w.title = H.Label(w, "GameFontNormalLarge", "TOPLEFT", 16, -13, "Farming routes")
  H.UI.Window(w)
  H.UI.Button(w, "x", -9, 24, R.Close, -9)
  local list = CreateFrame("Frame", nil, w)
  list:SetAllPoints()
  H.UI.Section(list, -39, 36)
  H.UI.Section(list, -419, 37)
  w.list, w.trashed, w.page, w.rows, w.matches = list, false, 1, {}, {}
  local function Filter()
    w.page = 1
    R.RefreshManager()
  end
  local function Clear()
    w.search:SetText("")
    w.zone:SetText("")
    w.search:ClearFocus()
    w.zone:ClearFocus()
    Filter()
  end
  w.saved = H.UI.Button(list, "", -498, 90, function() w.trashed = false; Clear() end, -9)
  w.trash = H.UI.Button(list, "", -404, 88, function() w.trashed = true; Clear() end, -9)
  w.import = H.UI.Button(list, "Import", -324, 74, function() R.Share() end, -9)
  w.calibrate = H.UI.Button(list, "Calibrate range", -171, 147, function()
    R.Close()
    R.OpenCalibration()
  end, -9)
  w.marker = list:CreateTexture(nil, "ARTWORK")
  w.marker:SetSize(84, 2)
  w.create = H.UI.Button(list, "+ Create route", -43, 122, function()
    R.Close()
    R.CreateWindow()
  end, -9, "primary")
  H.Label(list, "GameFontNormal", "TOPLEFT", 17, -51, "Name")
  H.Label(list, "GameFontNormal", "TOPLEFT", 354, -51, "Zone")
  w.search, w.zone = Input(list, 68, -45, 264), Input(list, 397, -45, 238)
  for _, box in ipairs({w.search, w.zone}) do
    box:SetScript("OnTextChanged", function(_, user) if user then Filter() end end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnEscapePressed", box.ClearFocus)
  end
  w.clear = H.UI.Button(list, "Clear filters", -14, 101, Clear, -45)
  H.Label(list, "GameFontNormalSmall", "TOPLEFT", 35, -83, "ROUTE")
  -- Row controls are right-anchored inside a 14-pixel inset on each side.
  local function Heading(parent, right, width, text)
    local label = Line(parent, WIDTH - 14 + right - width, -83, width, "GameFontNormalSmall", text)
    label:SetJustifyH("CENTER")
  end
  Heading(list, -491, 50, "POINTS")
  w.columns = CreateFrame("Frame", nil, list)
  w.columns:SetAllPoints()
  Heading(w.columns, -424, 60, "WORLD")
  Heading(w.columns, -355, 66, "MINIMAP")
  Heading(w.columns, -232, 120, "VISIBILITY")
  Heading(list, -4, 217, "ACTIONS")
  for i = 1, PAGE do w.rows[i] = CreateRow(w, i) end
  w.empty = H.Label(list, "GameFontHighlight", "CENTER", 0, 0)
  w.status = Line(list, 18, -393, WIDTH - 36)
  w.options = CreateFrame("Frame", nil, list)
  w.options:SetSize(WIDTH - 28, 28)
  w.options:SetPoint("TOP", 0, -386)
  H.UI.Section(w.options, 3, 29)
  H.Label(w.options, "GameFontNormal", "TOPLEFT", 4, -7, "Allow routes on these maps")
  local function Flip(key)
    R.db[key] = not R.db[key]
    R.Changed()
  end
  w.world = H.UI.Button(w.options, "", -165, 144, function() Flip("world") end, 0)
  w.mini = H.UI.Button(w.options, "", -8, 144, function() Flip("mini") end, 0)
  w.options:Hide()
  w.count = H.Label(list, "GameFontHighlight", "TOPLEFT", 18, -433)
  local function Page(delta)
    if not list:IsShown() then return end
    w.page = math.min(w.pages, math.max(1, w.page + delta))
    R.RefreshManager()
  end
  w:EnableMouseWheel(true)
  w:SetScript("OnMouseWheel", function(_, delta) Page(-delta) end)
  w.previous = H.UI.Button(list, "Previous", -435, 83, function() Page(-1) end, -426)
  w.pageLabel = H.Label(list, "GameFontHighlight", "TOP", -10, -432)
  w.next = H.UI.Button(list, "Next", -275, 70, function() Page(1) end, -426)
  w.hideAll = H.UI.Button(list, "", -105, 125, function() Flip("hidden") end, -426)
  w.settings = H.UI.Button(list, "Settings", -14, 84, function()
    w.options:SetShown(not w.options:IsShown())
    w.status:SetShown(not w.options:IsShown())
    R.RefreshManager()
  end, -426)
  w.editor = CreateEditor(w)
  w.confirm = CreateConfirmation(w)
  return w
end

-- Use the roomiest side of the tracker. On a small screen, scale down to fit.
local function Place(w)
  local width, height = UIParent:GetWidth(), UIParent:GetHeight()
  local x, y = width / 2, height / 2
  local scale = math.min(1, width / WIDTH, height / HEIGHT)
  local panel = M.panel
  if panel:IsShown() then
    local px, py = panel:GetCenter()
    local horizontal = math.max(px, width - px) - panel:GetWidth() / 2 - 10
    local vertical = math.max(py, height - py) - panel:GetHeight() / 2 - 10
    if horizontal / WIDTH >= vertical / HEIGHT then
      scale = math.min(scale, horizontal / WIDTH)
      local margin = math.min(x, horizontal - WIDTH * scale / 2)
      x = px < x and width - margin or margin
    else
      scale = math.min(scale, vertical / HEIGHT)
      local margin = math.min(y, vertical - HEIGHT * scale / 2)
      y = py < y and height - margin or margin
    end
  end
  w:SetScale(scale)
  w:ClearAllPoints()
  w:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

function R.Open()
  R.CloseCalibration()
  R.ClosePreview()
  R.CloseBuilder()
  if M.journal then M.journal:Hide() end
  if M.playback then M.playback:Hide() end
  if R.manager and R.manager:IsShown() then R.Close() end
  if not R.manager then R.manager = CreateManager() end
  local w = R.manager
  Place(w)
  w:Show()
  R.RefreshManager()
end

function R.Close()
  local w = R.manager
  if not w then return end
  w:Hide()
  ShowList(w)
  w.search:ClearFocus()
  w.zone:ClearFocus()
  w.search:SetText("")
  w.zone:SetText("")
  w.trashed, w.page = false, 1
  w.options:Hide()
end
