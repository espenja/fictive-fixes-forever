local _, addonTable = ...

-- Acquisition notes supplement the guide's original source cells below.
local acquisition = {}
local Highlight = addonTable.BiSHighlight
local function Quest(text) return Highlight("quest", text) end
local function Item(text) return Highlight("item", text) end
local function Key(text) return Highlight("key", text) end

local function Source(kind, location, instructions, ...)
  local entry = {
    title = kind .. "  ·  " .. location,
    instructions = (instructions:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")),
    detail = instructions,
  }
  for index = 1, select("#", ...) do
    local id = select(index, ...)
    acquisition[id] = entry
  end
  return entry
end

local function Route(kind, location, summary, detail, ...)
  Source(kind, location, summary, ...).detail = detail
end

local function Dungeon(location, boss, ...)
  Source("Dungeon drop", location, Key(boss), ...)
end

-- Tier 0.5 stages: warcraftmaps.com/guides/tier-0-5
local tierNPC = "Turn in to " .. Key("Deliana") .. " in Ironforge (Alliance) or " .. Key("Mokvar")
  .. " in Orgrimmar (Horde). Choose the " .. Key("Astral") .. " (Balance) reward."
local tierStart = "New to Tier 0.5? At " .. Key("level 58") .. ", start " .. Quest("An Earnest Proposition")
  .. " with the same NPC. The bracers are for that first quest, not this turn-in."
local function TierStep(quest, turnIn, details, ...)
  local summary = quest .. ": " .. turnIn .. "."
  Route("Tier 0.5 quest", "Ironforge / Orgrimmar", summary,
    Quest(quest) .. "\n" .. details .. "\n\n" .. tierNPC .. (quest == "An Earnest Proposition" and "" or "\n\n" .. tierStart), ...)
end
TierStep("An Earnest Proposition", "turn in Wildheart Bracers",
  "At " .. Key("level 58") .. ", collect " .. Item("Wildheart Bracers") .. " and bring " .. Key("20 gold")
  .. ". Alliance also needs " .. Item("15 Winterspring Blood Samples") .. " (bears and frostsabers in Winterspring); Horde needs "
  .. Item("15 Silithus Venom Samples") .. " (scorpids and spiders in Silithus).", 226775)
TierStep("Just Compensation", "turn in Wildheart Belt and Gloves",
  "Bring " .. Item("Wildheart Belt") .. " and " .. Item("Wildheart Gloves") .. " after returning the "
  .. Item("Extra-Dimensional Ghost Revealer") .. " from Mux's Gadgetzan quest chain.", 226772, 226777)
TierStep("Anthion's Parting Words", "turn in Wildheart Boots, Kilt and Spaulders",
  "Bring " .. Item("Wildheart Boots") .. ", " .. Item("Wildheart Kilt") .. " and " .. Item("Wildheart Spaulders")
  .. ". This stage starts with " .. Quest("In Search of Anthion") .. " at the Stratholme entrance and includes "
  .. Quest("Dead Man's Plea") .. " in Stratholme and " .. Quest("The Challenge") .. " in Blackrock Depths.", 226774, 226778)
TierStep("Saving the Best for Last", "turn in Wildheart Cowl and Vest",
  "Bring " .. Item("Wildheart Cowl") .. " from " .. Key("Darkmaster Gandling") .. " (Scholomance) and "
  .. Item("Wildheart Vest") .. " from " .. Key("General Drakkisath") .. " (Upper Blackrock Spire).\n\n"
  .. "Finish Bodley's chain through " .. Quest("Mea Culpa, Lord Valthalak") .. " and " .. Quest("Back to the Beginning")
  .. " to unlock this final turn-in.", 226773, 226776)
Source("Vendor", "Booty Bay, Stranglethorn Vale", "Buy from " .. Key("Pix Xizzix") .. " (both factions).", 272406, 272411, 272430, 272438)
Source("World drop", "BoE", "Search the " .. Key("Auction House") .. " for the base item and inspect the listed suffix.",
  10217, 10248, 10249, 10250, 10251, 10252, 10255, 15435)
Source("World drop", "BoE", "Drops from enemies in the world. Check the " .. Key("Auction House") .. ".", 873, 2243)
Source("Crafting", "Tailoring", "Have a " .. Key("tailor") .. " who knows the pattern make it, or check the " .. Key("Auction House") .. ".", 18405, 19050, 19059)
Source("Crafting", "Leatherworking", "Have a " .. Key("leatherworker") .. " who knows the pattern make it.", 15066, 15067, 18510)
Source("Crafting", "Leatherworking", "Find a leatherworker with " .. Key("300 skill") .. " and "
  .. Item("Pattern: Ironfeather Leggings") .. ", or check the " .. Key("Auction House") .. ".", 252486)
Source("Crafting", "Enchanting", "Learn " .. Item("Formula: Frozen Heart of the Mountain") .. " at " .. Key("265 Enchanting")
  .. ". Craft it at the " .. Key("Black Forge") .. " in Blackrock Depths. It " .. Key("binds on pickup") .. ", so craft it yourself.", 249469)
Source("Crafting", "Enchanting", "Learn " .. Item("Formula: Talons of Wrath") .. " at " .. Key("210 Enchanting")
  .. ". The idol " .. Key("binds on pickup") .. ", so craft it yourself.", 249441)

Dungeon("Upper Blackrock Spire", "General Drakkisath (final boss).", 22267, 22253)
Route("Dungeon drop", "Upper Blackrock Spire", "Lord Valthalak (summoned boss).",
  "Bring someone with the " .. Item("Brazier of Beckoning") .. " on Bodley's Tier 0.5 quest or the reusable "
  .. Item("Brazier of Invocation") .. ". Clear " .. Key("The Beast's room") .. ", then use the brazier there to summon "
  .. Key("Lord Valthalak") .. ".", 22335, 22339)
Dungeon("Upper Blackrock Spire", "Jed Runewatcher (rare spawn).", 12930)
Dungeon("Upper Blackrock Spire", "Goraluk Anvilcrack.", 18048)
Route("Dungeon drop", "Lower Blackrock Spire", "Urok Doomhowl (summoned boss).",
  "Loot " .. Item("Omokk's Head") .. " from " .. Key("Highlord Omokk") .. " and pick up the " .. Item("Roughshod Pike")
  .. " along the bridge route before the spiders. After " .. Key("Mother Smolderweb") .. ", use the pike at "
  .. Key("Urok's Tribute Pile") .. " with the head in your bags. Clear the waves and kill " .. Key("Urok Doomhowl") .. ".", 13258)
Dungeon("Lower Blackrock Spire", "Quartermaster Zigris.", 13253)
Dungeon("Lower Blackrock Spire", "Highlord Omokk.", 13170)
Dungeon("Lower Blackrock Spire", "Mother Smolderweb.", 13213)
Dungeon("Blackrock Depths", "Ok'thor the Breaker (Ring of Law arena).", 11662)
Dungeon("Blackrock Depths", "Golem Lord Argelmach (Manufactory).", 11822)
Dungeon("Stratholme", "The Unforgiven.", 13404, 13409)
Dungeon("Stratholme (Scarlet wing)", "Archivist Galford.", 13386)
Dungeon("Stratholme (Scarlet wing)", "Cannon Master Willey.", 22403)
Dungeon("Stratholme (Scarlet wing)", "Malor the Zealous.", 276397)
Source("Dungeon drop", "Stratholme", Key("Balzaphon") .. " (associated with the " .. Key("Scourge Invasion")
  .. " in Classic; check whether he's active in Forever before farming).", 23125)
Dungeon("Scholomance", "Darkmaster Gandling (final boss).", 22433, 13964, 13937)
Dungeon("Dire Maul (East)", "Hydrospawn.", 18322)
Dungeon("Dire Maul (East)", "Alzzin the Wildshaper (final boss).", 18321)
Source("Dungeon drop", "Dire Maul (East)", "Talk to " .. Key("Pusillin") .. " near the entrance and follow him through the wing. "
  .. "Keep talking to him at each stop until he turns hostile.", 18316)
Dungeon("Dire Maul (West)", "Immol'thar.", 18385)
Dungeon("Dire Maul (West)", "Tendris Warpwood.", 18353)
Source("Dungeon", "Dire Maul (North)", "Run " .. Key("Gordok Tribute") .. ": spare the guards and " .. Key("Cho'Rush the Observer")
  .. ", kill " .. Key("King Gordok") .. " and loot the tribute chest.", 18534)
Dungeon("Dire Maul", "Rare drop from enemies such as Death Lash or Carrion Swarmer.", 23197)
Dungeon("Temple of Atal'Hakkar", "Atal'alarion.", 10800)
Dungeon("Maraudon", "Princess Theradras (Earth Song Falls).", 17780)
Dungeon("Blackmaw Hold, Azshara", "Impaan the Imprisoner.", 280057)
Dungeon("Blackmaw Hold, Azshara", "Mopes.", 280082)
Dungeon("The Shaper's Terrace, Un'Goro", "Nanaya.", 280023)
Source("Enemy drop", "Azshara / Blackmaw Hold", "Farm " .. Key("Legashi enemies") .. ". BoE, so also check the " .. Key("Auction House") .. ".", 287034)

-- Ring quest endpoints: Wowhead 4363/4004. Prerequisites: wowhandbook.com/news/save-the-princess-brd-quest-chain/
Route("Dungeon quest", "Blackrock Depths",
  "The Princess's Surprise: Moira (keep her alive).\nChain start: Royal Historian Archesonus, Ironforge.\nTurn in: King Magni Bronzebeard, Ironforge.",
  "1. Start " .. Quest("The Smoldering Ruins of Thaurissan") .. " with " .. Key("Royal Historian Archesonus")
  .. " in Ironforge. Investigate the ruins in Burning Steppes.\n\n2. Follow Magni's quests to " .. Key("Kharan Mighthammer")
  .. " in the Blackrock Depths prison and report back to Magni.\n\n3. On " .. Quest("The Fate of the Kingdom")
  .. ", kill Dagran Thaurissan and " .. Key("keep Princess Moira alive") .. ". Speak to her after the fight.\n\n4. Turn in "
  .. Quest("The Princess's Surprise") .. " to " .. Key("King Magni Bronzebeard") .. " in Ironforge and choose " .. Item("Songstone of Ironforge") .. ".", 12543)
Route("Dungeon quest", "Blackrock Depths",
  "The Princess Saved?: Moira (keep her alive).\nChain start: Thunderheart, Kargath (Badlands).\nTurn in: Thrall, Orgrimmar.",
  "1. Start " .. Quest("Disharmony of Flame") .. " with " .. Key("Thunderheart") .. " in Kargath (Badlands) and kill Overmaster Pyron."
  .. "\n\n2. Take " .. Quest("Commander Gor'shak") .. " from Galamav in Kargath. Do the prison quests in Blackrock Depths, then report to Thrall."
  .. "\n\n3. On " .. Quest("The Royal Rescue") .. ", kill Dagran Thaurissan and " .. Key("keep Princess Moira alive")
  .. ". Speak to her after the fight.\n\n4. Turn in " .. Quest("The Princess Saved?") .. " to " .. Key("Thrall")
  .. " in Orgrimmar and choose " .. Item("Eye of Orgrimmar") .. ".", 12545)
Route("Dungeon quest", "Upper Blackrock Spire",
  "General Drakkisath's Demise: Marshal Maxwell, Morgan's Vigil (A).\nFor The Horde!: Thrall, Orgrimmar (H).",
  Key("Alliance") .. ": Loot " .. Item("General Drakkisath's Command") .. " from Overlord Wyrmthalak (Lower Blackrock Spire). "
  .. "Take it to " .. Key("Marshal Maxwell") .. " at Morgan's Vigil, Burning Steppes. Accept " .. Quest("General Drakkisath's Demise")
  .. ", kill Drakkisath and return to Maxwell.\n\n" .. Key("Horde") .. ": Start " .. Quest("Warlord's Command")
  .. " with Warlord Goretooth in Kargath, then do " .. Quest("Eitrigg's Wisdom") .. ". On " .. Quest("For The Horde!")
  .. ", take " .. Item("Head of Rend Blackhand") .. " from Upper Blackrock Spire to Thrall in Orgrimmar.\n\nChoose " .. Item("Eye of the Beast") .. ".", 13968)
Source("Outdoor quest", "Un'Goro Crater",
  "Start at the " .. Key("Wrecked Raft") .. " in Un'Goro. Follow Linken's chain to " .. Quest("It's Dangerous to Go Alone")
  .. ": defeat " .. Key("Blazerunner") .. " at Fire Plume Ridge, loot the " .. Item("Golden Flame")
  .. " and return to " .. Key("Linken") .. " at Marshal's Refuge.", 11904)
Route("Event quest", "Darkmoon Faire", "Turn in 1,200 Darkmoon Prize Tickets to Gelvas Grimegate at the Faire.",
  "Bring " .. Key("1,200 Darkmoon Prize Tickets") .. " to " .. Key("Gelvas Grimegate") .. " for " .. Quest("1200 Tickets - Orb of the Darkmoon")
  .. ". The Faire rotates between Elwynn Forest and Mulgore. Choose " .. Item("Orb of the Darkmoon") .. ", not the Amulet.", 19426)

Source("PvP vendor", "Alterac Valley",
  "Exalted with " .. Key("Stormpike Guard") .. " (A) or " .. Key("Frostwolf Clan") .. " (H).\nBuy from "
  .. Key("Gaelden Hammersmith") .. " (A) or " .. Key("Grunnda Wolfheart") .. " (H).", 19315, 19325)
Source("PvP vendor", "Alterac Valley", Key("Stormpike Guard Revered") .. ". Buy from " .. Key("Gaelden Hammersmith") .. " (Alliance).", 19102)
Source("PvP vendor", "Alterac Valley", Key("Frostwolf Clan Revered") .. ". Buy from " .. Key("Grunnda Wolfheart") .. " (Horde).", 19101)
Source("PvP vendor", "Arathi Basin reputation",
  Key("League of Arathor Exalted") .. ". Buy from " .. Key("Samuel Hawke") .. " at Refuge Pointe, Arathi Highlands.", 20069, 20070)
Source("PvP vendor", "Arathi Basin reputation",
  Key("The Defilers Exalted") .. ". Buy from " .. Key("Rutherford Twing") .. " at Hammerfall, Arathi Highlands.", 20214, 20220)
Source("PvP vendor", "Darkspear Islands reputation",
  Key("Theramore Expeditionary Force Revered") .. ".\nBuy from " .. Key("Bryanna Embreeze") .. ", Northwatch Hold (the Barrens).", 271928)

-- Pre-raid gear tables only; source names and tier labels follow this guide revision.
local wowhead = {
  guide = "https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear",
  author = "DrWonder",
  updated = "2026-12-03",
  patch = "1.60.1",
  reals = {[272411] = 75, [272430] = 50, [272438] = 125, [272406] = 75},
  acquisition = acquisition,
  slots = {
    {
      label = "Head",
      note = "Use Feralheart Cowl for the Tier 0.5 six-piece bonus. Spellweaver's Turban leads without the set.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226773, "Feralheart Cowl"}}},
        {"Great", "General Drakkisath in Blackrock Spire", {{22267, "Spellweaver's Turban"}}},
        {"Good", "BoE world drop", {{10250, "Master's Hat of Magic", suffix = " of Magic"}}},
        {"Option", "The Unforgiven in Stratholme", {{13404, "Mask of the Unforgiven"}}},
      },
    },
    {
      label = "Shoulders",
      note = "Feralheart Spaulders are also strong on their own. Wear Ironfeather Shoulders only with the Ironfeather Breastplate.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226778, "Feralheart Spaulders"}}},
        {"Great", "Tailoring: Mantle of the Timbermaw", {{19050, "Mantle of the Timbermaw"}}},
        {"Good", "Tailoring: Argent Shoulders", {{19059, "Argent Shoulders"}}},
        {"Option", "Leatherworking: Ironfeather Shoulders", {{15067, "Ironfeather Shoulders"}}, companion = {15066, "Ironfeather Breastplate"}},
      },
    },
    {
      label = "Back",
      note = "Arcanoweave Cloak is the guide's first Undermine Reals purchase. Its alternatives are close to one another.",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale", {{272411, "Arcanoweave Cloak"}}},
        {"Great", "Archivist Galford in Stratholme", {{13386, "Archivist Cape of Magic", suffix = " of Magic"}}},
        {"Good", "BoE world drop", {{10249, "Master's Cloak of Magic", suffix = " of Magic"}}},
        {"Option", "Leatherworking: Hide of the Wild", {{18510, "Hide of the Wild"}}},
      },
    },
    {
      label = "Chest",
      note = "Use Feralheart Vest for the Tier 0.5 six-piece bonus. Without the set, target Robes of Dark Summons or pair the Ironfeather pieces.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226776, "Feralheart Vest"}}},
        {"Great", "Impaan the Imprisoner in Blackmaw Hold", {{280057, "Robes of Dark Summons"}}},
        {"Good", "Leatherworking: Ironfeather Breastplate", {{15066, "Ironfeather Breastplate"}}, companion = {15067, "Ironfeather Shoulders"}},
        {"Option", "Immol'thar in Dire Maul", {{18385, "Robe of Everlasting Night"}}},
      },
    },
    {
      label = "Wrists",
      note = "Use Feralheart Wraps for the six-piece bonus. Outside the set, the guide treats the Great and Good rolls as equal.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226775, "Feralheart Wraps"}}},
        {"Great", "BoE world drop", {{10248, "Master's Bracers of Magic", suffix = " of Magic"}}},
        {"Good", "The Unforgiven in Stratholme", {{13409, "Tearfall Bracers of Magic", suffix = " of Magic"}}},
        {"Option", "Atal'alarion in The Temple of Atal'Hakkar", {{10800, "Darkwater Bracers of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Hands",
      note = "Use Feralheart Hands for the six-piece bonus. The other three are close, with Slaghide Gauntlets leading outside the set.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226777, "Feralheart Hands"}}},
        {"Great", "Urok Doomhowl in Blackrock Spire", {{13258, "Slaghide Gauntlets of Magic", suffix = " of Magic"}}},
        {"Good", "Quartermaster Zigris in Blackrock Spire", {{13253, "Hands of Power"}}},
        {"Option", "BoE world drop", {{10251, "Master's Gloves of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Waist",
      note = "Belt of the Archmage is crafted. Ban'thok Sash is the best drop; Feralheart Sash is not required for the recommended six-piece set.",
      rows = {
        {"BiS", "Tailoring: Belt of the Archmage", {{18405, "Belt of the Archmage"}}},
        {"Great", "Ok'thor the Breaker in Blackrock Depths", {{11662, "Ban'thok Sash"}}},
        {"Good", "Deliana (Alliance) or Mokvar (Horde)", {{226772, "Feralheart Sash"}}},
        {"Option", "BoE world drop", {{10255, "Master's Belt of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Legs",
      note = "Prioritize crafting Ironfeather Leggings. They do not count toward the Ironfeather Armor set bonus.",
      rows = {
        {"BiS", "Leatherworking: Ironfeather Leggings", {{252486, "Ironfeather Leggings"}}},
        {"Great", "BoE world drop", {{10252, "Master's Leggings of Magic", suffix = " of Magic"}}},
        {"Good", "Highlord Omokk in Blackrock Spire", {{13170, "Skyshroud Leggings"}}},
        {"Option", "BoE world drop", {{10217, "Elegant Leggings of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Feet",
      note = "Feralheart Galoshes are part of the six-piece set. The top-tier of Magic roll is comparable outside it.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226774, "Feralheart Galoshes"}}},
        {"Great", "BoE world drop", {{15435, "Supreme Shoes of Magic", suffix = " of Magic"}}},
        {"Good", "Hydrospawn in Dire Maul", {{18322, "Waterspout Boots"}}},
        {"Option", "Golem Lord Argelmach in Blackrock Depths", {{11822, "Omnicast Boots"}}},
      },
    },
    {
      label = "Neck",
      note = "The two alternatives are close to Orb of the Darkmoon; use either while collecting tickets.",
      rows = {
        {"BiS", "1200 Tickets - Orb of the Darkmoon", {{19426, "Orb of the Darkmoon"}}},
        {"Great", "Cannon Master Willey in Stratholme", {{22403, "Nacreous Shell Necklace"}}},
        {"Good", "Balzaphon in Stratholme", {{23125, "Chains of the Lich"}}},
      },
    },
    {
      label = "Rings",
      note = "BiS is your faction's quest ring plus Rune Band of Wizardry. Channeler's Ring is close enough to replace either.",
      rows = {
        {"BiS", "The Princess's Surprise (Alliance) or The Princess Saved? (Horde), and Lord Valthalak in Blackrock Spire", {{12543, "Songstone of Ironforge", faction = "Alliance", source = "The Princess's Surprise"}, {12545, "Eye of Orgrimmar", faction = "Horde", source = "The Princess Saved?"}, {22339, "Rune Band of Wizardry", source = "Lord Valthalak in Blackrock Spire"}}},
        {"Great", "Pix Xizzix in Stranglethorn Vale", {{272406, "Channeler's Ring"}}},
        {"Good", "Gaelden Hammersmith (Alliance) or Grunnda Wolfheart (Horde) in Alterac Valley", {{19325, "Don Julio's Band"}}},
        {"Option", "Darkmaster Gandling in Scholomance", {{22433, "Don Mauricio's Band of Domination"}}},
      },
    },
    {
      label = "Trinkets",
      note = "BiS is Weakness Analyzer plus Eye of the Beast. Briarwood Reed is the closest replacement for either.",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale and General Drakkisath's Demise", {{272438, "Weakness Analyzer", source = "Pix Xizzix in Stranglethorn Vale"}, {13968, "Eye of the Beast", source = "General Drakkisath's Demise"}}},
        {"Great", "Jed Runewatcher in Blackrock Spire", {{12930, "Briarwood Reed"}}},
        {"Good", "Mother Smolderweb in Blackrock Spire", {{13213, "Smolderweb's Eye"}}},
        {"Option", "Enchanting", {{249469, "Frozen Heart of the Mountain"}}},
      },
    },
    {
      label = "1H Weapons",
      note = "Ranks are for single-target damage. The guide suggests a Revelation one-hander plus off-hand for Hurricane packs, but notes that those procs still need confirmation.",
      rows = {
        {"BiS", "The League of Arathor or The Defilers Exalted", {{20070, "Sageclaw", faction = "Alliance", source = "The League of Arathor Exalted"}, {20214, "Mindfang", faction = "Horde", source = "The Defilers Exalted"}}},
        {"Great", "World drop", {{2243, "Hand of Edward the Odd"}}},
        {"Good", "Darkmaster Gandling in Scholomance", {{13964, "Witchblade"}}},
        {"Good", "Goraluk Anvilcrack in Blackrock Spire", {{18048, "Mastersmith's Hammer"}}},
        {"Good", "Azshara", {{287034, "Grove Subjugator's Blade"}}},
        {"Option", "Theramore Expeditionary Force Revered", {{271928, "Clever Expeditionary's Spellblade"}}},
        {"Option", "Alzzin the Wildshaper in Dire Maul", {{18321, "Energetic Rod"}}},
        {"Option", "Princess Theradras in Maraudon", {{17780, "Blade of Eternal Darkness"}}},
      },
    },
    {
      label = "2H Weapons",
      note = "The guide favors a two-handed staff with a spell power enchant for bosses. The non-reputation staves marked Good are close to each other.",
      rows = {
        {"BiS", "The League of Arathor or The Defilers Exalted", {{20069, "Ironbark Staff", faction = "Alliance", source = "The League of Arathor Exalted"}, {20220, "Ironbark Staff", faction = "Horde", source = "The Defilers Exalted"}}},
        {"Good", "Darkmaster Gandling in Scholomance", {{13937, "Headmaster's Charge"}}},
        {"Good", "Nanaya in The Shaper's Terrace", {{280023, "Nanaya's Control Spire"}}},
        {"Good", "Cho'Rush the Observer in Dire Maul (Tribute run)", {{18534, "Rod of the Ogre Magi"}}},
        {"Good", "Lord Valthalak in Blackrock Spire", {{22335, "Lord Valthalak's Staff of Command"}}},
        {"Good", "Mopes in Blackmaw Hold", {{280082, "Staff of Sorrow"}}},
        {"Good", "Tendris Warpwood in Dire Maul", {{18353, "Stoneflower Staff"}}},
        {"Option", "Malor the Zealous in Stratholme", {{276397, "Hand of the Zealous"}}},
        {"Option", "World drop", {{873, "Staff of Jordan"}}},
        {"Option", "Gaelden Hammersmith in Alterac Valley", {{19102, "Crackling Staff"}}},
        {"Option", "Grunnda Wolfheart in Alterac Valley", {{19101, "Whiteout Staff"}}},
      },
    },
    {
      label = "Offhands",
      note = "Pair the off-hand with a one-handed weapon. Therazane's Touch leads, with the other three close to each other.",
      rows = {
        {"BiS", "Gaelden Hammersmith (Alliance) or Grunnda Wolfheart (Horde) in Alterac Valley", {{19315, "Therazane's Touch"}}},
        {"Great", "Pusillin in Dire Maul", {{18316, "Obsidian Bauble"}}},
        {"Good", "It's Dangerous to Go Alone", {{11904, "Spirit of Aquementas"}}},
        {"Option", "General Drakkisath in Blackrock Spire", {{22253, "Tome of the Lost"}}},
      },
    },
    {
      label = "Idols",
      note = "Swarming Idol is the guide's second Undermine Reals purchase and leads by a wide margin.",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale", {{272430, "Swarming Idol"}}},
        {"Great", "Dire Maul", {{23197, "Idol of the Moon"}}},
        {"Good", "Enchanting", {{249441, "Talons of Wrath"}}},
      },
    },
  },
}

addonTable.BiSGuides["druid-balance"] = {
  class = "DRUID", className = "Druid", spec = "Balance", rangedSlot = "Idols", wowhead = wowhead,
}
