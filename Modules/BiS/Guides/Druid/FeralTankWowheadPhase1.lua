local _, addonTable = ...
local pack = addonTable.BiSGuides["druid-feral-tank"]
local preRaid = pack.wowhead
local Highlight = addonTable.BiSHighlight
local function Quest(text) return Highlight("quest", text) end
local function Item(text) return Highlight("item", text) end
local function Key(text) return Highlight("key", text) end
local acquisition = setmetatable({}, {__index = preRaid.acquisition})

local function Route(title, instructions, detail, ...)
  local route = {title = title, instructions = instructions, detail = detail}
  for i = 1, select("#", ...) do acquisition[select(i, ...)] = route end
end

-- Route evidence and gear planner drops: see BiSGuideImport.md.
local function RaidDrop(raid, boss, ...)
  Route("Raid drop · " .. raid, boss .. ".", "Defeat " .. Key(boss) .. " in " .. Key(raid) .. " and loot the encounter.", ...)
end
RaidDrop("Hyjal Summit", "Gharalis the Abyssal", 278228, 278435)
RaidDrop("Hyjal Summit", "Valdrus Blackthorne (The Wild King)", 278477, 278488, 278487, 280212)
RaidDrop("Hyjal Summit", "Sylvestris Dusksong", 278273)
RaidDrop("Hyjal Summit", "Council of Thorns", 278446, 278409, 278506)
RaidDrop("Hyjal Summit", "Tracker Stillwind", 278412)
RaidDrop("Hyjal Summit", "Bandalar, Summit Guardian", 278509, 278208)
RaidDrop("Hyjal Summit", "Nythus the Dreambound", 278429, 278464, 278475)
RaidDrop("Hyjal Summit", "Anara Chillwind", 278300, 278311, 278538)
RaidDrop("Hyjal Summit", "Ancient of Decay", 278497)
RaidDrop("Hyjal Summit", "Old Gloomlurker", 278426)
RaidDrop("Hyjal Summit", "Elder Minderel", 278323)
RaidDrop("The Barrow Deeps", "Umbrinoth", 278678, 280573, 278948)
RaidDrop("The Barrow Deeps", "Ravus and Darlissa", 278965, 279498)
RaidDrop("The Barrow Deeps", "Elder Tangleclaw", 278958)
RaidDrop("The Barrow Deeps", "Del'lynar Songwood", 278975, 278945)
RaidDrop("The Barrow Deeps", "Khalith the Dreadspinner", 278939)
Route("Raid drop · Onyxia's Lair", "Onyxia; bring your Drakefire Amulet.",
  "Bring your " .. Item("Drakefire Amulet") .. " to enter " .. Key("Onyxia's Lair") .. " in Dustwallow Marsh. Defeat Onyxia for a chance at the cloak.", 278550)
Route("Raid drop · Hyjal Summit", "Loot non-boss enemies throughout the raid.",
  "Loot the regular enemies in " .. Key("Hyjal Summit") .. ". The ring is a zone drop, not tied to a specific boss.", 279518)
Route("Reported raid drop · The Barrow Deeps", "Sonya Darkhallow; Wowhead marks the drop unconfirmed.",
  "Method lists the gloves from " .. Key("Sonya Darkhallow") .. " in " .. Key("The Barrow Deeps") .. ". Wowhead's tank guide still marks this source unconfirmed.", 279503)
Route("Reputation · Alliance", "League of Arathor Exalted; Samuel Hawke at Refuge Pointe.",
  "Earn " .. Key("Exalted with The League of Arathor") .. " in Arathi Basin. Visit " .. Key("Samuel Hawke at Refuge Pointe, Arathi Highlands")
  .. " for the level 60 leather shoulders. The purchase price is unconfirmed.", 20059)
Route("PvP rank upgrade · Alliance", "Rank 8; check the bracer upgrade in Champions' Hall.",
  "Reach " .. Key("Rank 8") .. " and check the upgrade for Premier Knight-Captain's Beasthide Bracers in " .. Key("Champions' Hall, Stormwind")
  .. ". Verify the matching blue bracers and seal before spending Honor.", 272754)
