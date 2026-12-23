-- Refresh live bags and the personal bank only on request. Never mix two bank snapshots.
local _, addonTable = ...
local P, Resources = addonTable.Pricing, addonTable.Resources
local Addon = addonTable.Addon
local Module = Addon:NewModule("BagValue")
Module.displayName = "Bag + bank value"
Module.description = "Show vendor and market values for the current character's bags and personal bank."
Module.options = {
  type = "group",
  name = "Details",
  args = {
    description = {
      type = "description",
      name = "Click Refresh above Baganator to price your live bags and personal bank. Uses Syndicator's cache when the bank is closed. Market uses Auctionator and known merchant purchase prices before fees. Equipped items, mail and shared banks are excluded.",
    },
  },
}

local ROW_LABELS = {
  bags = "Bags", bank = "Bank", combined = "Combined",
  both = "Vendor + market", vendorOnly = "Vendor only", auctionOnly = "Market only",
}
local PANEL_WIDTH = 504

function Module:OnEnable()
  self.hookedFrames = self.hookedFrames or setmetatable({}, {__mode = "k"})
  if not self:ConnectBagFrames() then
    self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
    Addon:Print("Bag + bank value is inactive: Baganator with its skin API is required.")
  end
end

function Module:OnDisable()
  if self.panel then
    self.panel:Hide()
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "Baganator" and self:ConnectBagFrames() then
    self:UnregisterEvent("ADDON_LOADED")
  end
end

function Module:ConnectBagFrames()
  local skins = Baganator and Baganator.API and Baganator.API.Skins
  if not skins or type(skins.GetAllFrames) ~= "function" or type(skins.RegisterListener) ~= "function" then
    return false
  end
  if not self.skinListenerInstalled then
    skins.RegisterListener(function(details)
      if self:IsEnabled() then
        self:WatchBagFrame(details)
      end
    end)
    self.skinListenerInstalled = true
  end
  for _, details in ipairs(skins.GetAllFrames()) do
    self:WatchBagFrame(details)
  end
  return true
end

local function IsBackpack(details)
  if details.regionType ~= "ButtonFrame" or not details.tags then return false end
  for _, tag in ipairs(details.tags) do
    if tag == "backpack" then return true end
  end
  return false
end

function Module:WatchBagFrame(details)
  if not IsBackpack(details) then return end

  local frame = details.region
  if not self.hookedFrames[frame] then
    frame:HookScript("OnShow", function()
      if self:IsEnabled() then
        self:AttachPanel(frame)
      end
    end)
    frame:HookScript("OnHide", function()
      if self.panel and self.panel:GetParent() == frame then
        self.panel:Hide()
      end
    end)
    self.hookedFrames[frame] = true
    if frame.BagSlots then
      local function Reposition()
        if self.panel and self.panel:IsShown() and self.panel:GetParent() == frame then
          self:PositionPanel()
        end
      end
      frame.BagSlots:HookScript("OnShow", Reposition)
      frame.BagSlots:HookScript("OnHide", Reposition)
      frame.BagSlots:HookScript("OnSizeChanged", Reposition)
    end
  end
  if frame:IsShown() then
    self:AttachPanel(frame)
  end
end

function Module:AttachPanel(parent)
  if not self.panel then
    self:CreatePanel()
  end
  self.panel:SetParent(parent)
  self.panel:SetFrameLevel(parent:GetFrameLevel() + 10)
  self:PositionPanel()
  self.panel:Show()
end

function Module:PositionPanel()
  local parent = self.panel:GetParent()
  local slots = parent.BagSlots
  local clearance = slots and slots:IsShown() and slots:GetHeight() or 0
  self.panel:ClearAllPoints()
  self.panel:SetPoint("BOTTOM", parent, "TOP", 0, clearance + 4)
end

function Module:UpdatePanelLayout()
  self.content:SetShown(not self.collapsed)
  self.refreshButton:SetShown(not self.collapsed)
  self.debugButton:SetShown(not self.collapsed)
  if self.collapsed and self.valueDebug then self.valueDebug:Hide() end
  self.toggleButton:SetText(self.collapsed and "Expand" or "Collapse")
  if self.collapsed then
    self.panel:SetSize(360, 34)
  else
    self.panel:SetSize(PANEL_WIDTH, math.max(278, 236 + self.statusText:GetStringHeight()))
  end
