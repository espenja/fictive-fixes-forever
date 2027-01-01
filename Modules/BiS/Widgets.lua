-- Build the shared controls, item badges and guide labels used by BiS views.
local _, addonTable = ...
local BiS = addonTable.BiS
local GUIDE_BADGES = BiS.Catalog.GUIDE_BADGES

local RANK_COLOR = {BiS = "ffd064", ["Alternative BiS"] = "ffd064", Great = "8ee4ac", Good = "90c7ff", ["Pre-BiS"] = "8ee4ac", ["BoE/Craftable"] = "c4c8d1", Option = "c4c8d1"}
local GUIDE_BADGE_HEIGHT, GUIDE_BADGE_GAP = 13, 4
local COLOR = {
  border = {0.22, 0.28, 0.35}, canvas = {0.045, 0.06, 0.08}, panel = {0.065, 0.085, 0.11},
  badgeBorder = {0.92, 0.26, 0.28},
  card = {0.085, 0.11, 0.15}, hover = {0.38, 0.63, 0.86, 0.14}, selected = {0.14, 0.20, 0.26},
  accent = {1, 0.68, 0.36}, title = {0.94, 0.96, 0.98}, text = {0.81, 0.86, 0.91},
  muted = {0.68, 0.74, 0.81}, equipped = {0.56, 0.89, 0.69},
}

local EQUIPPED_RANK_COLORS = {COLOR.equipped, {0.80, 0.56, 1}, {0.38, 0.76, 1}, {1, 0.72, 0.30}}
local LOWER_RANK_COLOR = {0.92, 0.26, 0.28}

local function EquippedRankColor(rank)
  return rank and (EQUIPPED_RANK_COLORS[rank] or LOWER_RANK_COLOR)
end

local TIER_TEXT = {T1 = "|cffcc8fffT1|r", PRE = "|cff8ee4acPRE|r"}
local function RankColor(rank)
  return EquippedRankColor(rank) or COLOR.muted
end

local rankCodes = {}
for i = 0, 5 do
  local rgb = RankColor(i > 0 and i or nil)
  rankCodes[i] = ("|cff%02x%02x%02x"):format(math.floor(rgb[1] * 255 + 0.5),
    math.floor(rgb[2] * 255 + 0.5), math.floor(rgb[3] * 255 + 0.5))
end

local function RankCode(rank)
  return rankCodes[rank or 0] or rankCodes[5]
end

local function RankText(order, rating, split)
  local rank = BiS.Catalog.BestPosition(order)
  local code = RankCode(rank)
  if not rank then return code .. rating .. "|r" end
  local number = code .. "#" .. rank
  if split then
    number = RankCode(order[1]) .. "#" .. (order[1] or "–") .. "|r/" .. RankCode(order[2]) .. (order[2] or "–") .. "|r" .. code
  end
  return number .. (rating and (": " .. rating) or "") .. "|r"
end

local function Art(parent, name, layer)
  local texture = parent:CreateTexture(nil, layer or "ARTWORK")
  texture:SetTexture("Interface\\AddOns\\FictiveFixesForever\\Modules\\BiS\\Art\\" .. name)
  return texture
end

local function Paint(frame, color, layer)
  local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
  texture:SetAllPoints()
  texture:SetColorTexture(unpack(color))
  return texture
end

local function Panel(frame, color, border)
  local outline = Paint(frame, border or COLOR.border)
  local surface = Paint(frame, color, "BORDER")
  surface:ClearAllPoints()
  surface:SetPoint("TOPLEFT", 1, -1)
  surface:SetPoint("BOTTOMRIGHT", -1, 1)
  return outline
end

-- Both pages can open on their own or inside the guide window.
local function CreatePage(name, width, height)
  local page = CreateFrame("Frame", name, UIParent)
  table.insert(UISpecialFrames, name)
  page:Hide()
  page:SetSize(width, height)
  page:SetPoint("CENTER")
  page:SetFrameStrata("DIALOG")
  page:SetMovable(true)
  page:SetClampedToScreen(true)
  page:EnableMouse(true)
  page:RegisterForDrag("LeftButton")
  page:SetScript("OnDragStart", function(self) if not self.embedded then self:StartMoving() end end)
  page:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  Panel(page, COLOR.canvas)
  return page
end

local function CreateMenu(parent, window)
  local menu = CreateFrame("Frame", nil, parent)
  menu:Hide()
  menu:SetFrameLevel(window:GetFrameLevel() + 16)
  menu:EnableMouse(true)
  Panel(menu, COLOR.panel)
  menu.buttons = {}
  menu:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnEvent", function(self)
    if not self:IsMouseOver() and not self.owner:IsMouseOver() then self:Hide() end
  end)
  return menu
