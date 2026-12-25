-- Compares Alchemy craft profits and herb prices in a searchable, sortable panel.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("AlchemyProfits")
local Catalog = addonTable.AlchemyCatalog
local Pricing = addonTable.Pricing

Module.displayName = "Alchemy profits"
Module.description = "Compare auction sale prices with the lowest auction or vendor reagent cost and estimate the net from crafting and selling each recipe."

local PANEL_WIDTH = 1180
local PANEL_HEIGHT = 620
local PANEL_MIN_WIDTH = 900
local PANEL_MIN_HEIGHT = 260
local RESIZE_HANDLE_SIZE = 14
local SCROLLBAR_SPACE = 26
local RECIPE_ROW_HEIGHT = 26
local WRAPPED_RECIPE_ROW_HEIGHT = 36
local HERB_ROW_HEIGHT = 24
local PROFIT_COLUMN_WIDTH = 145
local HEADER_HEIGHT = 28
local COLUMN_HEADER_HEIGHT = 20
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Herb_01"
local RECIPES = Catalog.recipes
local RECIPE_INFO = {}
local HERBS = {}

local seenHerbs = {}
for _, recipe in ipairs(RECIPES) do
  for _, ingredient in ipairs(recipe.ingredients) do
    local item = Catalog.ingredients[ingredient.itemID]
    if item and item.herb and not seenHerbs[ingredient.itemID] then
      seenHerbs[ingredient.itemID] = true
      HERBS[#HERBS + 1] = {itemID = ingredient.itemID, data = item}
    end
  end
end

local function GetSettings()
  local settings = Module.db.profile
  settings.favorites = settings.favorites or {}
  settings.favorites.crafts = settings.favorites.crafts or {}
  settings.favorites.herbs = settings.favorites.herbs or {}
  if settings.showPanel == nil then settings.showPanel = true end
  if settings.showHerbs == nil then settings.showHerbs = false end
  if settings.favoritesOnTop == nil then settings.favoritesOnTop = false end
  if settings.sortKey ~= "name" and settings.sortKey ~= "profit" then settings.sortKey = "name" end
  if settings.sortDescending == nil then settings.sortDescending = false end
  settings.herbSort = settings.herbSort or {sortKey = "name", sortDescending = false}
  if settings.panelScale == nil then settings.panelScale = 1 end
  settings.position = settings.position or {point = "CENTER", relativePoint = "CENTER", x = 0, y = 0}
  return settings
end

local function CreateText(parent, template)
  local text = parent:CreateFontString(nil, "OVERLAY", template)
  text:SetWordWrap(false)
  return text
end

local function CreateTextButton(parent, width, text)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, 18)
  button.label = CreateText(button, "GameFontHighlightSmall")
  button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.label:SetJustifyH("CENTER")
  button.label:SetText(text)
  button.label:SetTextColor(0.9, 0.9, 0.9)
  button:SetScript("OnEnter", function(self)
    if self:IsEnabled() then self.label:SetTextColor(1, 0.82, 0.2) end
  end)
  button:SetScript("OnLeave", function(self)
    local color = self:IsEnabled() and 0.9 or 0.5
    self.label:SetTextColor(color, color, color)
  end)
  return button
end

