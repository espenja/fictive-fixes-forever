local _, addonTable = ...
local pack = addonTable.BiSGuides["paladin-holy"]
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

-- Route evidence and unresolved sources: see BiSGuideImport.md.
local function RaidDrop(raid, boss, ...)
  local entry = raid == "Onyxia's Lair" and (" Bring your " .. Item("Drakefire Amulet") .. " to enter.") or ""
  Route("Raid drop · " .. raid, boss .. ".", "Defeat " .. Key(boss) .. " in " .. Key(raid) .. " and loot the encounter." .. entry, ...)
end
RaidDrop("Hyjal Summit", "Anara Chillwind", 278221, 278306, 278307, 278309, 278310)
RaidDrop("Hyjal Summit", "Ancient of Decay", 278247, 278250, 278253, 279485)
RaidDrop("Hyjal Summit", "Bandalar, Summit Guardian", 278203, 278519)
RaidDrop("Hyjal Summit", "Council of Thorns", 278392, 278407, 278408, 278443, 278455, 278522)
RaidDrop("Hyjal Summit", "Elder Minderel", 278313, 278317, 278318, 278321)
RaidDrop("Hyjal Summit", "Gharalis the Abyssal", 278434, 278438, 278442, 278545, 279491, 279492)
RaidDrop("Hyjal Summit", "Kathris the Haunted", 278450, 278453, 278474)
RaidDrop("Hyjal Summit", "Nythus the Dreambound", 278405, 278448)
RaidDrop("Hyjal Summit", "Old Gloomlurker", 278414, 278420, 278422, 278425, 278508)
RaidDrop("Hyjal Summit", "Sylvestris Dusksong", 278272, 278280, 278295, 278296, 278546)
RaidDrop("Hyjal Summit", "The Wild King (Valdrus Blackthorne)", 278481, 279482, 280205, 280213)
RaidDrop("Hyjal Summit", "Tracker Stillwind", 278451)
RaidDrop("Hyjal Summit", "Vaelorian (Time-Lost Battalion)", 278255, 278257, 278263, 278498)
RaidDrop("Onyxia's Lair", "Onyxia", 17067, 17078, 278548, 278551)
RaidDrop("The Barrow Deeps", "Amethrax", 278658, 278662, 278914, 279494)
RaidDrop("The Barrow Deeps", "Chillhowl", 278657)
RaidDrop("The Barrow Deeps", "Del'lynar Songwood", 278940, 278971)
RaidDrop("The Barrow Deeps", "Elder Tangleclaw", 278947)
RaidDrop("The Barrow Deeps", "Khalith the Dreadspinner", 278938, 278942, 279496)
RaidDrop("The Barrow Deeps", "Ravus and Darlissa", 278556, 278916, 278966, 278967, 279498)
RaidDrop("The Barrow Deeps", "Sonya Darkhallow", 278978)
RaidDrop("The Barrow Deeps", "Umbrinoth", 278608, 278913, 278917, 278922, 278923, 278956, 278970, 278985, 278986)
RaidDrop("The Barrow Deeps", "Well of Sorrow", 278929, 278931)
Route("Raid trash · Hyjal Summit", "Clear trash packs in Hyjal Summit.",
  "Loot trash in " .. Key("Hyjal Summit") .. ". The raid loot table does not assign this sash to a particular boss.", 279514)
Route("Raid trash · The Barrow Deeps", "Check Frost Elementals and Forlorn Sentinels.",
  "Clear trash in " .. Key("The Barrow Deeps") .. ". EverlookDB lists Frost Elementals and Forlorn Sentinels for these cuffs.", 279511)
Route("Raid quest · Onyxia's Lair", "Turn in Onyxia's head and choose Dragonslayer's Signet.",
  "Bring your " .. Item("Drakefire Amulet") .. " to enter. Loot and use the " .. Item("Head of Onyxia") .. ". Alliance: bring it to Highlord Bolvar Fordragon in Stormwind, then see Major Mattingly for "
  .. Quest("Celebrating Good Times") .. ". Horde: bring it to Thrall in Orgrimmar, then see Overlord Runthak for " .. Quest("For All To See") .. ". Choose the signet.", 18403)