end

local function InsertChatLink(link)
  if not link then return end
  local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
  insert(link)
end

local function SetItemAppearance(id, label, icon, glow)
  local _, link, quality = C_Item.GetItemInfo(id)
  local color = quality and ITEM_QUALITY_COLORS[quality]
  local r, g, b
  if color then r, g, b = color.r, color.g, color.b else r, g, b = unpack(COLOR.title) end
  label:SetTextColor(r, g, b)
  if glow then glow:SetVertexColor(r, g, b) end
  if icon then icon:SetTexture(select(5, C_Item.GetItemInfoInstant(id)) or 134400) end
  return link
end

local function AddRankHeader(tooltip)
  tooltip:AddLine(" ")
  tooltip:AddLine("FictiveFixesForever", 0.32, 0.87, 1)
end

local function AddGuideRanks(tooltip, entry, hasHeader)
  local catalog = entry.catalog
  local module = addonTable.Addon:GetModule("BiS")
  -- SetHyperlink may already have added all ranks for the player's class.
  if module.rankedTooltipData and module.rankedTooltipData == tooltip:GetPrimaryTooltipData() then
    if module.playerClass == catalog.pack.class then return true end
    hasHeader = true
  end
  local lines = BiS.Catalog.GetClassItemRanks(catalog.pack.class, entry.item[1], entry.item[2], IsShiftKeyDown(), catalog.name)
  if not lines then return hasHeader end
  if not hasHeader then AddRankHeader(tooltip) end
  for _, line in ipairs(lines) do tooltip:AddLine(line, unpack(COLOR.accent)) end
  return true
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

local function SetGuideBadges(strip, entry)
  local limit = strip:GetWidth()
  local x, y = 0, 0
  for index, guide in ipairs(GUIDE_BADGES) do
    local label, badge = entry.badgeLabels[index], strip.badges[index]
    if label then
      if not badge then
        badge = CreateFrame("Frame", nil, strip)
        badge.label = Text(badge, 9, guide.color)
        Paint(badge, guide.color):SetAlpha(0.16)
        badge.label:SetPoint("CENTER")
        strip.badges[index] = badge
      end
      badge.label:SetText(label)
      local width = math.min(limit, math.ceil(badge.label:GetStringWidth()) + 8)
      if x > 0 and x + width > limit then
        x, y = 0, y + GUIDE_BADGE_HEIGHT + GUIDE_BADGE_GAP
      end
      badge:SetSize(width, GUIDE_BADGE_HEIGHT)
      badge:ClearAllPoints()
      badge:SetPoint("TOPLEFT", strip, "TOPLEFT", x, -y)
      badge:Show()
      x = x + width + GUIDE_BADGE_GAP
    elseif badge then
      badge:Hide()
    end
  end
  strip:SetHeight(y + GUIDE_BADGE_HEIGHT)
end

local CLASS_ICON_TEXTURE = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
local CLASS_ICON_COORDS = CLASS_ICON_TCOORDS or {
  WARRIOR = {0, 0.25, 0, 0.25}, MAGE = {0.25, 0.5, 0, 0.25},
  ROGUE = {0.5, 0.75, 0, 0.25}, DRUID = {0.75, 1, 0, 0.25},
  HUNTER = {0, 0.25, 0.25, 0.5}, SHAMAN = {0.25, 0.5, 0.25, 0.5},
  PRIEST = {0.5, 0.75, 0.25, 0.5}, WARLOCK = {0.75, 1, 0.25, 0.5},
  PALADIN = {0, 0.25, 0.5, 0.75}, DEATHKNIGHT = {0.25, 0.5, 0.5, 0.75},
}
local SPEC_ICON_TEXTURES = {
  ["Feral DPS"] = "Interface\\Icons\\Ability_Druid_CatForm",
  ["Feral Tank"] = "Interface\\Icons\\Ability_Racial_BearForm",
  Balance = "Interface\\Icons\\Spell_Nature_StarFall",
  Restoration = "Interface\\Icons\\Spell_Nature_HealingTouch",
  Holy = "Interface\\Icons\\Spell_Holy_HolyBolt",
  Protection = "Interface\\Icons\\Spell_Holy_DevotionAura",
  Retribution = "Interface\\Icons\\Spell_Holy_AuraOfLight",
}
local SPEC_ICON_PLACEMENTS = {
  topLeft = {point = "TOPLEFT", x = 1, y = -1, direction = 1},
  topRight = {point = "TOPRIGHT", x = -1, y = -1, direction = -1},
  bottomLeft = {point = "BOTTOMLEFT", x = 1, y = 1, direction = 1, hideClassIcon = true},
  bottomRight = {point = "BOTTOMRIGHT", x = -1, y = 1, direction = -1, hideClassIcon = true},
}