local function FormatMoney(value)
  if type(value) ~= "number" then return "—" end
  local amount = math.floor(value + 0.5)
  local gold = math.floor(amount / 10000)
  local silver = math.floor((amount % 10000) / 100)
  local copper = amount % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. "g" end
  if silver > 0 then parts[#parts + 1] = silver .. "s" end
  if copper > 0 or #parts == 0 then parts[#parts + 1] = copper .. "c" end
  return table.concat(parts, " ")
end

local function FormatProfit(value)
  if type(value) ~= "number" then return "—" end
  local color = value >= 0 and "|cff46df6a" or "|cffff6b6b"
  local sign = value >= 0 and "+" or "-"
  return color .. sign .. FormatMoney(math.abs(value)) .. "|r"
end

local function GetIngredientText(module, recipe)
  local info = RECIPE_INFO[recipe]
  if info.materials and not info.pending then return info.materials end

  -- Keep unresolved names temporary until the client has loaded them.
  info.pending = false
  local parts = {}
  for _, ingredient in ipairs(recipe.ingredients) do
    local data = Catalog.ingredients[ingredient.itemID]
    local name = data and data.name or module:QueryItemInfo(ingredient.itemID)
    if not name then
      info.pending = true
      module.dynamicMaterials[ingredient.itemID] = true
      name = "Item " .. ingredient.itemID
    end
    local text = ingredient.quantity .. " " .. name
    if data and data.herb then
      text = "|cff" .. data.color .. text .. "|r"
    end
    parts[#parts + 1] = text
  end
  local result = table.concat(parts, ", ")
  if recipe.needs then
    result = result .. (result ~= "" and "  |  " or "") .. "Requires: " .. recipe.needs
  end
  info.materials = result
  return result
end

local function GetAuctionatorAPI()
  local auctionator = Auctionator
  local api = auctionator and auctionator.API and auctionator.API.v1
  if not api or type(api.GetAuctionPriceByItemID) ~= "function" then return nil end
  return api
end

local function SplitSearchWords(text, words)
  words = words or {}
  for word in string.gmatch(string.lower(text or ""), "%w+") do
    words[#words + 1] = word
  end
  return words
end

-- Search runs synchronously. Reuse two rows instead of allocating one per character.
local distanceRow, nextDistanceRow = {}, {}
local function EditDistance(left, right)
  if #left < #right then left, right = right, left end
  local previous, current = distanceRow, nextDistanceRow
  for column = 0, #right do previous[column] = column end
  for row = 1, #left do
    current[0] = row
    local byte = left:byte(row)
    for column = 1, #right do
      local cost = byte == right:byte(column) and 0 or 1
      current[column] = math.min(current[column - 1] + 1, previous[column] + 1, previous[column - 1] + cost)
    end
    previous, current = current, previous
  end
  return previous[#right]
end

local function FuzzyWordMatches(query, candidate)
  if candidate:find(query, 1, true) then return true end
  -- Accept letters in order, even for short abbreviations. Only longer words allow typos.
  local queryPosition = 1
  for position = 1, #candidate do
    if candidate:byte(position) == query:byte(queryPosition) then
      queryPosition = queryPosition + 1
      if queryPosition > #query then return true end
    end
  end
  if #query < 4 then return false end
  local maxDistance = math.floor(#query / 3)
  if math.abs(#query - #candidate) > maxDistance then return false end
  return EditDistance(query, candidate) <= maxDistance
end

local function MatchesSearch(words, queryWords)
  for _, queryWord in ipairs(queryWords) do
    local matched = false
    for _, candidate in ipairs(words) do
      if FuzzyWordMatches(queryWord, candidate) then
        matched = true
        break
      end
    end
    if not matched then return false end
  end
  return true
end

for _, herb in ipairs(HERBS) do
  herb.searchWords = SplitSearchWords(herb.data.name)
  herb.sortName = herb.data.name:lower()
  herb.label = "|cff" .. herb.data.color .. herb.data.name .. "|r"
end

for _, recipe in ipairs(RECIPES) do
  local words = SplitSearchWords(recipe.name)
  for _, ingredient in ipairs(recipe.ingredients) do
    local item = Catalog.ingredients[ingredient.itemID]
    if item then SplitSearchWords(item.name, words) end
  end
  local outputCount = recipe.outputCount or 1
  RECIPE_INFO[recipe] = {
    searchWords = words,
    sortName = recipe.name:lower(),
    label = outputCount > 1 and (recipe.name .. " (" .. outputCount .. "x)") or recipe.name,
  }
end

-- Missing values stay last in either direction. Break ties by name.
local function CompareValues(left, right, descending)
  if left == right then return nil end
  if left == nil then return false end
  if right == nil then return true end
  if descending then return left > right end
  return left < right
end

local function GetVisibleRecipes(settings, queryWords, economics)
  local visible = {}
  local favorites = settings.favorites.crafts
  for _, recipe in ipairs(RECIPES) do
    if MatchesSearch(RECIPE_INFO[recipe].searchWords, queryWords) then
      visible[#visible + 1] = recipe
    end
  end
  table.sort(visible, function(left, right)
    local leftFavorite = favorites[left.spellID] == true
    local rightFavorite = favorites[right.spellID] == true
    if settings.favoritesOnTop and leftFavorite ~= rightFavorite then return leftFavorite end
    if settings.sortKey == "profit" and economics then
      local a, b = economics[left.spellID], economics[right.spellID]
      local before = CompareValues(a and a.profitPerCraft, b and b.profitPerCraft, settings.sortDescending)
      if before ~= nil then return before end
    end
    local leftName = RECIPE_INFO[left].sortName
    local rightName = RECIPE_INFO[right].sortName
    if leftName ~= rightName then
      if settings.sortKey == "name" and settings.sortDescending then return leftName > rightName end
      return leftName < rightName
    end
    if left.skill ~= right.skill then return left.skill < right.skill end
    return left.spellID < right.spellID
  end)
  return visible
end

local function GetVisibleHerbs(settings, queryWords)
  local visible = {}
  local favorites = settings.favorites.herbs
  local sort = settings.herbSort
  local values
  if sort.sortKey == "market" then values = Module.herbPrices end
  if sort.sortKey == "source" then values = Module.herbSources end
  for _, herb in ipairs(HERBS) do
    if MatchesSearch(herb.searchWords, queryWords) then
      visible[#visible + 1] = herb
    end
  end
  table.sort(visible, function(left, right)
    local leftFavorite = favorites[left.itemID] == true
    local rightFavorite = favorites[right.itemID] == true
    if settings.favoritesOnTop and leftFavorite ~= rightFavorite then return leftFavorite end
    if values then
      local before = CompareValues(values[left.itemID], values[right.itemID], sort.sortDescending)
      if before ~= nil then return before end
    end
    local leftName, rightName = left.sortName, right.sortName
    if leftName ~= rightName then
      if sort.sortKey == "name" and sort.sortDescending then return leftName > rightName end
      return leftName < rightName
    end
    return left.itemID < right.itemID
  end)
  return visible
end

function Module:ToggleSort(sortKey)
  local settings = GetSettings()
  local sort = settings.showHerbs and settings.herbSort or settings
  if sort.sortKey == sortKey then
    sort.sortDescending = not sort.sortDescending
  else
    sort.sortKey = sortKey
    sort.sortDescending = sortKey == "profit" or sortKey == "market"
  end
  self:RefreshPanel(true)
end

function Module:SetFavorite(kind, id)
  local settings = GetSettings()
  local favorites = settings.favorites[kind]
  if favorites[id] then
    favorites[id] = nil
  else
    favorites[id] = true
  end
  self:RefreshPanel()
end

function Module:QueryItemInfo(itemID)
  local name, _, _, _, _, _, _, _, _, icon
  if C_Item and C_Item.GetItemInfo then
    name, _, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
  elseif GetItemInfo then
    name, _, _, _, _, _, _, _, _, icon = GetItemInfo(itemID)
  end
  if not name and C_Item and C_Item.RequestLoadItemDataByID and not self.pendingItemInfo[itemID] then
    self.pendingItemInfo[itemID] = true
    C_Item.RequestLoadItemDataByID(itemID)
  end
  if not icon and C_Item and C_Item.GetItemInfoInstant then
    icon = select(5, C_Item.GetItemInfoInstant(itemID))
  end
  return name, icon or FALLBACK_ICON
end

local function UpdatePrices(self)
  self.economics = {}
  self.herbPrices = self.herbPrices or {}
  self.herbSources = self.herbSources or {}
  local api = GetAuctionatorAPI()
  local GetMarketPrice, GetMaterialPrice, GetRawAuctionPrice = Pricing.CraftLookup(api)
  for _, herb in ipairs(HERBS) do
    local id = herb.itemID
    self.herbPrices[id], self.herbSources[id] = GetMarketPrice(id)
  end
  if not api then
    self.priceStatus = "Auctionator unavailable"
    return
  end

  local hasMissingPrices = false
  for _, recipe in ipairs(RECIPES) do
    local economics = Pricing.PriceRecipe(recipe, GetRawAuctionPrice, GetMaterialPrice)
    self.economics[recipe.spellID] = economics
    if economics.profitPerCraft == nil then hasMissingPrices = true end
  end

  self.priceStatus = hasMissingPrices and "Some prices missing" or "Prices updated"
end

function Module:RefreshPrices()
  self.priceStatus = nil
  self:RefreshPanel()
end

local function PositionRecipeTooltip(row)
  local panel = Module.panel
  local screenLeft, screenRight = UIParent:GetLeft(), UIParent:GetRight()
  local leftSpace = panel:GetLeft() - screenLeft
  local rightSpace = screenRight - panel:GetRight()
  local requiredSpace = GameTooltip:GetWidth() + 8
  local useLeft = leftSpace >= requiredSpace
    or (rightSpace < requiredSpace and leftSpace >= rightSpace)
  local yOffset = row:GetTop() - panel:GetTop()

  GameTooltip:ClearAllPoints()
  if useLeft then
    GameTooltip:SetPoint("TOPRIGHT", panel, "TOPLEFT", -8, yOffset)
  else
    GameTooltip:SetPoint("TOPLEFT", panel, "TOPRIGHT", 8, yOffset)
  end
  GameTooltip:SetClampedToScreen(true)
end

local function ShowRecipeTooltip(row)
  local recipe = row.recipe
  if not recipe or not GameTooltip then return end
  GameTooltip:SetOwner(row, "ANCHOR_NONE")
  GameTooltip:ClearLines()
  GameTooltip:AddLine(recipe.name, 1, 0.82, 0.2)
  GameTooltip:AddLine("Required Alchemy skill: " .. recipe.skill, 1, 1, 1)
  for index, ingredient in ipairs(recipe.ingredients) do
    local data = Catalog.ingredients[ingredient.itemID]
    local name = data and data.name or ("Item " .. ingredient.itemID)
    local economics = row.economics and row.economics.ingredients[index]
    local cost = economics and economics.totalCost
    local label = ingredient.quantity .. " x " .. name
    if cost then
      local costText = FormatMoney(cost)
      if economics.source then costText = costText .. " (" .. economics.source .. ")" end
      GameTooltip:AddDoubleLine(label, costText, 1, 1, 1, 1, 1, 1)
    else
      GameTooltip:AddLine(label .. " — price unavailable", 0.8, 0.8, 0.8)
    end
  end
  if recipe.needs then GameTooltip:AddLine("Also requires: " .. recipe.needs, 0.8, 0.8, 0.8, true) end
  local economics = row.economics
  if economics and economics.totalCost then
    GameTooltip:AddDoubleLine("Cost per craft", FormatMoney(economics.totalCost), 1, 1, 1, 1, 1, 1)
  else
    GameTooltip:AddLine("Craft cost unavailable", 1, 0.4, 0.4)
  end
  if economics and economics.salePrice then
    GameTooltip:AddDoubleLine("Auction sale per item", FormatMoney(economics.salePrice), 1, 1, 1, 1, 1, 1)
  else
    GameTooltip:AddLine("Auction sale price unavailable", 1, 0.4, 0.4)
  end
  if economics and economics.profitPerCraft then
    GameTooltip:AddDoubleLine("Net if crafted and sold on AH", FormatProfit(economics.profitPerCraft), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddLine("Includes the 5% auction cut; excludes listing deposits.", 0.8, 0.8, 0.8, true)
  end
  GameTooltip:Show()
  PositionRecipeTooltip(row)
end

local function HideTooltip(row)
  if GameTooltip and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function SetFavoriteButton(row, settings)
  local favorites = settings.favorites[row.favoriteKind]
  if favorites[row.favoriteID] then
    row.favorite.icon:SetVertexColor(1, 0.94, 0.42)
    row.favorite.icon:SetAlpha(1)
    row.favoriteTooltip = "Remove from favorites"
  else
    row.favorite.icon:SetVertexColor(0.55, 0.58, 0.62)
    row.favorite.icon:SetAlpha(0.72)
    row.favoriteTooltip = "Add to favorites"
  end
  row.favorite:Show()
end

local function AnchorRowColumns(row)
  row.icon:SetPoint("LEFT", row, "LEFT", 7, 0)
  row.favorite:SetPoint("LEFT", row.icon, "RIGHT", 3, 0)
  row.name:SetPoint("LEFT", row.favorite, "RIGHT", 6, 0)
  row.name:SetWidth(185)
  row.profit:SetPoint("RIGHT", row, "RIGHT", -8, 0)
  row.profit:SetWidth(PROFIT_COLUMN_WIDTH)
  row.cost:SetPoint("RIGHT", row.profit, "LEFT", -8, 0)
  row.cost:SetWidth(90)
  row.sale:SetPoint("RIGHT", row.cost, "LEFT", -8, 0)
  row.sale:SetWidth(82)
  row.materials:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
  row.materials:SetPoint("RIGHT", row.sale, "LEFT", -8, 0)
  row.materials:SetPoint("TOP", row, "TOP", 0, -2)
  row.materials:SetPoint("BOTTOM", row, "BOTTOM", 0, 2)
end

function Module:CreateRow(index)
  local perf = addonTable.Perf
  local start = perf and perf:Start()
  local row = CreateFrame("Frame", nil, self.rowContainer)
  row:EnableMouse(true)
  row.background = row:CreateTexture(nil, "BACKGROUND")
  row.background:SetAllPoints()

  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.favorite = CreateFrame("Button", nil, row)
  row.favorite:SetSize(24, 24)
  row.favorite.icon = row.favorite:CreateTexture(nil, "ARTWORK")
  row.favorite.icon:SetAtlas("PetJournal-FavoritesIcon")
  row.favorite.icon:SetSize(20, 20)
  row.favorite.icon:SetPoint("CENTER", row.favorite, "CENTER", 0, 0)
  row.favorite:SetScript("OnClick", function(button)
    local parent = button:GetParent()
    if parent.favoriteKind and parent.favoriteID then
      HideTooltip(button)
      Module:SetFavorite(parent.favoriteKind, parent.favoriteID)
    end
  end)
  row.favorite:SetScript("OnEnter", function(button)
    local parent = button:GetParent()
    if not GameTooltip then return end
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText(parent.favoriteTooltip or "Toggle favorite", 1, 1, 1)
    GameTooltip:Show()
  end)
  row.favorite:SetScript("OnLeave", HideTooltip)

  row.name = CreateText(row, "GameFontHighlightSmall")
  row.materials = CreateText(row, "GameFontHighlightSmall")
  row.materials:SetWordWrap(true)
  row.sale = CreateText(row, "GameFontHighlightSmall")
  row.cost = CreateText(row, "GameFontHighlightSmall")
  row.profit = CreateText(row, "GameFontHighlightSmall")
  row.name:SetJustifyH("LEFT")
  row.materials:SetJustifyH("LEFT")
  row.materials:SetJustifyV("MIDDLE")
  row.sale:SetJustifyH("RIGHT")
  row.cost:SetJustifyH("RIGHT")
  row.profit:SetJustifyH("RIGHT")

  AnchorRowColumns(row)
  self.rows[index] = row
  if perf then perf:Finish("Alchemy.CreateRow", start) end
  return row
end

local function SetRowView(row, index, herbsView)
  local kind = herbsView and "herbs" or "crafts"
  local even = index % 2 == 0
  local alpha = herbsView and (even and 0.035 or 0.015) or (even and 0.14 or 0.02)
  row.background:SetColorTexture(1, 1, 1, alpha)
  if row.favoriteKind == kind then return end
  row.favoriteKind = kind
  if herbsView then
    row.icon:SetSize(18, 18)
    row.cost:SetText("")
    row.profit:SetText("")
    row.cost:Hide()
    row.profit:Hide()
    row.recipe = nil
    row.economics = nil
    row:SetScript("OnEnter", nil)
    row:SetScript("OnLeave", nil)
  else
    row.icon:SetSize(20, 20)
    row.cost:Show()
    row.profit:Show()
    row:SetScript("OnEnter", ShowRecipeTooltip)
    row:SetScript("OnLeave", HideTooltip)
  end
end

local function SetRecipeDetails(module, row, recipe)
  local economics = module.economics and module.economics[recipe.spellID]
  local info = RECIPE_INFO[recipe]
  row.name:SetText(info.label)
  row.materials:SetText(info.materials)
  row.sale:SetText(FormatMoney(economics and economics.salePrice))
  row.cost:SetText(FormatMoney(economics and economics.totalCost))
  row.profit:SetText(FormatProfit(economics and economics.profitPerCraft))
  row.recipe = recipe
  row.economics = economics
end

local function UpdateIcon(module, row)
  local _, icon = module:QueryItemInfo(row.itemID)
  row.icon:SetTexture(icon)
end

local function ConfigureRow(module, row, index, entry, settings)
  local perf = addonTable.Perf
  local start = perf and perf:Start()
  HideTooltip(row)
  HideTooltip(row.favorite)
  row.index = index
  SetRowView(row, index, settings.showHerbs)
  local topOffset = module.offsets[index]
  row:SetHeight(module.offsets[index + 1] - topOffset)
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", module.rowContainer, "TOPLEFT", 0, -topOffset)
  row:SetPoint("TOPRIGHT", module.rowContainer, "TOPRIGHT", 0, -topOffset)
  row.itemID = entry.itemID
  UpdateIcon(module, row)
  row.favoriteID = settings.showHerbs and entry.itemID or entry.spellID
  SetFavoriteButton(row, settings)
  if settings.showHerbs then
    row.name:SetText(entry.label)
    row.materials:SetText(module.herbSources[entry.itemID] or "")
    row.sale:SetText(FormatMoney(module.herbPrices[entry.itemID]))
  else
    SetRecipeDetails(module, row, entry)
  end
  row:Show()
  if perf then perf:Finish("Alchemy.UpdateRow", start) end
end

local function PaintRows(module, refresh)
  local entries, offsets = module.entries, module.offsets
  local scroll = module.scrollFrame
  local top = scroll:GetVerticalScroll()
  local bottom = top + scroll:GetHeight()
  local first, high = 1, #entries + 1
  while first < high do
    local mid = math.floor((first + high) / 2)
    if offsets[mid + 1] <= top then first = mid + 1 else high = mid end
  end
  local last = first - 1
  while last < #entries and offsets[last + 1] < bottom do last = last + 1 end
  if not refresh and first == module.first and last == module.last then return end
  module.first, module.last = first, last

  -- A ring keeps overlapping rows bound to their entries as the viewport moves.
  local rows = module.rows
  for slot = #rows + 1, last - first + 1 do module:CreateRow(slot) end
  for _, row in ipairs(rows) do
    if row.index and (row.index < first or row.index > last) then
      HideTooltip(row)
      HideTooltip(row.favorite)
      row.index = nil
      row:Hide()
    end
  end
  for index = first, last do
    local row = rows[(index - 1) % #rows + 1]
    if refresh or row.index ~= index then
      ConfigureRow(module, row, index, entries[index], module.db.profile)
    end
  end
end

local function RecipeHeight(module, recipe, width)
  local info = RECIPE_INFO[recipe]
  if not info.pending and info.width == width then return info.height end
  local measure = module.measure
  measure:SetText(GetIngredientText(module, recipe))
  local _, fontHeight = measure:GetFont()
  info.width = width
  info.height = measure:GetStringHeight() > (fontHeight or 12) * 1.5
    and WRAPPED_RECIPE_ROW_HEIGHT or RECIPE_ROW_HEIGHT
  return info.height
end

local function LayoutRows(module, resetScroll)
  local scroll, container = module.scrollFrame, module.rowContainer
  module.layingOut = true
  if resetScroll then scroll:SetVerticalScroll(0) end
  container:SetWidth(math.max(1, scroll:GetWidth()))
  local herbs = module.db.profile.showHerbs
  local width
  if not herbs and #module.entries > 0 then
    -- Use the actual column anchors, but measure without a vertical constraint.
    local row = module.rows[1]
    if not row then
      row = module:CreateRow(1)
      row:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
      row:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
      row:SetHeight(RECIPE_ROW_HEIGHT)
    end
    SetRowView(row, 1, false)
    width = math.max(1, row.materials:GetWidth())
    module.measure:SetWidth(width)
  end
  local height = 0
  for index, entry in ipairs(module.entries) do
    module.offsets[index] = height
    height = height + (herbs and HERB_ROW_HEIGHT or RecipeHeight(module, entry, width))
  end
  module.offsets[#module.entries + 1] = height
  container:SetHeight(math.max(1, height))
  scroll:UpdateScrollChildRect()
  local limit = scroll:GetVerticalScrollRange()
  if scroll:GetVerticalScroll() > limit then scroll:SetVerticalScroll(limit) end
  module.layingOut = false
  PaintRows(module, true)
end

local SORT_TOOLTIPS = {
  name = "Sort by name",
  profit = "Sort by net profit",
  market = "Sort by market price",
  source = "Sort by price source",
}

local function CreateColumnHeader(parent, text, width, sortKey)
  if not sortKey then
    local label = CreateText(parent, "GameFontDisableSmall")
    label:SetText(text)
    label:SetWidth(width)
    return label
  end
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(width, COLUMN_HEADER_HEIGHT)
  button.label = CreateText(button, "GameFontDisableSmall")
  button.label:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  button.label:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -12, 0)
  button.label:SetJustifyH("LEFT")
  button.label:SetText(text)
  button.sortMarker = CreateText(button, "GameFontDisableSmall")
  button.sortMarker:SetSize(12, COLUMN_HEADER_HEIGHT)
  button.sortMarker:SetPoint("RIGHT", button, "RIGHT", 0, 0)
  button.sortMarker:SetJustifyH("RIGHT")
  button:SetScript("OnClick", function() Module:ToggleSort(sortKey) end)
  button:SetScript("OnEnter", function(control)
    if not GameTooltip then return end
    GameTooltip:SetOwner(control, "ANCHOR_TOP")
    GameTooltip:SetText(SORT_TOOLTIPS[sortKey], 1, 1, 1)
    GameTooltip:AddLine("Click again to reverse the order.", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", HideTooltip)
  return button
end

local function SetColumnHeaderText(header, text)
  if header.label then header.label:SetText(text) else header:SetText(text) end
end

local function SetColumnHeaderJustify(header, justify)
  if header.label then header.label:SetJustifyH(justify) else header:SetJustifyH(justify) end
end

local function UpdateSortIndicator(header, settings, sortKey)
  if not header.sortMarker then return end
  if settings.sortKey == sortKey then
    header.sortMarker:SetText(settings.sortDescending and "v" or "^")
    header.sortMarker:SetTextColor(1, 0.82, 0.2)
  else
    header.sortMarker:SetText("")
  end
end

local function RestorePanelLayout(panel, settings)
  local position, size = settings.position, settings.panelSize
  panel:ClearAllPoints()
  panel:SetScale(settings.panelScale)
  panel:SetSize(size and size.width or PANEL_WIDTH, size and size.height or PANEL_HEIGHT)
  panel:SetPoint(position.point or "CENTER", UIParent, position.relativePoint or "CENTER", position.x or 0, position.y or 0)
end

function Module:CreatePanel()
  local settings = GetSettings()
  local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  RestorePanelLayout(panel, settings)
  panel:SetClampedToScreen(true)
  panel:SetFrameStrata("MEDIUM")
  panel:SetMovable(true)
  panel:SetResizable(true)
  if panel.SetResizeBounds then
    panel:SetResizeBounds(PANEL_MIN_WIDTH, PANEL_MIN_HEIGHT)
  elseif panel.SetMinResize then
    panel:SetMinResize(PANEL_MIN_WIDTH, PANEL_MIN_HEIGHT)
  end
  panel:EnableMouse(true)
  panel:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
  panel:SetBackdropColor(0, 0, 0, 1)
  panel:SetToplevel(true)

  local header = CreateFrame("Frame", nil, panel)
  header:SetHeight(HEADER_HEIGHT)
  header:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
  header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function() panel:StartMoving() end)
  header:SetScript("OnDragStop", function()
    panel:StopMovingOrSizing()
    local point, _, relativePoint, x, y = panel:GetPoint(1)
    local current = GetSettings()
    current.position = {
      point = point or "CENTER",
      relativePoint = relativePoint or "CENTER",
      x = x or 0,
      y = y or 0,
    }
  end)

  local title = CreateText(header, "GameFontNormal")
  title:SetPoint("LEFT", header, "LEFT", 8, 0)
  title:SetJustifyH("LEFT")
  local hint = CreateText(header, "GameFontDisableSmall")
  hint:SetPoint("RIGHT", header, "RIGHT", -8, 0)
  hint:SetWidth(160)
  hint:SetJustifyH("RIGHT")

  local divider = panel:CreateTexture(nil, "BORDER")
  divider:SetColorTexture(1, 1, 1, 0.12)
  divider:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -27)
  divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -27)
  divider:SetHeight(1)

  local controls = CreateFrame("Frame", nil, panel)
  controls:SetHeight(20)
  controls:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -4)
  controls:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -4)

  local searchBox = CreateFrame("EditBox", nil, controls)
  searchBox:SetHeight(18)
  searchBox:SetAutoFocus(false)
  searchBox:SetFontObject("GameFontHighlightSmall")
  searchBox:SetTextInsets(5, 5, 0, 0)
  searchBox:SetTextColor(0.9, 0.9, 0.9)
  local searchBackground = searchBox:CreateTexture(nil, "BACKGROUND")
  searchBackground:SetAllPoints()
  searchBackground:SetColorTexture(0, 0, 0, 0.35)
  searchBox.placeholder = CreateText(searchBox, "GameFontDisableSmall")
  searchBox.placeholder:SetPoint("LEFT", searchBox, "LEFT", 5, 0)
  searchBox.placeholder:SetText("Search crafts and materials")
  searchBox:SetText(self.searchText or "")
  searchBox:SetScript("OnTextChanged", function(box)
    self.searchText = box:GetText() or ""
    if self.searchText == "" and not box:HasFocus() then box.placeholder:Show() else box.placeholder:Hide() end
    self:RefreshPanel(true)
  end)
  searchBox:SetScript("OnEditFocusGained", function(box) box.placeholder:Hide() end)
  searchBox:SetScript("OnEditFocusLost", function(box)
    if box:GetText() == "" then box.placeholder:Show() end
  end)
  searchBox:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)

  local favoritesCheck = CreateFrame("CheckButton", nil, controls, "UICheckButtonTemplate")
  favoritesCheck:SetSize(20, 20)
  favoritesCheck:SetChecked(settings.favoritesOnTop)
  favoritesCheck:SetScript("OnClick", function(button)
    GetSettings().favoritesOnTop = button:GetChecked() and true or false
    self:RefreshPanel()
  end)
  local favoritesLabel = CreateText(controls, "GameFontHighlightSmall")
  favoritesLabel:SetText("Favorites on top")

  local closeButton = CreateTextButton(controls, 22, "x")
  closeButton:SetPoint("RIGHT", hint, "LEFT", -8, 0)
  closeButton:SetScript("OnClick", function()
    GetSettings().showPanel = false
    Module:RefreshPanel()
  end)
  local settingsButton = CreateTextButton(controls, 55, "Options")
  settingsButton:SetPoint("RIGHT", closeButton, "LEFT", -4, 0)
  settingsButton:SetScript("OnClick", function() Module:OpenSettings() end)
  local herbsButton = CreateTextButton(controls, 64, "Herbs")
  herbsButton:SetPoint("RIGHT", settingsButton, "LEFT", -4, 0)
  herbsButton:SetScript("OnClick", function() Module:ToggleHerbs() end)
  local refreshButton = CreateTextButton(controls, 52, "Refresh")
  refreshButton:SetPoint("RIGHT", herbsButton, "LEFT", -4, 0)
  refreshButton:SetScript("OnClick", function() Module:RefreshPrices() end)
  favoritesLabel:SetPoint("RIGHT", refreshButton, "LEFT", -12, 0)
  favoritesCheck:SetPoint("RIGHT", favoritesLabel, "LEFT", -2, 0)
  searchBox:SetPoint("LEFT", title, "RIGHT", 12, 0)
  searchBox:SetPoint("RIGHT", favoritesCheck, "LEFT", -12, 0)

  local columns = CreateFrame("Frame", nil, panel)
  columns:SetHeight(COLUMN_HEADER_HEIGHT)
  columns:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -30)
  columns:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -SCROLLBAR_SPACE, -30)
  local craftHeader = CreateColumnHeader(columns, "Alchemy craft", 185, "name")
  craftHeader:SetPoint("LEFT", columns, "LEFT", 54, 0)
  local materialHeader = CreateColumnHeader(columns, "Required materials", 300, "source")
  materialHeader:SetPoint("LEFT", craftHeader, "RIGHT", 8, 0)
  SetColumnHeaderJustify(materialHeader, "LEFT")
  local saleHeader = CreateColumnHeader(columns, "AH / item", 82, "market")
  materialHeader:SetPoint("RIGHT", saleHeader, "LEFT", -8, 0)
  SetColumnHeaderJustify(saleHeader, "RIGHT")
  local costHeader = CreateColumnHeader(columns, "Cost / craft", 90)
  saleHeader:SetPoint("RIGHT", costHeader, "LEFT", -8, 0)
  SetColumnHeaderJustify(costHeader, "RIGHT")
  local profitHeader = CreateColumnHeader(columns, "Net if crafted & sold", PROFIT_COLUMN_WIDTH, "profit")
  profitHeader:SetPoint("RIGHT", columns, "RIGHT", -8, 0)
  costHeader:SetPoint("RIGHT", profitHeader, "LEFT", -8, 0)
  SetColumnHeaderJustify(profitHeader, "RIGHT")

  local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
  scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -50)
  scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -SCROLLBAR_SPACE, RESIZE_HANDLE_SIZE + 4)
  scrollFrame.scrollStep = 36
  local rowContainer = CreateFrame("Frame", nil, scrollFrame)
  rowContainer:SetSize(math.max(1, panel:GetWidth() - SCROLLBAR_SPACE), 1)
  scrollFrame:SetScrollChild(rowContainer)
  local resizing = false
  scrollFrame:HookScript("OnSizeChanged", function(frame)
    if not self.entries or not panel:IsShown() or self.layingOut then return end
    if resizing then
      rowContainer:SetWidth(math.max(1, frame:GetWidth()))
      PaintRows(self)
    else
      LayoutRows(self)
    end
  end)
  scrollFrame:HookScript("OnVerticalScroll", function()
    if self.entries and panel:IsShown() and not self.layingOut then PaintRows(self) end
  end)

  local resizeHandle = CreateFrame("Frame", nil, panel)
  resizeHandle:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
  resizeHandle:SetSize(RESIZE_HANDLE_SIZE, RESIZE_HANDLE_SIZE)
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
  resizeHandle:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    resizing = true
    local left = panel:GetLeft() - UIParent:GetLeft()
    local top = panel:GetTop() - UIParent:GetTop()
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top)
    panel:StartSizing("BOTTOMRIGHT")
  end)
  resizeHandle:SetScript("OnMouseUp", function(_, button)
    if button ~= "LeftButton" or not resizing then return end
    panel:StopMovingOrSizing()
    local width, height = panel:GetSize()
    local current = GetSettings()
    current.panelSize = {width = width, height = height}
    current.position = {
      point = "TOPLEFT",
      relativePoint = "TOPLEFT",
      x = panel:GetLeft() - UIParent:GetLeft(),
      y = panel:GetTop() - UIParent:GetTop(),
    }
    resizing = false
    LayoutRows(self)
  end)

  self.panel = panel
  self.title = title
  self.hint = hint
  self.herbsButton = herbsButton
  self.searchBox = searchBox
  self.favoritesCheck = favoritesCheck
  self.columns = columns
  self.craftHeader = craftHeader
  self.materialHeader = materialHeader
  self.saleHeader = saleHeader
  self.costHeader = costHeader
  self.profitHeader = profitHeader
  self.scrollFrame = scrollFrame
  self.rowContainer = rowContainer
  self.resizeHandle = resizeHandle
  self.rows = {}
  self.offsets = {}
  self.dynamicMaterials = {}
  self.measure = CreateText(rowContainer, "GameFontHighlightSmall")
  self.measure:SetWordWrap(true)
  self.measure:Hide()