end

local function AddText(frame, font, x, y, width, justify)
  local text = frame:CreateFontString(nil, "OVERLAY", font)
  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")
  return text
end

local function HeaderButton(header, x, onClick)
  local button = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
  button:SetSize(78, 22)
  button:SetPoint("TOPRIGHT", x, -6)
  button:SetScript("OnClick", onClick)
  return button
end

local scopes = {"Bag herbs", "Bag minerals", "Bag materials", "Bags", "Bank", "Combined"}
local resourceScopes = {["Bag herbs"] = "herb", ["Bag minerals"] = "mineral", ["Bag materials"] = "resource"}
local columns = {"Market", "Vendor sell", "Best"}

local function AddDebugItem(rows, item, count, column, bound)
  if count == 0 then return end
  local price, reason
  if column == "Market" then
    if bound then reason = "Bound" else price = item.auctionPrice end
  elseif column == "Vendor sell" then
    price, reason = item.vendor, "Not sellable"
  else
    price = item.vendor
    if not bound and item.auctionPrice then price = math.max(price or 0, item.auctionPrice) end
  end
  -- Binding affects market eligibility, not the vendor's offer for identical stacks.
  local market = not bound and column ~= "Vendor sell"
  local debug = addonTable.ValueDebug
  local category = debug.ResourceCategory(item.herb, item.mineral) or item.category
  debug.Add(rows, item.id, item.name, count, price, reason,
    market and item.raw, market and item.buy, category, item.vendor, item.link)
end

local function DrawDebug(self)
  local frame, result = self.valueDebug, self.result
  if not frame or not frame:IsShown() then return end
  local scope, column = scopes[frame.scope], columns[frame.column]
  frame.scopeButton:SetText(scope)
  frame.columnButton:SetText(column)
  local bags, bank = scope ~= "Bank", scope == "Bank" or scope == "Combined"
  local resource = resourceScopes[scope]
  local rows = {}
  frame.copy:SetShown(result ~= nil and (not bank or result.bank ~= nil))
  if not result or (bank and not result.bank) then
    addonTable.ValueDebug.Display(frame, rows, result and "Bank not cached. Visit the bank and refresh." or "Click Refresh to calculate values.")
    frame.total:SetText("--")
    frame.count:SetText("--")
    return
  end
  for _, item in pairs(result.items) do
    if item and (not resource or item[resource]) then
      local tradeable = (bags and item.bags or 0) + (bank and item.bank or 0)
      local bound = (bags and item.boundBags or 0) + (bank and item.boundBank or 0)
      AddDebugItem(rows, item, tradeable, column, false)
      if not resource or column ~= "Market" then AddDebugItem(rows, item, bound, column, true) end
    end
  end
  if result.pending then
    for _, item in pairs(result.pending) do
      if not resource or item[resource] ~= false then
        local count = (bags and item.bags or 0) + (bank and item.bank or 0)
        if count > 0 then addonTable.ValueDebug.Add(rows, item.id, nil, count, nil, item.reason) end
      end
    end
  end
  local source = bank and (result.liveBank and "Live bank" or "Cached bank") or "Live bags"
  addonTable.ValueDebug.Display(frame, rows, source .. "  ·  " .. result.refreshed .. "  ·  Market before fees")
end

local function ToggleDebug(self)
  local frame = self.valueDebug
  if frame and frame:IsShown() then frame:Hide(); return end
  if not frame then
    frame = addonTable.ValueDebug.Create(self.panel, "Bag Value", function() self:Refresh() end)
    self.valueDebug = frame
    frame.scope, frame.column = 1, 1
    local button = addonTable.Harvest.UI.Button
    frame.scopeButton = button(frame, "", -152, 114, function()
      frame.scope, frame.page = frame.scope % #scopes + 1, 1
      DrawDebug(self)
    end, -7)
    frame.columnButton = button(frame, "", -40, 106, function()
      frame.column, frame.page = frame.column % #columns + 1, 1
      DrawDebug(self)
    end, -7)
  end
  addonTable.ValueDebug.Anchor(frame)
  frame:Show()
  DrawDebug(self)
