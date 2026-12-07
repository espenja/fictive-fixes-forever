local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:GetModule("BiS")
local BiS = addonTable.BiS
local highlight = addonTable.BiSHighlight
local SuffixLabel = BiS.Catalog.SuffixLabel
local Widgets = BiS.Widgets
local COLOR = Widgets.COLOR
local Paint, Panel, Text, Action = Widgets.Paint, Widgets.Panel, Widgets.Text, Widgets.Action
local CreateSurface, SizeSurface = Widgets.CreateSurface, Widgets.SizeSurface
local CreateGuideBadgeStrip, SetGuideBadges = Widgets.CreateGuideBadgeStrip, Widgets.SetGuideBadges
local CreateScroll, UpdateScroll = Widgets.CreateScroll, Widgets.UpdateScroll

local DETAIL_WIDTH, DETAIL_HEIGHT, DETAIL_GAP = 300, 382, 10

local function PlaceDetails(window, details)
  local scale = window:GetScale()
  local left, bottom, width = window:GetRect()
  local screenWidth = UIParent:GetWidth() / scale
  local needed = DETAIL_WIDTH + DETAIL_GAP + 12 / scale
  details:SetScale(scale)
  details:ClearAllPoints()
  if screenWidth - left - width >= needed then
    details:SetPoint("TOPLEFT", window, "TOPRIGHT", DETAIL_GAP, 0)
  elseif left >= needed then
    details:SetPoint("TOPRIGHT", window, "TOPLEFT", -DETAIL_GAP, 0)
  elseif screenWidth >= width + needed + 12 / scale then
    -- Keep the two windows side by side without shrinking their text.
    window:ClearAllPoints()
    window:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -needed, bottom)
    details:SetPoint("TOPLEFT", window, "TOPRIGHT", DETAIL_GAP, 0)
  else
    details:SetPoint("TOPRIGHT", window, "TOPRIGHT", -10, -70)
  end
end

local function RestoreDetailsPosition(window, details, position)
  local scale = window:GetScale()
  local screenWidth, screenHeight = UIParent:GetSize()
  -- Saved offsets are in UIParent units, independent of how BiS was scaled.
  local x = math.max(0, math.min(position.x, screenWidth - DETAIL_WIDTH * scale))
  local y = math.max(0, math.min(position.y, screenHeight - DETAIL_HEIGHT * scale))
  details:SetScale(scale)
  details:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / scale, -y / scale)
end

local function BuildDetails(module)
  local window = module.window
  local details = CreateFrame("Frame", nil, UIParent)
  details:Hide()
  details:SetSize(DETAIL_WIDTH, DETAIL_HEIGHT)
  details:SetFrameStrata("DIALOG")
  details:SetFrameLevel(window:GetFrameLevel() + 8)
  details:SetMovable(true)
  details:SetClampedToScreen(true)
  details:EnableMouse(true)
  Panel(details, COLOR.canvas)
  local surface = CreateSurface(details, module.contentScale)
  details.surface = surface
  local routeWidth = surface:GetWidth() - 40

  local header = CreateFrame("Frame", nil, surface)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(72)
  Paint(header, COLOR.panel)
  Text(header, 10, COLOR.accent, "HOW TO GET IT"):SetPoint("TOPLEFT", 15, -13)
  local name = Text(header, 16, COLOR.title)
  name:SetPoint("TOPLEFT", 15, -33)
  name:SetPoint("BOTTOMRIGHT", -15, 3)
  name:SetJustifyV("TOP")
  name:SetWordWrap(true)
  details.name = name
  Action(header, "×", 24, 22, 15, function() details:Hide() end):SetPoint("TOPRIGHT", -10, -6)
  local pin, pinLabel = Action(header, "Pin", 56, 22, 11)
  pin:SetScript("OnClick", function()
    details.pinned = not details.pinned
    pinLabel:SetText(details.pinned and "Unpin" or "Pin")
    if not details.pinned and not window:IsShown() then details:Hide() end
  end)
  pin:SetPoint("TOPRIGHT", -40, -6)
  details:SetScript("OnHide", function()
    details:StopMovingOrSizing()
    details.pinned = nil
    pinLabel:SetText("Pin")
  end)

  local dock = Action(header, "Dock", 54, 22, 11)
  dock:SetPoint("TOPRIGHT", -102, -6)
  local position = Addon.db.char.bisDetailsPosition
  if position then
    details.detached = true
    RestoreDetailsPosition(window, details, position)
  end
  dock:SetShown(details.detached == true)
  dock:SetScript("OnClick", function()
    details.detached = nil
    Addon.db.char.bisDetailsPosition = nil
    dock:Hide()
    if window:IsShown() then
      PlaceDetails(window, details)
    else
      module:Open()
    end
  end)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function()
    details.detached = true
    details:StartMoving()
    dock:Show()
  end)
  header:SetScript("OnDragStop", function()
    details:StopMovingOrSizing()
    local left, bottom, _, height = details:GetRect()
    local scale = details:GetScale()
    Addon.db.char.bisDetailsPosition = {
      x = left * scale,
      y = UIParent:GetHeight() - (bottom + height) * scale,
    }
  end)

  details.guideBadges = CreateGuideBadgeStrip(surface, routeWidth)
  details.guideBadges:SetPoint("TOPLEFT", 16, -80)
  details.source = Text(surface, 12, COLOR.accent)
  details.source:SetPoint("TOPLEFT", details.guideBadges, "BOTTOMLEFT", 0, -9)
  details.source:SetPoint("TOPRIGHT", details.guideBadges, "BOTTOMRIGHT", 0, -9)
  details.source:SetWordWrap(true)
  local view = CreateFrame("Frame", nil, surface)
  view:SetPoint("TOPLEFT", details.guideBadges, "BOTTOMLEFT", 0, -45)
  view:SetPoint("BOTTOMRIGHT", -24, 14)
  local content = CreateFrame("Frame", nil, view)
  content:SetPoint("TOPLEFT")
  content:SetSize(routeWidth, 1)
  local body = Text(content, 13, COLOR.text)
  body:SetPoint("TOPLEFT")
  body:SetWidth(routeWidth)
  body:SetWordWrap(true)
  body:SetSpacing(3)
  details.body, details.view, details.content = body, view, content
  details.scroll = CreateScroll(surface, view, content, 52)
  return details
