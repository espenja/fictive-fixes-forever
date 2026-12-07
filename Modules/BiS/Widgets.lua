local _, addonTable = ...
local BiS = addonTable.BiS
local GUIDE_BADGES = BiS.Catalog.GUIDE_BADGES

local RANK_COLOR = {BiS = "ffd064", ["Alternative BiS"] = "ffd064", Great = "8ee4ac", Good = "90c7ff", Option = "c4c8d1"}
local CARD_BADGE_PADDING, CARD_BADGE_GAP = 5, 2
local GUIDE_BADGE_HEIGHT, GUIDE_BADGE_GAP = 13, 4
local COLOR = {
  border = {0.22, 0.28, 0.35}, canvas = {0.045, 0.06, 0.08}, panel = {0.065, 0.085, 0.11},
  badgeBorder = {0.92, 0.26, 0.28},
  card = {0.085, 0.11, 0.15}, hover = {0.38, 0.63, 0.86, 0.14}, selected = {0.14, 0.20, 0.26},
  accent = {1, 0.68, 0.36}, title = {0.94, 0.96, 0.98}, text = {0.81, 0.86, 0.91},
  muted = {0.68, 0.74, 0.81}, equipped = {0.56, 0.89, 0.69},
}

local function Paint(frame, color, layer)
  local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
  texture:SetAllPoints()
  texture:SetColorTexture(unpack(color))
  return texture
end

local function Panel(frame, color, border)
  Paint(frame, border or COLOR.border)
  local surface = Paint(frame, color, "BORDER")
  surface:ClearAllPoints()
  surface:SetPoint("TOPLEFT", 1, -1)
  surface:SetPoint("BOTTOMRIGHT", -1, 1)
end

local function SizeSurface(surface, shell, percent)
  local scale = percent / 100
  surface:SetScale(scale)
  surface:SetSize(shell:GetWidth() / scale, shell:GetHeight() / scale)
end

local function CreateSurface(shell, percent)
  local surface = CreateFrame("Frame", nil, shell)
  surface:SetPoint("TOPLEFT", shell, "TOPLEFT")
  SizeSurface(surface, shell, percent)
  return surface
end

local function Text(frame, size, color, value)
  local text = frame:CreateFontString(nil, "OVERLAY")
  text:SetFont(STANDARD_TEXT_FONT, size)
  text:SetTextColor(unpack(color))
  text:SetJustifyH("LEFT")
  if value then text:SetText(value) end
  return text
end

local function CreateGuideBadgeStrip(parent, width)
  local strip = CreateFrame("Frame", nil, parent)
  if width then strip:SetWidth(width) end
  strip.badges = {}
  return strip
end

local function SetGuideBadges(strip, entry, stacked)
  local limit = not stacked and strip:GetWidth()
  local padding = stacked and CARD_BADGE_PADDING or 0
  local x, y, widest = padding, padding, 0
  for index, guide in ipairs(GUIDE_BADGES) do
    local label, badge = entry.badgeLabels[index], strip.badges[index]
    if label then
      if not badge then
        badge = CreateFrame("Frame", nil, strip)
        badge.label = Text(badge, 9, guide.color)
        if stacked then
          badge.label:SetPoint("LEFT")
        else
          Paint(badge, guide.color):SetAlpha(0.16)
          badge.label:SetPoint("CENTER")
        end
        strip.badges[index] = badge
      end
      badge.label:SetText(stacked and (label:gsub("%s*%-%s+.+$", "")) or label)
      local width = math.ceil(badge.label:GetStringWidth()) + (stacked and 0 or 8)
      if stacked then
        widest = math.max(widest, width)
      elseif x > 0 and x + width > limit then
        x, y = 0, y + GUIDE_BADGE_HEIGHT + GUIDE_BADGE_GAP
      end
      badge:SetSize(width, GUIDE_BADGE_HEIGHT)
      badge:ClearAllPoints()
      badge:SetPoint("TOPLEFT", strip, "TOPLEFT", x, -y)
      badge:Show()
      if stacked then
        y = y + GUIDE_BADGE_HEIGHT + CARD_BADGE_GAP
      else
        x = x + width + GUIDE_BADGE_GAP
      end
    elseif badge then
      badge:Hide()
    end
  end
  if stacked then
    strip:SetSize(widest + 2 * padding, y + padding - CARD_BADGE_GAP)
  else
    strip:SetHeight(y + GUIDE_BADGE_HEIGHT)
  end
