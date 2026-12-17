local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("GearDeals")
Module.displayName = "Gear Deals"
Module.description = "Browse the latest Auctionator full scan and save gear to a personal shopping list. Never buys or bids."

local AceGUI = LibStub("AceGUI-3.0")
local ESCAPE_FRAME = "FictiveFixesForeverGearDealsEscapeFrame"
local ALL_GEAR = "all"
table.insert(UISpecialFrames, ESCAPE_FRAME)
local SLOTS = {
  weapon = "All weapons", armor = "All armor",
  INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulder",
  INVTYPE_CLOAK = "Back", INVTYPE_CHEST = "Chest", INVTYPE_WRIST = "Wrist",
  INVTYPE_HAND = "Hands", INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs",
  INVTYPE_FEET = "Feet", INVTYPE_FINGER = "Ring", INVTYPE_TRINKET = "Trinket",
  INVTYPE_2HWEAPON = "Two-handed weapon", INVTYPE_WEAPON = "One-handed weapon",
  INVTYPE_RANGED = "Ranged weapon", INVTYPE_SHIELD = "Shield", INVTYPE_HOLDABLE = "Held in off-hand",
}
local GEAR_MENUS = {
  {key = "weapons", label = "Weapon types"},
  {key = "slots", label = "Gear slots and groups"},
  {key = "types", label = "Other gear types"},
}
local function GearSelections()
  return {weapons = {}, slots = {}, types = {}}
end

local function HasGearFilter(gear)
  return next(gear.slots) ~= nil or next(gear.weapons) ~= nil or next(gear.types) ~= nil
end

