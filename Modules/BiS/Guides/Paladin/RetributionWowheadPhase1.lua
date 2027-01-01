local _, addonTable = ...
local pack = addonTable.BiSGuides["paladin-retribution"]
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

-- Keep the guide's original source cells separate from the loot records in BiSGuideImport.md.
local function RaidDrop(raid, boss, ...)
  Route("Raid drop · " .. raid, boss .. ".", "Defeat " .. Key(boss) .. " in " .. Key(raid) .. " and loot the encounter.", ...)
end
RaidDrop("Hyjal Summit", "Bandalar, Summit Guardian", 278204, 278211, 278496, 278509)
RaidDrop("Hyjal Summit", "Ancient of Decay", 278217, 278236, 278239, 278270, 278271, 279485, 279486)
RaidDrop("Hyjal Summit", "Time-Lost Battalion", 278268, 278526, 278539)
RaidDrop("Hyjal Summit", "Sylvestris Dusksong", 278274, 278277, 278280, 278297, 278298, 278499, 278537, 278547)
RaidDrop("Hyjal Summit", "Anara Chillwind", 278301, 278302, 278304, 278308, 278311, 278500)
RaidDrop("Hyjal Summit", "Elder Minderel", 278314, 278319, 278320, 278322, 278501, 278542)
RaidDrop("Hyjal Summit", "Tracker Stillwind", 278389, 278412)
RaidDrop("Hyjal Summit", "Nythus the Dreambound", 278395, 278444, 278452, 278464, 278475, 278507)
RaidDrop("Hyjal Summit", "Council of Thorns", 278409, 278411, 278446, 278457, 278458, 278459, 278506)
RaidDrop("Hyjal Summit", "Old Gloomlurker", 278414, 278424, 278426, 278510)
RaidDrop("Hyjal Summit", "Valdrus Blackthorne (The Wild King)", 278427, 278478, 278486, 278488, 278495, 280209, 280210, 280211)
RaidDrop("Hyjal Summit", "Gharalis the Abyssal", 278431, 278432, 278433, 280206)
RaidDrop("Onyxia's Lair", "Onyxia", 17078, 278549)
RaidDrop("The Barrow Deeps", "Chillhowl", 18204, 278607, 278615, 278616, 278657)
RaidDrop("The Barrow Deeps", "Umbrinoth", 278608, 278613, 278678, 278685, 278915, 278917, 278923, 278924, 278925, 278946,
  278948, 278951, 278956, 278970, 278973, 278974, 278986, 278988, 278989, 278990,
  280573)
RaidDrop("The Barrow Deeps", "Amethrax", 278614, 278921, 279494)
RaidDrop("The Barrow Deeps", "Well of Sorrow", 278661, 278930, 278932, 278933)
RaidDrop("The Barrow Deeps", "Elder Tangleclaw", 278669, 278959, 278961, 278962, 279497)
RaidDrop("The Barrow Deeps", "Ravus and Darlissa", 278916, 278965, 278966, 278968, 279498)
RaidDrop("The Barrow Deeps", "Khalith the Dreadspinner", 278934, 278935)
RaidDrop("The Barrow Deeps", "Del'lynar Songwood", 278937, 278941, 278945, 278971, 278975)
RaidDrop("The Barrow Deeps", "Sonya Darkhallow", 278976, 278977, 278978, 278980, 278981, 279503)

Route("Raid drop · Hyjal Summit", "Valdrus Blackthorne (The Wild King), not The Barrow Deeps.",
  "Defeat " .. Key("Valdrus Blackthorne in Hyjal Summit") .. ". The guide names the right boss for Band of Fallen Ambition but lists the wrong raid.", 280212)
Route("Raid drop · Hyjal Summit", "Nythus the Dreambound; the class guide names Gharalis.",
  "Both Method and WoWTBC list Dreamless Sky Epaulets from " .. Key("Nythus the Dreambound in Hyjal Summit") .. ". Check the loot preview before targeting Gharalis instead.", 278441)
Route("Raid drop · The Barrow Deeps", "Umbrinoth; the class guide names Del'lynar's Effects.",
  "Method and WoWTBC both list Hood of Fractured Halls from " .. Key("Umbrinoth in The Barrow Deeps") .. ". The guide's chest source is unconfirmed.", 278972)
Route("Raid trash · The Barrow Deeps", "Loot non-boss enemies in The Barrow Deeps.",
  "Method lists the ring as a zone drop. Loot regular enemies as you clear " .. Key("The Barrow Deeps") .. " rather than targeting a particular boss.", 279512)
Route("Quest · Onyxia's Lair", "Turn in the Head of Onyxia, then choose Onyxia Tooth Pendant.",
  "Loot the " .. Item("Head of Onyxia") .. " and start the quest. Alliance: take it to Stormwind, then see Major Mattingly for "
  .. Quest("Celebrating Good Times") .. ". Horde: take it to Orgrimmar, then see Overlord Runthak for " .. Quest("For All To See")
  .. ". Choose the pendant instead of the other rewards.", 18404)
Route("Paladin quest · Alliance", "Forging the Mightstone: collect six voodoo feathers in Sunken Temple.",
  "Follow the level 50 Paladin quest chain through " .. Quest("Inert Scourgestones") .. " at " .. Key("Commander Ashlam Valorfist in Chillwind Camp")
  .. ". Take " .. Quest("Forging the Mightstone") .. ", collect two each of the amber, blue and green voodoo feathers in Sunken Temple, and return for Sanctified Orb. No Horde quest is confirmed.", 20512)
