local _, addonTable = ...
local pack = addonTable.BiSGuides["paladin-protection"]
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

-- Route evidence: see BiSGuideImport.md.
local function RaidDrop(raid, boss, ...)
  Route("Raid drop · " .. raid, boss .. ".", "Defeat " .. Key(boss) .. " in " .. Key(raid) .. " and loot the encounter.", ...)
end
RaidDrop("Barrow Deeps", "Amethrax", 278658, 278921)
RaidDrop("Barrow Deeps", "Chillhowl", 18204, 278555, 278657, 279493)
RaidDrop("Barrow Deeps", "Del'lynar Songwood", 278665, 278945)
RaidDrop("Barrow Deeps", "Elder Tangleclaw", 278961, 278962)
RaidDrop("Barrow Deeps", "Khalith the Dreadspinner", 278938, 278939, 279496)
RaidDrop("Barrow Deeps", "Ravus and Darlissa", 278968, 279498)
RaidDrop("Barrow Deeps", "Sonya Darkhallow", 278979, 278980, 278981, 279503)
RaidDrop("Barrow Deeps", "Umbrinoth", 278613, 278685, 278915, 278917, 278926, 278974, 278989, 278990, 280573)
RaidDrop("Barrow Deeps", "Well of Sorrow", 278927)
RaidDrop("Hyjal Summit", "Anara Chillwind", 278221, 278303, 278304, 278311, 278500)
RaidDrop("Hyjal Summit", "Ancient of Decay", 278216, 278240, 278270, 279486)
RaidDrop("Hyjal Summit", "Bandalar, Summit Guardian", 278207, 278208)
RaidDrop("Hyjal Summit", "Council of Thorns (Mave Whisperwind)", 278411, 278446, 278459, 278506, 279490)
RaidDrop("Hyjal Summit", "Elder Minderel", 278315, 278322, 278323)
RaidDrop("Hyjal Summit", "Gharalis the Abyssal", 278432, 278439)
RaidDrop("Hyjal Summit", "Kathris the Haunted", 278445)
RaidDrop("Hyjal Summit", "Nythus the Dreambound", 278475, 278507)
RaidDrop("Hyjal Summit", "Old Gloomlurker", 278227, 278418, 278424, 278426)
RaidDrop("Hyjal Summit", "Sylvestris Dusksong", 278277, 278278, 278297, 278298, 278537, 278546)
RaidDrop("Hyjal Summit", "Tracker Stillwind", 278224, 278393, 278412)
RaidDrop("Hyjal Summit", "Vaelorian (Time-Lost Battalion)", 278258, 278267, 278526, 278539)
RaidDrop("Hyjal Summit", "Valdrus Blackthorne (The Wild King)", 278486, 278495, 280207, 280211, 280212)
RaidDrop("Onyxia's Lair", "Onyxia", 17068, 17075, 17078, 278549, 278550)
Route("Raid trash · Barrow Deeps", "Barrow Bastion: clear non-boss enemies.",
  "WoWTBC lists trash in " .. Key("Barrow Deeps") .. ". Clear non-boss enemies with your raid; no specific mob is confirmed.", 278992)
Route("Raid chest · Hyjal Summit", "Band of the Bound Wyrm: Dreambound Cache after Nythus.",
  "Defeat " .. Key("Nythus the Dreambound in Hyjal Summit") .. " and loot the " .. Item("Dreambound Cache") .. ".", 278395)
Route("Raid quest · Onyxia's Lair", "Head of Onyxia: choose one reward at your capital's gate.",
  "Loot the " .. Item("Head of Onyxia") .. " and start its quest. Alliance: visit Bolvar in Stormwind Keep, then Major Mattingly for "
  .. Quest("Celebrating Good Times") .. ". Horde: visit Thrall in Orgrimmar, then Overlord Runthak for " .. Quest("For All To See")
  .. ". The pendant and talisman are competing rewards.", 18404, 18406)
Route("Raid quest · Dire Maul and Onyxia's Lair", "Quel'Serrar: heat the blade in Onyxia's breath before killing her.",
  "Take " .. Item("Nostro's Compendium of Dragon Slaying") .. " from Dire Maul or the Auction House to " .. Key("Lorekeeper Lydros in the Dire Maul Athenaeum")
  .. ". Follow " .. Quest("The Forging of Quel'Serrar") .. ". Plant the blade in Onyxia's Flame Breath. Pick up the heated blade, kill Onyxia and use it on her corpse within 20 minutes. Return the treated blade to Lydros.", 18348)
