-- Fit item comparisons around the guide window and restore shared tooltips afterwards.
local _, addonTable = ...
local Module = addonTable.Addon:GetModule("BiS")
local SuffixLabel = addonTable.BiS.Catalog.SuffixLabel

local TOOLTIP_GAP, COMPARE_GAP, COMPARE_HEADER = 8, 4, 24

local function AnchorItemTooltip(window, y)
  local scale = GameTooltip:GetEffectiveScale() / UIParent:GetEffectiveScale()
  GameTooltip:ClearAllPoints()
  GameTooltip:SetPoint("TOPRIGHT", window, "TOPLEFT", -TOOLTIP_GAP / scale, (y or 0) / scale)
end

local function SetComparisonScale(scales, tooltip, factor)
  local current = tooltip:GetScale()
  local original = scales[tooltip] or current
  scales[tooltip] = factor < 1 and original or nil
  local scale = original * factor
  if scale ~= current then tooltip:SetScale(scale) end
end

local function OriginalTooltipSize(frame, scales, uiScale)
  local scale = frame:GetEffectiveScale() / uiScale
  if scales[frame] then scale = scale * scales[frame] / frame:GetScale() end
  return frame:GetWidth() * scale, frame:GetHeight() * scale
end

local function AnchorComparison(frame, previous, layout, uiScale)
  local scale = frame:GetEffectiveScale() / uiScale
  frame:ClearAllPoints()
  if layout == "stacked" then
    frame:SetPoint("TOPRIGHT", previous, "BOTTOMRIGHT", 0, -(COMPARE_HEADER + COMPARE_GAP) / scale)
  elseif layout == "right" then
    frame:SetPoint("TOPLEFT", previous, "TOPRIGHT", COMPARE_GAP / scale, 0)
  else
    frame:SetPoint("TOPRIGHT", previous, "TOPLEFT", -COMPARE_GAP / scale, 0)
  end
end

local function AttachComparisonLayout(module)
  local manager = TooltipComparisonManager
  local tooltip = GameTooltip
  local first, second = unpack(tooltip.shoppingTooltips)
  local scales = {}

  local function Restore()
    for frame, scale in pairs(scales) do
      scales[frame] = nil
      frame:SetScale(scale)
    end
  end

  local function Layout()
    local owner = module.tooltipOwner
    if not owner or manager.tooltip ~= tooltip or not tooltip:IsOwned(owner) or not first:IsShown() then return end

    local window = module.window
    local uiScale = UIParent:GetEffectiveScale()

    local width, height = OriginalTooltipSize(tooltip, scales, uiScale)
    local firstWidth, firstHeight = OriginalTooltipSize(first, scales, uiScale)
    local dual = second:IsShown()
    local secondWidth, secondHeight = 0, 0
    if dual then secondWidth, secondHeight = OriginalTooltipSize(second, scales, uiScale) end
    local gaps = dual and 2 or 1
    local windowScale = window:GetEffectiveScale() / uiScale
    local room = window:GetLeft() * windowScale - 2 * TOOLTIP_GAP
    local verticalRoom = UIParent:GetHeight() - 2 * TOOLTIP_GAP - COMPARE_HEADER
    local totalWidth = width + firstWidth + secondWidth
    local totalHeight = math.max(height, firstHeight, secondHeight)
    local factor = math.min(1, (room - gaps * COMPARE_GAP) / totalWidth, verticalRoom / totalHeight)
    local layout = "left"
    if factor < 1 then
      local stackedHeight = height + firstHeight + secondHeight
      local stackedFactor = math.min(1, room / math.max(width, firstWidth, secondWidth),
        (verticalRoom - gaps * (COMPARE_HEADER + COMPARE_GAP)) / stackedHeight)
      if stackedFactor > factor then
        layout, factor, totalHeight = "stacked", stackedFactor, stackedHeight
      end
    end

    -- If the window is against the screen edge, stay readable instead of shrinking further.
    if factor < 0.5 then layout, factor, totalHeight = "right", 1, math.max(height, firstHeight, secondHeight) end
    SetComparisonScale(scales, tooltip, factor)
    SetComparisonScale(scales, first, factor)
    SetComparisonScale(scales, second, dual and factor or 1)
    local windowTop = window:GetTop() * windowScale
    local groupHeight = totalHeight * factor + (layout == "stacked" and gaps * (COMPARE_HEADER + COMPARE_GAP) or 0)
    local top = math.max(groupHeight + TOOLTIP_GAP,
      math.min(windowTop, UIParent:GetHeight() - COMPARE_HEADER - TOOLTIP_GAP))
    AnchorItemTooltip(window, top - windowTop)

    AnchorComparison(first, tooltip, layout, uiScale)
    if dual then AnchorComparison(second, first, layout, uiScale) end
  end

  -- The manager reanchors on modifier changes and when cycling equipped items.
  hooksecurefunc(manager, "AnchorShoppingTooltips", Layout)
  tooltip:HookScript("OnHide", Restore)
  first:HookScript("OnHide", function()
    Restore()
    if tooltip:IsShown() and module.tooltipOwner and tooltip:IsOwned(module.tooltipOwner) then AnchorItemTooltip(module.window) end
  end)
  hooksecurefunc(tooltip, "SetOwner", Restore)
  module.layoutComparison = Layout
end

function Module:HideItemTooltip()
  local owner = self.tooltipOwner
  self.tooltipOwner = nil
  if owner and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

function Module:ShowItemTooltip(frame, state)
  local item = state.item
  if not self.layoutComparison then AttachComparisonLayout(self) end
  self.tooltipOwner = nil
  GameTooltip:SetOwner(frame, "ANCHOR_NONE")
  AnchorItemTooltip(self.window)
  if state.equipped or state.link then
    GameTooltip:SetHyperlink(state.equipped or state.link)
    if state.suffix and not state.equipped then
      GameTooltip:AddLine("Base item preview. Guide rolls: " .. SuffixLabel(state.suffix) .. ".", 1, 0.78, 0.36, true)
    end
  else
    GameTooltip:SetText(item[2])
    GameTooltip:AddLine("Item " .. item[1] .. " · item details not cached yet.", 1, 1, 1)
  end
  GameTooltip:Show()
  self.tooltipOwner = frame
  self.layoutComparison()
end