Route("Rare boss · Upper Blackrock Spire", "Check for Jed Runewatcher before committing to a full run.",
  "Look for the rare " .. Key("Jed Runewatcher in Upper Blackrock Spire") .. ". The reed is his loot, not a guaranteed drop from clearing the dungeon.", 12930)
Route("Craft · Engineering", "Buy or craft Arcanite Dragonling. It requires Engineering 300 to use.",
  "The trinket binds on equip. Commission an engineer or check the Auction House, but reach " .. Key("Engineering 300") .. " yourself before buying it.", 16022)
Route("Blacksmithing · Master Forge", "Buy Depleted Thorium Sabatons or commission a blacksmith.",
  "The boots bind on equip. Find a " .. Key("Blacksmithing 300") .. " crafter with the plans and a Master Forge. The recipe uses two Malleable Essences of Nature; the plans' source is unconfirmed.", 279263)
Route("Crafted tier · Blacksmithing", "Buy the item level 60 Justice Greaves or commission a blacksmith.",
  "These bind-on-equip boots count toward Justice bonuses. The smith needs " .. Key("Blacksmithing 300") .. " and the Guardians of Hyjal boots specialization. The standard limit is one Artisan's Tier piece. Tracker Stillwind's token gives the separate raid version.", 273911)

local function WatchersRing(variant, standing, id)
  Route("Reputation · The Watchers", standing .. " · Upgrade the " .. variant .. " ring in Winterspring.",
    "Earn reputation in The Barrow Deeps. At level 60 and Friendly, bring 8 Enchanted Thorium Bars to " .. Key("Nelanna Keeneye at Lake Kel'Theril, Winterspring (52.9, 40.4)")
    .. " for " .. Quest("A Ring of Gems") .. ". Choose " .. Key(variant) .. ". Use " .. Item("Nelanna's Enchanted Jewel")
    .. " at each new standing through " .. Key(standing) .. ". Equip only one Watcher's Ring.", id)
end
WatchersRing("Ferocity", "Revered", 275976)
WatchersRing("Ferocity", "Exalted", 275981)
WatchersRing("Brilliance", "Revered", 275977)
WatchersRing("Brilliance", "Exalted", 275982)

local function Justice(id, token, source, quest, objective)
  Route("Tier 1 raid token", source .. "; redeem in Mount Hyjal.",
    "Loot " .. Item("Corrupted " .. token .. " of the Sentinel") .. " from " .. Key(source) .. ". Take it to "
    .. Key("Loren Ravenlock in Mount Hyjal (68.6, 47.6, beside the tower mailbox)") .. " for " .. Quest(quest)
    .. ". " .. objective .. " Return to Loren and choose the Retribution piece.", id)
end
Justice(280930, "Helm", "Onyxia in Onyxia's Lair", "The Eyes of the Spire",
  "Collect the Eye of Blackhand and Eye of Drakkisath in Upper Blackrock Spire.")
Justice(280929, "Pauldrons", "Kathris the Haunted in Hyjal Summit", "The Weight of the World",
  "Clear both sides of Stratholme for the Mantle of the Grand Crusader and Shattered Pauldron of Rivendare.")
Justice(280928, "Chestguard", "Valdrus Blackthorne in Hyjal Summit", "Heart of Flesh, Heart of Stone",
  "Collect the hearts of the Direhorn Matriarch and Nanaya in Shaper's Terrace.")
Justice(280925, "Gloves", "Ravus and Darlissa in The Barrow Deeps", "Blood Pact", "Complete the quest objectives in Dire Maul West.")
Justice(280927, "Leggings", "Sonya Darkhallow in The Barrow Deeps", "A Kingly Tribute", "Complete the quest objectives in Dire Maul North.")
Justice(280926, "Boots", "Tracker Stillwind in Hyjal Summit", "The Path of Frost", "Complete the quest objectives in Scholomance.")