end

function Module:RefreshPanel(resetScroll)
  local settings = GetSettings()
  if not self:IsEnabled() or not settings.showPanel then
    if self.panel then self.panel:Hide() end
    self.priceStatus = nil
    return
  end
  if not self.panel then self:CreatePanel() end
  if not self.priceStatus then UpdatePrices(self) end

  local herbsView = settings.showHerbs
  local queryWords = SplitSearchWords(self.searchText or "")
  local visibleRows = herbsView
    and GetVisibleHerbs(settings, queryWords)
    or GetVisibleRecipes(settings, queryWords, self.economics)
  self.panel:SetScale(settings.panelScale or 1)
  self.title:SetText(herbsView and "Alchemy herb prices" or "Alchemy recipe profits")
  if #visibleRows == 0 and #queryWords > 0 then
    self.hint:SetText(herbsView and "No matching herbs" or "No matching crafts")
  else
    self.hint:SetText(self.priceStatus or "Prices not loaded")
  end
  self.herbsButton.label:SetText(herbsView and "Crafts" or "Herbs")
  SetColumnHeaderText(self.craftHeader, herbsView and "Herb" or "Alchemy craft")
  SetColumnHeaderText(self.materialHeader, herbsView and "Source" or "Required materials")
  SetColumnHeaderText(self.saleHeader, herbsView and "Market" or "AH / item")
  SetColumnHeaderText(self.costHeader, herbsView and "" or "Cost / craft")
  SetColumnHeaderText(self.profitHeader, herbsView and "" or "Net if crafted & sold")
  self.profitHeader:SetEnabled(not herbsView)
  self.saleHeader:SetEnabled(herbsView)
  self.materialHeader:SetEnabled(herbsView)
  local sort = herbsView and settings.herbSort or settings
  UpdateSortIndicator(self.craftHeader, sort, "name")
  UpdateSortIndicator(self.materialHeader, sort, "source")
  UpdateSortIndicator(self.saleHeader, sort, "market")
  UpdateSortIndicator(self.profitHeader, sort, "profit")
  self.favoritesCheck:SetChecked(settings.favoritesOnTop)

  self.entries = visibleRows
  LayoutRows(self, resetScroll)
  self.panel:Show()