Route("Craft · Enchanting", "Buy or commission the BoE idol; formula source unconfirmed.",
  "Buy the idol or find an enchanter who knows " .. Item("Formula: Idol of the Ursine Twins")
  .. ". Bring 1 Malleable Essence of Nature, 1 Nexus Crystal, 2 Greater Eternal Essence and 12 Illusion Dust. The formula's source is unconfirmed.", 279251)
local function WatchersRing(variant, id)
  Route("Reputation · The Watchers", "Upgrade the " .. variant .. " signet to Exalted with Nelanna Keeneye.",
    "Earn " .. Key("The Watchers") .. " reputation in The Barrow Deeps. At level 60 and Friendly, bring 8 Enchanted Thorium Bars to "
    .. Key("Nelanna Keeneye at Lake Kel'Theril, Winterspring") .. " for " .. Quest("A Ring of Gems") .. ". Choose " .. Key(variant)
    .. ". Use " .. Item("Nelanna's Enchanted Jewel") .. " at Honored, Revered and Exalted to upgrade the same ring. Equip only one Watcher's Ring.", id)
end
WatchersRing("Vigilance", 275984)
WatchersRing("Ferocity", 275981)

local function Grovekeeper(id, token, source, quest, objective)
  Route("Tier 1 raid token", source .. "; redeem in Mount Hyjal.",
    "Loot " .. Item("Corrupted " .. token .. " of the Warden") .. " from " .. Key(source) .. ". Take it to "
    .. Key("Loren Ravenlock (Mount Hyjal, 68.6, 47.6, beside the tower mailbox)") .. " for " .. Quest(quest)
    .. ". " .. objective .. " Return to Loren and choose the Feral Tank piece.", id)
end
Grovekeeper(280986, "Helm", "Onyxia in Onyxia's Lair", "The Eyes of the Spire",
  "Loot the Eye of Blackhand from Warchief Rend Blackhand and the Eye of Drakkisath from General Drakkisath in Upper Blackrock Spire.")
Grovekeeper(280987, "Pauldrons", "Kathris in Hyjal Summit", "The Weight of the World",
  "Run both sides of Stratholme for the Mantle of the Grand Crusader from Dathrohan/Balnazzar and the Shattered Pauldron of Rivendare from Baron Rivendare.")
Grovekeeper(280988, "Chestguard", "Valdrus Blackthorne in Hyjal Summit", "Heart of Flesh, Heart of Stone",
  "Collect the hearts of the Direhorn Matriarch and Nanaya in The Shaper's Terrace.")
Grovekeeper(280991, "Gloves", "Ravus and Darlissa in The Barrow Deeps", "Blood Pact", "Complete the quest objectives in Dire Maul West.")
Grovekeeper(280989, "Leggings", "Sonya Darkhallow in The Barrow Deeps", "A Kingly Tribute", "Complete the quest objectives in Dire Maul North.")
Grovekeeper(280990, "Boots", "Tracker Stillwind in Hyjal Summit", "The Path of Frost", "Complete the quest objectives in Scholomance.")

local tankRolls = pack.tankRolls