pack.phase1 = {
  raidTier = "T1", variant = "Unsealed Wrath",
  guide = preRaid.guide, author = preRaid.author, updated = preRaid.updated, patch = preRaid.patch,
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "Head", rows = {
      {"BiS", "Valdrus Blackthorne (Hyjal Summit)", {{278488, "Thaloruun, Crown of the Wild King"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278432, "Helm of the Empty Vessel"}}},
      {"Good", "Blacksmithing", {{12640, "Lionheart Helm"}}},
      {"Good", "Sylvestris Dusksong (Hyjal Summit)", {{278280, "Tempestwing Circlet"}}},
      {"Good", "Blacksmithing", {{250599, "Stalwart Helm"}}},
      {"Good", "Del'lynar's Effects", {{278972, "Hood of Fractured Halls"}}},
      {"Good", "Saving the Best for Last / Saving the Best for Last", {{226976, "Soulforge Greathelm"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{280930, "Justice Crown"}}},
    }},
    {label = "Shoulders", rows = {
      {"BiS - Set", "Kathris (Hyjal Summit)", {{280929, "Justice Spaulders"}}},
      {"Good", "Unknown", {{278915, "Pauldrons of Shattered Summits"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278946, "Deepburn Mantle"}}},
      {"Good", "Chillhowl (Barrow Deeps)", {{278607, "Auroral Epaulets"}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{278441, "Dreamless Sky Epaulets"}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{278431, "Pauldrons of the Hollow God"}}},
      {"Okay", "Elder Tangleclaw (Barrow Deeps)", {{278959, "Skyhowl Spaulder"}}},
      {"Okay", "Darlissa (Barrow Deeps)", {{278968, "Mantle of Desire"}}},
      {"Okay", "Vaelorian (Hyjal Summit)", {{278526, "Pauldrons of Zin-Azshari"}}},
      {"Okay", "Umbrinoth (Barrow Deeps)", {{278925, "Skullforged Pauldrons"}}},
    }},
    {label = "Back", rows = {
      {"BiS", "Mave Whisperwind (Hyjal Summit)", {{278446, "Cloak of the Verdant Conclave"}}},
      {"Great", "Unknown", {{278917, "Drape of the Black March"}}},
      {"Great", "Vaelorian (Hyjal Summit)", {{278539, "Astral Veil"}}},
      {"Great", "Chillhowl (Barrow Deeps)", {{18204, "Eskhandar's Pelt"}}},
      {"Great", "Tracker Stillwind (Hyjal Summit)", {{278412, "Cloak of the Unerring"}}},
      {"Great", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272411, "Arcanoweave Cloak"}}},
      {"Good", "Elder Tangleclaw (Barrow Deeps)", {{278962, "Omenfur Pelt"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{278270, "Decayer's Drape"}}},
    }},
    {label = "Chest", rows = {
      {"BiS - Set", "Valdrus Blackthorne (Hyjal Summit)", {{280928, "Justice Breastplate"}}},
      {"Great", "Anara Chillwind (Hyjal Summit)", {{278500, "Convergence Plate"}}},
      {"Good", "Bandalar, Summit Guardian (Hyjal Summit)", {{278509, "Vest of the Lightless Sky"}}},
      {"Good", "Khalith the Dreadspinner (Barrow Deeps)", {{278935, "Scarletfang Vest"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{280210, "Ritualforged Breastplate"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{279486, "Dynastic Breastplate"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{278236, "Robe of Withered Boughs"}}},
      {"Good", "Barrow Deeps", {{278608, "Demonhide Harness"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278973, "Warhide Vest"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278956, "Doomseer Breastplate"}}},
    }},
    {label = "Wrists", rows = {
      {"BiS", "Amethrax (Barrow Deeps)", {{279494, "Vambraces of Echoing Stone"}}},
      {"Near BiS", "Valdrus Blackthorne (Hyjal Summit)", {{280211, "Bracers of Borrowed Power"}}},
      {"Great", "Lady Starsong (Hyjal Summit)", {{278458, "Bracers of Natural Order"}}},
      {"Great", "Onyxia (Onyxia's Lair)", {{278549, "Bracers of Royal Authority"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278322, "Bearclaw Bracers"}}},
      {"Great", "Nythus the Dreambound (Hyjal Summit)", {{278507, "Dream Prison Shackles"}}},
      {"Great", "Cache of the Warden (Barrow Deeps)", {{278977, "Nightwarden Bindings"}}},
      {"Great", "Exalted with Silverwing Sentinels", {{19595, "Dryad's Wrist Bindings", faction = "Alliance"}}},
      {"Great", "Barrow Deeps", {{278978, "Bracers of Unending Watch"}}},
      {"Great", "Chillhowl (Barrow Deeps)", {{278657, "Deepwell Armguards"}}},
    }},
    {label = "Hands", rows = {
      {"BiS - Set", "Darlissa (Barrow Deeps)", {{280925, "Justice Gauntlets"}}},
      {"Great", "Del'lynar's Effects (Barrow Deeps)", {{278941, "Songwood Grasps"}}},
      {"Great", "Umbrinoth (Barrow Deeps)", {{278988, "Legionmaster's Handgrips"}}},
      {"Great", "Sylvestris Dusksong (Hyjal Summit)", {{278537, "Great-Horn Gauntlets"}}},
      {"Good", "Del'lynar's Effects (Barrow Deeps)", {{278971, "Gloves of Distant Self"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{278239, "Grips of Fading Life"}}},
      {"Good", "Sylvestris Dusksong (Hyjal Summit)", {{278277, "Huntmaster's Gauntlets"}}},
      {"Good", "Bandalar, Summit Guardian (Hyjal Summit)", {{278496, "Starbreaker Gauntlets"}}},
      {"Good", "Unknown", {{278923, "Grips of Tortured Worlds"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{280209, "Gloves of Stolen Divinity"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{279485, "Gloves of Unbound Thought"}}},
      {"Good", "Barrow Deeps", {{279503, "Talons of the Iron Raven"}}},
    }},
    {label = "Waist", rows = {
      {"BiS", "Anara Chillwind (Hyjal Summit)", {{278308, "Moonsplitter Cord"}}},
      {"Near BiS", "Old Gloomlurker (Hyjal Summit)", {{278424, "Girdle of the Drowned"}}},
      {"Near BiS", "Elder Tangleclaw (Barrow Deeps)", {{279497, "Warbelt of the Wildlord"}}},
      {"Near BiS", "Darlissa (Barrow Deeps)", {{278965, "Lover's Guile"}}},
      {"Great", "Bandalar, Summit Guardian (Hyjal Summit)", {{278204, "Wildkeeper's Cord"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278320, "Waistband of Ala'ro"}}},
      {"Good", "Darlissa (Barrow Deeps)", {{278916, "Waistguard of Hidden Splendor"}}},
      {"Good", "Chillhowl (Barrow Deeps)", {{278616, "Winterhide Cinch"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278951, "Darklash Girdle"}}},
      {"Okay", "Umbrinoth (Barrow Deeps)", {{278986, "Defiance Waistcord"}}},
    }},
    {label = "Legs", rows = {
      {"BiS - Set", "Sonya Darkhallow (Barrow Deeps)", {{280927, "Justice Leggings"}}},
      {"Great", "Well of Sorrow (Barrow Deeps)", {{278932, "Undertow Legplates"}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278414, "Miststalker Leggings"}}},
      {"Good", "Leatherworking", {{252606, "Pristine Scorpid Leggings"}}},
      {"Good", "Exalted with Silverwing Sentinels", {{22753, "Sentinel's Lamellar Legguards", faction = "Alliance"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{278486, "Mortal King Legguards"}}},
      {"Okay", "Umbrinoth (Barrow Deeps)", {{278970, "Legwraps of Gathering Flame"}}},
    }},
    {label = "Feet", rows = {
      {"BiS - Set", "Tracker Stillwind (Hyjal Summit)", {{280926, "Justice Greaves"}}},
      {"Good", "Lady Starsong (Hyjal Summit)", {{278459, "Direclaw Greaves"}}},
      {"Okay", "Elder Minderel (Hyjal Summit)", {{278501, "Blackthorne Boots"}}},
      {"Okay", "Darlissa (Barrow Deeps)", {{278966, "Footpads of Secret Trysts"}}},
      {"Okay", "Anara Chillwind (Hyjal Summit)", {{278301, "Phasewalkers"}}},
      {"Okay", "Well of Sorrow (Barrow Deeps)", {{278930, "Stillwater Striders"}}},
      {"Okay", "Del'lynar's Effects", {{278937, "Flickerstep Treads"}}},
      {"Okay", "Blacksmithing", {{279263, "Depleted Thorium Sabatons"}}},
      {"Okay", "Cache of the Warden (Barrow Deeps)", {{278976, "Footpads of Final Judgment"}}},
      {"Okay", "Unknown (Barrow Deeps)", {{278974, "Dreadbound Sabatons"}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Darlissa (Barrow Deeps)", {{279498, "Locket of Forbidden Love"}}},
      {"Near BiS", "Nythus the Dreambound (Hyjal Summit)", {{278475, "Gorget of Remorse"}}},
      {"Great", "Valdrus Blackthorne (Hyjal Summit)", {{278495, "King's Covenant"}}},
      {"Good", "Head of Onyxia (Onyxia's Lair)", {{18404, "Onyxia Tooth Pendant"}}},
      {"Good", "Sylvestris Dusksong (Hyjal Summit)", {{278298, "Skywarden Pendant"}}},
      {"Good", "Cannon Master Willey (Stratholme)", {{22403, "Nacreous Shell Necklace"}}},
      {"Good", "Cache of the Warden (Barrow Deeps)", {{278980, "Hunter's Trophy"}}},
      {"Good", "Falrin's Vendetta", {{22150, "Beads of Ogre Might"}}},
    }},
    {label = "Rings", rows = {
      {"BiS", "Amethrax (Barrow Deeps)", {{278921, "Ring of Violet Diamonds"}}},
      {"BiS", "Valdrus Blackthorne (Barrow Deeps)", {{280212, "Band of Fallen Ambition"}}},
      {"Great", "Cache of the Warden (Barrow Deeps)", {{278981, "Signet of Darkhallow"}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{278433, "Loop of Lingering Echoes"}}},
      {"Good", "Del'lynar's Effects (Barrow Deeps)", {{278945, "The Uncertain Circle"}}},
      {"Good", "Anara Chillwind (Hyjal Summit)", {{278311, "Ring of Last Light"}}},
      {"Good", "Nythus the Dreambound (Hyjal Summit)", {{278395, "Band of the Bound Wyrm"}}},
      {"Good", "Exalted with Stormpike Guard / Exalted with Frostwolf Clan", {{19325, "Don Julio's Band"}}},
      {"Good", "Mave Whisperwind (Hyjal Summit)", {{278506, "Ring of Root and Star"}}},
      {"Good", "Sylvestris Dusksong (Hyjal Summit)", {{278547, "Nighthunt Signet"}}},
      {"Good", "Exalted with The Watchers", {{275982, "Warden's Signet of Brilliance"}}},
      {"Good", "Trash Drop (Barrow Deeps)", {{279512, "Ring of Feral Hunger"}}},
    }},
    {label = "Trinkets", note = "The Cleansed Vilebranch trinkets benefit from Hyjal Summit’s grassland and forest terrain. They rank much lower elsewhere.", rows = {
      {"BiS", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11815, "Hand of Justice"}}},
      {"BiS", "Overlord Wyrmthalak (Lower Blackrock Spire)", {{22321, "Heart of Wyrmthalak"}}},
      {"BiS", "Elementals Deck", {{19289, "Darkmoon Card: Maelstrom"}}},
      {"Near BiS", "For The Horde! / General Drakkisath's Demise", {{13965, "Blackhand's Breadth"}}},
      {"Near BiS - Type", "Your Final Reward", {{260205, "Highborne Research Tablet"}}},
      {"Near BiS - Hyjal", "Saving Sharpbeak", {{270276, "Cleansed Vilebranch Icon"}}},
      {"Near BiS - Hyjal", "Saving Sharpbeak", {{270275, "Cleansed Vilebranch Medallion"}}},
      {"Great", "Forging the Mightstone", {{20512, "Sanctified Orb"}}},
      {"Great", "Jed Runewatcher (Upper Blackrock Spire)", {{12930, "Briarwood Reed"}}},
      {"Great", "Del'lynar's Effects (Barrow Deeps)", {{278975, "Inverted Stopwatch"}}},
      {"Great", "Umbrinoth (Barrow Deeps)", {{278990, "Left Tusk of Umbrinoth"}}},
      {"Great", "Sold by Pix Xizzix for 125x Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
      {"Great", "Umbrinoth (Barrow Deeps)", {{280573, "Right Tusk of Umbrinoth"}}},
    }},
    {label = "2H Weapons", note = "Wyr’raendor gains against plants and undead. Drazhuul favors demons, Strataspike favors giants and Temerabor favors humanoids.", rows = {
      {"BiS", "Ancient of Decay (Hyjal Summit)", {{278217, "Wyr'raendor, the Rotcleaver"}}},
      {"Near BiS", "Umbrinoth (Barrow Deeps)", {{278678, "Drazhuul, Harvester of Empires"}}},
      {"Great", "PvP - Rank 14", {{272858, "Premier Grand Marshal's Demolisher", faction = "Alliance"}, {272682, "Premier High Warlord's Destroyer", faction = "Horde"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{280206, "Abysswalker Greathammer"}}},
      {"Good", "Amethrax (Barrow Deeps)", {{278614, "Strataspike"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{278427, "Worldspine Maul"}}},
      {"Good", "Well of Sorrow (Barrow Deeps)", {{278661, "Hexcalibur"}}},
      {"Okay", "World Drop - BoE", {{647, "Destiny"}}},
      {"Okay", "Valdrus Blackthorne (Hyjal Summit)", {{278478, "Temerabor, Greatsword of Reckoning"}}},
      {"Okay", "Elder Tangleclaw (Barrow Deeps)", {{278669, "Blackmaw Chopper"}}},
    }},
    {label = "Relics", note = "Use Fervor if you do not already benefit from it. The raid sets use Law.", rows = {
      {"BiS", "World Drop - BoE", {{23203, "Libram of Fervor"}}},
      {"BiS", "Sold by Pix Xizzix for 50x Tarnished Undermine Real", {{272435, "Libram of Law"}}},
    }},
  },
  sets = {
    {name = "Best in Slot (UW)", note = "Use five Justice pieces and an off-set helm. This setup assumes a neutral biome and no enemy-type bonus.", picks = {
      {"Head", "Head", {278488, "Thaloruun, Crown of the Wild King"}},
      {"Neck", "Neck", {279498, "Locket of Forbidden Love"}},
      {"Shoulders", "Shoulders", {280929, "Justice Spaulders"}},
      {"Chest", "Chest", {280928, "Justice Breastplate"}},
      {"Waist", "Waist", {278308, "Moonsplitter Cord"}},
      {"Legs", "Legs", {280927, "Justice Leggings"}},
      {"Feet", "Feet", {280926, "Justice Greaves"}},
      {"Wrists", "Wrists", {279494, "Vambraces of Echoing Stone"}},
      {"Hands", "Hands", {280925, "Justice Gauntlets"}},
      {"Ring 1", "Rings", {280212, "Band of Fallen Ambition"}},
      {"Ring 2", "Rings", {278921, "Ring of Violet Diamonds"}},
      {"Trinket 1", "Trinkets", {19289, "Darkmoon Card: Maelstrom"}},
      {"Trinket 2", "Trinkets", {22321, "Heart of Wyrmthalak"}},
      {"Back", "Back", {278446, "Cloak of the Verdant Conclave"}},
      {"Main Hand", "2H Weapons", {278217, "Wyr'raendor, the Rotcleaver"}},
      {"Relics", "Relics", {272435, "Libram of Law"}},
    }},
  },
}

pack.phase1.alternate = {
  raidTier = "T1", variant = "Shockadin",
  guide = preRaid.guide, author = preRaid.author, updated = preRaid.updated, patch = preRaid.patch,
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "Head", rows = {
      {"BiS", "Valdrus Blackthorne (Hyjal Summit)", {{278488, "Thaloruun, Crown of the Wild King"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278432, "Helm of the Empty Vessel"}}},
      {"Good", "Blacksmithing", {{12640, "Lionheart Helm"}}},
      {"Good", "Blacksmithing", {{250599, "Stalwart Helm"}}},
      {"Good", "Sylvestris Dusksong (Hyjal Summit)", {{278280, "Tempestwing Circlet"}}},
      {"Good", "Saving the Best for Last / Saving the Best for Last", {{226976, "Soulforge Greathelm"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{280930, "Justice Crown"}}},
      {"Good", "Del'lynar's Effects", {{278972, "Hood of Fractured Halls"}}},
    }},
    {label = "Shoulders", rows = {
      {"BiS", "Umbrinoth (Barrow Deeps)", {{278946, "Deepburn Mantle"}}},
      {"Near BiS", "Unknown", {{278915, "Pauldrons of Shattered Summits"}}},
      {"Near BiS", "Chillhowl (Barrow Deeps)", {{278607, "Auroral Epaulets"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278441, "Dreamless Sky Epaulets"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278431, "Pauldrons of the Hollow God"}}},
      {"Great", "Kathris (Hyjal Summit)", {{280929, "Justice Spaulders"}}},
      {"Great", "Elder Tangleclaw (Barrow Deeps)", {{278959, "Skyhowl Spaulder"}}},
      {"Great", "Vaelorian (Hyjal Summit)", {{278526, "Pauldrons of Zin-Azshari"}}},
      {"Good", "Darlissa (Barrow Deeps)", {{278968, "Mantle of Desire"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278613, "Pit Lord Pauldrons"}}},
    }},
    {label = "Back", rows = {
      {"BiS", "Vaelorian (Hyjal Summit)", {{278539, "Astral Veil"}}},
      {"Near BiS", "Chillhowl (Barrow Deeps)", {{18204, "Eskhandar's Pelt"}}},
      {"Near BiS", "Tracker Stillwind (Hyjal Summit)", {{278412, "Cloak of the Unerring"}}},
      {"Near BiS", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272411, "Arcanoweave Cloak"}}},
      {"Near BiS", "Ancient of Decay (Hyjal Summit)", {{278270, "Decayer's Drape"}}},
      {"Great", "Elder Tangleclaw (Barrow Deeps)", {{278962, "Omenfur Pelt"}}},
      {"Great", "Unknown", {{278917, "Drape of the Black March"}}},
    }},
    {label = "Chest", rows = {
      {"BiS", "Khalith the Dreadspinner (Barrow Deeps)", {{278935, "Scarletfang Vest"}}},
      {"Great", "Ancient of Decay (Hyjal Summit)", {{278236, "Robe of Withered Boughs"}}},
      {"Great", "Bandalar, Summit Guardian (Hyjal Summit)", {{278509, "Vest of the Lightless Sky"}}},
      {"Great", "Ancient of Decay (Hyjal Summit)", {{279486, "Dynastic Breastplate"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{280210, "Ritualforged Breastplate"}}},
      {"Good", "Anara Chillwind (Hyjal Summit)", {{278500, "Convergence Plate"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{280928, "Justice Breastplate"}}},
      {"Okay", "Barrow Deeps", {{278608, "Demonhide Harness"}}},
      {"Okay", "Umbrinoth (Barrow Deeps)", {{278956, "Doomseer Breastplate"}}},
      {"Okay", "Umbrinoth (Barrow Deeps)", {{278973, "Warhide Vest"}}},
    }},
    {label = "Wrists", rows = {
      {"BiS", "Amethrax (Barrow Deeps)", {{279494, "Vambraces of Echoing Stone"}}},
      {"Near BiS", "Valdrus Blackthorne (Hyjal Summit)", {{280211, "Bracers of Borrowed Power"}}},
      {"Great", "Lady Starsong (Hyjal Summit)", {{278458, "Bracers of Natural Order"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278322, "Bearclaw Bracers"}}},
      {"Great", "Barrow Deeps", {{278978, "Bracers of Unending Watch"}}},
      {"Great", "Onyxia (Onyxia's Lair)", {{278549, "Bracers of Royal Authority"}}},
      {"Great", "Exalted with Silverwing Sentinels", {{19595, "Dryad's Wrist Bindings", faction = "Alliance"}}},
      {"Great", "Nythus the Dreambound (Hyjal Summit)", {{278507, "Dream Prison Shackles"}}},
      {"Great", "Cache of the Warden (Barrow Deeps)", {{278977, "Nightwarden Bindings"}}},
      {"Good", "Chillhowl (Barrow Deeps)", {{278657, "Deepwell Armguards"}}},
    }},
    {label = "Hands", rows = {
      {"BiS", "Barrow Deeps", {{279503, "Talons of the Iron Raven"}}},
      {"Near BiS", "Sylvestris Dusksong (Hyjal Summit)", {{278277, "Huntmaster's Gauntlets"}}},
      {"Great", "Del'lynar's Effects (Barrow Deeps)", {{278971, "Gloves of Distant Self"}}},
      {"Great", "Ancient of Decay (Hyjal Summit)", {{278239, "Grips of Fading Life"}}},
      {"Great", "Bandalar, Summit Guardian (Hyjal Summit)", {{278496, "Starbreaker Gauntlets"}}},
      {"Great", "Umbrinoth (Barrow Deeps)", {{278988, "Legionmaster's Handgrips"}}},
      {"Great", "Unknown", {{278923, "Grips of Tortured Worlds"}}},
      {"Great", "Valdrus Blackthorne (Hyjal Summit)", {{280209, "Gloves of Stolen Divinity"}}},
      {"Great", "Sylvestris Dusksong (Hyjal Summit)", {{278537, "Great-Horn Gauntlets"}}},
      {"Great", "Ancient of Decay (Hyjal Summit)", {{279485, "Gloves of Unbound Thought"}}},
      {"Good", "Darlissa (Barrow Deeps)", {{280925, "Justice Gauntlets"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278924, "Mooncrusher Handguards"}}},
    }},
    {label = "Waist", rows = {
      {"BiS", "Elder Tangleclaw (Barrow Deeps)", {{279497, "Warbelt of the Wildlord"}}},
      {"Near BiS", "Anara Chillwind (Hyjal Summit)", {{278308, "Moonsplitter Cord"}}},
      {"Near BiS", "Old Gloomlurker (Hyjal Summit)", {{278424, "Girdle of the Drowned"}}},
      {"Near BiS", "Chillhowl (Barrow Deeps)", {{278616, "Winterhide Cinch"}}},
      {"Great", "Darlissa (Barrow Deeps)", {{278965, "Lover's Guile"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278320, "Waistband of Ala'ro"}}},
      {"Great", "Bandalar, Summit Guardian (Hyjal Summit)", {{278204, "Wildkeeper's Cord"}}},
      {"Great", "Darlissa (Barrow Deeps)", {{278916, "Waistguard of Hidden Splendor"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278951, "Darklash Girdle"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278986, "Defiance Waistcord"}}},
    }},
    {label = "Legs", rows = {
      {"BiS", "Well of Sorrow (Barrow Deeps)", {{278932, "Undertow Legplates"}}},
      {"Near BiS", "Valdrus Blackthorne (Hyjal Summit)", {{278486, "Mortal King Legguards"}}},
      {"Near BiS", "Old Gloomlurker (Hyjal Summit)", {{278414, "Miststalker Leggings"}}},
      {"Near BiS", "Leatherworking", {{252606, "Pristine Scorpid Leggings"}}},
      {"Great", "Exalted with Silverwing Sentinels", {{22753, "Sentinel's Lamellar Legguards", faction = "Alliance"}}},
      {"Great", "Sonya Darkhallow (Barrow Deeps)", {{280927, "Justice Leggings"}}},
      {"Good", "Umbrinoth (Barrow Deeps)", {{278970, "Legwraps of Gathering Flame"}}},
    }},
    {label = "Feet", rows = {
      {"BiS", "Lady Starsong (Hyjal Summit)", {{278459, "Direclaw Greaves"}}},
      {"Great", "Tracker Stillwind (Hyjal Summit)", {{280926, "Justice Greaves"}}},
      {"Great", "Elder Tangleclaw (Barrow Deeps)", {{278961, "Earthshaker Sabatons"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278501, "Blackthorne Boots"}}},
      {"Good", "Darlissa (Barrow Deeps)", {{278966, "Footpads of Secret Trysts"}}},
      {"Good", "Anara Chillwind (Hyjal Summit)", {{278301, "Phasewalkers"}}},
      {"Good", "Blacksmithing", {{279263, "Depleted Thorium Sabatons"}}},
      {"Good", "Well of Sorrow (Barrow Deeps)", {{278930, "Stillwater Striders"}}},
      {"Good", "Unknown (Barrow Deeps)", {{278974, "Dreadbound Sabatons"}}},
      {"Good", "Del'lynar's Effects (Barrow Deeps)", {{278937, "Flickerstep Treads"}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Valdrus Blackthorne (Hyjal Summit)", {{278495, "King's Covenant"}}},
      {"Near BiS", "Nythus the Dreambound (Hyjal Summit)", {{278475, "Gorget of Remorse"}}},
      {"Near BiS", "Darlissa (Barrow Deeps)", {{279498, "Locket of Forbidden Love"}}},
      {"Great", "Head of Onyxia", {{18404, "Onyxia Tooth Pendant"}}},
      {"Great", "Sylvestris Dusksong (Hyjal Summit)", {{278298, "Skywarden Pendant"}}},
      {"Great", "Cache of the Warden (Barrow Deeps)", {{278980, "Hunter's Trophy"}}},
      {"Great", "Cannon Master Willey (Stratholme)", {{22403, "Nacreous Shell Necklace"}}},
      {"Great", "Falrin's Vendetta", {{22150, "Beads of Ogre Might"}}},
    }},
    {label = "Rings", rows = {
      {"BiS", "Amethrax (Barrow Deeps)", {{278921, "Ring of Violet Diamonds"}}},
      {"BiS", "Valdrus Blackthorne (Barrow Deeps)", {{280212, "Band of Fallen Ambition"}}},
      {"Great", "Cache of the Warden (Barrow Deeps)", {{278981, "Signet of Darkhallow"}}},
      {"Great", "Nythus the Dreambound (Hyjal Summit)", {{278395, "Band of the Bound Wyrm"}}},
      {"Great", "Anara Chillwind (Hyjal Summit)", {{278311, "Ring of Last Light"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278433, "Loop of Lingering Echoes"}}},
      {"Great", "Exalted with Stormpike Guard / Exalted with Frostwolf Clan", {{19325, "Don Julio's Band"}}},
      {"Great", "Exalted with The Watchers", {{275982, "Warden's Signet of Brilliance"}}},
      {"Great", "Sylvestris Dusksong (Hyjal Summit)", {{278547, "Nighthunt Signet"}}},
      {"Great", "Del'lynar's Effects (Barrow Deeps)", {{278945, "The Uncertain Circle"}}},
      {"Good", "Trash Drop (Barrow Deeps)", {{279512, "Ring of Feral Hunger"}}},
      {"Good", "Revered with The Watchers", {{275977, "Watcher's Signet of Brilliance"}}},
    }},
    {label = "Trinkets", note = "The Cleansed Vilebranch trinkets benefit from Hyjal Summit’s grassland and forest terrain. They rank much lower elsewhere.", rows = {
      {"BiS", "Elementals Deck", {{19289, "Darkmoon Card: Maelstrom"}}},
      {"BiS", "Overlord Wyrmthalak (Lower Blackrock Spire)", {{22321, "Heart of Wyrmthalak"}}},
      {"Near BiS - Type", "Your Final Reward", {{260205, "Highborne Research Tablet"}}},
      {"Near BiS", "For The Horde! / General Drakkisath's Demise", {{13965, "Blackhand's Breadth"}}},
      {"Near BiS", "Sold by Pix Xizzix for 125x Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
      {"Near BiS", "Umbrinoth (Barrow Deeps)", {{280573, "Right Tusk of Umbrinoth"}}},
      {"Near BiS", "Del'lynar's Effects (Barrow Deeps)", {{278975, "Inverted Stopwatch"}}},
      {"Near BiS", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11815, "Hand of Justice"}}},
      {"Near BiS - Hyjal", "Saving Sharpbeak", {{270276, "Cleansed Vilebranch Icon"}}},
      {"Near BiS - Hyjal", "Saving Sharpbeak", {{270275, "Cleansed Vilebranch Medallion"}}},
      {"Great", "Jed Runewatcher (Upper Blackrock Spire)", {{12930, "Briarwood Reed"}}},
      {"Great", "Forging the Mightstone", {{20512, "Sanctified Orb"}}},
      {"Great", "Umbrinoth (Barrow Deeps)", {{278990, "Left Tusk of Umbrinoth"}}},
    }},
    {label = "2H Weapons", note = "Wyr’raendor gains against plants and undead. Drazhuul favors demons, Strataspike favors giants and Temerabor favors humanoids.", rows = {
      {"BiS", "Ancient of Decay (Hyjal Summit)", {{278217, "Wyr'raendor, the Rotcleaver"}}},
      {"Near BiS", "Gharalis the Abyssal (Hyjal Summit)", {{280206, "Abysswalker Greathammer"}}},
      {"Great", "Well of Sorrow (Barrow Deeps)", {{278661, "Hexcalibur"}}},
      {"Great", "Umbrinoth (Barrow Deeps)", {{278678, "Drazhuul, Harvester of Empires"}}},
      {"Great", "PvP - Rank 14", {{272858, "Premier Grand Marshal's Demolisher", faction = "Alliance"}, {272682, "Premier High Warlord's Destroyer", faction = "Horde"}}},
      {"Great", "Valdrus Blackthorne (Hyjal Summit)", {{278427, "Worldspine Maul"}}},
      {"Good", "Amethrax (Barrow Deeps)", {{278614, "Strataspike"}}},
      {"Good", "Valdrus Blackthorne (Hyjal Summit)", {{278478, "Temerabor, Greatsword of Reckoning"}}},
      {"Okay", "Elder Tangleclaw (Barrow Deeps)", {{278669, "Blackmaw Chopper"}}},
      {"Okay", "World Drop - BoE", {{647, "Destiny"}}},
    }},
    {label = "Relics", note = "Use Fervor if you do not already benefit from it. The raid sets use Law.", rows = {
      {"BiS", "World Drop - BoE", {{23203, "Libram of Fervor"}}},
      {"BiS", "Sold by Pix Xizzix for 50x Tarnished Undermine Real", {{272435, "Libram of Law"}}},
      {"Near BiS", "Enchanting - BoE", {{279248, "Libram of Infusion"}}},
    }},
  },
  sets = {
    {name = "Best in Slot (Shockadin)", note = "Shockadin favors spell power and skips the Justice set. This setup assumes a neutral biome and no enemy-type bonus.", picks = {
      {"Head", "Head", {278488, "Thaloruun, Crown of the Wild King"}},
      {"Neck", "Neck", {278495, "King's Covenant"}},
      {"Shoulders", "Shoulders", {278946, "Deepburn Mantle"}},
      {"Chest", "Chest", {278935, "Scarletfang Vest"}},
      {"Waist", "Waist", {279497, "Warbelt of the Wildlord"}},
      {"Legs", "Legs", {278932, "Undertow Legplates"}},
      {"Feet", "Feet", {278459, "Direclaw Greaves"}},
      {"Wrists", "Wrists", {279494, "Vambraces of Echoing Stone"}},
      {"Hands", "Hands", {279503, "Talons of the Iron Raven"}},
      {"Ring 1", "Rings", {280212, "Band of Fallen Ambition"}},
      {"Ring 2", "Rings", {278921, "Ring of Violet Diamonds"}},
      {"Trinket 1", "Trinkets", {19289, "Darkmoon Card: Maelstrom"}},
      {"Trinket 2", "Trinkets", {22321, "Heart of Wyrmthalak"}},
      {"Back", "Back", {278539, "Astral Veil"}},
      {"Main Hand", "2H Weapons", {278217, "Wyr'raendor, the Rotcleaver"}},
      {"Relics", "Relics", {272435, "Libram of Law"}},
    }},
  },
}