Route("PvP vendor · Stormwind (Alliance)", "Premier Grand Marshal's Aegis: Rank 14.",
  "At " .. Key("Rank 14") .. ", check the weapon vendor in " .. Key("Champions' Hall, Stormwind") .. " for the Aegis. It is not a reputation shield.", 272838)

local function Signet(standing, ...)
  Route("Reputation · The Watchers", standing .. " with The Watchers; visit Nelanna Keeneye in Winterspring.",
    "Earn reputation in Barrow Deeps. At level 60 and Friendly, bring " .. Item("8 Enchanted Thorium Bars") .. " to "
    .. Key("Nelanna Keeneye outside the Winterspring entrance") .. " for " .. Quest("A Ring of Gems")
    .. ". Choose the matching signet. Keep it for upgrades at Honored, Revered and Exalted. Only one Watchers ring can be equipped.", ...)
end
Signet("Friendly", 275971)
Signet("Honored", 275975)
Signet("Revered", 275980)
Signet("Exalted", 275981, 275982, 275984)

local function Justice(token, source, quest, objective, ...)
  Route("Tier 1 raid token", source .. "; redeem with Loren Ravenlock in Mount Hyjal.",
    "Loot " .. Item("Corrupted " .. token .. " of the Sentinel") .. " from " .. Key(source) .. ". Take it to "
    .. Key("Loren Ravenlock in Mount Hyjal (68.6, 47.8)") .. " for " .. Quest(quest) .. ". " .. objective
    .. " Return to Loren and choose the matching Justice piece, not the lower-level crafted version.", ...)
end
Justice("Helm", "Onyxia in Onyxia's Lair", "The Eyes of the Spire",
  "Collect both eyes from Rend Blackhand and General Drakkisath in Upper Blackrock Spire.", 280930, 280937)
Justice("Pauldrons", "Kathris the Haunted in Hyjal Summit", "The Weight of the World",
  "Run both wings of Stratholme for the Grand Crusader's mantle and Rivendare's shattered pauldron.", 280929, 280942)
Justice("Chestguard", "Valdrus Blackthorne (The Wild King) in Hyjal Summit", "Heart of Flesh, Heart of Stone",
  "Collect the hearts of Direhorn Matriarch and Nanaya in Shaper's Terrace.", 280928, 280934, 280941)
Justice("Gloves", "Ravus and Darlissa in Barrow Deeps", "Blood Pact", "Complete the quest in Dire Maul West.", 280925, 280938)
Justice("Leggings", "Sonya Darkhallow in Barrow Deeps", "A Kingly Tribute", "Run Dire Maul North for the tribute objective.", 280927, 280940)
Justice("Boots", "Tracker Stillwind in Hyjal Summit", "The Path of Frost", "Complete the quest in Scholomance.", 280926, 280939)
Route("Blacksmithing · Artisan's Tier", "Crafted Justice armor: buy or commission the bind-on-equip version.",
  "Find a " .. Key("Blacksmithing 300") .. " crafter with the matching Justice plans or check the Auction House. These crafts use "
  .. Item("Malleable Essence of Nature") .. ". Equip only one Artisan's Tier piece. The raid token rewards have different item IDs.",
  273909, 273910, 273916, 273917, 273919)
Route("Blacksmithing · Raid materials", "Buy the finished item or commission a smith with the plans.",
  "Look for a smith with the exact recipe. Both the shield and the boots require " .. Item("2 Malleable Essence of Nature and 1 Legionite Bar")
  .. ", plus 10 Heavy Thorium Bars for the shield or 12 for the boots. Both bind on equip.", 279262, 279263)
Route("Blacksmithing · Weapon", "Persuader: buy the mace or find a smith with the plans.",
  "Check the Auction House or commission a smith who knows " .. Item("Plans: Persuader") .. ". The recipe needs two "
  .. Item("Skins of Shadow") .. ", which the crafter must supply.", 22384)

