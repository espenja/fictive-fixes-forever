local _, addonTable = ...
local pack = addonTable.BiSGuides["druid-restoration"]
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
RaidDrop("Hyjal Summit", "Elder Minderel", 278318, 278317, 278501, 278223)
RaidDrop("Hyjal Summit", "Gharalis the Abyssal", 278442, 278434, 279491)
RaidDrop("Hyjal Summit", "Old Gloomlurker", 278420, 278508)
RaidDrop("Hyjal Summit", "Sylvestris Dusksong", 278272)
RaidDrop("Hyjal Summit", "Bandalar, Summit Guardian", 278519)
RaidDrop("Hyjal Summit", "The Wild King (Valdrus Blackthorne)", 280213, 280205)
RaidDrop("Hyjal Summit", "Nythus the Dreambound", 278405, 278448, 266151)
RaidDrop("Hyjal Summit", "Lady Starsong (Council of Thorns)", 278455)
RaidDrop("Hyjal Summit", "Vaelorian (Time-Lost Battalion)", 278255, 278263, 278498)
RaidDrop("Hyjal Summit", "Ancient of Decay", 278247)
RaidDrop("Hyjal Summit", "Anara Chillwind", 279487)
RaidDrop("Hyjal Summit", "Kathris", 278505)
RaidDrop("Hyjal Summit", "Mave Whisperwind", 278408, 278522)
RaidDrop("The Barrow Deeps", "Elder Tangleclaw", 278947)
RaidDrop("The Barrow Deeps", "Khalith the Dreadspinner", 278664)
RaidDrop("The Barrow Deeps", "Well of Sorrow", 278929)
RaidDrop("The Barrow Deeps", "Del'lynar Songwood", 278940)
RaidDrop("The Barrow Deeps", "Darlissa", 278556)
RaidDrop("The Barrow Deeps", "Umbrinoth", 278922, 278608, 278923, 278986, 278970, 278913)
RaidDrop("Onyxia's Lair", "Onyxia", 278548, 278551, 17067, 17064)
Route("Reported raid drop · The Barrow Deeps", "Method lists Umbrinoth.",
  "Wowhead lists the source as unknown. Method lists this cloak as loot from " .. Key("Umbrinoth") .. " in " .. Key("The Barrow Deeps") .. ".", 278917)
Route("Legendary quest · Mount Hyjal", "Equip the Twisted Bough from Nythus and speak to Noruu.",
  "Loot and equip " .. Item("Twisted Bough of the World Tree") .. " from " .. Key("Nythus the Dreambound (Hyjal Summit)")
  .. ". Start " .. Quest("Saturated Power") .. " with " .. Key("Noruu (Mount Hyjal, 68.8, 50.5)") .. ". Retrieve the seed under Nordrassil and return to Noruu."
  .. " Follow the chain to Elaren Stargrove in Moonglade. After " .. Quest("The Book Thief") .. ", collect 25 Undying Leaves from Hyjal Summit bosses for Zavirax"
  .. " and follow " .. Quest("Make a Deal") .. " for six crafted vessels. The exact hand-ins for the upgraded Bough and Taldramir are unconfirmed.", 266152, 266153)
Route("Craft · Tribal Leatherworking 265", "Buy the BoE chest or commission a tribal leatherworker.",
  "The pattern drops from " .. Key("Vilebranch Hideskinner") .. ". A tribal leatherworker needs 40 Rugged Leather, 120 Ironfeathers, 1 Jade, 1 Cured Rugged Hide and 1 Rune Thread.", 15066)

local function WatchersRing(standing, id)
  local start = "At level 60, earn " .. Key("The Watchers") .. " reputation from " .. Key("The Barrow Deeps")
    .. ". At Friendly, bring 8 Enchanted Thorium Bars to " .. Key("Nelanna Keeneye (Winterspring, Lake Kel’Theril)")
    .. " for " .. Quest("A Ring of Gems") .. " and choose the healing Resolve signet."
  local upgrade = standing == "Friendly" and "" or (" At " .. Key(standing) .. ", use " .. Item("Nelanna's Enchanted Jewel")
    .. " to upgrade your signet; follow the reputation tiers in order.")
  Route("Reputation · The Watchers", standing .. " · Nelanna Keeneye, Winterspring.", start .. upgrade, id)