end

function Module:ToggleHerbs()
  local settings = GetSettings()
  settings.showHerbs = not settings.showHerbs
  self:RefreshPanel(true)
end

function Module:OpenSettings()
  Settings.OpenToCategory(self.settingsCategoryID)
end

function Module:OnItemInfoReceived(_, itemID, success)
  if not self.pendingItemInfo[itemID] then return end
  self.pendingItemInfo[itemID] = nil
  if success == false or not self.panel or not self.panel:IsShown() then return end
  if self.loadedItems then
    self.loadedItems[itemID] = true
    return
  end
  local loaded = {[itemID] = true}
  self.loadedItems = loaded
  C_Timer.After(0, function()
    if self.loadedItems ~= loaded then return end
    self.loadedItems = nil
    if not self.panel:IsShown() then return end
    if not self.db.profile.showHerbs then
      for id in pairs(loaded) do
        if self.dynamicMaterials[id] then
          LayoutRows(self)
          return
        end
      end
    end
    for _, row in ipairs(self.rows) do
      if row.index and loaded[row.itemID] then UpdateIcon(self, row) end
    end
  end)
end

function Module:OnAddonLoaded(_, name)
  if name == "Auctionator" then self:RefreshPrices() end
end

function Module:OnProfileChanged()
  if self.panel then
    self.panel:Hide()
    RestorePanelLayout(self.panel, GetSettings())
  end
  self:RefreshPanel()