pack.phase1 = {
  raidTier = "T1",
  guide = preRaid.guide, author = preRaid.author, patch = preRaid.patch, updated = "2026-12-31",
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "2H Weapons", rows = {
      {"BiS", "Gharalis the Abyssal / Hyjal Summit", {{278228, "Halberd of Regret"}}},
      {"Situational-BIS - Offensive, Demons", "Umbrinoth / The Barrow Deeps", {{278678, "Drazhuul, Harvester of Empires"}}},
      {"BiS - Defensive", "Gordok Tribute", {{18531, "Unyielding Maul"}}},
      {"BiS - AoE", "Ambassador Flamelash / Blackrock Depths", {{11809, "Flame Wrath"}}},
      {"Great", "Valdrus Blackthorne / Hyjal Summit", {{278477, "Sorlandris, Branch of a Thousand Shapes"}}},
    }},
    {label = "Head", rows = {
      {"BiS", "Valdrus Blackthorne / Hyjal Summit", {{278488, "Thaloruun, Crown of the Wild King"}}},
      {"Great", "Corrupted Helm of the Warden / Onyxia / Onyxia's Lair", {{280986, "Grovekeeper Headdress", token = {279031, "Corrupted Helm of the Warden"}}}},
      {"Good", "Sylvestris Dusksong / Hyjal Summit", {{278273, "Roostkeeper's Visage"}}},
      {"Good", "T0.5 Questline", {{226801, "Feralheart Faceguard"}}},
      {"Okay", "Warbear Helm", {{252485, "Warbear Helm"}}},
      {"Okay - Hit", "The Unforgiven / Stratholme", {{13404, "Mask of the Unforgiven"}}},
    }},
    {label = "Shoulders", rows = {
      {"BiS", "Corrupted Pauldrons of the Warden / Kathris / Hyjal Summit", {{280987, "Grovekeeper Spaulders", token = {279028, "Corrupted Pauldrons of the Warden"}}}},
      {"Great", "The League of Arathor (Exalted)", {{20059, "Highlander's Leather Shoulders", faction = "Alliance"}}},
      {"Good", "T0.5 Questline", {{226798, "Feralheart Pauldrons"}}},
      {"Okay", "The Temple of Atal'Hakkar Balcony Bosses", {{10783, "Atal'ai Spaulders", suffix = tankRolls, bonus = 13026}}},
      {"Okay - Hit", "Pyroguard Emberseer / Blackrock Spire", {{12927, "Truestrike Shoulders"}}},
    }},
    {label = "Back", rows = {
      {"BiS", "Mave Whisperwind / Hyjal Summit", {{278446, "Cloak of the Verdant Conclave"}}},
      {"Great", "Tracker Stillwind / Hyjal Summit", {{278412, "Cloak of the Unerring"}}},
      {"Good", "Onyxia / Onyxia's Lair", {{278550, "Regent's Veil"}}},
      {"Good - Hit", "75 Tarnished Undermine Real", {{272415, "Stalwart Cloak"}}},
      {"Okay", "Cloak of Warding", {{18413, "Cloak of Warding"}}},
    }},
    {label = "Chest", rows = {
      {"BiS", "Corrupted Chestguard of the Warden / Valdrus Blackthorne / Hyjal Summit", {{280988, "Grovekeeper Armor", token = {279024, "Corrupted Chestguard of the Warden"}}}},
      {"Great", "Bandalar, Summit Guardian / Hyjal Summit", {{278509, "Vest of the Lightless Sky"}}},
      {"Great", "Nythus the Dreambound / Hyjal Summit", {{278429, "Dreambound Husk"}}},
      {"Good", "T0.5 Questline", {{226804, "Feralheart Armor"}}},
      {"Good", "Breastplate of Bloodthirst", {{12757, "Breastplate of Bloodthirst"}}},
      {"Okay", "Hearthsinger Forresten / Stratholme", {{13378, "Songbird Blouse"}}},
    }},
    {label = "Wrists", rows = {
      {"BiS", "Anara Chillwind / Hyjal Summit", {{278300, "Astral Bindings"}}},
      {"BiS - Offensive, Undead", "Gharalis the Abyssal / Hyjal Summit", {{278435, "Bands of the Abyss"}}},
      {"Good", "PvP Rank 8 / PvP Rank 8", {{272518, "Premier Legionnaire's Dragonhide Bracers", source = "PvP Rank 8", faction = "Horde"}, {272754, "Premier Knight-Captain's Beasthide Bracers", source = "PvP Rank 8", faction = "Alliance"}}},
      {"Okay", "T0.5 Questline", {{226796, "Feralheart Wristguards"}}},
    }},
    {label = "Hands", rows = {
      {"BiS", "Corrupted Gloves of the Warden / Ravus / The Barrow Deeps", {{280991, "Grovekeeper Gauntlets", token = {279034, "Corrupted Gloves of the Warden"}}}},
      {"BiS", "Sonya Darkhallow / The Barrow Deeps (Unconfirmed)", {{279503, "Talons of the Iron Raven"}}},
      {"Great", "Nythus the Dreambound / Hyjal Summit", {{278464, "Gloves of Bitter Service"}}},
      {"Good", "T0.5 Questline", {{226802, "Feralheart Grips"}}},
      {"Good", "Urok Doomhowl", {{13258, "Slaghide Gauntlets", suffix = tankRolls, bonus = 13026}}},
      {"Okay", "Warden's Leather Gauntlets (Leatherworking BOP)", {{252549, "Warden's Leather Gauntlets"}}},
    }},
    {label = "Waist", rows = {
      {"BiS", "Darlissa / The Barrow Deeps", {{278965, "Lover's Guile"}}},
      {"BiS", "Ancient of Decay / Hyjal Summit", {{278497, "Cord of Ancient Burden"}}},
      {"Good", "The Shaper's Terrace (Zone Drop BOE)", {{287040, "Dinosaur Hide Belt"}}},
      {"Good", "Warden's Leather Waistguard (Leatherworking BOP)", {{252475, "Warden's Leather Waistguard"}}},
      {"Good", "Quartermaster Zigris / Blackrock Spire", {{13252, "Cloudrunner Girdle"}}},
      {"Good", "T0.5 Questline", {{226797, "Feralheart Waistguard"}}},
      {"Okay - Hit", "T0.5 Questline", {{226789, "Feralheart Girdle"}}},
    }},
    {label = "Legs", rows = {
      {"BiS", "Corrupted Leggings of the Warden / Sonya Darkhallow / The Barrow Deeps", {{280989, "Grovekeeper Leggings", token = {279037, "Corrupted Leggings of the Warden"}}}},
      {"Great", "Elder Tangleclaw / The Barrow Deeps", {{278958, "Greatbear Legguards"}}},
      {"Good", "Warsong Outriders (Exalted) / Silverwing Sentinels (Exalted)", {{22741, "Outrider's Lizardhide Pants", source = "Warsong Outriders (Exalted)", faction = "Horde"}, {22750, "Sentinel's Lizardhide Pants", source = "Silverwing Sentinels (Exalted)", faction = "Alliance"}}},
      {"Good", "T0.5 Questline", {{226799, "Feralheart Legguards"}}},
      {"Okay", "Warbear Woolies (Leatherworking BOE)", {{15065, "Warbear Woolies"}}},
    }},
    {label = "Feet", rows = {
      {"BiS", "Mave Whisperwind / Hyjal Summit", {{278409, "Ashleaf Treads"}}},
      {"BiS", "Corrupted Boots of the Warden / Tracker Stillwind / Hyjal Summit", {{280990, "Grovekeeper Treads", token = {279040, "Corrupted Boots of the Warden"}}}},
      {"Good", "T0.5 Questline", {{226803, "Feralheart Treads"}}},
      {"Okay", "Warden's Leather Boots (Leatherworking BOP)", {{252470, "Warden's Leather Boots"}}},
      {"Okay", "Isalien / Dire Maul", {{22472, "Boots of Ferocity"}}},
    }},
    {label = "Rings", rows = {
      {"BiS", "Baelin Ashleaf (Council of Thorns) / Hyjal Summit", {{278506, "Ring of Root and Star"}}},
      {"BiS - Defensive", "Hyjal Summit (Trash Drop)", {{279518, "Nordrassil's Ward"}}},
      {"BiS - Balanced", "The Watchers (Exalted)", {{275984, "Warden's Signet of Vigilance"}}},
      {"Great - Offensive", "Anara Chillwind / Hyjal Summit", {{278311, "Ring of Last Light"}}},
      {"Great - Offensive", "The Watchers (Exalted)", {{275981, "Warden's Signet of Ferocity"}}},
      {"Great - Offensive", "Old Gloomlurker / Hyjal Summit", {{278426, "Gloomrunner's Ring"}}},
      {"Great", "Hidden Treasures", {{15855, "Ring of Protection"}}},
      {"Great", "Blackmaw Reclamation", {{260216, "Ouroboros Ring"}}},
      {"Great", "The Princess Saved?", {{12544, "Thrall's Resolve", faction = "Horde"}}},
      {"Great - AoE Tanking", "Golem Lord Argelmach / Blackrock Depths", {{11669, "Naglering"}}},
      {"Good", "Ramstein the Gorger / Stratholme", {{13373, "Band of Flesh"}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Nythus the Dreambound / Hyjal Summit", {{278475, "Gorget of Remorse"}}},
      {"BiS", "Elder Minderel / Hyjal Summit", {{278323, "Great Bear's Mark"}}},
      {"Good", "Darlissa / The Barrow Deeps", {{279498, "Locket of Forbidden Love"}}},
      {"Good - Hit", "Work Well Done", {{275736, "Horn of Ve'han"}}},
      {"Good", "Anara Chillwind / Hyjal Summit", {{278538, "Oath of Elune"}}},
      {"Good", "1200 Tickets - Amulet of the Darkmoon", {{19491, "Amulet of the Darkmoon"}}},
      {"Okay - Hit", "Falrin's Vendetta / T0.5 Questline", {{22150, "Beads of Ogre Might"}}},
    }},
    {label = "Idols", rows = {
      {"BiS", "Magistrate Barthilas", {{23198, "Idol of Brutality"}}},
      {"BiS - Swap", "50 Tarnished Undermine Real", {{272428, "Enraged Idol"}}},
      {"Great", "Idol of the Ursine Twins", {{279251, "Idol of the Ursine Twins"}}},
    }},
    {label = "Trinkets", rows = {
      {"BiS - Defensive", "Bandalar, Summit Guardian / Hyjal Summit", {{278208, "Seed of Eternity"}}},
      {"BiS - Defensive, Passive", "Did You Lose This? / (Blacksmithing)", {{10418, "Glimmering Mithril Insignia"}}},
      {"Great - Balanced, On-Use", "125 Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
      {"Great - Offensive, Proc", "Overlord Wyrmthalak / Blackrock Spire", {{22321, "Heart of Wyrmthalak"}}},
      {"Great - Offensive, Proc", "Darkmoon Elementals Deck (Darkmoon Faire)", {{19289, "Darkmoon Card: Maelstrom"}}},
      {"Great - Offensive, Utility", "Del'lynar Songwood / The Barrow Deeps", {{278975, "Inverted Stopwatch"}}},
      {"Good - Defensive", "The Defilers / The League of Arathor", {{20072, "Defiler's Talisman", source = "The Defilers", faction = "Horde"}, {20071, "Talisman of Arathor", source = "The League of Arathor", faction = "Alliance"}}},
      {"Good - Defensive, On-Use", "For The Horde! / General Drakkisath's Demise", {{13966, "Mark of Tyranny"}}},
      {"Good - Defensive, On-Use", "Immol'thar / Dire Maul", {{18370, "Vigilance Charm"}}},
      {"Good - Defensive, Proc", "BoE World Drop", {{14557, "The Lion Horn of Stormwind"}}},
      {"Good - Offensive, Passive", "Saving Sharpbeak / Job Opening: Guard Captain of Revantusk Village", {{270275, "Cleansed Vilebranch Medallion", source = "Saving Sharpbeak", faction = "Alliance"}, {19120, "Rune of the Guard Captain", source = "Job Opening: Guard Captain of Revantusk Village", faction = "Horde"}}},
    }},
  },
  sets = {
    {name = "Defensive BIS 5pc", note = "Wowhead marks this five-piece raid build as experimental.", picks = {
      {"Head", "Head", {278488, "Thaloruun, Crown of the Wild King"}},
      {"Neck", "Neck", {278323, "Great Bear's Mark"}},
      {"Shoulders", "Shoulders", {280987, "Grovekeeper Spaulders"}},
      {"Chest", "Chest", {280988, "Grovekeeper Armor"}},
      {"Waist", "Waist", {278497, "Cord of Ancient Burden"}},
      {"Legs", "Legs", {280989, "Grovekeeper Leggings"}},
      {"Feet", "Feet", {280990, "Grovekeeper Treads"}},
      {"Wrists", "Wrists", {278300, "Astral Bindings"}},
      {"Hands", "Hands", {280991, "Grovekeeper Gauntlets"}},
      {"Ring 1", "Rings", {279518, "Nordrassil's Ward"}},
      {"Ring 2", "Rings", {278506, "Ring of Root and Star"}},
      {"Trinket 1", "Trinkets", {10418, "Glimmering Mithril Insignia"}},
      {"Trinket 2", "Trinkets", {278208, "Seed of Eternity"}},
      {"Back", "Back", {278446, "Cloak of the Verdant Conclave"}},
      {"Main Hand", "2H Weapons", {278228, "Halberd of Regret"}},
      {"Idols", "Idols", {23198, "Idol of Brutality"}},
    }},
    {name = "Hybrid Offensive BIS 5pc", note = "Wowhead marks this five-piece raid build as experimental.", picks = {
      {"Head", "Head", {278488, "Thaloruun, Crown of the Wild King"}},
      {"Neck", "Neck", {279498, "Locket of Forbidden Love"}},
      {"Shoulders", "Shoulders", {280987, "Grovekeeper Spaulders"}},
      {"Chest", "Chest", {280988, "Grovekeeper Armor"}},
      {"Waist", "Waist", {278965, "Lover's Guile"}},
      {"Legs", "Legs", {280989, "Grovekeeper Leggings"}},
      {"Feet", "Feet", {280990, "Grovekeeper Treads"}},
      {"Wrists", "Wrists", {278948, "Destructive Bindings"}},
      {"Hands", "Hands", {280991, "Grovekeeper Gauntlets"}},
      {"Ring 1", "Rings", {280212, "Band of Fallen Ambition"}},
      {"Ring 2", "Rings", {278945, "The Uncertain Circle"}},
      {"Trinket 1", "Trinkets", {278939, "The Hanging Thread"}},
      {"Trinket 2", "Trinkets", {22321, "Heart of Wyrmthalak"}},
      {"Back", "Back", {278412, "Cloak of the Unerring"}},
      {"Main Hand", "2H Weapons", {278477, "Sorlandris, Branch of a Thousand Shapes"}},
      {"Idols", "Idols", {23198, "Idol of Brutality"}},
    }},
    {name = "Situational Trinkets", contextLabel = "Niche", note = "Wowhead's picks for specific enemies, biomes or encounters.", picks = {
      {"Heavy AoE, Trolls", "Trinkets", {10455, "Chained Essence of Eranikus"}, "Shade of Eranikus / The Essence of Eranikus / The Temple of Atal'Hakkar"},
      {"Heavy AoE", "Trinkets", {13164, "Heart of the Scale"}, "Overlord Wyrmthalak / Blackrock Spire"},
      {"Orcs", "Trinkets", {22321, "Heart of Wyrmthalak"}, "Overlord Wyrmthalak / Blackrock Spire"},
      {"Demons", "Trinkets", {280573, "Right Tusk of Umbrinoth"}, "Umbrinoth / The Barrow Deeps"},
      {"Beasts", "Trinkets", {278487, "Wild God's Favor"}, "Valdrus Blackthorne / Hyjal Summit"},
      {"Biome: Grasslands, Forest", "Trinkets", {270275, "Cleansed Vilebranch Medallion", faction = "Alliance"}, "Saving Sharpbeak"},
      {"Biome: Grasslands, Forest", "Trinkets", {19120, "Rune of the Guard Captain", faction = "Horde"}, "Job Opening: Guard Captain of Revantusk Village"},
      {"Aquatic", "Trinkets", {19289, "Darkmoon Card: Maelstrom"}, "Darkmoon Elementals Deck (Darkmoon Faire)"},
      {"Naga, Satyrs", "Trinkets", {260205, "Highborne Research Tablet", faction = "Alliance"}, "Your Final Reward"},
      {"Undead", "Trinkets", {13209, "Seal of the Dawn"}, "The Active Agent"},
      {"Dwarves", "Trinkets", {11815, "Hand of Justice"}, "Emperor Dagran Thaurissan / Blackrock Depths"},
      {"Undead Hit", "Trinkets", {13382, "Cannonball Runner"}, "Cannon Master Willey / Stratholme"},
      {"Dinosaur", "Trinkets", {280032, "Bolt's Charged Eyeball"}, "Bolt & Vitrix / The Shaper's Terrace"},
    }},
  },
}