end
WatchersRing("Friendly", 275970)
WatchersRing("Honored", 275974)
WatchersRing("Revered", 275979)
WatchersRing("Exalted", 275983)
Route("Quest · Winterspring", "Leggings of Arcana: bring materials to Malyfous Darkhammer.",
  "At level 57 or higher, start " .. Quest("Leggings of Arcana") .. " at " .. Key("Malyfous's Catalogue")
  .. " in Winterspring. Bring 1 Pristine Hide of the Beast, 5 Frayed Abomination Stitchings, 5 Arcanite Bars, 5 Frostwhisper's Embalming Fluid and "
  .. Key("50 gold") .. " to " .. Key("Malyfous Darkhammer") .. ".", 12756)
Route("Craft · Leatherworking 300", "Buy or commission; pattern from The Barrow Deeps.",
  "Method lists " .. Item("Pattern: Elderwild Waistcord") .. " from " .. Key("Well of Sorrow (The Barrow Deeps)")
  .. ". Buy the BoE waistcord or commission a leatherworker with the pattern at a " .. Key("Sewing Machine")
  .. ". Bring 2 Malleable Essence of Nature, 1 Fel Hide and 12 Fel Leather.", 279252)
Route("Craft · Leatherworking 300", "Buy or commission Elderwild Pants; pattern from The Barrow Deeps.",
  "Buy the BoE pants or find a leatherworker with the pattern from " .. Key("Doomed Naturalist (The Barrow Deeps)") .. ". Craft at a " .. Key("Sewing Machine")
  .. " with 3 Malleable Essence of Nature, 2 Fel Hide and 18 Fel Leather.", 279254)
Route("Craft · Enchanting 300", "Buy or commission Idol of Swiftness; formula source unconfirmed.",
  "Buy the BoE idol or have an enchanter use " .. Item("Formula: Idol of Swiftness") .. " at an " .. Key("Arcane Forge")
  .. ". Bring 1 Malleable Essence of Nature, 1 Nexus Crystal, 2 Greater Eternal Essence and 12 Illusion Dust. The essence comes from disenchanting raid gear from Hyjal Summit or The Barrow Deeps, or from the Auction House. No exact formula source was verified.", 279250)
Route("PvP vendor · Rank 14", "Wowhead lists this as a Grand Marshal PvP reward.",
  "Earn " .. Key("Rank 14") .. " through PvP and check the PvP quartermaster's stock for this exact Premier item before spending Honor or Marks. A live price for this item was not verified.", 272857, 278157)

local tierQuests = {
  [280977] = {"The Eyes of the Spire", "In Upper Blackrock Spire, loot the Eye of Blackhand from Warchief Rend Blackhand and the Eye of Drakkisath from General Drakkisath."},
  [280976] = {"The Weight of the World", "Run both sides of Stratholme for the Mantle of the Grand Crusader from Dathrohan/Balnazzar and the Shattered Pauldron of Rivendare from Baron Rivendare."},
  [280974] = {"Heart of Flesh, Heart of Stone", "Follow the quest to Shaper's Terrace for the hearts of the Direhorn Matriarch and Nanaya."},
  [280965] = {"Blood Pact", "Follow the quest's objectives in Dire Maul West."},
  [280971] = {"A Kingly Tribute", "Follow the quest's objectives in Dire Maul North."},
  [280967] = {"The Path of Frost", "Follow the quest's objectives in Scholomance."},
}

