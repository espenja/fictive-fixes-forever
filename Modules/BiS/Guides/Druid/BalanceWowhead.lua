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
  10217, 10248, 10249, 10250, 10251, 10252, 10254, 10255, 15435)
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

local function TierRoute(id, reward, token, boss, raid, quest, dungeon)
  Route("Raid token + dungeon quest", raid .. " / " .. dungeon,
    token .. " from " .. boss .. "; turn in with " .. quest .. ".",
    "Defeat " .. Key(boss) .. " in " .. Key(raid) .. " and loot " .. Item(token) .. ". Then complete "
      .. Quest(quest) .. " in " .. Key(dungeon) .. " to choose " .. Item(reward) .. ".", id)
end
TierRoute(280998, "Grovekeeper Cowl", "Corrupted Helm of the Warden", "Onyxia", "Onyxia's Lair", "The Eyes of the Spire", "Upper Blackrock Spire")
TierRoute(280999, "Grovekeeper Shoulderpads", "Corrupted Pauldrons of the Warden", "Kathris the Haunted", "Hyjal Summit", "The Weight of the World", "Stratholme")
TierRoute(281000, "Grovekeeper Vest", "Corrupted Chestguard of the Warden", "The Wild King", "Hyjal Summit", "Heart of Flesh / Heart of Stone", "Shaper's Terrace")
TierRoute(281003, "Grovekeeper Grips", "Corrupted Gloves of the Warden", "Ravus and Darlissa", "Barrow Deeps", "Blood Pact", "Dire Maul (West)")
TierRoute(281001, "Grovekeeper Trousers", "Corrupted Leggings of the Warden", "Sonya Darkhallow", "Barrow Deeps", "A Kingly Tribute", "Dire Maul (North)")
TierRoute(281002, "Grovekeeper Stompers", "Corrupted Boots of the Warden", "Tracker Stillwind", "Hyjal Summit", "The Path of Frost", "Scholomance")
local function Raid(location, boss, ...)
  Source("Raid drop", location, "Defeat " .. Key(boss) .. ".", ...)
end
Raid("Hyjal Summit", "Valdrus Blackthorne (The Wild King)", 278495, 279482, 280208)
Raid("Hyjal Summit", "Nythus the Dreambound", 278405, 278441)
Raid("Hyjal Summit", "Council of Thorns (Lady Starsong)", 278457, 278460)
Raid("Hyjal Summit", "Old Gloomlurker", 278419)
Raid("Hyjal Summit", "Vaelorian", 278254)
Route("Raid chest", "Hyjal Summit", "Dreambound Cache after Nythus the Dreambound.",
  "Defeat " .. Key("Nythus the Dreambound") .. " in Hyjal Summit, then loot the " .. Item("Dreambound Cache") .. ".", 278395)
Raid("Barrow Deeps", "Umbrinoth", 278946, 278948, 278970)
Raid("Barrow Deeps", "Del'lynar Songwood", 278941, 278971, 278975)
Raid("Barrow Deeps", "Sonya Darkhallow", 278976, 278981)
Raid("Barrow Deeps", "Ravus and Darlissa", 278964, 278966)
Raid("Barrow Deeps", "Gharalis the Abyssal", 278428)