end

local function LayoutRoute(details, offset)
  SetGuideBadges(details.guideBadges, details.entry)
  local height = math.ceil(details.body:GetStringHeight()) + 2
  details.content:SetHeight(height)
  UpdateScroll(details.scroll, height - details.view:GetHeight(), offset)
end

function Module:ShowDetails(card)
  local window = self.window
  if not self.details then self.details = BuildDetails(self) end
  local details = self.details
  local item = card.item
  local entry = card.entry
  local acquisition = entry.acquisition
  local instructions = acquisition.detail
  local price = entry.price
  if price then instructions = instructions .. "\n\nCost: " .. highlight("key", price .. " Undermine Reals") end
  if entry.companion then instructions = instructions .. "\n\nPair with " .. highlight("item", entry.companion[2]) .. "." end
  if card.suffix then
    instructions = instructions .. "\n\nCheck the suffix: " .. highlight("item", SuffixLabel(card.suffix)) .. "."
  end
  local pick = card.setPick
  if pick then
    if pick.source then instructions = instructions .. "\n\nWowhead list source: " .. pick.source end
    if pick.contextLabel then
      instructions = highlight("key", pick.contextLabel .. ": " .. pick.position) .. "\n\n" .. instructions
    end
  end
  if entry.repeated or entry.wowheadRepeats then
    instructions = instructions .. "\n\n" .. entry.badgeLabels[1] .. " — " .. entry.wowheadSource
    if entry.wowheadRepeats then
      for _, repeated in ipairs(entry.wowheadRepeats) do
        instructions = instructions .. "\n" .. repeated.badgeLabels[1] .. " — " .. repeated.wowheadSource
      end
    end
  end
  if entry.wowheadSource and entry.wowtbc then
    instructions = instructions .. "\n\nWoWTBC.gg source: " .. entry.wowtbcSource
  end
  if self.searchQuery then
    instructions = highlight("key", entry.guideName .. " · " .. entry.slot) .. "\n\n" .. instructions
  end
  details.itemID, details.entry = item[1], entry
  local faction = item.faction or entry.item.faction
  details.name:SetText(item[2] .. (faction and (" · " .. faction) or ""))
  details.name:SetTextColor(card.name:GetTextColor())
  details.source:SetText(acquisition.title)
  details.body:SetText(instructions)
  if not details.detached then PlaceDetails(window, details) end
  details:Show()
  LayoutRoute(details)
end

function Module:PlaceDockedDetails()
  local details = self.details
  if details and details:IsShown() and not details.detached then PlaceDetails(self.window, details) end
end

function Module:ScaleDetails(percent)
  local details = self.details
  if details then
    SizeSurface(details.surface, details, percent)
    local routeWidth = details.surface:GetWidth() - 40
    details.guideBadges:SetWidth(routeWidth)
    details.content:SetWidth(routeWidth)
    details.body:SetWidth(routeWidth)
    if details:IsShown() then LayoutRoute(details, details.scroll:GetValue()) end
  end
end
