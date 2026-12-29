-- Shared controls for the Herb Panel and Alchemy Profits windows.
local _, addonTable = ...
local Widgets = {gripSize = 14}
addonTable.PanelWidgets = Widgets

local function Highlight(button)
  if button:IsEnabled() then button.label:SetTextColor(1, 0.82, 0.2) end
end

local function ResetColor(button)
  local color = button:IsEnabled() and 0.9 or 0.5
  button.label:SetTextColor(color, color, color)
end

function Widgets.TextButton(parent, width, text, height, createText)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  local label = createText(button, "GameFontHighlightSmall")
  button.label = label
  label:SetPoint("CENTER", button, "CENTER", 0, 0)
  label:SetJustifyH("CENTER")
  label:SetText(text)
  label:SetTextColor(0.9, 0.9, 0.9)
  button:SetScript("OnEnter", Highlight)
  button:SetScript("OnLeave", ResetColor)
  return button
end

function Widgets.HideTooltip(owner)
  if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

function Widgets.Restore(panel, settings, layout)
  local position, size = settings.position, settings.panelSize
  panel:ClearAllPoints()
  panel:SetScale(settings.panelScale)
  panel:SetSize(size and size.width or layout.width, size and size.height or layout.height)
  panel:SetPoint(position.point or layout.point, UIParent, position.relativePoint or layout.point,
    position.x or layout.x, position.y or layout.y)
end

local function StartDrag(header)
  header.panel:StartMoving()
end

local function StopDrag(header)
  local panel, layout = header.panel, header.layout
  panel:StopMovingOrSizing()
  local point, _, relativePoint, x, y = panel:GetPoint(1)
  header.settings().position = {
    point = point or layout.point, relativePoint = relativePoint or layout.point,
    x = x or layout.x, y = y or layout.y,
  }
end

function Widgets.CreatePanel(settings, layout)
  local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  local profile = settings()
  Widgets.Restore(panel, profile, layout)
  panel:SetClampedToScreen(true)
  panel:SetFrameStrata("MEDIUM")
  panel:SetMovable(true)
  panel:SetResizable(true)
  if panel.SetResizeBounds then
    panel:SetResizeBounds(layout.minWidth, layout.minHeight)
  elseif panel.SetMinResize then
    panel:SetMinResize(layout.minWidth, layout.minHeight)
  end
  panel:EnableMouse(true)
  panel:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
  panel:SetBackdropColor(0, 0, 0, 1)
  panel:SetToplevel(true)

  local header = CreateFrame("Frame", nil, panel)
  header:SetHeight(layout.headerHeight)
  header:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
  header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header.panel, header.settings, header.layout = panel, settings, layout
  header:SetScript("OnDragStart", StartDrag)
  header:SetScript("OnDragStop", StopDrag)
  return panel, header, profile
end

function Widgets.ResizeHandle(panel)
  local resizeHandle = CreateFrame("Frame", nil, panel)
  resizeHandle:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
  resizeHandle:SetSize(Widgets.gripSize, Widgets.gripSize)
  resizeHandle:SetFrameLevel(panel:GetFrameLevel() + 6)
  resizeHandle:EnableMouse(true)
  local resizeGrip = resizeHandle:CreateTexture(nil, "ARTWORK")
  resizeGrip:SetAllPoints()
  resizeGrip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  resizeHandle:SetScript("OnEnter", function()
    resizeGrip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  end)
  resizeHandle:SetScript("OnLeave", function()
    resizeGrip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  end)
  return resizeHandle
end

local function TopLeft(panel)
  return panel:GetLeft() - UIParent:GetLeft(), panel:GetTop() - UIParent:GetTop()
end

function Widgets.StartResize(panel)
  local left, top = TopLeft(panel)
  panel:ClearAllPoints()
  panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top)
  panel:StartSizing("BOTTOMRIGHT")
end

function Widgets.SaveResize(panel, settings, startWidth, startHeight)
  panel:StopMovingOrSizing()
  local width, height = panel:GetSize()
  -- A click without dragging must not disable automatic height in Herb Panel.
  if width ~= startWidth or height ~= startHeight then
    settings.panelSize = {width = width, height = height}
  end
  local x, y = TopLeft(panel)
  settings.position = {point = "TOPLEFT", relativePoint = "TOPLEFT", x = x, y = y}
end