end

function Module:CreatePanel()
  local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  panel:SetSize(PANEL_WIDTH, 278)
  panel:SetClampedToScreen(true)
  panel:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = {left = 4, right = 4, top = 4, bottom = 4},
  })
  panel:SetBackdropColor(0.05, 0.05, 0.05, 1)

  local header = CreateFrame("Frame", nil, panel)
  header:SetHeight(34)
  header:SetPoint("BOTTOMLEFT")
  header:SetPoint("BOTTOMRIGHT")
  AddText(header, "GameFontNormal", 12, -12, 240):SetText("Bag + bank value")

  local content = CreateFrame("Frame", nil, panel)
  content:SetPoint("TOPLEFT")
  content:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 34)
  AddText(content, "GameFontNormalSmall", 12, -12, 162):SetText("Location (items)")
  AddText(content, "GameFontNormalSmall", 174, -12, 102, "RIGHT"):SetText("Vendor")
  AddText(content, "GameFontNormalSmall", 282, -12, 102, "RIGHT"):SetText("Market")
  AddText(content, "GameFontNormalSmall", 390, -12, 102, "RIGHT"):SetText("Best")
  AddText(content, "GameFontNormalSmall", 12, -105, 470):SetText("By sale type")

  self.rows = {}
  for index, key in ipairs({"bags", "bank", "combined", "both", "vendorOnly", "auctionOnly"}) do
    local y = -12 - index * 21
    if index > 3 then y = y - 29 end
    local font = key == "combined" and "GameFontNormalSmall" or "GameFontHighlightSmall"
    local row = {
      label = AddText(content, font, 12, y, 162),
      vendor = AddText(content, font, 174, y, 102, "RIGHT"),
      auction = AddText(content, font, 282, y, 102, "RIGHT"),
      best = AddText(content, font, 390, y, 102, "RIGHT"),
    }
    self.rows[key] = row
    row.label:SetText(ROW_LABELS[key])
    row.vendor:SetText("--")
    row.auction:SetText("--")
    row.best:SetText("--")
  end
  self.statusText = AddText(content, "GameFontHighlightSmall", 12, -190, PANEL_WIDTH - 24)
  self.statusText:SetText("Current character's bags + personal bank.\nClick Refresh to calculate. Nothing updates automatically.")

  self.debugButton = HeaderButton(header, -182, function() ToggleDebug(self) end)
  self.debugButton:SetText("Debug")
  panel:SetScript("OnHide", function()
    if self.valueDebug then self.valueDebug:Hide() end
  end)
  self.refreshButton = HeaderButton(header, -96, function() self:Refresh() end)
  self.refreshButton:SetText("Refresh")
  self.toggleButton = HeaderButton(header, -10, function()
    self.collapsed = not self.collapsed
    self:UpdatePanelLayout()
  end)
  self.panel = panel
  self.content = content
  self.collapsed = true
  self:UpdatePanelLayout()
end

local function ReadItem(link, itemID)
  local info = {C_Item.GetItemInfo(link)}
  if not info[1] or type(info[11]) ~= "number" or type(info[14]) ~= "number" then
    C_Item.RequestLoadItemDataByID(itemID)
    return false
  end
  local class, bind = info[12], info[14]
  local herb = Resources.Matches(itemID, "herbs", class, info[13])
  local mineral = Resources.Matches(itemID, "mining", class, info[13])
  if herb == nil or mineral == nil then
    C_Item.RequestLoadItemDataByID(itemID)
    return false
  end
  local gear = class == 2 or class == 4
  local utilities = Auctionator and Auctionator.Utilities
  local bound = bind ~= 0 and bind ~= 2 and bind ~= 3
  local vendorable = info[11] > 0
  if utilities and utilities.IsBound then bound = utilities.IsBound(info)
  elseif C_Item.IsItemBindToAccountUntilEquip then bound = bound or C_Item.IsItemBindToAccountUntilEquip(link) end
  if utilities and utilities.IsVendorable then vendorable = utilities.IsVendorable(info) end
  return {
    id = itemID, name = info[1], link = link,
    bound = bound or info[3] == 0 or class == 12,
    herb = herb, mineral = mineral, resource = herb or mineral, variant = gear or class == 17,
    category = gear and "Gear" or (class == 5 or class == 7) and "Trade goods" or "Other",
    vendor = vendorable and math.floor(info[11]),
  }