pack.phase1 = {
  raidTier = "T1",
  guide = preRaid.guide, author = preRaid.author, patch = preRaid.patch, updated = "2026-12-30",
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "Head", note = "Grovekeeper Cover helps reach the Tier 1 five-piece bonus; Living Crown wins on raw stats.", rows = {
      {"BiS", "Onyxia (Onyxia's Lair)", {{280977, "Grovekeeper Cover", token = {279031, "Corrupted Helm of the Warden"}}}},
      {"Great", "Pattern: Living Crown", {{252561, "Living Crown"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278318, "Headdress of Enduring Faith"}}},
      {"Great", "Del'lynar Songwood (The Barrow Deeps)", {{278940, "Circlet of Preserved Moments"}}},
      {"Good", "Ancient of Decay (Hyjal Summit)", {{278247, "Hood of Twisted Renewal"}}},
      {"Good", "Well of Sorrow (The Barrow Deeps)", {{278929, "Moonmist Mask"}}},
      {"Good", "T0.5 Questline", {{226786, "Feralheart Headdress"}}},
      {"Optional", "Deadliest Catch / Deadliest Catch", {{260212, "Bad Hat"}}},
      {"Optional", "Pattern: Mooncloth Circlet", {{14140, "Mooncloth Circlet"}}},
      {"Optional", "Pattern: Earthenweave Crown", {{254137, "Earthenweave Crown"}}},
    }},
    {label = "Shoulders", note = "Use Grovekeeper Pauldrons for the five-piece bonus. Shoulders of the First Priestess have stronger raw stats.", rows = {
      {"BiS", "Kathris (Hyjal Summit)", {{280976, "Grovekeeper Pauldrons", token = {279028, "Corrupted Pauldrons of the Warden"}}}},
      {"Great", "Anara Chillwind (Hyjal Summit)", {{279487, "Shoulders of the First Priestess"}}},
      {"Great", "Vaelorian (Hyjal Summit)", {{278263, "Spritewing Mantle"}}},
      {"Good", "Umbrinoth (The Barrow Deeps)", {{278922, "Legion Commander Mantle"}}},
      {"Good", "T0.5 Questline", {{226785, "Feralheart Mantle"}}},
      {"Good", "Pattern: Mooncloth Shoulders", {{14139, "Mooncloth Shoulders"}}},
      {"Good", "Gharalis the Abyssal (Hyjal Summit)", {{278442, "Sunken Spaulders"}}},
      {"Good", "Pattern: Living Shoulders", {{15061, "Living Shoulders"}}},
      {"Optional", "Cannon Master Willey (Stratholme Live)", {{22405, "Mantle of the Scarlet Crusade"}}},
      {"Optional", "Gizrul the Slavener (Lower Blackrock Spire)", {{16718, "Wildheart Spaulders"}}},
    }},
    {label = "Back", rows = {
      {"BiS", "Elder Minderel (Hyjal Summit)", {{278317, "Shroud of Vitality"}}},
      {"Great", "Valdrus Blackthorne (Hyjal Summit)", {{280205, "Cloak of Wild Majesty"}}},
      {"Great", "Pattern: Hide of the Wild", {{18510, "Hide of the Wild"}}},
      {"Good", "Unknown", {{278917, "Drape of the Black March"}}},
      {"Good", "Archivist Galford (Stratholme Live)", {{13386, "Archivist Cape of Healing", suffix = " of Healing"}}},
      {"Good", "Vectus (Scholomance)", {{276072, "Soulwoven Drape"}}},
      {"Optional", "Magister Kalendris (Dire Maul West)", {{18350, "Amplifying Cloak"}}},
      {"Optional", "Pix Xizzix (75 )", {{272413, "Drape of Recovery"}}},
      {"Optional", "Illiyana Moonblaze Kelm Hargunth", {{19530, "Caretaker's Cape", faction = "Alliance", source = "Illiyana Moonblaze"}, {19526, "Battle Healer's Cloak", faction = "Horde", source = "Kelm Hargunth"}}},
    }},
    {label = "Chest", rows = {
      {"BiS", "The Wild King (Hyjal Summit)", {{280974, "Grovekeeper Chestguard", token = {279024, "Corrupted Chestguard of the Warden"}}}},
      {"Great", "Umbrinoth (The Barrow Deeps)", {{278608, "Demonhide Harness"}}},
      {"Great", "Old Gloomlurker (Hyjal Summit)", {{278420, "Robe of Unseen Whispers"}}},
      {"Great", "Vaelorian (Hyjal Summit)", {{278255, "Echoesworn Brigandine"}}},
      {"Great", "Shade of Hakkar (The Temple of Atal'Hakkar)", {{12462, "Embrace of the Wind Serpent"}}},
      {"Good", "Baron Rivendare (Stratholme Undead)", {{13346, "Robes of the Exalted"}}},
      {"Good", "Ironfeather Breastplate (Leatherworking): Rugged Leather x40, Ironfeather x120, Jade x1, Cured Rugged Hide x1, Rune Thread x1", {{15066, "Ironfeather Breastplate"}}},
      {"Optional", "Pattern: Mooncloth Vest", {{14138, "Mooncloth Vest"}}},
      {"Optional", "A Better Ingredient (The Temple of Atal'Hakkar)", {{22272, "Forest's Embrace"}}},
      {"Optional", "T0.5 Questline", {{226783, "Feralheart Embrace"}}},
    }},
    {label = "Wrists", rows = {
      {"BiS", "Kathris (Hyjal Summit)", {{278505, "Shackles of Lost Sisters"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278434, "Specterskin Bracers"}}},
      {"Great", "T0.5 Questline", {{226782, "Feralheart Bindings"}}},
      {"Good", "Gizrul the Slavener (Lower Blackrock Spire)", {{13208, "Bleak Howler Armguards"}}},
      {"Good", "Maxwell's Mission / Warlord's Command (Blackrock Spire)", {{13958, "Wyrmthalak's Shackles"}}},
      {"Good", "Verek (Blackrock Depths)", {{276884, "Verek's Loyal Wraps"}}},
      {"Optional", "Illiyana Moonblaze / Kelm Hargunth", {{19595, "Dryad's Wrist Bindings"}}},
      {"Optional", "King Gordok (Dire Maul North)", {{18525, "Bracers of Prosperity"}}},
    }},
    {label = "Hands", note = "Use Grovekeeper Handguards for the five-piece bonus. Hands of the Ancestors have stronger raw stats.", rows = {
      {"BiS", "Ravus (The Barrow Deeps)", {{280965, "Grovekeeper Handguards", token = {279034, "Corrupted Gloves of the Warden"}}}},
      {"Great", "Elder Tangleclaw (The Barrow Deeps)", {{278947, "Hands of the Ancestors"}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278508, "Last Seer's Handwraps"}}},
      {"Good", "T0.5 Questline", {{226784, "Feralheart Gauntlets"}}},
      {"Good", "Umbrinoth (The Barrow Deeps)", {{278923, "Grips of Tortured Worlds"}}},
      {"Good", "Princess Moira Bronzebeard (Blackrock Depths)", {{12554, "Hands of the Exalted Herald"}}},
      {"Optional", "The Unforgiven (Stratholme Undead)", {{16717, "Wildheart Gloves"}}},
      {"Optional", "Pattern: Mender's Leather Gauntlets", {{252551, "Mender's Leather Gauntlets"}}},
      {"Optional", "Archivist Galford (Stratholme Live)", {{16692, "Devout Gloves"}}},
      {"Optional", "Pattern: Gilded Gloves", {{254095, "Gilded Gloves"}}},
      {"Optional", "Alzzin the Wildshaper (Dire Maul East)", {{18309, "Gloves of Restoration"}}},
    }},
    {label = "Waist", rows = {
      {"BiS", "Sylvestris Dusksong (Hyjal Summit)", {{278272, "Belt of Restorative Gales"}}},
      {"Great", "Umbrinoth (The Barrow Deeps)", {{278986, "Defiance Waistcord"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{279491, "Stagspeaker Sash"}}},
      {"Great", "World Drop", {{14553, "Sash of Mercy"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{278548, "Sash of the Broodmother"}}},
      {"Good", "Pix Xizzix (100 )", {{272398, "Caretaker's Cord"}}},
      {"Good", "Elderwild Waistcord (Leatherworking): Malleable Essence of Nature x2, Fel Hide x1, Fel Leather x12", {{279252, "Elderwild Waistcord"}}},
      {"Optional", "T0.5 Questline", {{226780, "Feralheart Cord"}}},
      {"Optional", "Pattern: Wisdom of the Timbermaw", {{19047, "Wisdom of the Timbermaw"}}},
      {"Optional", "Alzzin the Wildshaper (Dire Maul East)", {{18327, "Whipvine Cord"}}},
      {"Optional", "Immol'thar (Dire Maul West)", {{18391, "Eyestalk Cord"}}},
    }},
    {label = "Legs", rows = {
      {"BiS", "Sonya Darkhallow (The Barrow Deeps)", {{280971, "Grovekeeper Legguards", token = {279037, "Corrupted Leggings of the Warden"}}}},
      {"Great", "Nythus the Dreambound (Hyjal Summit)", {{278448, "Lucid Slumber Leggings"}}},
      {"Great", "Mave Whisperwind (Hyjal Summit)", {{278408, "Chaps of Faded Reverie"}}},
      {"Good", "Leggings of Arcana", {{12756, "Leggings of Arcana"}}},
      {"Good", "Umbrinoth (The Barrow Deeps)", {{278970, "Legwraps of Gathering Flame"}}},
      {"Good", "Elderwild Pants (Leatherworking): Malleable Essence of Nature x3, Fel Hide x2, Fel Leather x18", {{279254, "Elderwild Pants"}}},
      {"Good", "Baron Rivendare (Stratholme Undead)", {{16694, "Devout Skirt"}}},
      {"Optional", "T0.5 Questline", {{226787, "Feralheart Pants"}}},
      {"Optional", "Fineous Darkvire (Blackrock Depths)", {{11841, "Senior Designer's Pantaloons"}}},
      {"Optional", "Illyanna Ravenoak (Dire Maul West)", {{18386, "Padre's Trousers"}}},
      {"Optional", "Tendris Warpwood (Dire Maul West)", {{18390, "Tanglemoss Leggings"}}},
    }},
    {label = "Feet", note = "Wowhead lists the rank for Sayaadstep Sandals as xxx.", rows = {
      {"BiS", "Mave Whisperwind (Hyjal Summit)", {{278522, "Footpads of the Sisterhood"}}},
      {"Great", "Lady Starsong (Hyjal Summit)", {{278455, "Footwraps of Serenity"}}},
      {"xxx", "Darlissa (The Barrow Deeps)", {{278556, "Sayaadstep Sandals"}}},
      {"Great", "T0.5 Questline", {{226781, "Feralheart Sandals"}}},
      {"Great", "Elder Minderel (Hyjal Summit)", {{278501, "Blackthorne Boots"}}},
      {"Good", "Spirestone Lord Magus (Lower Blackrock Spire)", {{13282, "Ogreseer Tower Boots"}}},
      {"Good", "Mooncloth Boots", {{15802, "Mooncloth Boots"}}},
      {"Optional", "Captain Kromcrush (Dire Maul North)", {{18507, "Boots of the Full Moon"}}},
      {"Optional", "Warchief Rend Blackhand (Upper Blackrock Spire)", {{22247, "Faith Healer's Boots"}}},
      {"Optional", "Panzor the Invincible (Blackrock Depths)", {{22245, "Soot Encrusted Footwear"}}},
      {"Optional", "Stonespine (Stratholme Undead)", {{13954, "Verdant Footpads"}}},
      {"Optional", "Tracker Stillwind (Hyjal Summit)", {{280967, "Grovekeeper Boots", token = {279040, "Corrupted Boots of the Warden"}}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Umbrinoth (The Barrow Deeps)", {{278913, "Umbrinoth's Heart"}}},
      {"Great", "Ramstein the Gorger (Stratholme Undead)", {{18723, "Animated Chain Necklace"}}},
      {"Great", "Kirtonos the Herald (Scholomance)", {{13960, "Heart of the Fiend"}}},
      {"Great", "World Drop", {{1443, "Jeweled Amulet of Cainwyn"}}},
      {"Good", "Shade of Eranikus (The Temple of Atal'Hakkar)", {{10829, "Dragon's Eye"}}},
    }},
    {label = "Rings", note = "Equip only one Watchers signet. Votive Ring can replace the Warden’s Signet of Resolve.", rows = {
      {"BiS", "Vaelorian (Hyjal Summit)", {{278498, "Astraea's Promise"}}},
      {"BiS", "The Watchers", {{275983, "Warden's Signet of Resolve"}}},
      {"BiS", "Bandalar, Summit Guardian (Hyjal Summit)", {{278519, "Votive Ring"}}},
      {"Great", "The Watchers", {{275979, "Watcher's Signet of Resolve"}}},
      {"Great", "Sothos and Jarien (Stratholme Live)", {{22334, "Band of Mending"}}},
      {"Great", "The Wild King (Hyjal Summit)", {{280213, "Darkened Apotheosis Signet"}}},
      {"Great", "The Watchers", {{275974, "Tracker's Signet of Resolve"}}},
      {"Great", "Pix Xizzix (75 )", {{272407, "Blessed Band of Light"}}},
      {"Good", "Work Well Done", {{275740, "Ring of Nature's Cycles"}}},
      {"Good", "Scarlet High Clerist", {{284079, "High Clerist's Seal"}}},
      {"Good", "In Dreams", {{16058, "Fordring's Seal"}}},
      {"Optional", "The Watchers", {{275970, "Initiate's Signet of Resolve"}}},
      {"Optional", "Prince Tortheldrin (Dire Maul West)", {{18395, "Emerald Flame Ring"}}},
      {"Optional", "Urok Doomhowl (Lower Blackrock Spire)", {{13178, "Rosewine Circle"}}},
    }},
    {label = "Trinkets", note = "HP = healing power; MP5 = mana per 5 sec. Wowhead ranks them separately.", rows = {
      {"BiS - HP", "Pix Xizzix (125 )", {{272439, "Serenity Field"}}},
      {"BiS- MP5", "Darkmoon Beast Deck", {{19288, "Darkmoon Card: Blue Dragon"}}},
      {"BiS- MP5", "Ambassador Flamelash (Blackrock Depths)", {{11832, "Burst of Knowledge"}}},
      {"BiS - HP", "The Emerald Dream...", {{18470, "Royal Seal of Eldre'Thalas"}}},
      {"Great - MP5", "Magister Kalendris (Dire Maul West)", {{18371, "Mindtap Talisman"}}},
      {"Great- HP", "Formula: Dormant Heart of the Mountain", {{249473, "Dormant Heart of the Mountain"}}},
      {"Good - HP", "Pix Xizzix (125 )", {{272438, "Weakness Analyzer"}}},
      {"Good - HP", "World Drop", {{11302, "Uther's Strength"}}},
      {"Optional - MP5", "Onyxia (Onyxia's Lair)", {{17064, "Shard of the Scale"}}},
      {"Optional - HP", "Jed Runewatcher (Upper Blackrock Spire)", {{12930, "Briarwood Reed"}}},
      {"Optional - HP", "Golem Lord Argelmach (Blackrock Depths)", {{11819, "Second Wind"}}},
      {"Optional - HP", "World Drop", {{1713, "Ankh of Life"}}},
      {"Optional - HP", "Schematic: Major Recombobulator", {{18637, "Major Recombobulator"}}},
    }},
    {label = "1H Weapons", rows = {
      {"BiS", "Elder Minderel (Hyjal Summit)", {{278223, "Fang of the Forlorn"}}},
      {"Great", "Onyxia (Onyxia's Lair)", {{278551, "Matron's Call"}}},
      {"Great", "Rank 14 PvP Vendor", {{272857, "Premier Grand Marshal's Warhammer"}}},
      {"Good", "Grand Crusader Dathrohan (Stratholme Live)", {{13360, "Gift of the Elven Magi"}}},
      {"Optional", "Lethtendris's Web / Lethtendris's Web (Dire Maul East)", {{18491, "Lorespinner"}}},
      {"Optional", "Crimson Hammersmith (Stratholme Live)", {{276404, "Masterwork Crimson Hammer"}}},
      {"Optional", "Isalien (Dire Maul)", {{22315, "Hammer of Revitalization"}}},
      {"Optional", "Gortek the Apprentice (Blackmaw Hold)", {{280077, "Fist of Revelation"}}},
      {"Optional", "Princess Theradras (Maraudon)", {{17710, "Charstone Dirk"}}},
      {"Optional", "Chest of The Seven (Blackrock Depths)", {{11923, "The Hammer of Grace"}}},
    }},
    {label = "Offhands", rows = {
      {"BiS", "Rank 14 PvP Vendor", {{278157, "Premier Grand Marshal's Tome of Restoration"}}},
      {"Great", "Kirtonos the Herald (Scholomance)", {{15805, "Penelope's Rose"}}},
      {"Great", "Thanthaldis Snowgleam / Jekyll Flandring", {{19312, "Lei of the Lifegiver"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{17067, "Ancient Cornerstone Grimoire"}}},
      {"Good", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11928, "Thaurissan's Royal Scepter"}}},
      {"Optional", "Nythus the Dreambound (Hyjal Summit)", {{278405, "Despair's End"}}},
      {"Optional", "Mor Grayhoof (Blackrock Spire)", {{22319, "Tome of Divine Right"}}},
    }},
    {label = "2H Weapons", note = "Wowhead favors Taldramir for its healing effect. Without it, use a one-handed weapon and an offhand.", rows = {
      {"BiS", "Legendary Questline (Hyjal Summit)", {{266153, "Taldramir, the Whispering Wood"}}},
      {"Great", "Legendary Questline (Hyjal Summit)", {{266152, "Bough of the World Tree"}}},
      {"Great", "Nythus the Dreambound (Hyjal Summit)", {{266151, "Twisted Bough of the World Tree"}}},
      {"Great", "Khalith the Dreadspinner (The Barrow Deeps)", {{278664, "Gallowsbough"}}},
      {"Good", "World Drop", {{812, "Glowing Brightwood Staff"}}},
      {"Good", "Grand Crusader Dathrohan (Stratholme Live)", {{18717, "Hammer of the Grand Crusader"}}},
      {"Good", "Jandice Barov (Scholomance)", {{22394, "Staff of Metanoia"}}},
      {"Optional", "Cannon Master Willey (Stratholme Live)", {{22406, "Redemption"}}},
    }},
    {label = "Idols", note = "Idol of Swiftness prioritizes a shorter Swiftmend cooldown over raw healing stats.", rows = {
      {"BiS", "Idol of Swiftness (Enchanting): Malleable Essence of Nature x1, Nexus Crystal x1, Greater Eternal Essence x2, Illusion Dust x12", {{279250, "Idol of Swiftness"}}},
      {"Great", "Pix Xizzix (50 )", {{272429, "Idol of Synthesis"}}},
      {"Good", "Formula: Mystic Mushroom", {{249396, "Mystic Mushroom"}}},
      {"Optional", "Mor Grayhoof", {{22398, "Idol of Rejuvenation"}}},
      {"Optional", "Formula: Talons of Wrath", {{249441, "Talons of Wrath"}}},
    }},
  },
  sets = {
    {name = "Phase 1 BiS", note = "Use five Grovekeeper pieces and Idol of Swiftness to shorten Swiftmend’s cooldown by six seconds.", picks = {
      {"Head", "Head", {280977, "Grovekeeper Cover"}, "The Eyes of the Spire (Mount Hyjal)"},
      {"Neck", "Neck", {278913, "Umbrinoth's Heart"}, "Umbrinoth (The Barrow Deeps)"},
      {"Shoulders", "Shoulders", {280976, "Grovekeeper Pauldrons"}, "The Weight of the World (Mount Hyjal)"},
      {"Back", "Back", {278317, "Shroud of Vitality"}, "Elder Minderel (Hyjal Summit)"},
      {"Chest", "Chest", {280974, "Grovekeeper Chestguard"}, "Heart of Flesh, Heart of Stone (Mount Hyjal)"},
      {"Wrist", "Wrists", {278505, "Shackles of Lost Sisters"}, "Kathris (Hyjal Summit)"},
      {"Hands", "Hands", {280965, "Grovekeeper Handguards"}, "Blood Pact (Mount Hyjal)"},
      {"Waist", "Waist", {278272, "Belt of Restorative Gales"}, "Sylvestris Dusksong (Hyjal Summit)"},
      {"Legs", "Legs", {280971, "Grovekeeper Legguards"}, "Unknown"},
      {"Feet", "Feet", {278522, "Footpads of the Sisterhood"}, "Mave Whisperwind (Hyjal Summit)"},
      {"Ring 1", "Rings", {278498, "Astraea's Promise"}, "Vaelorian (Hyjal Summit)"},
      {"Ring 2", "Rings", {275983, "Warden's Signet of Resolve"}, "Unknown"},
      {"Trinket 1", "Trinkets", {272439, "Serenity Field"}, "Pix Xizzix (Stranglethorn Vale):"},
      {"Trinket 2", "Trinkets", {19288, "Darkmoon Card: Blue Dragon"}, "Darkmoon Beast Deck"},
      {"Main Hand", "2H Weapons", {266153, "Taldramir, the Whispering Wood"}, "Unknown"},
      {"Ranged", "Idols", {279250, "Idol of Swiftness"}, "Idol of Swiftness (Enchanting): Malleable Essence of Nature, Nexus Crystal, Greater Eternal Essence x2, Illusion Dust x12"},
    }},
  },
}

for _, slot in ipairs(pack.phase1.slots) do
  for _, row in ipairs(slot.rows) do
    local source, gear = row[2], row[3][1]
    local token = gear.token
    if token then
      local handIn = tierQuests[gear[1]]
      Route("Tier 1 raid token", source .. "; redeem in Mount Hyjal.",
        "You need " .. Item(token[2]) .. ", not a direct drop of the finished piece. Loot it from " .. Key(source) .. "."
        .. " Take it to " .. Key("Loren Ravenlock (Mount Hyjal, 68.6, 47.6, beside the tower mailbox)")
        .. " for " .. Quest(handIn[1]) .. ". " .. handIn[2] .. " Return to Loren for the Restoration piece.", gear[1])
    end
  end
end