local ITEM_BADGE_STYLES = {
  center = {point = "CENTER", relativePoint = "CENTER", x = 0, y = 0, width = 1, height = 1, fontOffset = 0},
  topLeft = {point = "TOPLEFT", relativePoint = "TOPLEFT", x = 1, y = -1, width = 0.72, height = 0.8, fontOffset = -1},
  bottomLeft = {point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 1, y = 1, width = 0.72, height = 0.8, fontOffset = -1},
}

local function SetBadgeLabel(tag, width, height, fontSize)
  width, height = width or tag.badgeBaseWidth, height or tag.badgeBaseHeight
  if tag.badgeWidth ~= width or tag.badgeHeight ~= height then
    tag.badgeWidth, tag.badgeHeight = width, height
    tag:SetSize(width, height)
  end
  if not tag.badgeLabelCentered then
    tag.label:ClearAllPoints()
    tag.label:SetPoint("CENTER")
    tag.label:SetJustifyH("CENTER")
    tag.badgeLabelCentered = true
  end
  fontSize = fontSize or tag.badgeFontSize
  if tag.badgeLabelFont ~= fontSize then
    tag.label:SetFont(STANDARD_TEXT_FONT, fontSize)
    tag.badgeLabelFont = fontSize
  end
end

local function IconParent(button, icon)
  return icon == button and button or (icon.GetParent and icon:GetParent()) or button
end

local function SetBadgeClassIcon(tag, button, icon, classToken)
  local coords = CLASS_ICON_COORDS[classToken]
  if not coords then
    tag.badgeClass = nil
    if tag.classIcon then tag.classIcon:Hide() end
    return
  end
  local iconParent = IconParent(button, icon)
  if tag.classIconOwner ~= iconParent then
    if tag.classIcon then tag.classIcon:Hide() end
    tag.classIcon = iconParent:CreateTexture(nil, "OVERLAY")
    tag.classIconOwner = iconParent
    tag.classIconAnchor = nil
    tag.classIconSize = nil
    tag.badgeClass = nil
  end
  if tag.classIconAnchor ~= icon then
    tag.classIcon:ClearAllPoints()
    tag.classIcon:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
    tag.classIconAnchor = icon
  end
  local iconWidth, iconHeight = icon:GetSize()
  local iconSize = math.min(12, math.max(6, math.floor(math.min(iconWidth, iconHeight) * 0.28)))
  if tag.classIconSize ~= iconSize then
    tag.classIcon:SetSize(iconSize, iconSize)
    tag.classIconSize = iconSize
  end
  if tag.badgeClass ~= classToken then
    tag.classIcon:SetTexture(CLASS_ICON_TEXTURE)
    tag.classIcon:SetTexCoord(unpack(coords))
    tag.badgeClass = classToken
  end
  tag.classIcon:Show()
end

local function SetItemBadge(tag, button, classToken, style, width, height)
  style = ITEM_BADGE_STYLES[style] and style or "center"
  local layout = ITEM_BADGE_STYLES[style]
  local icon = button.Icon or button.icon or button
  SetBadgeLabel(tag, (width or tag.badgeBaseWidth) * layout.width,
    (height or tag.badgeBaseHeight) * layout.height,
    math.max(6, tag.badgeFontSize + layout.fontOffset))
  if tag.badgeIconAnchor ~= icon or tag.badgeStyle ~= style then
    tag:ClearAllPoints()
    tag:SetPoint(layout.point, icon, layout.relativePoint, layout.x, layout.y)
    tag.badgeIconAnchor, tag.badgeStyle = icon, style
  end
  SetBadgeClassIcon(tag, button, icon, classToken)
end

