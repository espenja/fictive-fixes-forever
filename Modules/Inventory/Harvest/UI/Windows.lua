-- Share themed surfaces and controls across Harvest dialogs, not the main tracker.
local _, addonTable = ...
local H = addonTable.Harvest
local UI = {}
H.UI = UI

-- Secondary windows are created once and reused across themes and profiles.
local surfaces = {}
local danger = {1, 0.42, 0.35}
local function Paint(surface, theme)
  local base, accent = theme.base, theme.accent
  local shade = surface.shade
  local strength = shade == "window" and 0.72 or shade == "primary" and 0.85 or 0.38
  if shade == "danger" then accent, strength = danger, 0.68 end
  surface.edge:SetColorTexture(accent[1], accent[2], accent[3], strength)
  local amount = shade == "primary" and 0.31 or shade == "danger" and 0.17 or shade == "button" and 0.105 or 0
  surface.fill:SetColorTexture(base[1] + (accent[1] - base[1]) * amount,
    base[2] + (accent[2] - base[2]) * amount, base[3] + (accent[3] - base[3]) * amount, 1)
  if surface.title then surface.title:SetTextColor(unpack(theme.accent)) end
end

function UI.Refresh()
  local theme = H.themes[H.settings().theme]
  for _, surface in ipairs(surfaces) do Paint(surface, theme) end
end

local function Surface(owner, shade, title)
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
  surfaces[#surfaces + 1] = surface
  Paint(surface, H.themes[H.settings().theme])
end

function UI.Window(frame)
  Surface(frame, "window", frame.title)
end

-- A higher strata keeps playback and previews above the journal's child buttons.
function UI.Dialog(width, height, strata)
  local frame = CreateFrame("Frame", nil, UIParent)
  frame:SetSize(width, height)
  frame:SetFrameStrata(strata or "FULLSCREEN_DIALOG")
  frame:SetPoint("CENTER")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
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

function UI.Button(parent, text, x, width, click, y, style)
  local button = H.Action(parent, text, x, width, click, y)
  Surface(button, style or "button")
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
  H.Insights.Background(false)
end
