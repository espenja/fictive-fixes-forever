-- Share themed surfaces and controls across Harvest dialogs, not the main tracker.
local _, addonTable = ...
local H = addonTable.Harvest
local UI = {}
H.UI = UI

-- Secondary windows are created once and reused across themes and profiles.
local surfaces = {}
local danger = {1, 0.42, 0.35}
local function Paint(surface, theme)
  if surface.preview then
    theme = H.Theme(surface.preview)
    surface.crest:SetDesaturated(theme.greyscale or false)
    surface.swatch:SetColorTexture(unpack(theme.accent))
  end
  local base, accent = theme.base, theme.accent
  local shade = surface.shade
  local strength = shade == "window" and 0.72 or shade == "primary" and 0.85 or 0.38
  if shade == "danger" and not theme.greyscale then accent, strength = danger, 0.68 end
  surface.edge:SetColorTexture(accent[1], accent[2], accent[3], strength)
  local amount = shade == "primary" and 0.31 or shade == "danger" and 0.17 or shade == "button" and 0.105 or 0
  surface.fill:SetColorTexture(base[1] + (accent[1] - base[1]) * amount,
    base[2] + (accent[2] - base[2]) * amount, base[3] + (accent[3] - base[3]) * amount, 1)
  if surface.title then surface.title:SetTextColor(unpack(theme.accent)) end
end

function UI.Refresh()
  local theme = H.Theme()
  for _, surface in ipairs(surfaces) do Paint(surface, theme) end
  UI.RefreshRecap()
end

local function Surface(owner, shade, title, preview)
  local window = shade == "window"
  if window then
    local shadow = owner:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetPoint("TOPLEFT", -3, 3)
    shadow:SetPoint("BOTTOMRIGHT", 3, -3)
    shadow:SetColorTexture(0, 0, 0, 0.68)
  end
  local edge = owner:CreateTexture(nil, "BACKGROUND", nil, -7)
  edge:SetAllPoints()
  local fill = owner:CreateTexture(nil, "BACKGROUND", nil, -6)
  local inset = window and 2 or 1
  fill:SetPoint("TOPLEFT", inset, -inset)
  fill:SetPoint("BOTTOMRIGHT", -inset, inset)
  local surface = {edge = edge, fill = fill, shade = shade, title = title}
  if preview then
    surface.preview = preview
    surface.crest = H.PreviewCrest(owner, preview)
    surface.swatch = owner:CreateTexture(nil, "BACKGROUND", nil, -4)
    surface.swatch:SetSize(4, 18)
    surface.swatch:SetPoint("RIGHT", -4, 0)
  end
  surfaces[#surfaces + 1] = surface
  Paint(surface, H.Theme())
end

function UI.Line(parent, point, x, y, width, font, text)
  local label = H.Label(parent, font or "GameFontHighlight", point, x, y, text)
  label:SetWidth(width)
  label:SetWordWrap(false)
  label:SetJustifyH(point == "TOPRIGHT" and "RIGHT" or "LEFT")
  return label
end

function UI.Window(frame)
  Surface(frame, "window", frame.title)
end

-- Raise the whole dialog, not just its background. Map markers, resize handles
-- and nested controls occupy several levels above their window. Reuse levels
-- when reopening a dialog so repeated visits never push the stack higher.
local dialogs = {}

-- WoW hides every visible UISpecialFrames entry on one Escape. Register a
-- single frame so a child dialog can close without closing the one below it.
local escape
local function TopDialog()
  for i = #dialogs, 1, -1 do
    if dialogs[i]:IsShown() then return dialogs[i] end
  end
end

local function SyncEscape()
  escape:SetShown(TopDialog() ~= nil)
end

local function CloseTop(self)
  if self:IsShown() then return end -- UIParent was hidden, not Escape.
  local top = TopDialog()
  if not top then return end
  if top.onEscape then top.onEscape(top) else top:Hide() end
  SyncEscape()
end

local function BringForward(frame)
  escape:Show()
  local last = #dialogs
  if dialogs[last] == frame then return end
  for i = frame.harvestSlot, last - 1 do
    local above = dialogs[i + 1]
    dialogs[i], above.harvestSlot = above, i
    above:SetFrameLevel(i * 16)
  end
  dialogs[last], frame.harvestSlot = frame, last
  frame:SetFrameLevel(last * 16)
end

function UI.StackWindow(frame)
  if not escape then
    local name = "FictiveFixesForeverHarvestEscapeFrame"
    escape = CreateFrame("Frame", name, UIParent)
    escape:SetScript("OnHide", CloseTop)
    table.insert(UISpecialFrames, name)
  end
  frame.harvestSlot = #dialogs + 1
  dialogs[frame.harvestSlot] = frame
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetFrameLevel(frame.harvestSlot * 16)
  frame:SetScript("OnShow", BringForward)
  frame:HookScript("OnHide", SyncEscape)
  SyncEscape()
  frame:SetScript("OnDragStart", function(self)
    BringForward(self)
    self:StartMoving()
  end)
end

function UI.Dialog(width, height)
  local frame = CreateFrame("Frame", nil, UIParent)
  frame:SetSize(width, height)
  UI.StackWindow(frame)
  frame:SetPoint("CENTER")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  return frame
end

function UI.Input(parent, x, y, width, height, inset)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetPoint("TOPLEFT", x, y)
  box:SetSize(width, height or 23)
  box:SetFont(STANDARD_TEXT_FONT, 12, "")
  box:SetTextInsets(inset or 5, inset or 5, 0, 0)
  box:SetAutoFocus(false)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  box:SetScript("OnEnterPressed", box.ClearFocus)
  Surface(box, "input")
  return box
end

function UI.Highlight(button)
  local hover = button:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(1, 1, 1, 0.14)
end

function UI.Button(parent, text, x, width, click, y, style, preview)
  local button = H.Action(parent, text, x, width, click, y)
  Surface(button, style or "button", nil, preview)
  UI.Highlight(button)
  return button
end

function UI.Section(parent, y, height, title)
  local block = parent:CreateTexture(nil, "BACKGROUND")
  block:SetPoint("TOPLEFT", 9, y)
  block:SetPoint("TOPRIGHT", -9, y)
  block:SetHeight(height)
  block:SetColorTexture(1, 1, 1, 0.055)
  if title then return H.Label(parent, "GameFontNormalSmall", "TOPLEFT", 18, y - 8, title) end
end

-- AceConfig owns the settings widgets. Decorate only this module's category.
function H.module:OnInitialize()
  Surface(self.settingsPanel, "window")
  -- Recover a pending CVar restore if the last logout happened in combat.
  if not addonTable.databaseProblem then H.Insights.Background(false) end
end