local function SetSpecBadgeIcons(tag, button, specs, placement, size)
  placement = SPEC_ICON_PLACEMENTS[placement] and placement or "topRight"
  local layout = SPEC_ICON_PLACEMENTS[placement]
  local icon = button.Icon or button.icon or button
  local iconParent = IconParent(button, icon)
  if tag.specIconParent ~= iconParent then
    if tag.specIcons then for _, specIcon in ipairs(tag.specIcons) do specIcon:Hide() end end
    tag.specIcons, tag.specIconSpecs, tag.specIconInfo = {}, {}, {}
    tag.specIconParent = iconParent
  end

  -- The catalog already returns each matching spec once.
  local selected = tag.specIconSpecs
  wipe(selected)
  if specs then
    for _, spec in ipairs(specs) do
      if SPEC_ICON_TEXTURES[spec] then selected[#selected + 1] = spec end
    end
  end
  local count = #selected
  tag.specIconCount = count
  tag.hideClassIconForSpec = count > 0 and layout.hideClassIcon or nil
  for index = count + 1, #tag.specIcons do tag.specIcons[index]:Hide() end
  if count == 0 then return end

  local iconWidth, iconHeight = icon:GetSize()
  local margin, gap = 1, 1
  local maxWidth = (iconWidth - 2 * margin - (count - 1) * gap) / count
  local maxHeight = iconHeight - 2 * margin
  local requestedSize = math.max(6, math.min(14, math.floor(tonumber(size) or 10)))
  local iconSize = math.max(1, math.min(requestedSize, math.floor(math.min(maxWidth, maxHeight))))
  for index, spec in ipairs(selected) do
    local specIcon = tag.specIcons[index]
    local created = not specIcon
    if created then
      specIcon = iconParent:CreateTexture(nil, "OVERLAY")
      tag.specIcons[index] = specIcon
    end
    local info = tag.specIconInfo[index]
    if not info then info = {}; tag.specIconInfo[index] = info end
    if info.spec ~= spec then
      specIcon:SetTexture(SPEC_ICON_TEXTURES[spec])
      info.spec = spec
    end
    if created or info.icon ~= icon or info.placement ~= placement or info.size ~= iconSize then
      specIcon:ClearAllPoints()
      specIcon:SetPoint(layout.point, icon, layout.point,
        layout.x + (index - 1) * (iconSize + gap) * layout.direction, layout.y)
      specIcon:SetSize(iconSize, iconSize)
      info.icon, info.placement, info.size = icon, placement, iconSize
    end
    specIcon:Show()
  end
end

local function SetBadgeTier(tag, tier)
  if tag.tier == tier then return end
  tag.tier = tier
  tag.label:SetText(TIER_TEXT[tier])
end

local function StyleItemBadge(tag, button, classToken, specs, width, height)
  local profile = addonTable.Addon.db.profile
  SetBadgeTier(tag, specs and specs.tier or "T1") -- Preview items have no guide.
  SetItemBadge(tag, button, classToken, profile.bisBadgeStyle, width, height)
  SetSpecBadgeIcons(tag, button, specs, profile.bisSpecIconPlacement, profile.bisSpecIconSize)
end

local function SetBadgeShown(tag, shown)
  shown = not not shown
  tag:SetShown(shown)
  if tag.classIcon then
    tag.classIcon:SetShown(shown and tag.badgeClass ~= nil and not tag.hideClassIconForSpec)
  end
  if not tag.specIcons then return end
  for index, icon in ipairs(tag.specIcons) do
    icon:SetShown(shown and index <= (tag.specIconCount or 0))
  end
end

local function CreateBadge(parent, width, height, fontSize)
  local tag = CreateFrame("Frame", nil, parent)
  tag.badgeBaseWidth, tag.badgeBaseHeight, tag.badgeFontSize = width or 18, height or 10, fontSize or 8
  tag:SetSize(tag.badgeBaseWidth, tag.badgeBaseHeight)
  tag:SetFrameLevel(parent:GetFrameLevel() + 4)
  tag.outline = Panel(tag, COLOR.canvas, COLOR.badgeBorder)
  tag.label = Text(tag, tag.badgeFontSize, COLOR.title)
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
  Art = Art, SPEC_ICON_TEXTURES = SPEC_ICON_TEXTURES,
  COLOR = COLOR, RANK_COLOR = RANK_COLOR, EquippedRankColor = EquippedRankColor,
  TIER_TEXT = TIER_TEXT, RankColor = RankColor, RankText = RankText,
  Paint = Paint, Panel = Panel, Text = Text, Action = Action,
  CreatePage = CreatePage, CreateMenu = CreateMenu, InsertChatLink = InsertChatLink,
  SetItemAppearance = SetItemAppearance, AddGuideRanks = AddGuideRanks, StyleItemBadge = StyleItemBadge,
  AddRankHeader = AddRankHeader,
  CreateSurface = CreateSurface, SizeSurface = SizeSurface,
  CreateBadge = CreateBadge, SetBadgeLabel = SetBadgeLabel, SetItemBadge = SetItemBadge,
  SetSpecBadgeIcons = SetSpecBadgeIcons, SetBadgeShown = SetBadgeShown, SetBadgeTier = SetBadgeTier,

  CreateGuideBadgeStrip = CreateGuideBadgeStrip, SetGuideBadges = SetGuideBadges,
  CreateScroll = CreateScroll, UpdateScroll = UpdateScroll,
  CreateSelectionButton = CreateSelectionButton, SetSelected = SetSelected,
}
