local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("AlchemyProfits")
local Catalog = addonTable.AlchemyCatalog

Module.displayName = "Alchemy profits"
Module.description = "Compare auction sale prices with the lowest auction or vendor reagent cost and estimate the net from crafting and selling each recipe."

local ADDON_NAME = "FictiveFixesForever"
local MINIMUM_SKILL = 250
local PANEL_WIDTH = 1180
local PANEL_HEIGHT = 620
local PANEL_MIN_WIDTH = 900
local PANEL_MIN_HEIGHT = 260
local RESIZE_HANDLE_SIZE = 14
local RECIPE_ROW_HEIGHT = 26
local WRAPPED_RECIPE_ROW_HEIGHT = 36
local HERB_ROW_HEIGHT = 24
local PROFIT_COLUMN_WIDTH = 145
local HEADER_HEIGHT = 28
local COLUMN_HEADER_HEIGHT = 20
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Herb_01"
local RECIPES = {}
local HERBS = {}

for _, recipe in ipairs(Catalog.recipes) do
  if recipe.skill > MINIMUM_SKILL then
    RECIPES[#RECIPES + 1] = recipe
  end
end

table.sort(RECIPES, function(left, right)
  if left.skill ~= right.skill then return left.skill < right.skill end
  return left.name < right.name
end)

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

table.sort(HERBS, function(left, right)
  return left.data.name < right.data.name
end)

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
  if settings.panelScale == nil then settings.panelScale = 1 end
  settings.position = settings.position or {point = "CENTER", relativePoint = "CENTER", x = 0, y = 0}
  return settings
end

local function CreateText(parent, template)
  local text = parent:CreateFontString(nil, "OVERLAY", template)
  text:SetWordWrap(false)
  return text
end

local function SetButtonLabel(button, value)
  button.label:SetText(value)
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

local function FormatHerbName(item)
  return "|cff" .. item.color .. item.name .. "|r"
end

local function GetIngredientName(module, itemID)
  local data = Catalog.ingredients[itemID]
  if data then return data.name end
  local name = module:QueryItemInfo(itemID)
  return name or ("Item " .. itemID)
end

local function BuildIngredientText(module, recipe)
  local parts = {}
  for _, ingredient in ipairs(recipe.ingredients) do
    local data = Catalog.ingredients[ingredient.itemID]
    local name = GetIngredientName(module, ingredient.itemID)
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
  return result
end

local function GetAuctionatorAPI()
  local auctionator = Auctionator
  local api = auctionator and auctionator.API and auctionator.API.v1
  if not api or type(api.GetAuctionPriceByItemID) ~= "function" then return nil end
  return api
end

local function GetFavoriteTable(settings, kind)
  return settings.favorites[kind]
end

local function SplitSearchWords(text)
  local words = {}
  for word in string.gmatch(string.lower(text or ""), "%w+") do
    words[#words + 1] = word
  end
  return words
end

local function EditDistance(left, right)
  if #left > #right then left, right = right, left end
  local previous = {}
  for column = 0, #right do previous[column] = column end
  for row = 1, #left do
    local current = {[0] = row}
    for column = 1, #right do
      local cost = left:sub(row, row) == right:sub(column, column) and 0 or 1
      current[column] = math.min(current[column - 1] + 1, previous[column] + 1, previous[column - 1] + cost)
    end
    previous = current
  end
  return previous[#right]
end

local function FuzzyWordMatches(query, candidate)
  if candidate:find(query, 1, true) then return true end
  local queryPosition = 1
  for position = 1, #candidate do
    if candidate:sub(position, position) == query:sub(queryPosition, queryPosition) then
      queryPosition = queryPosition + 1
      if queryPosition > #query then return true end
    end
  end
  local maxDistance = math.max(1, math.floor(#query / 3))
  if #query < 4 or math.abs(#query - #candidate) > maxDistance then return false end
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

local RECIPE_SEARCH_WORDS = {}
for _, recipe in ipairs(RECIPES) do
  local words = SplitSearchWords(recipe.name)
  for _, ingredient in ipairs(recipe.ingredients) do
    local item = Catalog.ingredients[ingredient.itemID]
    if item then
      for _, word in ipairs(SplitSearchWords(item.name)) do
        words[#words + 1] = word
      end
    end
  end
  RECIPE_SEARCH_WORDS[recipe] = words
end

local function GetVisibleRecipes(settings, queryWords, economics)
  local visible = {}
  local favorites = settings.favorites.crafts
  for _, recipe in ipairs(RECIPES) do
    if MatchesSearch(RECIPE_SEARCH_WORDS[recipe], queryWords) then
      visible[#visible + 1] = recipe
    end
  end
  table.sort(visible, function(left, right)
    local leftFavorite = favorites[left.spellID] == true
    local rightFavorite = favorites[right.spellID] == true
    if settings.favoritesOnTop and leftFavorite ~= rightFavorite then return leftFavorite end
    if settings.sortKey == "profit" then
      local leftEconomics = economics and economics[left.spellID]
      local rightEconomics = economics and economics[right.spellID]
      local leftProfit = leftEconomics and leftEconomics.profitPerCraft
      local rightProfit = rightEconomics and rightEconomics.profitPerCraft
      if leftProfit == nil and rightProfit ~= nil then return false end
      if leftProfit ~= nil and rightProfit == nil then return true end
      if leftProfit ~= rightProfit then
        if settings.sortDescending then return leftProfit > rightProfit end
        return leftProfit < rightProfit
      end
    end
    local leftName = string.lower(left.name)
    local rightName = string.lower(right.name)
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
  for _, herb in ipairs(HERBS) do
    if MatchesSearch(SplitSearchWords(herb.data.name), queryWords) then
      visible[#visible + 1] = herb
    end
  end
  table.sort(visible, function(left, right)
    local leftFavorite = favorites[left.itemID] == true
    local rightFavorite = favorites[right.itemID] == true
    if settings.favoritesOnTop and leftFavorite ~= rightFavorite then return leftFavorite end
    local leftName = string.lower(left.data.name)
    local rightName = string.lower(right.data.name)
    if leftName ~= rightName then
      if settings.sortKey == "name" and settings.sortDescending then return leftName > rightName end
      return leftName < rightName
    end
    return left.itemID < right.itemID
  end)
  return visible
end

function Module:ToggleSort(sortKey)
  local settings = GetSettings()
  if settings.sortKey == sortKey then
    settings.sortDescending = not settings.sortDescending
  else
    settings.sortKey = sortKey
    settings.sortDescending = sortKey == "profit"
  end
  if self.scrollFrame then self.scrollFrame:SetVerticalScroll(0) end
  self:RefreshPanel()
end

function Module:SetFavorite(kind, id)
  local settings = GetSettings()
  local favorites = GetFavoriteTable(settings, kind)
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

local function GetCurrentPrice(api, cache, checked, itemID)
  if not checked[itemID] then
    checked[itemID] = true
    local price = api.GetAuctionPriceByItemID(ADDON_NAME, itemID)
    if type(price) == "number" and price > 0 then cache[itemID] = price end
  end
  return cache[itemID]
end

function Module:RefreshPrices()
  self.economics = {}
  self.herbPrices = {}
  local api = GetAuctionatorAPI()
  if not api then
    self.priceStatus = "Auctionator unavailable"
    self:RefreshPanel()
    return
  end

  local auctionPrices, checkedAuctionPrices = {}, {}
  local materialPrices, materialSources, checkedMaterialPrices = {}, {}, {}
  local function GetAuctionPrice(itemID)
    return GetCurrentPrice(api, auctionPrices, checkedAuctionPrices, itemID)
  end
  local function GetMaterialPrice(itemID)
    if not checkedMaterialPrices[itemID] then
      checkedMaterialPrices[itemID] = true
      local auctionPrice = GetAuctionPrice(itemID)
      local vendorPrice
      if type(api.GetVendorPriceByItemID) == "function" then
        vendorPrice = api.GetVendorPriceByItemID(ADDON_NAME, itemID)
      end
      if type(vendorPrice) == "number" and vendorPrice > 0
        and (not auctionPrice or vendorPrice <= auctionPrice) then
        materialPrices[itemID] = vendorPrice
        materialSources[itemID] = "Vendor"
      elseif auctionPrice then
        materialPrices[itemID] = auctionPrice
        materialSources[itemID] = "Auctionator"
      end
    end
    return materialPrices[itemID], materialSources[itemID]
  end

  local hasMissingPrices = false
  for _, recipe in ipairs(RECIPES) do
    local totalCost, missingCount, ingredientPrices = 0, 0, {}
    for _, ingredient in ipairs(recipe.ingredients) do
      local unitPrice, source = GetMaterialPrice(ingredient.itemID)
      local ingredientTotal = unitPrice and unitPrice * ingredient.quantity or nil
      ingredientPrices[#ingredientPrices + 1] = {
        itemID = ingredient.itemID,
        quantity = ingredient.quantity,
        unitPrice = unitPrice,
        totalCost = ingredientTotal,
        source = source,
      }
      if ingredientTotal then
        totalCost = totalCost + ingredientTotal
      else
        missingCount = missingCount + 1
      end
    end

    local salePrice = GetAuctionPrice(recipe.itemID)
    local profitPerCraft
    if missingCount == 0 and salePrice then
      profitPerCraft = math.floor(salePrice * (recipe.outputCount or 1) * 0.95 + 0.5) - totalCost
    else
      hasMissingPrices = true
    end
    self.economics[recipe.spellID] = {
      totalCost = missingCount == 0 and totalCost or nil,
      salePrice = salePrice,
      profitPerCraft = profitPerCraft,
      outputCount = recipe.outputCount or 1,
      missingCount = missingCount,
      ingredients = ingredientPrices,
    }
  end

  for _, herb in ipairs(HERBS) do
    self.herbPrices[herb.itemID] = GetAuctionPrice(herb.itemID)
  end
  self.priceStatus = hasMissingPrices and "Some prices missing" or "Prices updated"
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
  local favorites = GetFavoriteTable(settings, row.favoriteKind)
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
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", row, "LEFT", 7, 0)
  row.favorite:ClearAllPoints()
  row.favorite:SetPoint("LEFT", row.icon, "RIGHT", 3, 0)
  row.name:ClearAllPoints()
  row.name:SetPoint("LEFT", row.favorite, "RIGHT", 6, 0)
  row.name:SetWidth(185)
  row.profit:ClearAllPoints()
  row.profit:SetPoint("RIGHT", row, "RIGHT", -8, 0)
  row.profit:SetWidth(PROFIT_COLUMN_WIDTH)
  row.cost:ClearAllPoints()
  row.cost:SetPoint("RIGHT", row.profit, "LEFT", -8, 0)
  row.cost:SetWidth(90)
  row.sale:ClearAllPoints()
  row.sale:SetPoint("RIGHT", row.cost, "LEFT", -8, 0)
  row.sale:SetWidth(82)
  row.materials:ClearAllPoints()
  row.materials:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
  row.materials:SetPoint("RIGHT", row.sale, "LEFT", -8, 0)
  row.materials:SetPoint("TOP", row, "TOP", 0, -2)
  row.materials:SetPoint("BOTTOM", row, "BOTTOM", 0, 2)
end

function Module:CreateRow(index)
  local row = CreateFrame("Frame", nil, self.rowContainer)
  row:SetHeight(RECIPE_ROW_HEIGHT)
  row:EnableMouse(true)
  row.background = row:CreateTexture(nil, "BACKGROUND")
  row.background:SetAllPoints()
  row.background:SetColorTexture(1, 1, 1, 0.035)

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
      if GameTooltip and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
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
  row.favorite:SetScript("OnLeave", function(button) HideTooltip(button) end)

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

  row:SetScript("OnEnter", ShowRecipeTooltip)
  row:SetScript("OnLeave", HideTooltip)
  AnchorRowColumns(row)
  self.rows[index] = row
  return row
end

local function ConfigureRecipeRow(module, row, index, topOffset, recipe)
  local settings = GetSettings()
  local economics = module.economics and module.economics[recipe.spellID]
  local _, icon = module:QueryItemInfo(recipe.itemID)
  local outputCount = recipe.outputCount or 1
  row:SetHeight(RECIPE_ROW_HEIGHT)
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", module.rowContainer, "TOPLEFT", 0, -topOffset)
  row:SetPoint("TOPRIGHT", module.rowContainer, "TOPRIGHT", 0, -topOffset)
  row.background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.045 or 0.02)
  row.icon:SetTexture(icon)
  row.icon:SetSize(20, 20)
  row.favoriteKind = "crafts"
  row.favoriteID = recipe.spellID
  SetFavoriteButton(row, settings)
  row.name:SetText(outputCount > 1 and (recipe.name .. " (" .. outputCount .. "x)") or recipe.name)
  row.materials:SetText(BuildIngredientText(module, recipe))
  local textHeight = row.materials:GetStringHeight()
  local _, fontHeight = row.materials:GetFont()
  local rowHeight = RECIPE_ROW_HEIGHT
  if textHeight > (fontHeight or 12) * 1.5 then
    rowHeight = WRAPPED_RECIPE_ROW_HEIGHT
  end
  row:SetHeight(rowHeight)
  row.sale:SetText(FormatMoney(economics and economics.salePrice))
  row.cost:SetText(FormatMoney(economics and economics.totalCost))
  row.profit:SetText(FormatProfit(economics and economics.profitPerCraft))
  row.recipe = recipe
  row.economics = economics
  row.icon:Show()
  row.name:Show()
  row.materials:Show()
  row.sale:Show()
  row.cost:Show()
  row.profit:Show()
  row:SetScript("OnEnter", ShowRecipeTooltip)
  row:SetScript("OnLeave", HideTooltip)
  row:Show()
  return rowHeight
end


local function ConfigureHerbRow(module, row, index, herb)
  local settings = GetSettings()
  local _, icon = module:QueryItemInfo(herb.itemID)
  row:SetHeight(HERB_ROW_HEIGHT)
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", module.rowContainer, "TOPLEFT", 0, -(index - 1) * HERB_ROW_HEIGHT)
  row:SetPoint("TOPRIGHT", module.rowContainer, "TOPRIGHT", 0, -(index - 1) * HERB_ROW_HEIGHT)
  row.background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.035 or 0.015)
  row.icon:SetTexture(icon)
  row.icon:SetSize(18, 18)
  row.favoriteKind = "herbs"
  row.favoriteID = herb.itemID
  SetFavoriteButton(row, settings)
  row.name:SetText(FormatHerbName(herb.data))
  row.materials:SetText("")
  row.sale:SetText(FormatMoney(module.herbPrices and module.herbPrices[herb.itemID]))
  row.cost:SetText("")
  row.profit:SetText("")
  row.recipe = nil
  row.economics = nil
  row.icon:Show()
  row.name:Show()
  row.materials:Show()
  row.sale:Show()
  row.cost:Hide()
  row.profit:Hide()
  row:SetScript("OnEnter", nil)
  row:SetScript("OnLeave", nil)
  row:Show()
end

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
    GameTooltip:SetText(sortKey == "profit" and "Sort by net profit" or "Sort by name", 1, 1, 1)
    GameTooltip:AddLine("Click again to reverse the order.", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function(control) HideTooltip(control) end)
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

function Module:CreatePanel()
  local settings = GetSettings()
  local position = settings.position
  local size = settings.panelSize or {}
  local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  panel:SetSize(size.width or PANEL_WIDTH, size.height or PANEL_HEIGHT)
  panel:SetScale(settings.panelScale or 1)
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
  panel:SetBackdropColor(0, 0, 0, 0.72)
  panel:SetPoint(position.point or "CENTER", UIParent, position.relativePoint or "CENTER", position.x or 0, position.y or 0)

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
    if self.scrollFrame then self.scrollFrame:SetVerticalScroll(0) end
    self:RefreshPanel()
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
  columns:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -30)
  local craftHeader = CreateColumnHeader(columns, "Alchemy craft", 185, "name")
  craftHeader:SetPoint("LEFT", columns, "LEFT", 54, 0)
  local materialHeader = CreateColumnHeader(columns, "Required materials", 300)
  materialHeader:SetPoint("LEFT", craftHeader, "RIGHT", 8, 0)
  materialHeader:SetPoint("RIGHT", columns, "RIGHT", -349, 0)
  SetColumnHeaderJustify(materialHeader, "LEFT")
  local saleHeader = CreateColumnHeader(columns, "AH / item", 82)
  saleHeader:SetPoint("RIGHT", columns, "RIGHT", -259, 0)
  SetColumnHeaderJustify(saleHeader, "RIGHT")
  local costHeader = CreateColumnHeader(columns, "Cost / craft", 90)
  costHeader:SetPoint("RIGHT", columns, "RIGHT", -161, 0)
  SetColumnHeaderJustify(costHeader, "RIGHT")
  local profitHeader = CreateColumnHeader(columns, "Net if crafted & sold", PROFIT_COLUMN_WIDTH, "profit")
  profitHeader:SetPoint("RIGHT", columns, "RIGHT", -8, 0)
  SetColumnHeaderJustify(profitHeader, "RIGHT")

  local scrollFrame = CreateFrame("ScrollFrame", nil, panel)
  scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -50)
  scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -RESIZE_HANDLE_SIZE, 0)
  scrollFrame:EnableMouseWheel(true)
  local rowContainer = CreateFrame("Frame", nil, scrollFrame)
  rowContainer:SetSize(math.max(1, panel:GetWidth() - RESIZE_HANDLE_SIZE), 1)
  scrollFrame:SetScrollChild(rowContainer)
  scrollFrame:SetScript("OnSizeChanged", function(frame)
    rowContainer:SetWidth(math.max(1, frame:GetWidth()))
  end)
  scrollFrame:SetScript("OnMouseWheel", function(frame, delta)
    local maximum = frame:GetVerticalScrollRange()
    local offset = frame:GetVerticalScroll() - delta * 36
    frame:SetVerticalScroll(math.max(0, math.min(maximum, offset)))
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
  local startWidth, startHeight
  resizeHandle:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    startWidth, startHeight = panel:GetSize()
    local left = panel:GetLeft() - UIParent:GetLeft()
    local top = panel:GetTop() - UIParent:GetTop()
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top)
    panel:StartSizing("BOTTOMRIGHT")
  end)
  resizeHandle:SetScript("OnMouseUp", function(_, button)
    if button ~= "LeftButton" or not startWidth then return end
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
    startWidth, startHeight = nil, nil
    Module:RefreshPanel()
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
end

function Module:RefreshPanel()
  if not self.panel then return end
  local settings = GetSettings()
  if not self:IsEnabled() or not settings.showPanel then
    self.panel:Hide()
    return
  end

  local herbsView = settings.showHerbs
  local queryWords = SplitSearchWords(self.searchText or "")
  local visibleRows = herbsView
    and GetVisibleHerbs(settings, queryWords)
    or GetVisibleRecipes(settings, queryWords, self.economics)
  self.panel:SetScale(settings.panelScale or 1)
  if settings.panelSize then
    self.panel:SetSize(settings.panelSize.width or PANEL_WIDTH, settings.panelSize.height or PANEL_HEIGHT)
  else
    self.panel:SetSize(PANEL_WIDTH, PANEL_HEIGHT)
  end
  self.title:SetText(herbsView and "Alchemy herb prices" or "Alchemy recipe profits")
  if #visibleRows == 0 and #queryWords > 0 then
    self.hint:SetText(herbsView and "No matching herbs" or "No matching crafts")
  else
    self.hint:SetText(self.priceStatus or "Prices not loaded")
  end
  SetButtonLabel(self.herbsButton, herbsView and "Crafts" or "Herbs")
  SetColumnHeaderText(self.craftHeader, herbsView and "Herb" or "Alchemy craft")
  SetColumnHeaderText(self.materialHeader, herbsView and "" or "Required materials")
  SetColumnHeaderText(self.saleHeader, herbsView and "AH price" or "AH / item")
  SetColumnHeaderText(self.costHeader, herbsView and "" or "Cost / craft")
  SetColumnHeaderText(self.profitHeader, herbsView and "" or "Net if crafted & sold")
  self.profitHeader:SetEnabled(not herbsView)
  UpdateSortIndicator(self.craftHeader, settings, "name")
  if herbsView then
    self.profitHeader.sortMarker:SetText("")
  else
    UpdateSortIndicator(self.profitHeader, settings, "profit")
  end
  self.favoritesCheck:SetChecked(settings.favoritesOnTop)

  local rowWidth = math.max(1, self.scrollFrame:GetWidth())
  self.rowContainer:SetSize(rowWidth, 1)
  self.resizeHandle:Show()
  local contentHeight = 0
  for index, entry in ipairs(visibleRows) do
    local row = self.rows[index] or self:CreateRow(index)
    if herbsView then
      ConfigureHerbRow(self, row, index, entry)
      contentHeight = contentHeight + HERB_ROW_HEIGHT
    else
      contentHeight = contentHeight + ConfigureRecipeRow(self, row, index, contentHeight, entry)
    end
  end
  for rowIndex = #visibleRows + 1, #self.rows do
    self.rows[rowIndex]:Hide()
  end
  self.rowContainer:SetHeight(math.max(1, contentHeight))
  self.scrollFrame:UpdateScrollChildRect()
  local scrollRange = self.scrollFrame:GetVerticalScrollRange()
  if self.scrollFrame:GetVerticalScroll() > scrollRange then
    self.scrollFrame:SetVerticalScroll(scrollRange)
  end
  self.panel:Show()
end

function Module:ToggleHerbs()
  local settings = GetSettings()
  settings.showHerbs = not settings.showHerbs
  if self.scrollFrame then self.scrollFrame:SetVerticalScroll(0) end
  self:RefreshPrices()
end

function Module:OpenSettings()
  Settings.OpenToCategory(self.settingsCategoryID)
end

function Module:OnItemInfoReceived(_, itemID)
  if self.pendingItemInfo[itemID] then
    self.pendingItemInfo[itemID] = nil
    self:RefreshPanel()
  end
end

function Module:OnAddonLoaded(_, name)
  if name == "Auctionator" then self:RefreshPrices() end
end

function Module:OnProfileChanged()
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
  if not self.panel then self:CreatePanel() end
  Addon:RegisterChatCommand("fffalchemy", function() self:OpenPanel() end)
  self:RegisterEvent("ADDON_LOADED", "OnAddonLoaded")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfoReceived")
  self.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
  self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
  self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
  self:RefreshPrices()
end

function Module:OnDisable()
  Addon:UnregisterChatCommand("fffalchemy")
  self:UnregisterAllEvents()
  if self.db then
    self.db.UnregisterCallback(self, "OnProfileChanged")
    self.db.UnregisterCallback(self, "OnProfileCopied")
    self.db.UnregisterCallback(self, "OnProfileReset")
  end
  if GameTooltip and self.rows then
    for _, row in ipairs(self.rows) do HideTooltip(row) end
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
      desc = "Switch between the recipe-profit list and the required herbs with their Auctionator auction prices.",
      get = function() return GetSettings().showHerbs end,
      set = function(_, value)
        GetSettings().showHerbs = value
        if Module.scrollFrame then Module.scrollFrame:SetVerticalScroll(0) end
        Module:RefreshPanel()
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