end

local function CreateBadge(parent, width, height, fontSize)
  local tag = CreateFrame("Frame", nil, parent)
  tag:SetSize(width or 18, height or 10)
  tag:SetFrameLevel(parent:GetFrameLevel() + 4)
  Panel(tag, COLOR.canvas, COLOR.badgeBorder)
  tag.label = Text(tag, fontSize or 8, COLOR.title, "|cff" .. RANK_COLOR.BiS .. "BIS|r")
  tag.label:SetPoint("CENTER")
  return tag
end

local function Action(parent, label, width, height, fontSize, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, height)
  Panel(button, COLOR.card)
  Paint(button, COLOR.hover, "HIGHLIGHT")
  local text = Text(button, fontSize, COLOR.title, label)
  text:SetPoint("CENTER")
  button:SetScript("OnClick", onClick)
  return button, text
end

local function CreateScroll(parent, view, content, step)
  view:SetClipsChildren(true)
  view:EnableMouseWheel(true)
  local scroll = CreateFrame("Slider", nil, parent)
  scroll:SetOrientation("VERTICAL")
  scroll:EnableMouse(true)
  scroll:SetPoint("TOPLEFT", view, "TOPRIGHT", 6, 0)
  scroll:SetPoint("BOTTOMLEFT", view, "BOTTOMRIGHT", 6, 0)
  scroll:SetWidth(6)
  Paint(scroll, COLOR.panel)
  local thumb = scroll:CreateTexture(nil, "ARTWORK")
  thumb:SetSize(6, 34)
  thumb:SetColorTexture(unpack(COLOR.muted))
  scroll:SetThumbTexture(thumb)
  scroll:SetScript("OnValueChanged", function(_, value) content:SetPoint("TOPLEFT", 0, value) end)
  view:SetScript("OnMouseWheel", function(_, delta)
    if scroll:IsShown() then scroll:SetValue(scroll:GetValue() - delta * step) end
  end)
  return scroll
end

local function UpdateScroll(scroll, range, offset)
  scroll:SetMinMaxValues(0, math.max(1, range))
  scroll:SetValue(math.min(offset or 0, math.max(0, range)))
  scroll:SetShown(range > 0)
end

local function SetSelected(button, selected)
  button.selection:SetShown(selected)
  button.marker:SetShown(selected)
  button.label:SetTextColor(unpack(selected and COLOR.title or COLOR.muted))
end

local function CreateSelectionButton(parent, onClick)
  local button = CreateFrame("Button", nil, parent)
  button.selection = Paint(button, COLOR.selected)
  button.marker = button:CreateTexture(nil, "BORDER")
  button.marker:SetPoint("TOPLEFT")
  button.marker:SetPoint("BOTTOMLEFT")
  button.marker:SetWidth(3)
  button.marker:SetColorTexture(unpack(COLOR.accent))
  Paint(button, COLOR.hover, "HIGHLIGHT")
  button.label = Text(button, 12, COLOR.muted)
  button.label:SetPoint("LEFT", 10, 0)
  button:SetScript("OnClick", onClick)
  return button
end

BiS.Widgets = {
  COLOR = COLOR, RANK_COLOR = RANK_COLOR,
  Paint = Paint, Panel = Panel, Text = Text, Action = Action,
  CreateSurface = CreateSurface, SizeSurface = SizeSurface,
  CreateBadge = CreateBadge, CreateGuideBadgeStrip = CreateGuideBadgeStrip, SetGuideBadges = SetGuideBadges,
  CreateScroll = CreateScroll, UpdateScroll = UpdateScroll,
  CreateSelectionButton = CreateSelectionButton, SetSelected = SetSelected,
}