local function Justice(id, piece, boss, quest, dungeon, note)
  local token = "Corrupted " .. piece .. " of the Sentinel"
  Route("Tier 1 quest · Mount Hyjal", boss .. "; complete " .. quest .. ".",
    "Loot " .. Item(token) .. " from " .. Key(boss) .. ". Take it to " .. Key("Loren Ravenlock at the tower mailbox in Mount Hyjal")
    .. " for " .. Quest(quest) .. ". Complete the objectives in " .. Key(dungeon) .. " and return to Loren for the Holy piece." .. (note or ""), id)
end
Justice(280936, "Helm", "Onyxia in Onyxia's Lair", "The Eyes of the Spire", "Upper Blackrock Spire")
Justice(280935, "Pauldrons", "Kathris in Hyjal Summit", "The Weight of the World", "both Stratholme wings")
Justice(280934, "Chestguard", "The Wild King in Hyjal Summit", "Heart of Flesh, Heart of Stone", "the Shaper's Terrace")
Justice(280931, "Gloves", "Ravus and Darlissa in The Barrow Deeps", "Blood Pact", "Dire Maul West",
  " The Holy guide lists Hyjal Summit, but Method's raid loot table places this token in The Barrow Deeps.")
Justice(280933, "Leggings", "Sonya Darkhallow in The Barrow Deeps", "A Kingly Tribute", "Dire Maul North")
Justice(280932, "Boots", "Tracker Stillwind in Hyjal Summit", "The Path of Frost", "Scholomance")

local function CraftedJustice(requirement, cost, materials, ...)
  Route("Craft · Blacksmithing 300", "Buy the BoE piece or commission a smith with the matching Justice plans.",
    "For the plans, " .. requirement .. ". Visit " .. Key("Aisarra Nightmeadow in Mount Hyjal") .. " and pay " .. Key(cost .. " Malleable Essence of Nature")
    .. ". For the craft, bring " .. Item(materials) .. " and 1 Elemental Flux. You can equip only one crafted Tier 1 piece unless you have the Rousing Seed Pod.", ...)
end
CraftedJustice("reach Friendly with Guardians of Hyjal and complete " .. Quest("Friendly Advice"), 8,
  "5 Malleable Essence of Nature, 4 Arcanite Bars, 18 Heavy Thorium Bars", 273912)
CraftedJustice("advance with Guardians of Hyjal and specialize in the matching slot (Shoulders or Boots)", 6,
  "3 Malleable Essence of Nature, 2 Arcanite Bars, 12 Heavy Thorium Bars", 273914, 273915)
Route("Craft · Blacksmithing 300", "Commission a smith or buy the BoE Evergreen Shield.",
  "Method lists the plans on trash in " .. Key("The Barrow Deeps") .. ". Bring 2 Malleable Essence of Nature, 1 Legionite Bar and 10 Heavy Thorium Bars to a smith who knows the recipe.", 279262)
Route("Craft · Enchanting 300", "Commission an enchanter or buy the BoE Libram of Infusion.",
  "EverlookDB lists the formula on " .. Key("Elder Nightsaber") .. ". Find an enchanter who knows it and bring 1 Malleable Essence of Nature, 1 Nexus Crystal, 2 Greater Eternal Essences and 12 Illusion Dust.", 279248)
local function WatchersRing(id, version)
  Route("Reputation · The Watchers", "Exalted: upgrade the " .. version .. " signet in Winterspring.",
    "At level 60, earn " .. Key("The Watchers") .. " reputation in The Barrow Deeps. At Friendly, bring 8 Enchanted Thorium Bars to " .. Key("Nelanna Keeneye at Lake Kel'Theril, Winterspring")
    .. " for " .. Quest("A Ring of Gems") .. ". Choose " .. Item(version) .. ", then upgrade with Nelanna's Enchanted Jewel at Honored, Revered and Exalted.", id)