end

function Module:OnInitialize()
  self.db = Addon.db:RegisterNamespace("AlchemyProfits", {
    profile = {
      favorites = {crafts = {}, herbs = {}},
      favoritesOnTop = false,
      sortKey = "name",
      sortDescending = false,
      showPanel = true,
      showHerbs = false,
      panelScale = 1,
      position = {point = "CENTER", relativePoint = "CENTER", x = 0, y = 0},
    },
  })
end

function Module:OnEnable()
  self.pendingItemInfo = {}
  if self.panel then RestorePanelLayout(self.panel, GetSettings()) end
  Addon:RegisterChatCommand("fffalchemy", function() self:OpenPanel() end)
  self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfoReceived")
  self.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
  self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
  self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
  self:RefreshPrices()
end

function Module:OnDisable()
  self.loadedItems = nil
  Addon:UnregisterChatCommand("fffalchemy")
  self:UnregisterAllEvents()
  if self.db then
    self.db.UnregisterCallback(self, "OnProfileChanged")
    self.db.UnregisterCallback(self, "OnProfileCopied")
    self.db.UnregisterCallback(self, "OnProfileReset")
  end
  if GameTooltip and self.rows then
    HideTooltip(self.craftHeader)
    HideTooltip(self.profitHeader)
    for _, row in ipairs(self.rows) do
      HideTooltip(row)
      HideTooltip(row.favorite)
    end
  end
  if self.panel then self.panel:Hide() end