end

local function MarketPrice(result, item)
  if item.auctionPrice == nil then
    local cached = not item.variant and result.byID[item.id]
    if cached then
      item.auctionPrice, item.raw, item.buy = cached.auctionPrice, cached.raw, cached.buy
    else
      item.auctionPrice, item.raw, item.buy = P.Quote(item.id, item.variant and item.link)
      if not item.variant then result.byID[item.id] = item end
    end
  end
  return item.auctionPrice
end

local function AddTotals(totals, count, vendor, auction, best, unpriced)
  totals.count = totals.count + count
  totals.vendor = totals.vendor + vendor
  totals.auction = totals.auction + auction
  totals.best = totals.best + best
  totals.unpriced = totals.unpriced + unpriced
end

-- Keep excluded quantities visible in the inspector without pricing them or rescanning on scope changes.
local function Pending(result, location, id, count, reason)
  result.pending = result.pending or {}
  local key = reason .. id
  local item = result.pending[key]
  if not item then
    local herb = Resources.Matches(id, "herbs")
    local mineral = Resources.Matches(id, "mining")
    item = {id = id, herb = herb, mineral = mineral, resource = herb or mineral, reason = reason}
    result.pending[key] = item
  end
  local field = location == result.bags and "bags" or "bank"
  item[field] = (item[field] or 0) + count
end

local function AddSlot(result, slot, location, link, count)
  if not slot.itemID then return true end
  if type(count) ~= "number" or count < 1 then
    return nil, "An item has no valid stack count. Let inventory updates finish and try again."
  end

  -- Share item data across containers, but check binding on each stack separately.
  local metadata = result.items
  local details = link and metadata[link]
  if not link then
    C_Item.RequestLoadItemDataByID(slot.itemID)
  elseif details == nil then
    details = ReadItem(link, slot.itemID)
    metadata[link] = details
  end
  if not details then
    result.missingData = result.missingData + count
    Pending(result, location, slot.itemID, count, "Loading")
    return true
  end
  if slot.isBound == nil and not details.bound then
    result.missingBinding = result.missingBinding + count
    Pending(result, location, slot.itemID, count, "Binding unknown")
    return true
  end

  local canAuction = not slot.isBound and not details.bound
  local row
  if details.vendor then
    row = canAuction and result.both or result.vendorOnly
  elseif canAuction then
    row = result.auctionOnly
  else
    return true
  end
  -- Retain counts alongside the exact quotes from this manual refresh. Never rescan on toggle.
  local field
  if location == result.bags then field = canAuction and "bags" or "boundBags"
  else field = canAuction and "bank" or "boundBank" end
  details[field] = (details[field] or 0) + count
  local price = canAuction and MarketPrice(result, details)
  local unpriced = canAuction and not price and count or 0
  local vendor = (details.vendor or 0) * count
  local auction = (price or 0) * count
  -- Pick the better sale price per stack, not after adding different items together.
  local best = math.max(vendor, auction)
  AddTotals(row, count, vendor, auction, best, unpriced)
  AddTotals(location, count, vendor, auction, best, unpriced)
  if location == result.bags and details.resource then
    if details.herb then result.bagHerbs = result.bagHerbs + auction end
    if details.mineral then result.bagMinerals = result.bagMinerals + auction end
    result.bagMaterials = result.bagMaterials + auction
  end
  return true
end

local function AddBag(result, item)
  return AddSlot(result, item, result.bags, item.hyperlink, item.stackCount)
end

local function AddBank(result, item)
  return AddSlot(result, item, result.bank, item.hyperlink, item.stackCount)
end

local function AddCachedBank(result, containers, tabbed)
  for _, container in pairs(containers) do
    local slots = container
    if tabbed then slots = container.slots end
    if type(slots) ~= "table" then
      return nil, "An inventory container snapshot is incomplete. Visit the bank and Refresh again."
    end
    for _, slot in pairs(slots) do
      local ok, message = AddSlot(result, slot, result.bank, slot.itemLink, slot.itemCount)
      if not ok then return nil, message end
    end
  end
  return true