end
WatchersRing(275982, "Brilliance")
WatchersRing(275983, "Resolve")
Route("PvP upgrade · Horde", "Check Lady Palanseer for the epic Champion's Lamellar Gloves.",
  "Visit " .. Key("Lady Palanseer in the Hall of Legends, Orgrimmar") .. " at level 60. Check the current Rank 10 upgrade requirements before spending Honor. These are not the blue Premier Lamellar Gauntlets.", 274250)

pack.phase1 = {
  raidTier = "T1",
  guide = preRaid.guide, author = preRaid.author, patch = preRaid.patch, updated = "2026-12-27",
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "Head", rows = {
      {"BiS", "Ancient of Decay (Hyjal Summit)", {{278247, "Hood of Twisted Renewal"}}},
      {"Great", "Tier 0.5", {{226981, "Soulforge Crown"}}},
      {"Great", "Living Crown ( Leatherworking)", {{252561, "Living Crown"}}},
      {"Good", "Corrupted Helm of the Sentinel from Onyxia (Onyxia's Lair)", {{280936, "Justice Headpiece", token = {279032, "Corrupted Helm of the Sentinel"}}}},
      {"Good", "Elder Minderel (Hyjal Summit)", {{278318, "Headdress of Enduring Faith"}}},
      {"Situational", "Kathris (Hyjal Summit)", {{278450, "Phantomspeaker Mask"}}},
      {"Good", "Deadliest Catch (Azshara)", {{260212, "Bad Hat"}}},
      {"Good", "Cho'Rush the Observer (Dire Maul)", {{18490, "Insightful Hood"}}},
      {"Option", "PvP", {{274246, "Premier Lamellar Headguard", faction = "Horde"}}},
      {"Option", "Gyth (Blackrock Spire)", {{12960, "Tribal War Feathers"}}},
      {"Option", "Black Guard Swordsmith (Stratholme)", {{276434, "Black Guard Skullcap"}}},
    }},
    {label = "Shoulders", note = "Justice Epaulets can help complete the four- or five-piece set bonus. Two rare PvP pieces grant 44 healing power.", rows = {
      {"BiS", "Vaelorian (Hyjal Summit)", {{278263, "Spritewing Mantle"}}},
      {"Great", "Corrupted Pauldrons of the Sentinel from Kathris (Hyjal Summit)", {{280935, "Justice Epaulets", token = {279029, "Corrupted Pauldrons of the Sentinel"}}}},
      {"Great", "Darkspear Raiders/Theramore Expeditionary Force (Exalted)", {{272107, "Darkspear Mantle", faction = "Horde", source = "Darkspear Raiders (Exalted)"}, {271957, "Theramore Mantle", faction = "Alliance", source = "Theramore Expeditionary Force (Exalted)"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278442, "Sunken Spaulders"}}},
      {"Good", "PvP", {{272855, "Premier Luminous Shoulders", faction = "Alliance"}}},
      {"Good", "Tier 0.5", {{226979, "Soulforge Epaulets"}}},
      {"Good", "Khalith the Dreadspinner (The Barrow Deeps)", {{278942, "Gravesilk Mantle"}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278425, "Patient Terror Pauldrons"}}},
      {"Good", "Dawnbringer Shoulders ( Blacksmithing)", {{12625, "Dawnbringer Shoulders"}}},
      {"Option", "Living Shoulders ( Leatherworking)", {{15061, "Living Shoulders"}}},
      {"Option", "Solakar Flamewreath (Blackrock Spire)", {{16695, "Devout Mantle"}}},
      {"Option", "Jandice Barov (Scholomance)", {{14548, "Royal Cap Spaulders"}}},
      {"Option", "Cannon Master Willey (Stratholme)", {{22405, "Mantle of the Scarlet Crusade"}}},
    }},
    {label = "Back", rows = {
      {"BiS", "Hide of the Wild ( Leatherworking)", {{18510, "Hide of the Wild"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278317, "Shroud of Vitality"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{17078, "Sapphiron Drape"}}},
      {"Good", "Pix Xizzix (Stranglethorn Vale): 75", {{272413, "Drape of Recovery"}}},
      {"Good", "Warsong Outriders/Silverwing Sentinels (Honored)", {{19526, "Battle Healer's Cloak", faction = "Horde", source = "Warsong Outriders (Honored)"}, {19530, "Caretaker's Cape", faction = "Alliance", source = "Silverwing Sentinels (Honored)"}}},
      {"Option", "Immol'thar (Dire Maul)", {{18389, "Cloak of the Cosmos"}}},
      {"Option", "Vectus (Scholomance)", {{276072, "Soulwoven Drape"}}},
    }},
    {label = "Chest", note = "Justice Tunic can be better if it completes a set bonus.", rows = {
      {"BiS", "Old Gloomlurker (Hyjal Summit)", {{278422, "Gloomhide Chestguard"}}},
      {"Great", "Corrupted Chestguard of the Sentinel from The Wild King (Hyjal Summit)", {{280934, "Justice Tunic", token = {279025, "Corrupted Chestguard of the Sentinel"}}}},
      {"Great", "King Op, Snowtalon, Vitrix (The Shaper's Terrace)", {{280027, "Crownroar Chestplate"}}},
      {"Good", "Amethrax (The Barrow Deeps)", {{278662, "Garb of Endless Gleam"}}},
      {"Good", "Breastplate of Salvation ( Blacksmithing)", {{250601, "Breastplate of Salvation"}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278420, "Robe of Unseen Whispers"}}},
      {"Option", "Tier 0.5", {{226984, "Soulforge Embrace"}}},
      {"Option", "PvP", {{274244, "Premier Lamellar Breastplate", faction = "Horde"}}},
      {"Option", "Baron Rivendare (Stratholme)", {{13346, "Robes of the Exalted"}}},
      {"Option", "Tor'Rel (The Shaper's Terrace)", {{280013, "Frostfang Mail Vest"}}},
      {"Option", "Malor the Zealous (Stratholme)", {{276399, "Plate of the Scarlet Bastion"}}},
    }},
    {label = "Wrists", note = "Dawnbloom Bracers grant extra healing power only during the day.", rows = {
      {"BiS", "Elder Minderel (Hyjal Summit)", {{278321, "Snowdrift Bindings"}}},
      {"Great", "Chillhowl (The Barrow Deeps)", {{278657, "Deepwell Armguards"}}},
      {"Great", "Zone Drop (The Barrow Deeps)", {{279511, "Rootsilk Cuffs"}}},
      {"Situational", "Gharalis the Abyssal (Hyjal Summit)", {{278545, "Dawnbloom Bracers"}}},
      {"Good", "Kirtonos the Herald (Scholomance)", {{13969, "Loomguard Armbraces"}}},
      {"Good", "Vaelorian (Hyjal Summit)", {{278257, "Spiritbound Wristguards"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{278250, "Sporebloom Bracers"}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{278434, "Specterskin Bracers"}}},
      {"Option", "King Gordok (Dire Maul)", {{18525, "Bracers of Prosperity"}}},
      {"Option", "Tier 0.5", {{226977, "Soulforge Bindings"}}},
      {"Option", "Verek (Blackrock Depths)", {{276884, "Verek's Loyal Wraps"}}},
      {"Option", "Warlord's Command / Maxwell's Mission", {{13958, "Wyrmthalak's Shackles"}}},
    }},
    {label = "Hands", note = "Wowhead favors the rare PvP gloves over the epic ones when they complete the two-piece healing bonus.", rows = {
      {"BiS", "Mave Whisperwind (Hyjal Summit)", {{278407, "Gloves of Flourishing Grace"}}},
      {"Great", "Khalith the Dreadspinner (The Barrow Deeps)", {{278938, "Venomclasp Gauntlets"}}},
      {"Great", "Elder Tangleclaw (The Barrow Deeps)", {{278947, "Hands of the Ancestors"}}},
      {"Great", "PvP", {{273363, "Premier Luminous Gauntlets", faction = "Alliance"}}},
      {"Great", "PvP", {{274250, "Premier Champion's Lamellar Gloves", faction = "Horde"}}},
      {"Good", "Corrupted Gloves of the Sentinel (Hyjal Summit)", {{280931, "Justice Gloves", token = {279035, "Corrupted Gloves of the Sentinel"}}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278508, "Last Seer's Handwraps"}}},
      {"Good", "Anara Chillwind (Hyjal Summit)", {{278310, "Gauntlets of Lunar Resolve"}}},
      {"Good", "King Gordok (Dire Maul)", {{18527, "Harmonious Gauntlets"}}},
      {"Good", "Tier 0.5", {{226982, "Soulforge Fists"}}},
      {"Option", "Mother Smolderweb (Blackrock Spire)", {{13244, "Gilded Gauntlets"}}},
      {"Option", "Crystal Fang (Blackrock Spire)", {{13184, "Fallbrush Handgrips"}}},
    }},
    {label = "Waist", rows = {
      {"BiS", "Mave Whisperwind (Hyjal Summit)", {{278392, "Grovemender's Cinch"}}},
      {"Great", "Sylvestris Dusksong (Hyjal Summit)", {{278272, "Belt of Restorative Gales"}}},
      {"Great", "Drop", {{14553, "Sash of Mercy"}}},
      {"Great", "Sylvestris Dusksong (Hyjal Summit)", {{278295, "Girdle of Soothing Winds"}}},
      {"Great", "Pix Xizzix (Stranglethorn Vale): 100", {{272405, "Redeemer's Waistcord"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{278548, "Sash of the Broodmother"}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{279491, "Stagspeaker Sash"}}},
      {"Good", "Tier 0.5", {{226978, "Soulforge Cord"}}},
      {"Option", "Alzzin the Wildshaper (Dire Maul)", {{18327, "Whipvine Cord"}}},
      {"Option", "Immol'thar (Dire Maul)", {{18391, "Eyestalk Cord"}}},
      {"Option", "Zone Drop (Scholomance)", {{18702, "Belt of the Ordained"}}},
    }},
    {label = "Legs", rows = {
      {"BiS", "Darlissa (The Barrow Deeps)", {{278967, "Kilt of Eternal Devotion"}}},
      {"Great", "Corrupted Leggings of the Sentinel (The Barrow Deeps)", {{280933, "Justice Legplates", token = {279038, "Corrupted Leggings of the Sentinel"}}}},
      {"Great", "Martyr's Legplates ( Blacksmithing)", {{250600, "Martyr's Legplates"}}},
      {"Good", "Anara Chillwind (Hyjal Summit)", {{278309, "Starfall Leggings"}}},
      {"Good", "Tendris Warpwood (Dire Maul)", {{18390, "Tanglemoss Leggings"}}},
      {"Good", "Illyanna Ravenoak (Dire Maul)", {{18386, "Padre's Trousers"}}},
      {"Good", "Scholomance", {{18682, "Ghoul Skin Leggings"}}},
      {"Option", "Tier 0.5", {{226980, "Soulforge Leggings"}}},
      {"Option", "Ras Frostwhisper (Scholomance)", {{14522, "Maelstrom Leggings"}}},
      {"Option", "Bandalar, Summit Guardian (Hyjal Summit)", {{278203, "Moonwoven Leggings"}}},
    }},
    {label = "Feet", rows = {
      {"BiS", "Khalith the Dreadspinner (The Barrow Deeps)", {{279496, "Broodweaver's Sabatons"}}},
      {"Great", "Corrupted Boots of the Sentinel from Tracker Stillwind (Hyjal Summit)", {{280932, "Justice Treads", token = {279041, "Corrupted Boots of the Sentinel"}}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{279492, "Boots of Gentle Rain"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{278253, "Fallen Grove Sabatons"}}},
      {"Good", "Anara Chillwind (Hyjal Summit)", {{278306, "Moonstep Slippers"}}},
      {"Option", "Tier 0.5", {{226983, "Soulforge Treads"}}},
      {"Option", "Stonespine (Stratholme)", {{13954, "Verdant Footpads"}}},
      {"Option", "Captain Kromcrush (Dire Maul)", {{18507, "Boots of the Full Moon"}}},
      {"Option", "Spirestone Lord Magus (Blackrock Spire)", {{13282, "Ogreseer Tower Boots"}}},
      {"Option", "Warchief Rend Blackhand (Blackrock Spire)", {{22247, "Faith Healer's Boots"}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Umbrinoth (The Barrow Deeps)", {{278913, "Umbrinoth's Heart"}}},
      {"Great", "Kathris (Hyjal Summit)", {{278453, "Whisperchain Amulet"}}},
      {"Great", "Ramstein the Gorger (Stratholme)", {{18723, "Animated Chain Necklace"}}},
      {"Good", "Drop", {{1443, "Jeweled Amulet of Cainwyn"}}},
      {"Good", "Kirtonos the Herald (Scholomance)", {{13960, "Heart of the Fiend"}}},
      {"Option", "General Drakkisath (Blackrock Spire)", {{13141, "Tooth of Gnarr"}}},
    }},
    {label = "Rings", rows = {
      {"BiS", "The Wild King (Hyjal Summit)", {{280213, "Darkened Apotheosis Signet"}}},
      {"BiS", "Vaelorian (Hyjal Summit)", {{278498, "Astraea's Promise"}}},
      {"Great", "The Watchers (Exalted)", {{275983, "Warden's Signet of Resolve"}}},
      {"Great", "Bandalar, Summit Guardian (Hyjal Summit)", {{278519, "Votive Ring"}}},
      {"Great", "In Dreams (Western Plaguelands)", {{16058, "Fordring's Seal"}}},
      {"Good", "Grand Crusader Dathrohan (Stratholme)", {{22334, "Band of Mending"}}},
      {"Good", "Pix Xizzix (Stranglethorn Vale): 75", {{272407, "Blessed Band of Light"}}},
      {"Option", "Urok Doomhowl (Blackrock Spire)", {{13178, "Rosewine Circle"}}},
      {"Option", "Work Well Done (Mount Hyjal)", {{275740, "Ring of Nature's Cycles"}}},
    }},
    {label = "Trinkets", rows = {
      {"BiS", "Ambassador Flamelash (Blackrock Depths)", {{11832, "Burst of Knowledge"}}},
      {"BiS", "The Light and How To Swing It (Dire Maul)", {{18472, "Royal Seal of Eldre'Thalas"}}},
      {"Great", "Golem Lord Argelmach (Blackrock Depths)", {{11819, "Second Wind"}}},
      {"Good", "Pix Xizzix (Stranglethorn Vale): 125", {{272439, "Serenity Field"}}},
    }},
    {label = "Weapons", note = "Even with Mighty Healing Power on a two-handed weapon, Wowhead favors Felbrand with Evergreen Shield.", rows = {
      {"BiS", "Umbrinoth (The Barrow Deeps)", {{278985, "Felbrand"}}},
      {"Great", "Onyxia (Onyxia's Lair)", {{278551, "Matron's Call"}}},
      {"Good", "Grand Crusader Dathrohan (Stratholme)", {{18717, "Hammer of the Grand Crusader"}}},
      {"Good", "Crimson Hammersmith (Stratholme)", {{276404, "Masterwork Crimson Hammer"}}},
      {"Option", "Kormok (Scholomance)", {{22333, "Hammer of Divine Might"}}},
      {"Option", "Marduk Blackpool (Scholomance)", {{276069, "Gravetoll Gavel"}}},
    }},
    {label = "Offhands", note = "Shields and held items require a one-handed weapon.", rows = {
      {"BiS", "Evergreen Shield ( Blacksmithing)", {{279262, "Evergreen Shield"}}},
      {"Great", "Frostwolf Clan / Stormpike Guard (Exalted)", {{19312, "Lei of the Lifegiver"}}},
      {"Great", "Nythus the Dreambound (Hyjal Summit)", {{278405, "Despair's End"}}},
      {"Great", "Kirtonos the Herald (Scholomance)", {{15805, "Penelope's Rose"}}},
      {"Great", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11928, "Thaurissan's Royal Scepter"}}},
      {"Great", "King Gordok (Dire Maul)", {{18523, "Brightly Glowing Stone"}}},
      {"Good", "Phalanx (Blackrock Depths)", {{276879, "Backroom Bulwark"}}},
      {"Good", "The Dying Ancients (Mount Hyjal)", {{276754, "Sunderbark Vigil"}}},
      {"Good", "Rattlegore (Scholomance)", {{14528, "Rattlecage Buckler"}}},
    }},
    {label = "Relics", rows = {
      {"BiS", "Pix Xizzix (Stranglethorn Vale): 50", {{272436, "Libram of Economy"}}},
      {"Great", "Libram of Infusion ( Enchanting)", {{279248, "Libram of Infusion"}}},
      {"Good", "Libram of Holy Alacrity ( Enchanting)", {{228175, "Libram of Holy Alacrity"}}},
      {"Good", "Scholomance", {{23201, "Libram of Divinity"}}},
    }},
  },
  sets = {
    {name = "Phase 1 BiS", note = "Wowhead's Gear table uses Miststalker Leggings. Its planner and top-ranked leg pick use Kilt of Eternal Devotion instead.", picks = {
      {"Head", "Head", {278247, "Hood of Twisted Renewal"}, "Ancient of Decay (Hyjal Summit)"},
      {"Neck", "Neck", {278913, "Umbrinoth's Heart"}, "Umbrinoth (The Barrow Deeps)"},
      {"Shoulders", "Shoulders", {278263, "Spritewing Mantle"}, "Vaelorian (Hyjal Summit)"},
      {"Back", "Back", {18510, "Hide of the Wild"}, "Hide of the Wild ( Leatherworking): Rugged Leather x30, Living Essence x12, Essence of Water x10, Larval Acid x8, Cured Rugged Hide x3, Rune Thread x8"},
      {"Chest", "Chest", {278422, "Gloomhide Chestguard"}, "Old Gloomlurker (Hyjal Summit)"},
      {"Wrist", "Wrists", {278321, "Snowdrift Bindings"}, "Elder Minderel (Hyjal Summit)"},
      {"Hands", "Hands", {278407, "Gloves of Flourishing Grace"}, "Mave Whisperwind (Hyjal Summit)"},
      {"Waist", "Waist", {278392, "Grovemender's Cinch"}, "Mave Whisperwind (Hyjal Summit)"},
      {"Legs", "Legs", {278414, "Miststalker Leggings"}, "Old Gloomlurker (Hyjal Summit)"},
      {"Feet", "Feet", {279496, "Broodweaver's Sabatons"}, "Khalith the Dreadspinner (The Barrow Deeps)"},
      {"Ring 1", "Rings", {280213, "Darkened Apotheosis Signet"}, "Zone Drop (Hyjal Summit)"},
      {"Ring 2", "Rings", {278498, "Astraea's Promise"}, "Vaelorian (Hyjal Summit)"},
      {"Trinket 1", "Trinkets", {11832, "Burst of Knowledge"}, "Ambassador Flamelash (Blackrock Depths)"},
      {"Trinket 2", "Trinkets", {18472, "Royal Seal of Eldre'Thalas"}, "The Light and How To Swing It (Dire Maul)"},
      {"Main Hand", "Weapons", {278985, "Felbrand"}, "Umbrinoth (The Barrow Deeps)"},
      {"Off Hand", "Offhands", {279262, "Evergreen Shield"}, "Evergreen Shield ( Blacksmithing): Malleable Essence of Nature x2, Legionite Bar, Heavy Thorium Bar x10"},
      {"Ranged", "Relics", {272436, "Libram of Economy"}, "Pix Xizzix (Stranglethorn Vale): 50"},
    }},
  },
}