-- Ranked gear tables from the current Wowhead guide revision.
local wowhead = {
  guide = "https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear",
  author = "DrWonder",
  updated = "2026-12-28",
  raidTier = "T1",
  patch = "1.60.1",
  reals = {[272406] = 75, [272411] = 75, [272430] = 50, [272438] = 125},
  acquisition = acquisition,
  sets = {
    {name = "Active BiS", note = "Wowhead's highest-DPS set. Other combinations can come within about 1% if you stay at the hit cap.", picks = {
      {"Head", "Head", {278457, "Starsong Circlet"}, "Lady Starsong in Hyjal Summit"},
      {"Neck", "Neck", {278495, "King's Covenant"}, "Valdrus Blackthorne in Hyjal Summit"},
      {"Shoulders", "Shoulders", {278946, "Deepburn Mantle"}, "Umbrinoth in The Barrow Deeps"},
      {"Back", "Back", {278270, "Decayer's Drape"}, "Ancient of Decay in Hyjal Summit"},
      {"Chest", "Chest", {278307, "Starshaper Vestments"}, "Anara Chillwind in Hyjal Summit"},
      {"Wrist", "Wrists", {280208, "Bracers of the Unmade King"}, "Valdrus Blackthorne in Hyjal Summit"},
      {"Hands", "Hands", {278941, "Songwood Grasps"}, "Del'lynar Songwood in The Barrow Deeps"},
      {"Waist", "Waist", {18405, "Belt of the Archmage"}, "Tailoring: Belt of the Archmage"},
      {"Legs", "Legs", {278414, "Miststalker Leggings"}, "Old Gloomlurker in Hyjal Summit"},
      {"Feet", "Feet", {278274, "Summitrider Footpads"}, "Sylvestris Dusksong in Hyjal Summit"},
      {"Ring 1", "Rings", {278395, "Band of the Bound Wyrm"}, "Dreambound Cache"},
      {"Ring 2", "Rings", {278981, "Signet of Darkhallow"}, "Sonya Darkhallow in The Barrow Deeps"},
      {"Trinket 1", "Trinkets", {272438, "Weakness Analyzer"}, "Pix Xizzix in Stranglethorn Vale"},
      {"Trinket 2", "Trinkets", {278304, "Prism of Duality"}, "Anara Chillwind in Hyjal Summit"},
      {"Weapon", "2H Weapons", {278229, "Soulrip Staff"}, "Kathris in Hyjal Summit"},
      {"Idol", "Idols", {272430, "Swarming Idol"}, "Pix Xizzix in Stranglethorn Vale"},
    }},
    {name = "Pre-Raid BiS", preRaid = true, note = "Wowhead recommends the six-piece Feralheart Raiment set before raiding.", picks = {
      {"Head", "Head", {226773, "Feralheart Cowl"}, "Deliana (Alliance) or Mokvar (Horde)"},
      {"Neck", "Neck", {19426, "Orb of the Darkmoon"}, "1200 Tickets - Orb of the Darkmoon"},
      {"Shoulders", "Shoulders", {226778, "Feralheart Spaulders"}, "Deliana (Alliance) or Mokvar (Horde)"},
      {"Back", "Back", {272411, "Arcanoweave Cloak"}, "Pix Xizzix in Stranglethorn Vale"},
      {"Chest", "Chest", {226776, "Feralheart Vest"}, "Deliana (Alliance) or Mokvar (Horde)"},
      {"Wrist", "Wrists", {226775, "Feralheart Wraps"}, "Deliana (Alliance) or Mokvar (Horde)"},
      {"Hands", "Hands", {226777, "Feralheart Hands"}, "Deliana (Alliance) or Mokvar (Horde)"},
      {"Waist", "Waist", {18405, "Belt of the Archmage"}, "Tailoring: Belt of the Archmage"},
      {"Legs", "Legs", {252486, "Ironfeather Leggings"}, "Leatherworking: Ironfeather Leggings"},
      {"Feet", "Feet", {226774, "Feralheart Galoshes"}, "Deliana (Alliance) or Mokvar (Horde)"},
      {"Ring 1", "Rings", {12543, "Songstone of Ironforge", faction = "Alliance"}, "The Princess's Surprise"},
      {"Ring 1", "Rings", {12545, "Eye of Orgrimmar", faction = "Horde"}, "The Princess Saved?"},
      {"Ring 2", "Rings", {22339, "Rune Band of Wizardry"}, "Lord Valthalak in Blackrock Spire"},
      {"Trinket 1", "Trinkets", {272438, "Weakness Analyzer"}, "Pix Xizzix in Stranglethorn Vale"},
      {"Trinket 2", "Trinkets", {13968, "Eye of the Beast"}, "General Drakkisath's Demise"},
      {"Weapon", "2H Weapons", {20069, "Ironbark Staff", faction = "Alliance"}, "The League of Arathor Exalted"},
      {"Weapon", "2H Weapons", {20220, "Ironbark Staff", faction = "Horde"}, "The Defilers Exalted"},
      {"Idol", "Idols", {272430, "Swarming Idol"}, "Pix Xizzix in Stranglethorn Vale"},
    }},
    {name = "Situational Items", contextLabel = "Situation", note = "These items beat the Active BiS item in their slot in the situation listed.", picks = {
      {"Forest zones (Hyjal Summit)", "Trinkets", {270276, "Cleansed Vilebranch Icon", faction = "Alliance"}, "Saving Sharpbeak"},
      {"Forest zones (Hyjal Summit)", "Trinkets", {270225, "Jewel of the Guard Captain", faction = "Horde"}, "Job Opening: Guard Captain of Revantusk Village"},
      {"Humanoid enemies", "Feet", {278976, "Footpads of Final Judgment"}, "Sonya Darkhallow in The Barrow Deeps"},
      {"Humanoid enemies", "Chest", {278541, "Vest of Unshackled Beasts"}, "Elder Minderel in Hyjal Summit"},
      {"Undead enemies", "Feet", {278254, "Footwraps of the Fallen Watch"}, "Vaelorian in Hyjal Summit"},
      {"Elemental enemies", "Trinkets", {278419, "Old Gloomlurker Eye"}, "Old Gloomlurker in Hyjal Summit"},
      {"Elemental enemies", "1H Weapons", {278454, "Astralthorn Dagger"}, "Lady Starsong in Hyjal Summit"},
      {"Elemental enemies", "Offhands", {17067, "Ancient Cornerstone Grimoire"}, "Onyxia in Onyxia's Lair"},
      {"Demon enemies", "Chest", {278964, "Darlissa's Embrace"}, "Darlissa in The Barrow Deeps"},
    }},
  },
  slots = {
    {
      label = "Head",
      rows = {
        {"BiS", "Lady Starsong in Hyjal Summit", {{278457, "Starsong Circlet"}}},
        {"Good Alternative", "Chillhowl in The Barrow Deeps", {{278615, "Crown of the Hollow Queen"}}},
        {"Good Alternative", "General Drakkisath in Blackrock Spire", {{22267, "Spellweaver's Turban"}}},
        {"Good Alternative", "Sylvestris Dusksong in Hyjal Summit", {{278280, "Tempestwing Circlet"}}},
        {"Pre-BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226773, "Feralheart Cowl"}}},
        {"BoE/Craftable", "BoE world drop", {{10250, "Master's Hat of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Neck",
      rows = {
        {"BiS", "Valdrus Blackthorne in Hyjal Summit", {{278495, "King's Covenant"}}},
        {"Good Alternative", "Sylvestris Dusksong in Hyjal Summit", {{278546, "Shockseed Amulet"}}},
        {"Pre-BiS", "1200 Tickets - Orb of the Darkmoon", {{19426, "Orb of the Darkmoon"}}},
        {"Good Alternative", "Cannon Master Willey in Stratholme", {{22403, "Nacreous Shell Necklace"}}},
      },
    },
    {
      label = "Shoulders",
      rows = {
        {"BiS", "Umbrinoth in The Barrow Deeps", {{278946, "Deepburn Mantle"}}},
        {"Good Alternative", "Chillhowl in The Barrow Deeps", {{278607, "Auroral Epaulets"}}},
        {"Good Alternative", "Valdrus Blackthorne in Hyjal Summit", {{279482, "Mantle of Malignant Ascension"}}},
        {"Good Alternative", "Nythus the Dreambound in Hyjal Summit", {{278441, "Dreamless Sky Epaulets"}}},
        {"Pre-BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226778, "Feralheart Spaulders"}}},
        {"BoE/Craftable", "Tailoring: Mantle of the Timbermaw", {{19050, "Mantle of the Timbermaw"}}},
      },
    },
    {
      label = "Back",
      rows = {
        {"BiS", "Ancient of Decay in Hyjal Summit", {{278270, "Decayer's Drape"}}},
        {"Good Alternative", "Vaelorian in Hyjal Summit", {{278539, "Astral Veil"}}},
        {"Pre-BiS", "Pix Xizzix in Stranglethorn Vale", {{272411, "Arcanoweave Cloak"}}},
        {"Good Alternative", "Onyxia in Onyxia's Lair", {{17078, "Sapphiron Drape"}}},
        {"BoE/Craftable", "BoE world drop", {{10249, "Master's Cloak of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Chest",
      rows = {
        {"BiS", "Anara Chillwind in Hyjal Summit", {{278307, "Starshaper Vestments"}}},
        {"Good Alternative", "Elder Minderel in Hyjal Summit", {{278541, "Vest of Unshackled Beasts"}}},
        {"Good Alternative", "Darlissa in The Barrow Deeps", {{278964, "Darlissa's Embrace"}}},
        {"Pre-BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226776, "Feralheart Vest"}}},
        {"BoE/Craftable", "BoE world drop", {{10254, "Master's Robe of Magic", suffix = " of Magic"}}},
        {"Good Alternative", "Ancient of Decay in Hyjal Summit", {{278236, "Robe of Withered Boughs"}}},
      },
    },
    {
      label = "Wrists",
      rows = {
        {"BiS", "Valdrus Blackthorne in Hyjal Summit", {{280208, "Bracers of the Unmade King"}}},
        {"BoE/Craftable", "BoE world drop", {{10248, "Master's Bracers of Magic", suffix = " of Magic"}}},
        {"Good Alternative", "The Unforgiven in Stratholme", {{13409, "Tearfall Bracers of Magic", suffix = " of Magic"}}},
        {"Good Alternative", "Bandalar, Summit Guardian in Hyjal Summit", {{278210, "Moonwake Bands"}}},
        {"Good Alternative", "Elder Minderel in Hyjal Summit", {{278542, "Dreamsap Wristguards"}}},
        {"Pre-BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226775, "Feralheart Wraps"}}},
      },
    },
    {
      label = "Hands",
      rows = {
        {"BiS", "Del'lynar Songwood in The Barrow Deeps", {{278941, "Songwood Grasps"}}},
        {"Good Alternative", "Del'lynar Songwood in The Barrow Deeps", {{278971, "Gloves of Distant Self"}}},
        {"Good Alternative", "Onyxia in Onyxia's Lair", {{278552, "Grips of Influence"}}},
        {"Good Alternative", "Ancient of Decay in Hyjal Summit", {{279485, "Gloves of Unbound Thought"}}},
        {"Good Alternative", "Ravus in The Barrow Deeps", {{281003, "Grovekeeper Grips"}}},
        {"Good Alternative", "Quartermaster Zigris in Blackrock Spire", {{13253, "Hands of Power"}}},
        {"BoE/Craftable", "BoE world drop", {{10251, "Master's Gloves of Magic", suffix = " of Magic"}}},
        {"BoE/Craftable", "Leatherworking: Grovekeeper Grips", {{273885, "Grovekeeper Grips"}}},
        {"Pre-BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226777, "Feralheart Hands"}}},
      },
    },
    {
      label = "Waist",
      rows = {
        {"BiS / Pre-BiS", "Tailoring: Belt of the Archmage", {{18405, "Belt of the Archmage"}}},
        {"BiS", "Bandalar, Summit Guardian in Hyjal Summit", {{278204, "Wildkeeper's Cord"}}},
        {"Good Alternative", "Gharalis the Abyssal", {{278428, "Cincture of Possession"}}},
        {"Good Alternative", "The League of Arathor or The Defilers Honored", {{20047, "Highlander's Cloth Girdle", faction = "Alliance", source = "The League of Arathor Honored"}, {20163, "Defiler's Cloth Girdle", faction = "Horde", source = "The Defilers Honored"}}},
        {"Good Alternative", "Deliana (Alliance) or Mokvar (Horde)", {{226772, "Feralheart Sash"}}},
        {"Good Alternative", "Sylvestris Dusksong in Hyjal Summit", {{278272, "Belt of Restorative Gales"}}},
        {"BoE/Craftable", "BoE world drop", {{10255, "Master's Belt of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Legs",
      rows = {
        {"BiS", "Old Gloomlurker in Hyjal Summit", {{278414, "Miststalker Leggings"}}},
        {"Pre-BiS", "Leatherworking: Ironfeather Leggings", {{252486, "Ironfeather Leggings"}}},
        {"Good Alternative", "Umbrinoth in The Barrow Deeps", {{278970, "Legwraps of Gathering Flame"}}},
        {"Good Alternative", "Amethrax in The Barrow Deeps", {{278663, "Cabochon-Stitched Leggings"}}},
        {"BoE/Craftable", "BoE world drop", {{10252, "Master's Leggings of Magic", suffix = " of Magic"}}},
      },
    },
    {
      label = "Feet",
      rows = {
        {"BiS", "Sylvestris Dusksong in Hyjal Summit", {{278274, "Summitrider Footpads"}}},
        {"Good Alternative", "Darlissa in The Barrow Deeps", {{278966, "Footpads of Secret Trysts"}}},
        {"Good Alternative", "Tracker Stillwind in Hyjal Summit", {{281002, "Grovekeeper Stompers"}}},
        {"Pre-BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226774, "Feralheart Galoshes"}}},
        {"BoE/Craftable", "Leatherworking: Grovekeeper Stompers", {{273887, "Grovekeeper Stompers"}}},
        {"BoE/Craftable", "BoE world drop", {{15435, "Supreme Shoes of Magic", suffix = " of Magic"}}},
        {"Good Alternative", "Hydrospawn in Dire Maul", {{18322, "Waterspout Boots"}}},
      },
    },
    {
      label = "Rings",
      rows = {
        {"BiS", "Sonya Darkhallow, and Dreambound Cache", {{278981, "Signet of Darkhallow", source = "Sonya Darkhallow,"}, {278395, "Band of the Bound Wyrm", source = "Dreambound Cache"}}},
        {"BiS", "Sonya Darkhallow, and The Watchers Exalted", {{278981, "Signet of Darkhallow", source = "Sonya Darkhallow,"}, {275982, "Warden's Signet of Brilliance", source = "The Watchers Exalted"}}},
        {"Good Alternative", "The Watchers Revered", {{275977, "Watcher's Signet of Brilliance"}}},
        {"Good Alternative", "Lord Valthalak in Blackrock Spire", {{22339, "Rune Band of Wizardry"}}},
        {"Good Alternative", "Pix Xizzix in Stranglethorn Vale", {{272406, "Channeler's Ring"}}},
        {"Good Alternative", "Amethrax in The Barrow Deeps", {{278921, "Ring of Violet Diamonds"}}},
        {"Good Alternative", "Darkmaster Gandling in Scholomance", {{22433, "Don Mauricio's Band of Domination"}}},
        {"Good Alternative", "Gaelden Hammersmith (Alliance) or Grunnda Wolfheart (Horde) in Alterac Valley", {{19325, "Don Julio's Band"}}},
        {"Pre-BiS", "The Princess's Surprise or The Princess Saved?, and Lord Valthalak in Blackrock Spire", {{12543, "Songstone of Ironforge", faction = "Alliance", source = "The Princess's Surprise"}, {12545, "Eye of Orgrimmar", faction = "Horde", source = "The Princess Saved?"}, {22339, "Rune Band of Wizardry", source = "Lord Valthalak in Blackrock Spire"}}},
      },
    },
    {
      label = "Trinkets",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale and Anara Chillwind in Hyjal Summit", {{272438, "Weakness Analyzer", source = "Pix Xizzix in Stranglethorn Vale"}, {278304, "Prism of Duality", source = "Anara Chillwind in Hyjal Summit"}}},
        {"Good Alternative", "Jed Runewatcher in Blackrock Spire", {{12930, "Briarwood Reed"}}},
        {"Good Alternative", "Del'lynar Songwood in The Barrow Deeps", {{278975, "Inverted Stopwatch"}}},
        {"Pre-BiS", "Pix Xizzix in Stranglethorn Vale and General Drakkisath's Demise", {{272438, "Weakness Analyzer", source = "Pix Xizzix in Stranglethorn Vale"}, {13968, "Eye of the Beast", source = "General Drakkisath's Demise"}}},
        {"Good Alternative", "Mother Smolderweb in Blackrock Spire", {{13213, "Smolderweb's Eye"}}},
        {"BoE/Craftable", "Enchanting", {{249469, "Frozen Heart of the Mountain"}}},
      },
    },
    {
      label = "2H Weapons",
      rows = {
        {"BiS", "Kathris in Hyjal Summit", {{278229, "Soulrip Staff"}}},
        {"Good Alternative", "Onyxia in Onyxia's Lair", {{228166, "Key to the Kingdom"}}},
        {"Pre-BiS", "The League of Arathor or The Defilers Exalted", {{20069, "Ironbark Staff", faction = "Alliance", source = "The League of Arathor Exalted"}, {20220, "Ironbark Staff", faction = "Horde", source = "The Defilers Exalted"}}},
        {"Good Alternative", "Darkmaster Gandling in Scholomance", {{13937, "Headmaster's Charge"}}},
        {"Good Alternative", "Nanaya in The Shaper's Terrace", {{280023, "Nanaya's Control Spire"}}},
        {"BoE/Craftable", "BoE world drop", {{873, "Staff of Jordan"}}},
      },
    },
    {
      label = "1H Weapons",
      rows = {
        {"BiS", "Elder Tangleclaw in The Barrow Deeps", {{278668, "The Tangleclaw"}}},
        {"Good Alternative", "Lady Starsong in Hyjal Summit", {{278454, "Astralthorn Dagger"}}},
        {"Good Alternative", "Bandalar, Summit Guardian in Hyjal Summit", {{278209, "Bandalar's Grasp"}}},
        {"Pre-BiS", "The League of Arathor or The Defilers Exalted", {{20070, "Sageclaw", faction = "Alliance", source = "The League of Arathor Exalted"}, {20214, "Mindfang", faction = "Horde", source = "The Defilers Exalted"}}},
        {"BoE/Craftable", "BoE world drop", {{2243, "Hand of Edward the Odd"}}},
      },
    },
    {
      label = "Offhands",
      rows = {
        {"BiS", "Onyxia in Onyxia's Lair", {{17067, "Ancient Cornerstone Grimoire"}}},
        {"Pre-BiS", "Gaelden Hammersmith (Alliance) or Grunnda Wolfheart (Horde) in Alterac Valley", {{19315, "Therazane's Touch"}}},
        {"Good Alternative", "Pusillin in Dire Maul", {{18316, "Obsidian Bauble"}}},
        {"Good Alternative", "It's Dangerous to Go Alone", {{11904, "Spirit of Aquementas"}}},
        {"Good Alternative", "General Drakkisath in Blackrock Spire", {{22253, "Tome of the Lost"}}},
      },
    },
    {
      label = "Idols",
      rows = {
        {"BiS / Pre-BiS", "Pix Xizzix in Stranglethorn Vale", {{272430, "Swarming Idol"}}},
        {"BiS", "Lady Starsong in Hyjal Summit", {{278460, "Idol of the Wild Court"}}},
        {"Good Alternative", "Dire Maul", {{23197, "Idol of the Moon"}}},
        {"BoE/Craftable", "Enchanting", {{249441, "Talons of Wrath"}}},
      },
    },
  },
}

addonTable.BiSGuides["druid-balance"] = {
  class = "DRUID", className = "Druid", spec = "Balance", rangedSlot = "Idols", wowhead = wowhead,
}