end

local function NewTotals()
  return {count = 0, vendor = 0, auction = 0, best = 0, unpriced = 0}
end

function Module:CalculateValue()
  local api = Syndicator and Syndicator.API
  if not api or type(api.IsReady) ~= "function" or type(api.IsBagEventPending) ~= "function"
      or type(api.GetCurrentCharacter) ~= "function" or type(api.GetCharacter) ~= "function"
      or not Syndicator.Constants then
    return nil, "A compatible Syndicator installation is required."
  end
  if not api.IsReady() then
    return nil, "Syndicator inventory data is not ready."
  end
  if api.IsBagEventPending() then
    return nil, "Syndicator is updating inventory. Click Refresh again shortly."
  end
  local character = api.GetCurrentCharacter()
  local result = {
    character = character,
    items = {}, byID = {}, bank = NewTotals(),
    both = NewTotals(),
    vendorOnly = NewTotals(),
    auctionOnly = NewTotals(),
    bags = NewTotals(), bagHerbs = 0, bagMinerals = 0, bagMaterials = 0, missingData = 0, missingBinding = 0,
  }
  local ok, message = P.ScanBags(AddBag, result)
  if not ok then return nil, message end
  local tabbed = Syndicator.Constants.CharacterBankTabsActive
  local live, err = P.ScanBank(AddBank, result, tabbed)
  if err then return nil, err end
  result.liveBank = live
  if not live then
    local data = character and api.GetCharacter(character)
    local bank = data and data.bank
    if tabbed then bank = data and data.bankTabs end
    if type(bank) == "table" and next(bank) ~= nil then
      ok, message = AddCachedBank(result, bank, tabbed)
      if not ok then return nil, message end
    else
      result.bank = nil
    end
  end
  result.byID = nil
  if result.bank then
    local combined = {}
    for key, value in pairs(result.bags) do combined[key] = value + result.bank[key] end
    result.combined = combined
  end
  return result
end

function Module:Refresh()
  local result, message = self:CalculateValue()
  if not result then
    self.statusText:SetText("|cffff5555Refresh failed: " .. message .. "|r\nPrevious totals, if any, are unchanged.")
    self:UpdatePanelLayout()
    return
  end
  self.result = result
  result.refreshed = date("%H:%M:%S")
  local formatMoney = Auctionator and Auctionator.Utilities and Auctionator.Utilities.CreatePaddedMoneyString or addonTable.Harvest.Money
  for key, row in pairs(self.rows) do
    local values = result[key]
    row.label:SetText(values and ROW_LABELS[key] .. " (" .. values.count .. ")" or ROW_LABELS[key])
    row.vendor:SetText(values and key ~= "auctionOnly" and formatMoney(values.vendor) or "--")
    local auction = values and key ~= "vendorOnly" and formatMoney(values.auction) or "--"
    if values and values.unpriced > 0 then auction = auction .. "*" end
    row.auction:SetText(auction)
    row.best:SetText(values and formatMoney(values.best) or "--")
  end
  local notes = {
    (result.character or "Current character") .. " | Refreshed " .. result.refreshed .. " | Gross estimates.",
    "Bag market: herbs " .. formatMoney(result.bagHerbs) .. " · Minerals " .. formatMoney(result.bagMinerals),
    "Materials (no duplicates) " .. formatMoney(result.bagMaterials) .. " · Other " .. formatMoney(result.bags.auction - result.bagMaterials),
    result.liveBank and "Bank: live." or result.bank and "Bank: cached snapshot; visit the bank to update it." or "Bank not cached: visit your bank, then Refresh.",
  }
  local unpriced = result.both.unpriced + result.auctionOnly.unpriced
  if unpriced > 0 then
    notes[#notes + 1] = "* No market price for " .. unpriced .. " items; Best uses known vendor values."
  end
  if result.missingData > 0 or result.missingBinding > 0 then
    notes[#notes + 1] = "Excluded: " .. result.missingData .. " items need item data, " .. result.missingBinding .. " need binding data. Refresh again after data loads or a bank visit."
  end
  self.statusText:SetText(table.concat(notes, "\n"))
  self:UpdatePanelLayout()
  DrawDebug(self)
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("BagValue") end