local STAT_MODES = {any = "Any selected", all = "All selected"}
local QUALITY_NAMES = {
  [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Artifact", "Heirloom",
}
local QUALITY_ORDER = {0, 1, 2, 3, 4, 5, 6, 7}

local function ColorQuality(quality, text)
  local qualityColor = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
  return qualityColor and qualityColor.color and qualityColor.color:WrapTextInColorCode(text) or text
end

local function TokenLabel(key)
  local localized = _G[key]
  if type(localized) == "string" and localized ~= "" then
    return localized
  end
  local token = key:gsub("^ITEM_MOD_", ""):gsub("^INVTYPE_", ""):gsub("_SHORT$", "")
  return (token:lower():gsub("_", " "):gsub("%a+", function(word)
    return word:sub(1, 1):upper() .. word:sub(2)
  end))
end

local function Key(link, quantity)
  return link .. "\t" .. quantity
end

local function FormatMoney(value)
  local formatter = Auctionator and Auctionator.Utilities and Auctionator.Utilities.CreatePaddedMoneyString
  local amount = math.abs(value)
  local text = formatter and formatter(amount)
    or ("%dg %02ds %02dc"):format(math.floor(amount / 10000), math.floor(amount / 100) % 100, amount % 100)
  return value < 0 and ("-" .. text) or text
end

Module.options = {
  type = "group",
  name = "Window",
  args = {
    open = {
      type = "execute",
      name = "Open Gear Deals",
      func = function() Module:Open() end,
    },
  },
}

function Module:OnInitialize()
  self.db = Addon.db:RegisterNamespace("GearDeals", {char = {cart = {}}})
  self.filters = {gear = GearSelections(), qualities = {}, stats = {}, statMode = "any", bisList = ALL_GEAR}
end

function Module:ConnectAuctionator()
  local bus = Auctionator and Auctionator.EventBus
  local events = Auctionator and Auctionator.FullScan and Auctionator.FullScan.Events
  local incremental = Auctionator and Auctionator.IncrementalScan and Auctionator.IncrementalScan.Events
  local fullEvent = events and events.ScanComplete
  local browseEvent = incremental and incremental.ScanComplete
  if bus and type(bus.Register) == "function" and type(bus.Unregister) == "function" and (fullEvent or browseEvent) then
    self.scanEvents = {fullEvent or browseEvent}
    if fullEvent and browseEvent and fullEvent ~= browseEvent then
      self.scanEvents[2] = browseEvent
    end
    self.scanBus, self.browseScanEvent = bus, browseEvent
    bus:Register(self, self.scanEvents)
    return true
  end
  return false
end

function Module:OnEnable()
  Addon:RegisterChatCommand("fffgear", function() self:Open() end)
  if not self:ConnectAuctionator() then
    self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "Auctionator" and self:ConnectAuctionator() then
    self:UnregisterEvent("ADDON_LOADED")
    self:RenderResults()
  end
end

function Module:OnDisable()
  Addon:UnregisterChatCommand("fffgear")
  if self.scanBus then
    self.scanBus:Unregister(self, self.scanEvents)
    self.scanBus, self.scanEvents, self.browseScanEvent = nil, nil, nil
  end
  if self.window then
    self.window:Hide()
  end
end

function Module:ReceiveEvent(event, scan)
  if not self.scanEvents or (event ~= self.scanEvents[1] and event ~= self.browseScanEvent) then
    return
  end
  if type(scan) ~= "table" then
    Addon:Print("Gear Deals did not receive listing data from the completed Auctionator scan.")
    return
  end

  local summary = event == self.browseScanEvent
  local listings, gear = {}, {}
  for _, row in pairs(scan) do
    local link
    local reference, quantity, buyout, itemID, level, suffix, key
    if summary then
      local itemKey = row.itemKey
      if itemKey and type(itemKey.itemID) == "number" and itemKey.itemID > 0
          and (itemKey.battlePetSpeciesID or 0) == 0 then
        itemID, level, suffix = itemKey.itemID, itemKey.itemLevel or 0, itemKey.itemSuffix or 0
        reference, quantity, buyout = itemID, 1, row.minPrice
        key = ("browse:%d:%d:%d"):format(itemID, level, suffix)
      end
    else
      local info = row.replicateInfo or row.auctionInfo
      link = row.itemLink
      if info and type(link) == "string" then
        reference, quantity, buyout = link, info[3], info[10]
      end
    end
    if reference and type(quantity) == "number" and quantity >= 1
        and type(buyout) == "number" and buyout > 0 then
      if gear[reference] == nil then
        local _, _, _, slot, _, classID = C_Item.GetItemInfoInstant(reference)
        local class = classID == Enum.ItemClass.Weapon and "weapon"
          or classID == Enum.ItemClass.Armor and "armor" or "other"
        gear[reference] = slot and slot ~= "" and slot ~= "INVTYPE_NON_EQUIP"
          and slot ~= "INVTYPE_BAG" and slot ~= "INVTYPE_QUIVER"
          and {class = class, slot = slot} or false
      end
      local item = gear[reference]
      if item then
        key = key or Key(link, quantity)
        if not listings[key] or buyout < listings[key].buyout then
          listings[key] = {
            link = link, itemID = itemID, level = level, suffix = suffix,
            quantity = quantity, buyout = buyout, class = item.class,
            slot = item.slot,
          }
        end
      end
    end
  end

  self.db.char.snapshot = {time = time(), listings = listings, summary = summary}
  self.metadataSnapshot, self.itemMetadata = nil, nil
  self.results, self.searchNote, self.gearChoices, self.statChoices = nil, nil, nil, nil
  if self.mode ~= "cart" then
    self.firstResult = 1
  end
  if self.list and self.mode == "results" then
    self:Search()
  else
    self:RenderResults()
  end
end

local function HasStat(value)
  return type(value) == "number" and value ~= 0
end

local function MatchesStats(stats, selected, mode)
  if not next(selected) then return true end
  if not stats then return false end
  for key in pairs(selected) do
    local present = HasStat(stats[key])
    if mode == "all" and not present then return false end
    if mode ~= "all" and present then return true end
  end
  return mode == "all"
end

local function ReadLimit(text)
  if not text or not text:find("%S") then
    return nil
  end
  local value = tonumber(text)
  if not value or value < 0 or value == math.huge then
    return nil, true
  end
  return value
end

local function BrowseVariantName(listing)
  if not listing.itemID or listing.suffix == 0 then return end
  if not listing.variantName and C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
    local info = C_AuctionHouse.GetItemKeyInfo({
      itemID = listing.itemID, itemLevel = listing.level,
      itemSuffix = listing.suffix, battlePetSpeciesID = 0,
    })
    if info and type(info.itemName) == "string" and info.itemName ~= "" then
      listing.variantName = info.itemName
    end
  end
  return listing.variantName
end

local function ReadItem(listing, getStats, cached)
  -- Keep resolved metadata for this scan even if the client drops its cached item data.
  if cached and not cached.baseItem then
    if not cached.stats and getStats then cached.stats = getStats(cached.link) end
    return cached
  end

  -- A summary link can be shared by multiple auction keys. Only trust the key's tooltip.
  local link = not listing.itemID and listing.link
  if listing.itemID and C_TooltipInfo and C_TooltipInfo.GetItemKey then
    local tooltip = C_TooltipInfo.GetItemKey(listing.itemID, listing.level, listing.suffix)
    if tooltip and tooltip.hyperlink and C_Item.GetItemInfoInstant(tooltip.hyperlink) == listing.itemID then
      link = tooltip.hyperlink
    end
  end
  if cached and not link and (cached.stats or listing.suffix ~= 0 or not getStats) then return cached end
  local reference = link or listing.itemID
  local info = {C_Item.GetItemInfo(reference)}
  local requiredLevel = info[5]
  if not info[1] or type(info[11]) ~= "number" or type(requiredLevel) ~= "number" then
    local itemID = listing.itemID or C_Item.GetItemInfoInstant(reference)
    if itemID then C_Item.RequestLoadItemDataByID(itemID) end
    return cached or false
  end

  local isVendorable = Auctionator and Auctionator.Utilities and Auctionator.Utilities.IsVendorable
  -- A base item's stats may be wrong for an unresolved suffix or item level.
  local baseItemLevel = not link and listing.suffix == 0 and C_Item.GetDetailedItemLevelInfo(reference)
  local canReadStats = link or (baseItemLevel and (listing.level == 0 or listing.level == baseItemLevel))
  local item = {
    name = info[1], link = link or info[2] or ("item:" .. listing.itemID), requiredLevel = requiredLevel,
    linkName = link and link:match("|Hitem:[^|]+|h%[(.-)%]|h"),
    quality = info[3],
    subtype = info[7] or "", vendor = (not isVendorable or isVendorable(info)) and info[11] or 0,
    stats = getStats and canReadStats and getStats(link or info[2] or reference),
    baseItem = not link,
  }
  if cached and item.baseItem then
    cached.stats = item.stats
    return cached
  end
  return item
end

local function MatchesBiSPick(pick, name)
  repeat
    if not pick.suffix or addonTable.BiS.Catalog.HasSuffix(name, pick.suffix) then return true end
    pick = pick.nextItemPick
  until not pick
  return false
end

function Module:FindDeals(filters)
  local minRequiredLevel, badMin = ReadLimit(filters.minRequiredLevel)
  local maxRequiredLevel, badMax = ReadLimit(filters.maxRequiredLevel)
  local maxLoss, badLoss = ReadLimit(filters.maxLoss)
  if badMin or badMax or (minRequiredLevel and minRequiredLevel % 1 ~= 0)
      or (maxRequiredLevel and maxRequiredLevel % 1 ~= 0) then
    return nil, "Required levels must be non-negative whole numbers."
  elseif minRequiredLevel and maxRequiredLevel and minRequiredLevel > maxRequiredLevel then
    return nil, "Minimum required level cannot exceed maximum required level."
  elseif badLoss then
    return nil, "Maximum loss must be a non-negative gold amount (e.g. 0.25 for 25s)."
  end
  local snapshot = self.db.char.snapshot
  if not snapshot then
    return nil, "Run an Auctionator full scan while Gear Deals is enabled."
  end
  if self.metadataSnapshot ~= snapshot then
    self.metadataSnapshot, self.itemMetadata = snapshot, {}
  end

  local query = (filters.query or ""):match("^%s*(.-)%s*$"):lower()
  local lossLimit = maxLoss and math.floor(maxLoss * 10000 + 0.000001)
  local getStats = C_Item.GetItemStats or GetItemStats
  local selected = filters.stats
  if next(selected) and not getStats then
    return nil, "This client does not expose gear stats to addons."
  end
  local results, missing, metadata, summaryDeals = {}, 0, {}, {}
  local gearChoices, statChoices = GearSelections(), {}
  local gear = filters.gear
  local hasGearFilter = HasGearFilter(gear)
  local qualities = filters.qualities
  local hasQualityFilter = qualities and next(qualities)
  local bisList = filters.bisList
  local bisItems = bisList and bisList ~= ALL_GEAR and addonTable.BiS.Catalog.GetCatalog(bisList).items
  for key, listing in pairs(snapshot.listings) do
    if SLOTS[listing.class] then
      gearChoices.slots[listing.class] = SLOTS[listing.class]
    end
    if not gearChoices.slots[listing.slot] then
      gearChoices.slots[listing.slot] = _G[listing.slot] or SLOTS[listing.slot] or TokenLabel(listing.slot)
    end
    local itemKey = listing.itemID and key or listing.link
    local item = metadata[itemKey]
    if item == nil then
      item = ReadItem(listing, getStats, self.itemMetadata[itemKey])
      if item then
        self.itemMetadata[itemKey] = item
        if item.stats then
          for stat, value in pairs(item.stats) do
            if type(stat) == "string" and HasStat(value) and not statChoices[stat] then
              statChoices[stat] = TokenLabel(stat)
            end
          end
        end
      end
      metadata[itemKey] = item
    end
    local typeMenu = listing.class == "weapon" and "weapons" or "types"
    local subtype = item and item.subtype
    local variantName = item and BrowseVariantName(listing)
    if subtype and subtype ~= "" then
      gearChoices[typeMenu][subtype] = subtype
    end
    local bisPick = bisItems and bisItems[listing.itemID or C_Item.GetItemInfoInstant(listing.link)]
    local inBiSScope = not bisItems or bisPick
    if inBiSScope and (not hasGearFilter or gear.slots[listing.class] or gear.slots[listing.slot]
        or (subtype and gear[typeMenu][subtype])) then
      if not item or (next(selected) and not item.stats) then
        missing = missing + 1
      elseif item.vendor > 0 and (not hasQualityFilter or qualities[item.quality])
          and (not bisPick or MatchesBiSPick(bisPick, variantName or item.linkName or (not item.baseItem and item.name)))
          and MatchesStats(item.stats, selected, filters.statMode)
          and (not minRequiredLevel or item.requiredLevel >= minRequiredLevel)
          and (not maxRequiredLevel or item.requiredLevel <= maxRequiredLevel)
          and (query == "" or item.name:lower():find(query, 1, true)
            or (variantName and variantName:lower():find(query, 1, true))
            or (item.linkName and item.linkName:lower():find(query, 1, true))
            or item.subtype:lower():find(query, 1, true)) then
        local vendor = item.vendor * listing.quantity
        local loss = listing.buyout - vendor
        if not lossLimit or loss <= lossLimit then
          local deal = {
            key = key, link = item.link, name = variantName or item.linkName or item.name, requiredLevel = item.requiredLevel,
            nameOverride = variantName and variantName ~= item.linkName and variantName or nil,
            quality = item.quality,
            subtype = item.subtype, quantity = listing.quantity, buyout = listing.buyout,
            vendor = vendor, loss = loss, time = snapshot.time,
            summary = snapshot.summary, baseItem = item.baseItem,
            itemKey = listing.itemID and {
              itemID = listing.itemID, itemLevel = listing.level,
              itemSuffix = listing.suffix, battlePetSpeciesID = 0,
            },
          }
          if snapshot.summary then
            -- Multiple browse keys can resolve to the same tooltip. Keep unresolved
            -- estimates separate from confirmed variants so they cannot undercut them.
            local group = item.baseItem and ("base:%d:%d"):format(listing.itemID, listing.level)
              or (item.link:match("|H(item:[^|]+)|h") or item.link)
            if variantName and variantName ~= item.name then
              group = group .. "\t" .. variantName
            end
            local best = summaryDeals[group]
            if not best or deal.buyout < best.buyout or (deal.buyout == best.buyout and key < best.key) then
              summaryDeals[group] = deal
            end
          else
            results[#results + 1] = deal
          end
        end
      end
    elseif inBiSScope and not item and next(gear[typeMenu]) then
      missing = missing + 1
    end
  end
  for _, deal in pairs(summaryDeals) do results[#results + 1] = deal end
  table.sort(results, function(a, b)
    if a.loss ~= b.loss then return a.loss < b.loss end
    if a.buyout ~= b.buyout then return a.buyout < b.buyout end
    return a.key < b.key
  end)
  return results, nil, missing, gearChoices, statChoices
end

function Module:Search()
  local results, message, missing, gearChoices, statChoices = self:FindDeals(self.filters)
  self.results, self.firstResult = results, 1
  self.searchNote = message
  if results then
    self.gearChoices, self.statChoices = gearChoices, statChoices
  end
  if results and missing > 0 then
    self.searchNote = ("%d candidates lack item or variant stat data. Results may change as data becomes available."):format(missing)
  end
  self:UpdateFilterMenus()
  self:RenderResults()
end

local function SelectionText(dropdown, selection, emptyText)
  local count, first = 0, nil
  for _, label in pairs(selection) do
    count, first = count + 1, label
  end
  dropdown:SetText(count == 0 and emptyText or count == 1 and first or ("%d selected"):format(count))
end

function Module:UpdateFilterMenus()
  if not self.gearDropdowns then return end
  local gear = self.gearChoices or GearSelections()
  for _, menu in ipairs(GEAR_MENUS) do
    local dropdown = self.gearDropdowns[menu.key]
    local selected, choices, order, stale = self.filters.gear[menu.key], {}, {}, {}
    for key, label in pairs(gear[menu.key]) do choices[key] = label end
    for key, label in pairs(selected) do
      if not choices[key] then
        choices[key], stale[key] = label .. " (not in scan)", label
      end
    end
    for key in pairs(choices) do order[#order + 1] = key end
    table.sort(order, function(a, b)
      if choices[a] == choices[b] then return a < b end
      return choices[a] < choices[b]
    end)
    dropdown:SetList(choices, order)
    dropdown:SetUserData("staleGear", stale)
    for key in pairs(selected) do dropdown:SetItemValue(key, true) end
    SelectionText(dropdown, selected, "None selected")
    dropdown:SetDisabled(#order == 0)
  end
  self.clearGearButton:SetDisabled(not HasGearFilter(self.filters.gear))
  local stats = self.statChoices or {}
  for key in pairs(self.filters.stats) do
    if not stats[key] then stats[key] = TokenLabel(key) .. " (not in scan)" end
  end
  self.statDropdown:SetList(stats)
  for key in pairs(self.filters.stats) do self.statDropdown:SetItemValue(key, true) end
  if not next(self.filters.stats) then self.statDropdown:SetText("Any stats") end
  self.statDropdown:SetDisabled(not next(stats))
end

function Module:AddToCart(deal)
  local cart = self.db.char.cart
  if not cart[deal.key] then
    cart[deal.key] = deal
    self:RenderResults()
  end
end

function Module:RemoveFromCart(key)
  self.db.char.cart[key] = nil
  self:RenderResults()
end

local ACCENT = "ffb463"
local PROFIT = "a6df9e"
local MUTED = "aab6c6"
local function Tint(color, text)
  return "|cff" .. color .. text .. "|r"
end

local function ItemDisplayName(deal)
  local isHyperlink = deal.link:find("|Hitem:", 1, true)
  local name = deal.nameOverride or (isHyperlink and deal.link or deal.name)
  local linkColor = deal.link:match("^(|c%x%x%x%x%x%x%x%x)|Hitem:")
  if linkColor then return deal.nameOverride and (linkColor .. name .. "|r") or deal.link end

  local quality = deal.quality or select(3, C_Item.GetItemInfo(deal.link))
  return ColorQuality(quality, name)
end

local ACTION_STYLE = {
  primary = {0.50, 0.24, 0.08},
  current = {0.32, 0.16, 0.07},
  secondary = {0.13, 0.17, 0.22},
}
local ACTION_WIDGET = "FictiveFixesForeverGearAction"
AceGUI:RegisterWidgetType(ACTION_WIDGET, function()
  local frame = CreateFrame("Button", nil, UIParent)
  local border = frame:CreateTexture(nil, "BACKGROUND", nil, -2)
  border:SetAllPoints()
  local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
  fill:SetPoint("TOPLEFT", 1, -1)
  fill:SetPoint("BOTTOMRIGHT", -1, 1)
  local hover = frame:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(1, 0.72, 0.40, 0.18)
  frame:SetHighlightTexture(hover)
  local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetAllPoints()
  text:SetJustifyH("CENTER")
  text:SetJustifyV("MIDDLE")
  local widget = {frame = frame, type = ACTION_WIDGET}
  function widget:SetDisabled(disabled)
    if disabled then frame:Disable() else frame:Enable() end
    local style = self.style or "secondary"
    local color = ACTION_STYLE[style]
    fill:SetColorTexture(color[1], color[2], color[3], 1)
    if style == "primary" or style == "current" then
      border:SetColorTexture(0.85, 0.49, 0.22, 1)
    else
      border:SetColorTexture(0.26, 0.32, 0.39, 1)
    end
    if disabled and style ~= "current" then
      text:SetTextColor(0.61, 0.67, 0.74)
    else
      text:SetTextColor(0.94, 0.98, 1)
    end
  end
  function widget:OnAcquire()
    self.style = "secondary"
    self:SetHeight(26)
    self:SetWidth(90)
    self:SetDisabled(false)
  end
  function widget:SetText(value) text:SetText(value) end
  frame:SetScript("OnClick", function()
    AceGUI:ClearFocus()
    widget:Fire("OnClick")
  end)
  return AceGUI:RegisterAsWidget(widget)
end, 1)

local function Button(parent, label, width, callback, style)
  local button = AceGUI:Create(ACTION_WIDGET)
  button.style = style
  button:SetDisabled(style == "current")
  button:SetText(label)
  button:SetWidth(width)
  button:SetCallback("OnClick", callback)
  parent:AddChild(button)
  return button
end

local function Label(parent, text, width, font)
  local label = AceGUI:Create("Label")
  if width then label:SetRelativeWidth(width) else label:SetFullWidth(true) end
  if font then label:SetFontObject(font) end
  label:SetText(text)
  parent:AddChild(label)
  return label
end

local function Group(parent, layout)
  local group = AceGUI:Create("SimpleGroup")
  group:SetFullWidth(true)
  group:SetLayout(layout)
  parent:AddChild(group)
  return group
end

local function Section(parent, title, detail)
  Label(parent, " ")
  Label(parent, Tint(ACCENT, title), nil, GameFontHighlight)
  if detail then Label(parent, Tint(MUTED, detail)) end
end

function Module:BuildWindow()
  local window = self.body
  self:HideItemTooltip()
  window:ReleaseChildren()
  window:SetScroll(0)
  self.gearDropdowns, self.clearGearButton, self.statDropdown = nil, nil, nil
  local nav = Group(window, "Flow")
  Button(nav, "Gear results", 116, function()
    self.mode, self.firstResult = "results", 1
    self:BuildWindow()
  end, self.mode == "results" and "current")
  Label(nav, " ", 0.015)
  Button(nav, "Shopping list", 126, function()
    self.mode, self.firstResult = "cart", 1
    self:BuildWindow()
  end, self.mode == "cart" and "current")

  if self.mode == "results" then
    Section(window, "Find an upgrade", "Filter by the character level needed to equip the gear. Leave fields blank for no limit.")
    local basics = Group(window, "Flow")
    local function Edit(key, label, width)
      local input = AceGUI:Create("EditBox")
      input:SetLabel(label)
      input:SetRelativeWidth(width)
      input:DisableButton(true)
      input:SetText(self.filters[key] or "")
      input:SetCallback("OnTextChanged", function(_, _, value) self.filters[key] = value end)
      input:SetCallback("OnEnterPressed", function() self:Search() end)
      local editbox = input.editbox
      if not editbox.fffGearDealsEscapeHook then
        -- AceGUI consumes Escape in a focused edit box before WoW can close the window.
        editbox:HookScript("OnEscapePressed", function(frame)
          local active = self.window
          while active and frame do
            if frame == active.frame then
              active:Hide()
              return
            end
            frame = frame:GetParent()
          end
        end)
        editbox.fffGearDealsEscapeHook = true
      end
      basics:AddChild(input)
    end
    local function Dropdown(parent, key, label, values, width, order, searchOnChange)
      local dropdown = AceGUI:Create("Dropdown")
      dropdown:SetLabel(label)
      dropdown:SetRelativeWidth(width)
      dropdown:SetList(values, order)
      dropdown:SetValue(self.filters[key])
      dropdown:SetCallback("OnValueChanged", function(_, _, value)
        self.filters[key] = value
        if searchOnChange then self:Search() end
      end)
      parent:AddChild(dropdown)
    end
    Edit("query", "Item name or type", 0.39)
    Edit("minRequiredLevel", "Min. required level", 0.20)
    Edit("maxRequiredLevel", "Max. required level", 0.20)
    Edit("maxLoss", "Max. loss (gold)", 0.20)
    Section(window, "Gear and stats", "Gear matches any checked type or slot. Set max. loss to 0 for break-even or better.")
    local gearRow = Group(window, "Flow")
    self.gearDropdowns = {}
    for _, menu in ipairs(GEAR_MENUS) do
      local key = menu.key
      local dropdown = AceGUI:Create("Dropdown")
      dropdown:SetLabel(menu.label)
      dropdown:SetRelativeWidth(0.28)
      dropdown:SetMultiselect(true)
      dropdown:SetCallback("OnValueChanged", function(widget, _, choice, checked)
        local gear = self.filters.gear
        local choices = self.gearChoices and self.gearChoices[key]
        local label = (choices and choices[choice]) or widget:GetUserData("staleGear")[choice]
        gear[key][choice] = checked and label or nil
        self.clearGearButton:SetDisabled(not HasGearFilter(gear))
      end)
      dropdown:SetCallback("OnClosed", function(widget)
        SelectionText(widget, self.filters.gear[key], "None selected")
      end)
      self.gearDropdowns[key] = dropdown
      gearRow:AddChild(dropdown)
    end
    self.clearGearButton = Button(gearRow, "Clear gear", 82, function()
      self.filters.gear = GearSelections()
      self:Search()
    end)
    local statRow = Group(window, "Flow")
    local quality = AceGUI:Create("Dropdown")
    quality:SetLabel("Item rarity")
    quality:SetRelativeWidth(0.23)
    quality:SetMultiselect(true)
    local qualityLabels = {}
    for _, value in ipairs(QUALITY_ORDER) do
      qualityLabels[value] = ColorQuality(value, _G["ITEM_QUALITY" .. value .. "_DESC"] or QUALITY_NAMES[value])
    end
    quality:SetList(qualityLabels, QUALITY_ORDER)
    local selected = self.filters.qualities
    for value in pairs(selected) do quality:SetItemValue(value, true) end
    SelectionText(quality, selected, "Any rarity")
    quality:SetCallback("OnValueChanged", function(_, _, value, checked)
      selected[value] = checked and qualityLabels[value] or nil
    end)
    quality:SetCallback("OnClosed", function(widget)
      SelectionText(widget, selected, "Any rarity")
    end)
    statRow:AddChild(quality)
    local stats = AceGUI:Create("Dropdown")
    self.statDropdown = stats
    stats:SetLabel("Stats (select any number)")
    stats:SetRelativeWidth(0.29)
    stats:SetMultiselect(true)
    stats:SetCallback("OnValueChanged", function(_, _, key, checked)
      self.filters.stats[key] = checked and true or nil
    end)
    statRow:AddChild(stats)
    Dropdown(statRow, "statMode", "Match stats", STAT_MODES, 0.20)
    local searchRow = Group(window, "Flow")
    local bisLabels, bisOrder = {[ALL_GEAR] = "All gear"}, {ALL_GEAR}
    for _, key in ipairs(addonTable.BiS.Catalog.packs) do
      local pack = addonTable.BiSGuides[key]
      bisLabels[key] = pack.spec .. " " .. pack.className
      bisOrder[#bisOrder + 1] = key
    end
    Dropdown(searchRow, "bisList", "Items in BiS list", bisLabels, 0.42, bisOrder, true)
    Label(searchRow, " ", 0.02)
    Button(searchRow, "Search", 116, function() self:Search() end, "primary")
  else
    Section(window, "Saved gear", "Saved scan prices are not live. Verify the listing and buy manually in your auction addon.")
  end

  self.list = Group(window, "List")
  if self.mode == "results" and self.db.char.snapshot and not self.results then
    self:Search()
  else
    self:UpdateFilterMenus()
    self:RenderResults()
  end
end

function Module:RenderResults(backward)
  if not self.list then return end
  local list = self.list
  self:HideItemTooltip()
  list:ReleaseChildren()
  local cart = self.db.char.cart
  local entries
  if self.mode == "cart" then
    entries = {}
    for _, deal in pairs(cart) do entries[#entries + 1] = deal end
    table.sort(entries, function(a, b)
      return a.name == b.name and a.key < b.key or a.name < b.name
    end)
    if #entries == 0 then
      Label(list, "Your shopping list is empty. Add gear from the results.")
    end
  else
    local snapshot = self.db.char.snapshot
    if snapshot then
      Section(list, "Scan results", date("%Y-%m-%d %H:%M", snapshot.time) .. "  |  "
        .. (snapshot.summary and "Summary scan: minimum price per item, not an individual listing."
          or "Listing scan: totals include the full stack."))
      if snapshot.summary then
        Label(list, Tint(MUTED, "For exact stats on random enchants, enable Auctionator > Advanced > "
          .. "Use alternate slower scan mode by default, then run a full scan."))
      end
    else
      Section(list, "Scan results")
    end
    if self.searchNote then
      Label(list, Tint(MUTED, self.searchNote))
    elseif not snapshot then
      Label(list, self.scanBus and "No snapshot yet. Run an Auctionator full scan."
        or "Enable a compatible Auctionator version to capture new full scans.")
    elseif not self.results then
      Label(list, "Click Search to filter the latest capture.")
    end
    entries = self.results or {}
    if self.results and #entries == 0 then
      Label(list, "No matching gear. Try changing the BiS list or widening the other filters.")
    end
  end

  if #entries == 0 then
    self.body:DoLayout()
    return
  end
  local columns = {0.37, 0.16, 0.16, 0.16, 0.14}
  local header = Group(list, "Flow")
  for i, title in ipairs({"ITEM", "AUCTION", "VENDOR", "COST TO USE", "LIST"}) do
    Label(header, Tint(MUTED, title), columns[i])
  end
  local function Price(parent, value, caption, width, color)
    Label(parent, Tint(color or "eef3fa", FormatMoney(value)) .. "\n" .. Tint(MUTED, caption), width)
  end
  local function ResultRow(deal)
    local row = AceGUI:Create("SimpleGroup")
    row:SetFullWidth(true)
    row:SetWidth(list.frame:GetWidth())
    row:SetLayout("Flow")
    local name = AceGUI:Create("InteractiveLabel")
    name:SetWidth(260)
    name:SetRelativeWidth(columns[1])
    local itemText = ItemDisplayName(deal)
    local requiredLevel = deal.requiredLevel
    if requiredLevel == nil and self.mode == "cart" then
      requiredLevel = select(5, C_Item.GetItemInfo(deal.link))
    end
    local levelText = requiredLevel == 0 and "No level requirement"
      or (requiredLevel and ("Requires level %d"):format(requiredLevel) or "Required level unknown")
    local detail = levelText .. "  |  " .. deal.subtype
    if self.mode == "cart" then detail = detail .. "  |  " .. date("%m-%d %H:%M", deal.time) end
    local icon = select(5, C_Item.GetItemInfoInstant(deal.link))
    if icon then
      name:SetImageSize(26, 26)
      name:SetImage(icon, 0.08, 0.92, 0.08, 0.92)
    end
    name:SetFontObject(GameFontHighlight)
    name:SetText(itemText .. (deal.quantity > 1 and (" x" .. deal.quantity) or "")
      .. "\n" .. Tint(MUTED, detail))
    name:SetCallback("OnEnter", function(widget)
      self.tooltipOwner = widget.frame
      GameTooltip:SetOwner(widget.frame, "ANCHOR_CURSOR")
      local itemKey = deal.itemKey
      if itemKey and GameTooltip.SetItemKey then
        -- Browse results can have a variant tooltip even when their hyperlink is only the base item.
        local getRequiredLevel = C_AuctionHouse and C_AuctionHouse.GetItemKeyRequiredLevel
        local requiredLevel = getRequiredLevel and getRequiredLevel(itemKey)
        GameTooltip:SetItemKey(itemKey.itemID, itemKey.itemLevel, itemKey.itemSuffix, requiredLevel)
        if itemKey.itemSuffix ~= 0 then
          GameTooltip:AddLine("Auction group only. Exact enchant stats require a listing scan.", 1, 0.82, 0, true)
        end
      elseif deal.summary and deal.baseItem then
        GameTooltip:SetText(deal.name)
        GameTooltip:AddLine("Exact item tooltip unavailable.", 1, 0.82, 0, true)
      else
        GameTooltip:SetHyperlink(deal.link)
      end
      GameTooltip:Show()
    end)
    name:SetCallback("OnLeave", function() self:HideItemTooltip() end)
    row:AddChild(name)
    Price(row, deal.buyout, deal.summary and "Min price" or "Buyout", columns[2])
    Price(row, deal.vendor, deal.baseItem and "Base vendor" or "Sell value", columns[3])
    Price(row, deal.loss, deal.loss < 0 and "Profit" or deal.loss == 0 and "Break-even" or "Net cost",
      columns[4], deal.loss <= 0 and PROFIT or "f6cb90")
    local button
    if self.mode == "cart" then
      button = Button(row, "Remove", 88, function() self:RemoveFromCart(deal.key) end)
    else
      button = Button(row, cart[deal.key] and "On list" or "Add to list", 88, function() self:AddToCart(deal) end)
      button:SetDisabled(cart[deal.key] ~= nil)
    end
    button:SetRelativeWidth(columns[5])
    row:DoLayout()
    return row
  end
  local footer = Group(list, "Flow")
  local first = math.min(self.firstResult, #entries)
  local last = first
  local count = Label(footer, Tint(MUTED, ("%d-%d of %d items"):format(first, last, #entries)), 0.45)
  local previous = Button(footer, "Previous", 84, function()
    self.firstResult = first - 1
    self:RenderResults(true)
    self.body:SetScroll(0)
  end)
  Label(footer, " ", 0.015)
  local nextPage = Button(footer, "Next", 84, function()
    self.firstResult = last + 1
    self:RenderResults()
    self.body:SetScroll(0)
  end)
  self.body:DoLayout()
  -- Measure the live layout so wrapped labels, filters and the footer count toward the budget.
  local room = self.body.scrollframe:GetHeight() - self.body.content:GetHeight() - 2
  local before = footer
  local step = backward and -1 or 1
  local placed = false
  for index = first, backward and 1 or #entries, step do
    local row = ResultRow(entries[index])
    local height = row.frame:GetHeight()
    if height > room then
      AceGUI:Release(row)
      break
    end
    list:AddChild(row, before)
    room = room - height
    placed = true
    if backward then
      first, before = index, row
    else
      last = index
    end
    if room <= 0 then break end
  end
  self.firstResult = first
  count:SetText(Tint(MUTED, placed and ("%d-%d of %d items"):format(first, last, #entries)
    or "Make the window taller to see results."))
  previous:SetDisabled(not placed or first == 1)
  nextPage:SetDisabled(not placed or last == #entries)
  self.body:DoLayout()
end

function Module:HideItemTooltip()
  if self.tooltipOwner and GameTooltip:GetOwner() == self.tooltipOwner then
    GameTooltip:Hide()
  end
  self.tooltipOwner = nil
end

local function ShowWindowBackground(frame)
  local background = frame.fffGearDealsBackground
  if not background then
    local base = frame:CreateTexture(nil, "BACKGROUND", nil, -2)
    base:SetPoint("TOPLEFT", 8, -8)
    base:SetPoint("BOTTOMRIGHT", -8, 8)
    base:SetColorTexture(0.055, 0.073, 0.10, 1)

    local texture = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    texture:SetAllPoints(base)
    texture:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock")
    texture:SetHorizTile(true)
    texture:SetVertTile(true)
    texture:SetAlpha(0.12)
    background = {base, texture}
    frame.fffGearDealsBackground = background
  end
  for _, region in ipairs(background) do region:Show() end
end

function Module:Open()
  if not self:IsEnabled() then
    Addon:Print("Enable Gear Deals under /fff > Modules first.")
    return
  end
  if self.window then
    self.window:Show()
    return
  end
  local window = AceGUI:Create("Frame")
  ShowWindowBackground(window.frame)
  window:SetTitle("Gear Deals")
  window:SetStatusText("Read-only   |   Auctionator scan data")
  window:SetLayout("Fill")
  window:SetWidth(800)
  window:SetHeight(650)
  local resizeBounds
  if window.frame.GetResizeBounds then
    resizeBounds = {window.frame:GetResizeBounds()}
    window.frame:SetResizeBounds(690, 360)
  end
  window:SetCallback("OnClose", function(widget)
    self:HideItemTooltip()
    _G[ESCAPE_FRAME] = nil
    widget.frame.fffGearDealsOnResize = nil
    if resizeBounds then widget.frame:SetResizeBounds(unpack(resizeBounds)) end
    -- AceGUI can reuse this frame for an unrelated window.
    for _, region in ipairs(widget.frame.fffGearDealsBackground) do region:Hide() end
    self.window, self.list, self.gearDropdowns, self.clearGearButton, self.statDropdown = nil, nil, nil, nil, nil
    self.body = nil
    AceGUI:Release(widget)
  end)
  self.window = window
  _G[ESCAPE_FRAME] = window.frame
  self.body = AceGUI:Create("ScrollFrame")
  self.body:SetLayout("List")
  window:AddChild(self.body)
  self.mode, self.firstResult = "results", 1
  if not window.frame.fffGearDealsResizeHook then
    window.frame:HookScript("OnSizeChanged", function(frame)
      if frame.fffGearDealsOnResize then frame.fffGearDealsOnResize() end
    end)
    window.frame.fffGearDealsResizeHook = true
  end
  local pending, refresh
  refresh = function()
    if pending then return end
    pending = true
    C_Timer.After(0, function()
      pending = false
      if window.frame.fffGearDealsOnResize == refresh then self:RenderResults() end
    end)
  end
  window.frame.fffGearDealsOnResize = refresh
  self:BuildWindow()
end