end

function Module:OpenPanel()
  GetSettings().showPanel = true
  self:RefreshPanel()
end

Module.options = {
  type = "group",
  name = "Alchemy profits window",
  inline = true,
  args = {
    showPanel = {
      type = "toggle",
      order = 1,
      name = "Show the Alchemy profits window",
      get = function() return GetSettings().showPanel end,
      set = function(_, value)
        GetSettings().showPanel = value
        Module:RefreshPanel()
      end,
    },
    showHerbs = {
      type = "toggle",
      order = 2,
      name = "Show herb prices instead of recipes",
      desc = "Switch between recipe profits and herb market prices. Herbs use the lower of the auction price and a confirmed unlimited vendor price.",
      get = function() return GetSettings().showHerbs end,
      set = function(_, value)
        GetSettings().showHerbs = value
        Module:RefreshPanel(true)
      end,
    },
    panelScale = {
      type = "range",
      order = 3,
      name = "Window scale",
      desc = "Scale the Alchemy profits window from 60% to 150%.",
      min = 0.6,
      max = 1.5,
      step = 0.05,
      isPercent = true,
      get = function() return GetSettings().panelScale end,
      set = function(_, value)
        GetSettings().panelScale = value
        Module:RefreshPanel()
      end,
    },
    openPanel = {
      type = "execute",
      order = 4,
      name = "Open the window",
      func = function() Module:OpenPanel() end,
    },
  },
}

if addonTable.Startup then addonTable.Startup.EndFileGroup("AlchemyProfits") end