pack.phase1 = {
  raidTier = "T1",
  guide = preRaid.guide, author = preRaid.author, patch = preRaid.patch, updated = "2026-12-30",
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "Head", note = "Justice Greathelm helps complete the defensive four-piece bonus. Helm of the Empty Vessel favors offense.", rows = {
      {"BiS", "Onyxia", {{280937, "Justice Greathelm"}}},
      {"BiS Non-Set", "Gharalis the Abyssal - Hyjal Summit", {{278432, "Helm of the Empty Vessel"}}},
      {"Great", "Elder Minderel - Hyjal Summit", {{278315, "Helm of the Unbreakable"}}},
      {"Great", "Mave Whisperwind - Hyjal Summit", {{279490, "Vanguard Greathelm"}}},
      {"Great", "Rank 12 PVP", {{272783, "Premier Field Marshal's Chevalier Faceguard", faction = "Alliance"}}},
      {"Great", "Blacksmithing", {{250599, "Stalwart Helm"}}},
      {"Great", "Onyxia", {{280930, "Justice Crown"}}},
      {"Good", "Blacksmithing", {{250597, "Enriched Thorium Helm"}}},
      {"Good", "Tier 0.5 Questline", {{226989, "Soulforge Faceguard"}}},
      {"Good", "9000 Honor Points & 15x Alterac Valley Mark of Honor", {{272743, "Premier Chevalier Headguard", faction = "Alliance"}}},
      {"Option", "Marduk Blackpool (Scholomance)", {{276071, "The Black Helm"}}},
      {"Option", "Gyth (UBRS)", {{12952, "Gyth's Skull"}}},
      {"Option", "Balnazzar (Strat Live)", {{18718, "Grand Crusader's Helm"}}},
    }},
    {label = "Shoulders", rows = {
      {"BiS Balanced", "Sylvestris Dusksong - Mount Hyjal", {{278297, "Thundercrest Pauldrons"}}},
      {"BiS SoC", "Umbrinoth - The Barrow Deeps", {{278613, "Pit Lord Pauldrons"}}},
      {"BiS Defensive", "Kathris - Mount Hyjal", {{280942, "Justice Pauldrons"}}},
      {"BiS Offensive", "Vaelorian - Mount Hyjal", {{278526, "Pauldrons of Zin-Azshari"}}},
      {"Great", "World Drop", {{14552, "Stockade Pauldrons"}}},
      {"Great", "Rank 13 PVP", {{272785, "Premier Marshal's Chevalier Pauldrons", faction = "Alliance"}}},
      {"Great", "Tier 0.5 Questline", {{226969, "Soulforge Spaulders"}}},
      {"Great", "Tier 0.5 Questline", {{226987, "Soulforge Pauldrons"}}},
      {"Good", "Darlissa - The Barrow Deeps", {{278968, "Mantle of Desire"}}},
      {"Good", "Blacksmithing", {{250578, "Warder's Pauldrons"}}},
      {"Option", "Warchief Rend Blackhand (UBRS)", {{16733, "Spaulders of Valor"}}},
      {"Option", "Immol'thar (Dire Maul West)", {{18384, "Bile-etched Spaulders"}}},
      {"Option", "Princess Moira Bronzebeard (BRD)", {{12557, "Ebonsteel Spaulders"}}},
    }},
    {label = "Back", rows = {
      {"BiS Offensive", "Vaelorian - Hyjal Summit", {{278539, "Astral Veil"}}},
      {"BiS Defensive", "Mave Whisperwind - Hyjal Summit", {{278446, "Cloak of the Verdant Conclave"}}},
      {"BiS SoC", "Tracker Stillwind - Hyjal Summit", {{278412, "Cloak of the Unerring"}}},
      {"Great", "Onyxia", {{17078, "Sapphiron Drape"}}},
      {"Great", "Ancient of Decay - Hyjal Summit", {{278270, "Decayer's Drape"}}},
      {"Great", "Chillhowl - The Barrow Deeps", {{18204, "Eskhandar's Pelt"}}},
      {"Great", "Onyxia", {{278550, "Regent's Veil"}}},
      {"Good", "The Barrow Deeps", {{278917, "Drape of the Black March"}}},
      {"Good", "75 Tarnished Undermine Real", {{272411, "Arcanoweave Cloak"}}},
      {"Good", "Mizzle the Crafty (Dire Maul Tribute)", {{18495, "Redoubt Cloak"}}},
      {"Great", "Leatherworking", {{18511, "Shifting Cloak"}}},
      {"Option", "75 Tarnished Undermine Real", {{272415, "Stalwart Cloak"}}},
      {"Option", "Direhorn Matriarch (Shaper's Terrace)", {{280045, "Regal Direhorn Drape"}}},
    }},
    {label = "Chest", rows = {
      {"BiS Defensive", "Valdrus Blackthorne - Hyjal Summit", {{280941, "Justice Chestguard"}}},
      {"BiS Offensive", "Valdrus Blackthorne - Hyjal Summit", {{280928, "Justice Breastplate"}}},
      {"Great", "Anara Chillwind - Hyjal Summit", {{278500, "Convergence Plate"}}},
      {"Great", "Tier 0.5 Questline", {{226992, "Soulforge Chestguards"}}},
      {"Great", "Bandalar, Summit Guardian - Hyjal Summit", {{278207, "Ironoak Breastplate"}}},
      {"Great", "Sonya Darkhallow - The Barrow Deeps", {{278979, "Warden's Resolve"}}},
      {"Good", "Breastplate of the Chromatic Flight", {{12895, "Breastplate of the Chromatic Flight"}}},
      {"Good", "Blacksmithing", {{250595, "Enriched Thorium Breastplate"}}},
      {"Good", "Tier 0.5 Questline", {{22089, "Soulforge Breastplate"}}},
      {"Good", "Multiple Scholomance Bosses", {{14624, "Deathbone Chestplate"}}},
      {"Option", "Alzzin the Wildshaper (Dire Maul East)", {{18312, "Energized Chestplate"}}},
    }},
    {label = "Wrists", rows = {
      {"BiS", "Nythus the Dreambound - Hyjal Summit", {{278507, "Dream Prison Shackles"}}},
      {"Offensive BiS", "Umbrinoth - The Barrow Deeps", {{278685, "Armplates of Dominion"}}},
      {"Great", "Valdrus Blackthorne - Hyjal Summit", {{280211, "Bracers of Borrowed Power"}}},
      {"Great", "Tier 0.5 Questline", {{226985, "Soulforge Wristguards"}}},
      {"Good", "Kathris - Hyjal Summit", {{278445, "Vambraces of Bound Spirit"}}},
      {"Good", "Blacksmithing", {{250583, "Warder's Wristguards"}}},
      {"Option", "Alcaz Prison", {{287023, "Iron-Wrought Cuffs"}}},
    }},
    {label = "Hands", rows = {
      {"BiS Defensive", "Old Gloomlurker - Hyjal Summit", {{278418, "Suffocating Gauntlets"}}},
      {"BiS Offensive", "Sylvestris Dusksong - Hyjal Summit", {{278277, "Huntmaster's Gauntlets"}}},
      {"BiS Defensive Set", "Ravus - The Barrow Deeps", {{280938, "Justice Handguards"}}},
      {"BiS Offensive Set", "Ravus - The Barrow Deeps", {{280925, "Justice Gauntlets"}}},
      {"Great", "The Barrow Deeps", {{279503, "Talons of the Iron Raven"}}},
      {"Great", "Tier 0.5 Questline", {{226990, "Soulforge Handguards"}}},
      {"Good", "Blacksmithing", {{250553, "Warder's Gloves"}}},
      {"Good", "Tier 0.5 Questline", {{226975, "Soulforge Gauntlets"}}},
      {"Good", "Multiple Scholomance Bosses", {{14622, "Deathbone Gauntlets"}}},
      {"Option", "Illyanna Ravenoak (Dire Maul West)", {{18383, "Force Imbued Gauntlets"}}},
      {"Option", "Blacksmithing", {{12639, "Stronghold Gauntlets"}}},
    }},
    {label = "Waist", rows = {
      {"BIS", "Ancient of Decay - Hyjal Summit", {{278240, "Rootbound Girdle"}}},
      {"Offensive BIS", "Old Gloomlurker - Hyjal Summit", {{278424, "Girdle of the Drowned"}}},
      {"Great", "Tracker Stillwind - Hyjal Summit", {{278393, "Primeval Beast Girdle"}}},
      {"Great SoC", "Shattering Star Girdle - Hyjal Summit", {{278303, "Shattering Star Girdle"}}},
      {"Great", "Umbrinoth - The Barrow Deeps", {{278926, "Fallen World Girdle"}}},
      {"Good", "Blacksmithing", {{250573, "Warder's Waistguard"}}},
      {"Good", "100 Tarnished Undermine Real", {{272404, "Vindicator's Belt"}}},
      {"Option", "Tier 0.5 Questline", {{226971, "Soulforge Belt"}}},
      {"Option", "Multiple Scholomance Bosses", {{14620, "Deathbone Girdle"}}},
      {"Option", "Tier 0.5 Questline", {{226986, "Soulforge Waistguard"}}},
    }},
    {label = "Legs", rows = {
      {"BiS Offensive", "Exalted with Silverwing Sentinels", {{22753, "Sentinel's Lamellar Legguards", faction = "Alliance"}}},
      {"BiS Defensive", "Vaelorian - Hyjal Summit", {{278267, "Legguards of the Last Stand"}}},
      {"BiS Set", "The Barrow Deeps", {{280940, "Justice Legguards"}}},
      {"BIS SoC", "Valdrus Blackthorne - Hyjal Summit", {{278486, "Mortal King Legguards"}}},
      {"Great", "Rank 12 PVP", {{272784, "Premier Marshal's Chevalier Legplates", faction = "Alliance"}}},
      {"Great", "Tier 0.5 Questline", {{226988, "Soulforge Legguards"}}},
      {"Good", "Mave Whisperwind - Hyjal Summit", {{278411, "Legplates of Predatory Instinct"}}},
      {"Good", "Blacksmithing", {{250598, "Champion's Legplates"}}},
      {"Good", "Sothos and Jarien's Heirlooms (Strat Live)", {{22328, "Legplates of Vigilance"}}},
      {"Good", "Multiple Scholomance Bosses", {{14623, "Deathbone Legguards"}}},
      {"Alternative", "Blacksmithing", {{250596, "Enriched Thorium Leggings"}}},
      {"Alternative", "Azurous (Winterspring Rare)", {{284261, "Magically Fortified Legguards"}}},
      {"Alternative", "Doom'rel (BRD)", {{11927, "Legplates of the Eternal Guardian"}}},
    }},
    {label = "Feet", rows = {
      {"BiS", "The Barrow Deeps", {{278974, "Dreadbound Sabatons"}}},
      {"BiS Set", "Tracker Stillwind - Hyjal Summit", {{280939, "Justice Sabatons"}}},
      {"Offensive BiS", "Council of Thorns - Hyjal Summit", {{278459, "Direclaw Greaves"}}},
      {"Great", "Rank 9 PVP", {{272781, "Premier Knight-Champion's Chevalier Boots", faction = "Alliance"}}},
      {"Great", "Tracker Stillwind - Hyjal Summit", {{280926, "Justice Greaves"}}},
      {"Great", "Blacksmithing", {{279263, "Depleted Thorium Sabatons"}}},
      {"Good", "Gharalis the Abyssal", {{278439, "Monolith Sabatons"}}},
      {"Good", "Tier 0.5 Questline", {{226991, "Soulforge Sabatons"}}},
      {"Good", "Tier 0.5 Questline", {{226974, "Soulforge Warboots"}}},
      {"Option", "Blacksmithing", {{250563, "Warder's Sabatons"}}},
      {"Option", "Multiple Scholomance Bosses", {{14621, "Deathbone Sabatons"}}},
      {"Option", "Grizzle (BRD)", {{22270, "Entrenching Boots"}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Darlissa - The Barrow Deeps", {{279498, "Locket of Forbidden Love"}}},
      {"BiS", "Nythus the Dreambound - Hyjal Summit", {{278475, "Gorget of Remorse"}}},
      {"Great", "Elder Minderel - Hyjal Summit", {{278323, "Great Bear's Mark"}}},
      {"Great", "Sylvestris Dusksong - Hyjal Summit", {{278546, "Shockseed Amulet"}}},
      {"Great", "Celebrating Good Times / For All To See", {{18404, "Onyxia Tooth Pendant"}}},
      {"Good", "Work Well Done", {{275736, "Horn of Ve'han"}}},
      {"Good", "1200 Tickets - Orb of the Darkmoon", {{19426, "Orb of the Darkmoon"}}},
      {"Good", "Cannon Master Willey (Strat Live)", {{22403, "Nacreous Shell Necklace"}}},
      {"Good", "Falrin's Vendetta", {{22149, "Beads of Ogre Mojo"}}},
      {"Option", "World BOE", {{13091, "Medallion of Grand Marshal Morris"}}},
      {"Option", "Hidden Treasures", {{15856, "Archlight Talisman"}}},
      {"Option", "War Master Voone (LBRS)", {{13177, "Talisman of Evasion"}}},
    }},
    {label = "Rings", note = "Only one Watchers ring can be equipped. Look for the Defender roll on Drakeclaw Band.", rows = {
      {"BIS Defensive", "Exalted with The Watchers", {{275984, "Warden's Signet of Vigilance"}}},
      {"BIS Offensive", "Amethrax - The Barrow Deeps", {{278921, "Ring of Violet Diamonds"}}},
      {"BIS Hit", "Old Gloomlurker - Hyjal Summit", {{278426, "Gloomrunner's Ring"}}},
      {"Great", "Exalted with The Watchers", {{275982, "Warden's Signet of Brilliance"}}},
      {"Great", "Well of Sorrow - The Barrow Deeps", {{278927, "Purified Loop"}}},
      {"Great", "Sonya Darkhallow - The Barrow Deeps", {{278981, "Signet of Darkhallow"}}},
      {"Great (BIS Demon)", "Nythus the Dreambound - Hyjal Summit", {{278395, "Band of the Bound Wyrm"}}},
      {"Great", "Exalted with Stormpike Guard", {{19325, "Don Julio's Band"}}},
      {"Great", "Anara Chillwind - Hyjal Summit", {{278311, "Ring of Last Light"}}},
      {"Good", "75x Tarnished Undermine Real", {{272409, "Ring of Awareness"}}},
      {"Good", "Weaver (Sunken Temple)", {{10795, "Drakeclaw Band of the Defender", suffix = " of the Defender"}}},
      {"Good", "Lord Valthalak (UBRS)", {{22339, "Rune Band of Wizardry"}}},
      {"Option", "Darkmaster Gandling (Scholomance)", {{22433, "Don Mauricio's Band of Domination"}}},
      {"Option", "Golem Lord Argelmach (BRD)", {{11669, "Naglering"}}},
      {"Option", "Aurius' Reckoning", {{17045, "Blood of the Martyr"}}},
      {"Option", "75x Tarnished Undermine Real", {{272408, "Cutthroat's Signet"}}},
    }},
    {label = "Trinkets", note = "Offensive choices come first, then defensive choices. Only one Undermine vendor trinket can be equipped.", rows = {
      {"Pre-Expertise Soft Cap BIS", "125x Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
      {"BIS", "Overlord Wyrmthalak (LBRS)", {{22321, "Heart of Wyrmthalak"}}},
      {"Seal of Command BIS", "Darkmoon Elementals Deck", {{19289, "Darkmoon Card: Maelstrom"}}},
      {"Post-Expertise Soft Cap BIS", "125x Tarnished Undermine Real", {{272438, "Weakness Analyzer"}}},
      {"Shockprot BIS", "Forging the Mightstone (Alliance Only)", {{20512, "Sanctified Orb", faction = "Alliance"}}},
      {"Great", "Jed Runewatcher (UBRS)", {{12930, "Briarwood Reed"}}},
      {"Good", "General Drakkisath (UBRS)", {{22268, "Draconic Infused Emblem"}}},
      {"Defensive Great", "Bandalar, Summit Guardian - Hyjal Summit", {{278208, "Seed of Eternity"}}},
      {"Defensive Great", "For All To See / Celebrating Good Times", {{18406, "Onyxia Blood Talisman"}}},
      {"Defensive Great", "World BOE", {{14557, "The Lion Horn of Stormwind"}}},
      {"Defensive Great", "125x Tarnished Undermine Real", {{272440, "Defender's Grip Stabilizer"}}},
      {"Defensive Good", "General Angerforge (BRD)", {{11810, "Force of Will"}}},
      {"Defensive Good", "Friendly with The League of Arathor", {{20071, "Talisman of Arathor", faction = "Alliance"}}},
      {"Defensive Great", "Khalith the Dreadspinner", {{278939, "The Hanging Thread"}}},
    }},
    {label = "1H Weapons", rows = {
      {"BiS Standard", "Valdrus Blackthorne - Hyjal Summit", {{280207, "Amalgamation Splitter"}}},
      {"BiS SoC", "Onyxia", {{17068, "Deathbringer"}}},
      {"BiS Shockprot", "Blacksmithing", {{22383, "Sageblade"}}},
      {"Great Standard", "Del'lynar Songwood - The Barrow Deeps", {{278665, "Riftbite"}}},
      {"Great Standard & SoC", "Tracker Stillwind - Hyjal Summit", {{278224, "Yjn'raathma, Sword of the Still Wind"}}},
      {"Great SoC", "Chillhowl - The Barrow Deeps", {{278555, "Deepscar Knucklebreaker"}}},
      {"Great SoC", "Blacksmithing", {{22384, "Persuader"}}},
      {"Great SoC", "Old Gloomlurker - Hyjal Summit", {{278227, "Dreadmire Hatchet"}}},
      {"Great Standard & Shockprot", "Anara Chillwind - Hyjal Summit", {{278221, "Eventide Blade"}}},
      {"Great SoC", "Onyxia", {{17075, "Vis'kag the Bloodletter"}}},
      {"Good", "World BOE", {{2243, "Hand of Edward the Odd"}}},
      {"Good", "World BOE", {{871, "Flurry Axe"}}},
      {"Good", "The Forging of Quel'Serrar", {{18348, "Quel'Serrar"}}},
      {"Option", "Kormok (Scholomance)", {{22332, "Blade of Necromancy"}}},
      {"Option", "Ras Frostwhisper (Scholomance)", {{13952, "Iceblade Hacker"}}},
      {"Option", "Goraluk Anvilcrack (UBRS)", {{18048, "Mastersmith's Hammer"}}},
      {"Option", "A Thane's Gratitude (Paladin Questline)", {{227935, "Hammer of the Fallen Thane"}}},
      {"Option", "Head Scratcher (Horde only)", {{281586, "Elderwild Construction Hammer", faction = "Horde"}}},
    }},
    {label = "Offhands", rows = {
      {"BiS", "Ancient of Decay - Hyjal Summit", {{278216, "Bulwark of Lost Seasons"}}},
      {"BiS", "Amethrax - The Barrow Deeps", {{278658, "Crystalline Rampart"}}},
      {"BiS", "Rank 14 PVP", {{272838, "Premier Grand Marshal's Aegis", faction = "Alliance"}}},
      {"BiS", "Blacksmithing", {{279262, "Evergreen Shield"}}},
      {"BiS", "Trash - The Barrow Deeps", {{278992, "Barrow Bastion"}}},
      {"BiS", "Exalted with Stormpike Guard", {{19321, "The Immovable Object"}}},
      {"Offensive BiS", "World BOE", {{1169, "Blackskull Shield"}}},
      {"Great", "General Drakkisath (UBRS)", {{12602, "Draconian Deflector"}}},
      {"Great", "Lord Valthalak (UBRS)", {{22336, "Draconian Aegis of the Legion"}}},
      {"Great", "World BOE", {{1168, "Skullflame Shield"}}},
      {"Good", "Ras Frostwhisper (Scholomance)", {{18696, "Intricately Runed Shield"}}},
      {"Good", "Withermaw (Blackmaw Hold)", {{280063, "Bloodfur Bulwark"}}},
    }},
    {label = "Relics", rows = {
      {"BiS", "World BOE", {{23203, "Libram of Fervor"}}},
      {"BiS vs Beast", "Sylvestris Dusksong - Hyjal Summit", {{278278, "Libram of the Wild Sky"}}},
      {"Great", "50 Tarnished Undermine Real", {{272435, "Libram of Law"}}},
      {"Good", "Enchanting", {{279247, "Steadfast Libram"}}},
      {"BIS vs Undead", "Enchanting", {{249397, "Tenets of the Silver Hand"}}},
    }},
  },
  sets = {
    {name = "Defensive/Balanced", note = "Aim for 440 Defense, Hit cap and the Expertise soft cap. Swap the flexible trinket for the encounter.", picks = {
      {"Head", "Head", {280937, "Justice Greathelm"}},
      {"Neck", "Neck", {278475, "Gorget of Remorse"}},
      {"Shoulders", "Shoulders", {278297, "Thundercrest Pauldrons"}},
      {"Chest", "Chest", {280941, "Justice Chestguard"}},
      {"Waist", "Waist", {278240, "Rootbound Girdle"}},
      {"Legs", "Legs", {280940, "Justice Legguards"}},
      {"Feet", "Feet", {280939, "Justice Sabatons"}},
      {"Wrists", "Wrists", {278507, "Dream Prison Shackles"}},
      {"Hands", "Hands", {278418, "Suffocating Gauntlets"}},
      {"Ring 1", "Rings", {275984, "Warden's Signet of Vigilance"}},
      {"Ring 2", "Rings", {278426, "Gloomrunner's Ring"}},
      {"Trinket 1", "Trinkets", {272438, "Weakness Analyzer"}},
      {"Trinket 2", "Trinkets", {278208, "Seed of Eternity"}},
      {"Back", "Back", {278446, "Cloak of the Verdant Conclave"}},
      {"Main Hand", "1H Weapons", {280207, "Amalgamation Splitter"}},
      {"Off Hand", "Offhands", {278216, "Bulwark of Lost Seasons"}},
      {"Relics", "Relics", {23203, "Libram of Fervor"}},
    }},
    {name = "Standard Offensive", note = "Trade some Defense for damage and threat once you can survive the raid comfortably.", picks = {
      {"Head", "Head", {278432, "Helm of the Empty Vessel"}},
      {"Neck", "Neck", {279498, "Locket of Forbidden Love"}},
      {"Shoulders", "Shoulders", {278526, "Pauldrons of Zin-Azshari"}},
      {"Chest", "Chest", {280928, "Justice Breastplate"}},
      {"Waist", "Waist", {278424, "Girdle of the Drowned"}},
      {"Legs", "Legs", {278486, "Mortal King Legguards"}},
      {"Feet", "Feet", {278974, "Dreadbound Sabatons"}},
      {"Wrists", "Wrists", {278507, "Dream Prison Shackles"}},
      {"Hands", "Hands", {280925, "Justice Gauntlets"}},
      {"Ring 1", "Rings", {278981, "Signet of Darkhallow"}},
      {"Ring 2", "Rings", {278921, "Ring of Violet Diamonds"}},
      {"Trinket 1", "Trinkets", {22321, "Heart of Wyrmthalak"}},
      {"Trinket 2", "Trinkets", {272438, "Weakness Analyzer"}},
      {"Back", "Back", {278539, "Astral Veil"}},
      {"Main Hand", "1H Weapons", {280207, "Amalgamation Splitter"}},
      {"Off Hand", "Offhands", {278216, "Bulwark of Lost Seasons"}},
      {"Relics", "Relics", {272435, "Libram of Law"}},
    }},
    {name = "SoC Offensive", note = "Use Seal of Command with a 9/31/11 build. This threat set shares gear with Retribution.", picks = {
      {"Head", "Head", {278432, "Helm of the Empty Vessel"}},
      {"Neck", "Neck", {278475, "Gorget of Remorse"}},
      {"Shoulders", "Shoulders", {278613, "Pit Lord Pauldrons"}},
      {"Chest", "Chest", {280928, "Justice Breastplate"}},
      {"Waist", "Waist", {278424, "Girdle of the Drowned"}},
      {"Legs", "Legs", {278486, "Mortal King Legguards"}},
      {"Feet", "Feet", {278459, "Direclaw Greaves"}},
      {"Wrists", "Wrists", {278685, "Armplates of Dominion"}},
      {"Hands", "Hands", {280925, "Justice Gauntlets"}},
      {"Ring 1", "Rings", {280212, "Band of Fallen Ambition"}},
      {"Ring 2", "Rings", {278921, "Ring of Violet Diamonds"}},
      {"Trinket 1", "Trinkets", {22321, "Heart of Wyrmthalak"}},
      {"Trinket 2", "Trinkets", {19289, "Darkmoon Card: Maelstrom"}},
      {"Back", "Back", {278412, "Cloak of the Unerring"}},
      {"Main Hand", "1H Weapons", {17068, "Deathbringer"}},
      {"Off Hand", "Offhands", {278216, "Bulwark of Lost Seasons"}},
      {"Relics", "Relics", {272435, "Libram of Law"}},
    }},
    {name = "Shockprot Offensive", note = "Invest 23 points in Holy for Holy Shock and Consecrated Ground. Favor spell power.", picks = {
      {"Head", "Head", {278432, "Helm of the Empty Vessel"}},
      {"Neck", "Neck", {279498, "Locket of Forbidden Love"}},
      {"Shoulders", "Shoulders", {278526, "Pauldrons of Zin-Azshari"}},
      {"Chest", "Chest", {278500, "Convergence Plate"}},
      {"Waist", "Waist", {278424, "Girdle of the Drowned"}},
      {"Legs", "Legs", {22753, "Sentinel's Lamellar Legguards", faction = "Alliance"}},
      {"Feet", "Feet", {278974, "Dreadbound Sabatons"}},
      {"Wrists", "Wrists", {278507, "Dream Prison Shackles"}},
      {"Hands", "Hands", {278277, "Huntmaster's Gauntlets"}},
      {"Ring 1", "Rings", {275982, "Warden's Signet of Brilliance"}},
      {"Ring 2", "Rings", {278921, "Ring of Violet Diamonds"}},
      {"Trinket 1", "Trinkets", {20512, "Sanctified Orb", faction = "Alliance"}},
      {"Trinket 2", "Trinkets", {272438, "Weakness Analyzer"}},
      {"Back", "Back", {278539, "Astral Veil"}},
      {"Main Hand", "1H Weapons", {22383, "Sageblade"}},
      {"Off Hand", "Offhands", {278216, "Bulwark of Lost Seasons"}},
      {"Relics", "Relics", {272435, "Libram of Law"}},
    }},
  },
}
