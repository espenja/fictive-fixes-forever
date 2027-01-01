-- Index guide picks by slot and class, and search across guides and phases.
local _, addonTable = ...
local highlight = addonTable.BiSHighlight
local packs, catalogs, classItems = {}, {}, {}
for key in pairs(addonTable.BiSGuides) do packs[#packs + 1] = key end
table.sort(packs)

local WOWTBC_COLOR = {0.50, 0.79, 1}
local GUIDE_BADGES = {
  {key = "wowhead", name = "Wowhead", color = {1, 0.59, 0.56}},
  {key = "wowtbcRank", name = "WoWTBC.gg Pre-Raid", short = "WoWTBC Pre-Raid", color = WOWTBC_COLOR},
  {key = "realisticRank", name = "WoWTBC.gg Realistic", short = "WoWTBC Realistic", color = WOWTBC_COLOR},
  {key = "t1Rank", name = "WoWTBC.gg T1", short = "WoWTBC T1", color = WOWTBC_COLOR},
}
local SPLIT_SLOTS = {Rings = "Ring", Trinkets = "Trinket"}

local function HasSuffix(name, suffix)
  if not name then return false end
  if type(suffix) == "string" then return name:find(suffix, -#suffix, true) ~= nil end
  for _, roll in ipairs(suffix) do
    if name:find(roll, -#roll, true) then return true end
  end
  return false
end

local function SuffixLabel(suffix)
  return (type(suffix) == "string" and suffix or table.concat(suffix, ",")):sub(2)
end

local function LinkName(link)
  return link:match("|h%[(.-)%]|h")
end

local WOWTBC_RANK_KEYS = {"wowtbcRank", "realisticRank", "t1Rank"}
local WOWTBC_SLOTS = {
  head = "Head", neck = "Neck", shoulder = "Shoulders", back = "Back", chest = "Chest",
  wrist = "Wrists", hands = "Hands", waist = "Waist", legs = "Legs", feet = "Feet",
  ["finger 1"] = "Rings", ["finger 2"] = "Rings", ["trinket 1"] = "Trinkets", ["trinket 2"] = "Trinkets",
  ["off hand"] = "Offhands",
}

local function WoWTBCSlot(pack, position)
  -- Without a shared weapon slot, each item's handedness decides its slot.
  if position == "weapon" or position == "main hand" then return pack.weaponSlot end
  if position == "ranged" then return pack.rangedSlot or "Ranged" end
  local label = WOWTBC_SLOTS[position]
  if not label then error("Unknown WoWTBC.gg placement: " .. position) end
  return label
end

local function AddWoWTBCSource(entry, info)
  local source, sourceType = info[2], info[3]
  if source == "" then source = nil end
  if sourceType == "" then sourceType = nil end
  local requirement = info.requirement and ("\nRequires " .. info.requirement .. ".") or ""
  local typeLabel = sourceType and ("  ·  " .. sourceType) or ""
  entry.wowtbcSource = (source or "Source not listed") .. typeLabel .. requirement

  -- Keep the guide's own route or Wowhead source when available.
  if entry.acquisition then return end
  local instructions = source
  if not instructions then
    instructions = sourceType
      and ("WoWTBC.gg lists this as " .. sourceType .. " but does not name the specific source.")
      or "WoWTBC.gg does not list an acquisition source for this item."
  end
  local detailKind = sourceType and sourceType:match("^Quest") and "quest" or "key"
  entry.acquisition = {
    title = sourceType or (source and "Acquisition" or "Source not listed"),
    instructions = instructions .. requirement,
    detail = highlight(detailKind, instructions) .. requirement,
  }
end

local function BuildCatalog(pack, preRaid, data)
  local wowtbc
  if not preRaid then data, wowtbc = pack.wowhead, pack.wowtbc end
  local sets = data and data.sets
  local guideName = pack.spec .. " " .. pack.className
  local phase = preRaid and (data.variant or data.raidTier) or nil
  local searchName = phase and (guideName .. " · " .. phase) or guideName
  local slots, bySlot, items, guideViews = {}, {}, {}, {all = not phase}
  local catalog = {slots = slots, items = items, guideViews = guideViews, pack = pack, name = guideName,
    wowhead = data, wowtbc = wowtbc, phase = phase, preRaid = preRaid}
  local function GetSlot(label)
    local slot = bySlot[label]
    if not slot then
      slot = {label = label, all = {}, wowhead = {}, wowtbcRank = {{}, {}}, realisticRank = {{}, {}}, t1Rank = {{}, {}}, byItem = {}}
      if sets then slot.wowheadSets = {} end
      slots[#slots + 1], bySlot[label] = slot, slot
    end
    return slot
  end
  local function AddEntry(slot, item)
    local id = item[1]
    local entry = {slot = slot.label, item = item, suffix = item.suffix, order = {}}
    local list = slot.all
    list[#list + 1] = entry
    slot.byItem[id] = entry
    local first = items[id]
    if first then
      -- Keep the first placement for tracking, but let filters see every pick.
      entry.nextItemPick = first.nextItemPick
      first.nextItemPick = entry
    else
      items[id] = entry
    end
    return entry
  end

  if data then
    guideViews.wowhead = true
    for _, source in ipairs(data.slots) do
      local slot = GetSlot(source.label)
      slot.note = source.note
      for position, row in ipairs(source.rows) do
        for _, item in ipairs(row[3]) do
          local primary = slot.byItem[item[1]]
          local entry
          if primary and primary.suffix == item.suffix then
            -- A guide can give one item several ranks. Keep each row in
            -- Wowhead, but only the first in All guides and tracking.
            entry = {slot = slot.label, item = item, suffix = item.suffix, order = {}, repeated = true}
            if not primary.wowheadRepeats then primary.wowheadRepeats = {} end
            primary.wowheadRepeats[#primary.wowheadRepeats + 1] = entry
          else
            entry = AddEntry(slot, item)
          end
          entry.wowhead, entry.companion = row[1], row.companion
          -- Pre-BiS is a rating within the raid list, not a separate guide.
          entry.wowheadTier = data.raidTier
          entry.order.wowhead = position
          slot.wowhead[#slot.wowhead + 1] = entry
          entry.wowheadSource = item.source or row[2]
        end
      end
    end
    if sets then
      for setIndex, set in ipairs(sets) do
        for _, pick in ipairs(set.picks) do
          local slot, item = GetSlot(pick[2]), pick[3]
          local entry = slot.byItem[item[1]] or AddEntry(slot, item)
          entry.wowheadSource = entry.wowheadSource or pick[4]
          if data.raidTier and not set.preRaid and not entry.wowhead then entry.wowheadTier = data.raidTier end
          entry.wowheadUnranked = entry.wowheadUnranked or set.contextLabel or "Set pick"
          local entries = slot.wowheadSets[setIndex]
          if not entries then entries = {}; slot.wowheadSets[setIndex] = entries end
          entries[#entries + 1] = {entry = entry, item = item, position = pick[1], source = pick[4], contextLabel = set.contextLabel}
        end
      end
    end
  end

  if wowtbc then
    for mode, rankKey in ipairs(WOWTBC_RANK_KEYS) do
      local list = wowtbc.lists[mode]
      if list then guideViews[rankKey] = true end
      for _, placement in ipairs(list or {}) do
        local position = placement[1]
        local lane = position:sub(-2) == " 2" and 2 or 1
        local label = WoWTBCSlot(pack, position)
        for index = 2, #placement do
          local id = placement[index]
          local info = wowtbc.items[id]
          local slot = GetSlot(label or (info.twoHanded and "2H Weapons" or "1H Weapons"))
          if position == "weapon" and not label then slot[rankKey].combinedWeapon = true end
          if placement.alternativesOnly then slot[rankKey].alternativesOnly = true end
          local entry = slot.byItem[id] or AddEntry(slot, {id, info[1], faction = info.faction, suffix = info.suffix})
          entry.wowtbc = info
          local entries = slot[rankKey][lane]
          entries[#entries + 1] = entry
          local order = entry.order[rankKey]
          if not order then order = {}; entry.order[rankKey] = order end
          order[lane] = index - 1
          -- A first pick in either ring or trinket slot wins over an alternative.
          if index == 2 and not placement.alternativesOnly then
            entry[rankKey] = "BiS"
          elseif not entry[rankKey] then
            entry[rankKey] = "Alternative"
          end
        end
      end
    end
  end

  local function CompleteEntry(entry)
    entry.catalog, entry.guideName, entry.spec = catalog, searchName, pack.spec
    entry.tier = entry.wowheadTier or (entry.t1Rank and "T1" or "PRE")
    local guides = {}
    entry.badgeLabels = {}
    for index, guide in ipairs(GUIDE_BADGES) do
      local rank = entry[guide.key] or (guide.key == "wowhead" and entry.wowheadUnranked)
      if rank then
        guides[#guides + 1] = guide.name .. ": " .. rank
        local order = entry.order[guide.key]
        if SPLIT_SLOTS[entry.slot] and guide.key ~= "wowhead" then
          order = (order[1] or "–") .. "/" .. (order[2] or "–")
        elseif guide.key ~= "wowhead" then
          order = order[1]
        end
        local label = rank == "Alternative" and "Alt" or rank == "Alternative BiS" and "Alt BiS" or rank
        entry.badgeLabels[index] = (guide.short or guide.name) .. (order and (" #" .. order) or "") .. ": " .. label
      end
    end
    entry.guides = table.concat(guides, "  ·  ")
    entry.rank = entry.wowhead or entry.wowheadUnranked
      or ((entry.wowtbcRank == "BiS" or entry.realisticRank == "BiS" or entry.t1Rank == "BiS") and "BiS" or "Alt")
    local id = entry.item[1]
    entry.price = data and data.reals and data.reals[id]
    entry.acquisition = data and data.acquisition and data.acquisition[id]
    -- Share raid routes with T1 cards without copying Wowhead's rank.
    if not entry.acquisition and entry.t1Rank and pack.phase1 and pack.phase1.acquisition then
      entry.acquisition = pack.phase1.acquisition[id]
      local alternate = pack.phase1.alternate
      if not entry.acquisition and alternate then entry.acquisition = alternate.acquisition[id] end
    end
    if not entry.acquisition and entry.wowheadSource then
      local source = entry.wowheadSource
      entry.acquisition = {title = "Wowhead source", instructions = source, detail = highlight("key", source)}
    end
    if entry.wowtbc then AddWoWTBCSource(entry, entry.wowtbc) end
  end
  for _, slot in ipairs(slots) do
    slot.byItem = nil
    for _, entry in ipairs(slot.all) do
      CompleteEntry(entry)
      if entry.wowheadRepeats then
        for _, repeated in ipairs(entry.wowheadRepeats) do
          repeated.wowtbc = entry.wowtbc
          for _, key in ipairs(WOWTBC_RANK_KEYS) do
            repeated[key] = entry[key]
            repeated.order[key] = entry.order[key]
          end
          CompleteEntry(repeated)
        end
      end
    end
  end
  return catalog
end

local function GetCatalog(key)
  if not catalogs[key] then catalogs[key] = BuildCatalog(addonTable.BiSGuides[key]) end
  return catalogs[key]
end

local function GetPhaseCatalog(catalog)
  if catalog.phase then return catalog end
  if not catalog.pack.phase1 then return end
  if not catalog.phaseCatalog then
    local data = catalog.pack.phase1
    catalog.phaseCatalog = BuildCatalog(catalog.pack, catalog, data)
    if data.alternate then catalog.phaseCatalog.alternate = BuildCatalog(catalog.pack, catalog, data.alternate) end
  end
  return catalog.phaseCatalog
end

local function GetClassEntries(classToken, id)
  if not classToken then return end
  local items = classItems[classToken]
  if not items then
    items = {}
    local function AddCatalog(catalog)
      for _, slot in ipairs(catalog.slots) do
        for _, entry in ipairs(slot.all) do
          local itemID = entry.item[1]
          local entries = items[itemID]
          if not entries then entries = {}; items[itemID] = entries end
          entries[#entries + 1] = entry
        end
      end
    end
    for _, key in ipairs(packs) do
      local pack = addonTable.BiSGuides[key]
      if pack.class == classToken then
        local catalog = GetCatalog(key)
        AddCatalog(catalog)
        local phase = GetPhaseCatalog(catalog)
        if phase then
          AddCatalog(phase)
          if phase.alternate then AddCatalog(phase.alternate) end
        end
      end
    end
    classItems[classToken] = items
  end
  return items[tonumber(id)]
end

local function MatchClassItem(classToken, id, link)
  local entries = GetClassEntries(classToken, id)
  if not entries then return false end
  local waitingForLink
  for _, entry in ipairs(entries) do
    if not entry.suffix then return entry end
    if link then
      if HasSuffix(LinkName(link), entry.suffix) then return entry end
    else
      waitingForLink = true
    end
  end
  if waitingForLink then return nil end
  return false
end

local function BestPosition(order)
  if type(order) ~= "table" then return order end
  if order[1] and order[2] then return math.min(order[1], order[2]) end
  return order[1] or order[2]
end

-- One catalog can contain both raid and pre-raid recommendations.
local function RankTier(entry, key)
  if key == "wowhead" then return entry.wowheadTier or "PRE" end
  return key == "t1Rank" and "T1" or "PRE"
end

local function TierPosition(entry, tier)
  local best
  for _, guide in ipairs(GUIDE_BADGES) do
    local order = entry.order[guide.key]
    if order and RankTier(entry, guide.key) == tier then
      local position = BestPosition(order)
      if not best or position < best then best = position end
    end
  end
  return best
end

local function GetClassItemSpecs(classToken, id, link)
  local entries = GetClassEntries(classToken, id)
  if not entries then return false end
  if entries.fixedSpecs then return entries.fixedSpecs end
  local specs, seen, hasSuffix, name
  for _, entry in ipairs(entries) do
    if entry.suffix and not hasSuffix then
      hasSuffix = true
      name = link and LinkName(link)
    end
    if not entry.suffix or HasSuffix(name, entry.suffix) then
      if not specs then specs, seen = {tier = entry.tier}, {} end
      -- A later raid pick can upgrade the badge even for the same spec.
      if entry.tier == "T1" and specs.tier ~= "T1" then specs.tier, specs.position = "T1", nil end
      if entry.tier == specs.tier and specs.position ~= 1 then
        local position = TierPosition(entry, specs.tier)
        if position and (not specs.position or position < specs.position) then specs.position = position end
      end
      if not seen[entry.spec] then
        seen[entry.spec] = true
        specs[#specs + 1] = entry.spec
      end
    end
  end
  -- Bag updates can reuse this list only when every guide accepts any roll.
  if not hasSuffix then entries.fixedSpecs = specs end
  if specs then return specs end
  if not link then return nil end
  return false
end

local function AddTier(lines, spec, tier, ranks)
  lines[#lines + 1] = "|cffffd064" .. spec .. "|r · " .. addonTable.BiS.Widgets.TIER_TEXT[tier] .. ":"
  for _, label in ipairs(ranks) do lines[#lines + 1] = "  " .. label end
end

local function GetClassItemRanks(classToken, id, name, expanded, onlySpec)
  local entries = GetClassEntries(classToken, id)
  if not entries then return end
  local lines, hasEarlier = {}, false
  local widgets = addonTable.BiS.Widgets
  local mode = expanded and "all" or addonTable.Addon.db.profile.bisTooltipMode or "summary"
  -- The class index keeps every edition of a spec together. Read each source
  -- across those editions before moving on to the next source.
  local first = 1
  while first <= #entries do
    local spec, last = entries[first].catalog.name, first
    while entries[last + 1] and entries[last + 1].catalog.name == spec do last = last + 1 end
    if not onlySpec or spec == onlySpec then
      local ranks = {}
      local best, summary
      for index, guide in ipairs(GUIDE_BADGES) do
        for i = first, last do
          local entry = entries[i]
          if entry.badgeLabels[index] and (not entry.suffix or HasSuffix(name, entry.suffix)) then
            local key = guide.key
            local tier = RankTier(entry, key)
            local order = entry.order[key]
            local rating = entry[key] or entry.wowheadUnranked
            local position = BestPosition(order)
            if tier == "PRE" and mode == "summary" and (not summary or (position and
                (not best or position < best or (position == best and rating == "BiS")))) then
              best, summary = position, rating
            end
            local group = ranks[tier]
            if not group then group = {}; ranks[tier] = group end
            local source = key == "realisticRank" and "WoWTBC Realistic" or key == "wowhead" and "Wowhead" or "WoWTBC"
            local variant = entry.catalog.wowhead.variant
            if variant then source = variant .. " · " .. source end
            local label = "|cffffffff" .. source .. "|r " .. widgets.RankText(order, rating, key ~= "wowhead" and SPLIT_SLOTS[entry.slot])
            if not group[label] then
              group[label] = true
              group[#group + 1] = label
            end
          end
        end
      end
      if ranks.T1 then AddTier(lines, spec, "T1", ranks.T1) end
      if ranks.PRE then
        if ranks.T1 and addonTable.Addon.db.profile.bisTooltipMode ~= "all" then hasEarlier = true end
        if mode == "all" or not ranks.T1 then
          AddTier(lines, spec, "PRE", ranks.PRE)
        elseif summary then
          lines[#lines + 1] = "  " .. widgets.TIER_TEXT.PRE .. ": " .. widgets.RankText(best, summary)
        end
      end
    end
    first = last + 1
  end
  if #lines > 0 then return lines, hasEarlier end
end

local function MatchesItemRoll(badge, link)
  return not badge.suffix or (link and HasSuffix(LinkName(link), badge.suffix))
end

local function HasPick(catalog, entry)
  local pick = catalog.items[entry.item[1]]
  while pick do
    if pick.slot == entry.slot and pick.suffix == entry.suffix then return true end
    pick = pick.nextItemPick
  end
  return false
end

local function AlreadyListed(catalog, entry)
  local base = catalog.preRaid
  if not base then return false end
  return HasPick(base, entry) or (catalog ~= base.phaseCatalog and HasPick(base.phaseCatalog, entry))
end

local aliases = {
  ubrs = "upper blackrock spire", lbrs = "lower blackrock spire", brd = "blackrock depths",
  dme = "dire maul east", dmw = "dire maul west", dmn = "dire maul north",
  strat = "stratholme", scholo = "scholomance", ony = "onyxia", bd = "barrow deeps",
}

local function Normalize(text)
  return (text:lower():gsub("’", "'"):gsub("'", ""):gsub("%s+", " "))
end

-- Index the published sources, not the full route: a prerequisite boss may drop a different item.
local function SourceMatch(entry, query)
  local sources = entry.searchSources
  if not sources then
    sources = {}
    local function Add(text)
      if text and text ~= "" then
        sources[#sources + 1] = {label = text, key = Normalize(text)}
      end
    end
    Add(entry.wowheadSource)
    if entry.wowheadRepeats then
      for _, other in ipairs(entry.wowheadRepeats) do Add(other.wowheadSource) end
    end
    Add(entry.wowtbcSource)
    local route = entry.acquisition
    if route and route.title ~= "Wowhead source" then
      Add(route.title .. " · " .. route.instructions)
    end
    entry.searchSources = sources
  end
  for _, source in ipairs(sources) do
    if source.key:find(query, 1, true) then return source.label end
  end
end

local function FindItems(query, results, sourceLabels)
  wipe(results)
  if sourceLabels then wipe(sourceLabels) end
  local linkID = query:match("|Hitem:(%d+)[:|]")
  local id = tonumber(linkID or query:match("^%d+$"))
  -- An edit box can return escaped hyperlink delimiters.
  local linkName = linkID and (LinkName(query) or LinkName((query:gsub("||", "|"))))
  local name = not id and Normalize(query)
  local sourceQuery = name and name ~= "" and (aliases[name] or (#name >= 3 and name:find("%a") and name))
  local function Search(catalog)
    if id then
      local entry = catalog.items[id]
      if not entry then return end
      -- Journal refreshes look up every recent link. Only multi-slot or multi-roll
      -- items need a scan to preserve the guide's display order.
      if not entry.nextItemPick then
        if (not linkID or not entry.suffix or HasSuffix(linkName, entry.suffix))
            and not AlreadyListed(catalog, entry) then
          results[#results + 1] = entry
        end
        return
      end
    end
    for _, slot in ipairs(catalog.slots) do
      for _, entry in ipairs(slot.all) do
        local matches, source
        if id then
          matches = entry.item[1] == id and (not linkID or not entry.suffix or HasSuffix(linkName, entry.suffix))
        else
          entry.searchName = entry.searchName or Normalize(entry.item[2])
          matches = name ~= "" and entry.searchName:find(name, 1, true) or (query == "")
          if sourceQuery then source = SourceMatch(entry, sourceQuery) end
        end
        if (matches or source) and not AlreadyListed(catalog, entry) then
          results[#results + 1] = entry
          if source and sourceLabels then sourceLabels[entry] = source end
        end
      end
    end
  end
  for _, key in ipairs(packs) do
    local catalog = GetCatalog(key)
    Search(catalog)
    local phase = GetPhaseCatalog(catalog)
    if phase then
      Search(phase)
      if phase.alternate then Search(phase.alternate) end
    end
  end
end

-- Private dependencies shared by the BiS module files.
addonTable.BiS = {
  Catalog = {
    packs = packs, GetCatalog = GetCatalog,
    GetPhaseCatalog = GetPhaseCatalog,
    FindItems = FindItems,
    MatchClassItem = MatchClassItem, GetClassItemSpecs = GetClassItemSpecs, GetClassItemRanks = GetClassItemRanks,
    GUIDE_BADGES = GUIDE_BADGES, SPLIT_SLOTS = SPLIT_SLOTS, RankTier = RankTier,
    BestPosition = BestPosition, TierPosition = TierPosition,
    HasSuffix = HasSuffix, SuffixLabel = SuffixLabel, LinkName = LinkName, MatchesItemRoll = MatchesItemRoll,
  },
}
