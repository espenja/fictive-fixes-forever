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
RaidDrop("Hyjal Summit", "Elder Minderel", 278318, 278317)
RaidDrop("Hyjal Summit", "Gharalis the Abyssal", 278442, 278434, 279491)
RaidDrop("Hyjal Summit", "Old Gloomlurker", 278420, 278508)
RaidDrop("Hyjal Summit", "Sylvestris Dusksong", 278272)
RaidDrop("Hyjal Summit", "Bandalar, Summit Guardian", 278519)
RaidDrop("Hyjal Summit", "The Wild King", 280213)
RaidDrop("Hyjal Summit", "Nythus the Dreambound", 278405)
RaidDrop("Hyjal Summit", "Council of Thorns", 278455)
RaidDrop("The Barrow Deeps", "Elder Tangleclaw", 278947)
RaidDrop("The Barrow Deeps", "Khalith the Dreadspinner", 278664)
RaidDrop("Onyxia's Lair", "Onyxia", 278548, 278551, 17067)
Route("Reported raid drop · The Barrow Deeps", "Method lists Well of Sorrow.",
  "Method's Forever loot table lists this item from " .. Key("Well of Sorrow") .. " in " .. Key("The Barrow Deeps") .. ". Wowhead's Restoration guide has not assigned it a source.", 278929)
Route("Reported raid drop · Hyjal Summit", "Method lists Time-Lost Battalion.",
  "Method's Forever loot table lists this item from " .. Key("Time-Lost Battalion") .. " in " .. Key("Hyjal Summit") .. ". Wowhead's Restoration guide has not assigned it a source.", 278255)
Route("Source unconfirmed", "No specific loot source has been verified.",
  "Wowhead ranks this item for Phase 1, but a specific boss, quest or vendor has not been verified. Use a confirmed alternative when planning a run.",
  279487, 278505, 278408, 278448, 278522, 278501, 278498, 278223)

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
Route("Craft · Leatherworking 300", "Buy or commission Elderwild Pants; pattern source unconfirmed.",
  "Buy the finished piece or find a leatherworker who knows " .. Item("Pattern: Elderwild Pants") .. ". It requires a " .. Key("Sewing Machine")
  .. ", 3 Malleable Essence of Nature, 2 Fel Hide and 18 Fel Leather. No exact pattern source was verified.", 279254)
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
  guide = preRaid.guide, author = preRaid.author, patch = preRaid.patch, updated = "2026-12-10",
  acquisition = acquisition, reals = preRaid.reals,
  slots = {
    {label = "Head", note = "Grovekeeper Cover helps reach the Tier 1 five-piece bonus; Living Crown wins on raw stats.", rows = {
      {"BiS", "Onyxia (Onyxia's Lair)", {{280977, "Grovekeeper Cover", token = {279031, "Corrupted Helm of the Warden"}}}},
      {"Great", "Pattern: Living Crown", {{252561, "Living Crown"}}},
      {"Good", "T0.5 Questline", {{226786, "Feralheart Headdress"}}},
      {"Good", "Elder Minderel (Hyjal Summit)", {{278318, "Headdress of Enduring Faith"}}},
      {"Good", "Unknown", {{278929, "Moonmist Mask"}}},
      {"Optional", "Deadliest Catch / Deadliest Catch", {{260212, "Bad Hat"}}},
      {"Optional", "Pattern: Mooncloth Circlet", {{14140, "Mooncloth Circlet"}}},
      {"Optional", "Pattern: Earthenweave Crown", {{254137, "Earthenweave Crown"}}},
    }},
    {label = "Shoulders", rows = {
      {"BiS", "Kathris (Hyjal Summit)", {{280976, "Grovekeeper Pauldrons", token = {279028, "Corrupted Pauldrons of the Warden"}}}},
      {"Great", "Unknown", {{279487, "Shoulders of the First Priestess"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278442, "Sunken Spaulders"}}},
      {"Good", "T0.5 Questline", {{226785, "Feralheart Mantle"}}},
      {"Good", "Pattern: Mooncloth Shoulders", {{14139, "Mooncloth Shoulders"}}},
      {"Good", "Pattern: Living Shoulders", {{15061, "Living Shoulders"}}},
      {"Optional", "Cannon Master Willey (Stratholme Live)", {{22405, "Mantle of the Scarlet Crusade"}}},
      {"Optional", "Gizrul the Slavener (Lower Blackrock Spire)", {{16718, "Wildheart Spaulders"}}},
    }},
    {label = "Back", rows = {
      {"BiS", "Elder Minderel (Hyjal Summit)", {{278317, "Shroud of Vitality"}}},
      {"Great", "Pattern: Hide of the Wild", {{18510, "Hide of the Wild"}}},
      {"Good", "Archivist Galford (Stratholme Live)", {{13386, "Archivist Cape of Healing", suffix = " of Healing"}}},
      {"Good", "Vectus (Scholomance)", {{276072, "Soulwoven Drape"}}},
      {"Optional", "Magister Kalendris (Dire Maul West)", {{18350, "Amplifying Cloak"}}},
      {"Optional", "Pix Xizzix (75 )", {{272413, "Drape of Recovery"}}},
      {"Optional", "Illiyana Moonblaze Kelm Hargunth", {{19530, "Caretaker's Cape", faction = "Alliance", source = "Illiyana Moonblaze"}, {19526, "Battle Healer's Cloak", faction = "Horde", source = "Kelm Hargunth"}}},
    }},
    {label = "Chest", rows = {
      {"BiS", "The Wild King (Hyjal Summit)", {{280974, "Grovekeeper Chestguard", token = {279024, "Corrupted Chestguard of the Warden"}}}},
      {"Great", "Shade of Hakkar (The Temple of Atal'Hakkar)", {{12462, "Embrace of the Wind Serpent"}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278420, "Robe of Unseen Whispers"}}},
      {"Good", "Unknown", {{278255, "Echoesworn Brigandine"}}},
      {"Good", "Baron Rivendare (Stratholme Undead)", {{13346, "Robes of the Exalted"}}},
      {"Optional", "A Better Ingredient (The Temple of Atal'Hakkar)", {{22272, "Forest's Embrace"}}},
      {"Optional", "Pattern: Mooncloth Vest", {{14138, "Mooncloth Vest"}}},
      {"Optional", "T0.5 Questline", {{226783, "Feralheart Embrace"}}},
    }},
    {label = "Wrists", rows = {
      {"BiS", "Unknown", {{278505, "Shackles of Lost Sisters"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{278434, "Specterskin Bracers"}}},
      {"Great", "T0.5 Questline", {{226782, "Feralheart Bindings"}}},
      {"Good", "Gizrul the Slavener (Lower Blackrock Spire)", {{13208, "Bleak Howler Armguards"}}},
      {"Good", "Maxwell's Mission / Warlord's Command (Blackrock Spire)", {{13958, "Wyrmthalak's Shackles"}}},
      {"Good", "Verek (Blackrock Depths)", {{276884, "Verek's Loyal Wraps"}}},
      {"Optional", "Illiyana Moonblaze / Kelm Hargunth", {{19595, "Dryad's Wrist Bindings"}}},
      {"Optional", "King Gordok (Dire Maul North)", {{18525, "Bracers of Prosperity"}}},
    }},
    {label = "Hands", rows = {
      {"BiS", "Unknown", {{280965, "Grovekeeper Handguards", token = {279034, "Corrupted Gloves of the Warden"}}}},
      {"Great", "Elder Tangleclaw (The Barrow Deeps)", {{278947, "Hands of the Ancestors"}}},
      {"Good", "Old Gloomlurker (Hyjal Summit)", {{278508, "Last Seer's Handwraps"}}},
      {"Good", "T0.5 Questline", {{226784, "Feralheart Gauntlets"}}},
      {"Good", "Princess Moira Bronzebeard (Blackrock Depths)", {{12554, "Hands of the Exalted Herald"}}},
      {"Good", "The Unforgiven (Stratholme Undead)", {{16717, "Wildheart Gloves"}}},
      {"Optional", "Pattern: Mender's Leather Gauntlets", {{252551, "Mender's Leather Gauntlets"}}},
      {"Optional", "Archivist Galford (Stratholme Live)", {{16692, "Devout Gloves"}}},
      {"Optional", "Pattern: Gilded Gloves", {{254095, "Gilded Gloves"}}},
      {"Optional", "Alzzin the Wildshaper (Dire Maul East)", {{18309, "Gloves of Restoration"}}},
    }},
    {label = "Waist", rows = {
      {"BiS", "Sylvestris Dusksong (Hyjal Summit)", {{278272, "Belt of Restorative Gales"}}},
      {"Great", "Gharalis the Abyssal (Hyjal Summit)", {{279491, "Stagspeaker Sash"}}},
      {"Great", "World Drop", {{14553, "Sash of Mercy"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{278548, "Sash of the Broodmother"}}},
      {"Good", "Pix Xizzix (100 )", {{272398, "Caretaker's Cord"}}},
      {"Good", "Elderwild Waistcord (Leatherworking): Malleable Essence of Nature x2, Fel Hide x1, Fel Leather x12", {{279252, "Elderwild Waistcord"}}},
      {"Optional", "Pattern: Wisdom of the Timbermaw", {{19047, "Wisdom of the Timbermaw"}}},
      {"Optional", "T0.5 Questline", {{226780, "Feralheart Cord"}}},
      {"Optional", "Alzzin the Wildshaper (Dire Maul East)", {{18327, "Whipvine Cord"}}},
      {"Optional", "Immol'thar (Dire Maul West)", {{18391, "Eyestalk Cord"}}},
    }},
    {label = "Legs", rows = {
      {"BiS", "Unknown", {{280971, "Grovekeeper Legguards", token = {279037, "Corrupted Leggings of the Warden"}}}},
      {"Great", "Unknown", {{278408, "Chaps of Faded Reverie"}}},
      {"Great", "Unknown", {{278448, "Lucid Slumber Leggings"}}},
      {"Great", "Leggings of Arcana", {{12756, "Leggings of Arcana"}}},
      {"Great", "Elderwild Pants (Leatherworking): Malleable Essence of Nature x3, Fel Hide x2, Fel Leather x18", {{279254, "Elderwild Pants"}}},
      {"Good", "Baron Rivendare (Stratholme Undead)", {{16694, "Devout Skirt"}}},
      {"Good", "T0.5 Questline", {{226787, "Feralheart Pants"}}},
      {"Optional", "Illyanna Ravenoak (Dire Maul West)", {{18386, "Padre's Trousers"}}},
      {"Optional", "Fineous Darkvire (Blackrock Depths)", {{11841, "Senior Designer's Pantaloons"}}},
      {"Optional", "Tendris Warpwood (Dire Maul West)", {{18390, "Tanglemoss Leggings"}}},
    }},
    {label = "Feet", rows = {
      {"BiS", "Unknown", {{278522, "Footpads of the Sisterhood"}}},
      {"Great", "T0.5 Questline", {{226781, "Feralheart Sandals"}}},
      {"Great", "Unknown", {{278501, "Blackthorne Boots"}}},
      {"Good", "Unknown", {{278455, "Footwraps of Serenity"}}},
      {"Good", "Spirestone Lord Magus (Lower Blackrock Spire)", {{13282, "Ogreseer Tower Boots"}}},
      {"Good", "Mooncloth Boots", {{15802, "Mooncloth Boots"}}},
      {"Optional", "Captain Kromcrush (Dire Maul North)", {{18507, "Boots of the Full Moon"}}},
      {"Optional", "Warchief Rend Blackhand (Upper Blackrock Spire)", {{22247, "Faith Healer's Boots"}}},
      {"Optional", "Panzor the Invincible (Blackrock Depths)", {{22245, "Soot Encrusted Footwear"}}},
      {"Optional", "Stonespine (Stratholme Undead)", {{13954, "Verdant Footpads"}}},
      {"Optional", "Tracker Stillwind (Hyjal Summit)", {{280967, "Grovekeeper Boots", token = {279040, "Corrupted Boots of the Warden"}}}},
    }},
    {label = "Neck", rows = {
      {"BiS", "Ramstein the Gorger (Stratholme Undead)", {{18723, "Animated Chain Necklace"}}},
      {"Great", "Kirtonos the Herald (Scholomance)", {{13960, "Heart of the Fiend"}}},
      {"Good", "World Drop", {{1443, "Jeweled Amulet of Cainwyn"}}},
      {"Optional", "Shade of Eranikus (The Temple of Atal'Hakkar)", {{10829, "Dragon's Eye"}}},
    }},
    {label = "Rings", rows = {
      {"BiS", "Unknown", {{278498, "Astraea's Promise"}}},
      {"BiS", "The Watchers", {{275983, "Warden's Signet of Resolve"}}},
      {"BiS", "Bandalar, Summit Guardian (Hyjal Summit)", {{278519, "Votive Ring"}}},
      {"Great", "The Watchers", {{275979, "Watcher's Signet of Resolve"}}},
      {"Good", "Sothos and Jarien (Stratholme Live)", {{22334, "Band of Mending"}}},
      {"Good", "The Watchers", {{275974, "Tracker's Signet of Resolve"}}},
      {"Good", "Pix Xizzix (75 )", {{272407, "Blessed Band of Light"}}},
      {"Optional", "Work Well Done", {{275740, "Ring of Nature's Cycles"}}},
      {"Optional", "The Wild King (Hyjal Summit)", {{280213, "Darkened Apotheosis Signet"}}},
      {"Optional", "Scarlet High Clerist", {{284079, "High Clerist's Seal"}}},
      {"Optional", "In Dreams", {{16058, "Fordring's Seal"}}},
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
      {"Optional - HP", "Jed Runewatcher (Upper Blackrock Spire)", {{12930, "Briarwood Reed"}}},
      {"Optional - HP", "Golem Lord Argelmach (Blackrock Depths)", {{11819, "Second Wind"}}},
      {"Optional - HP", "World Drop", {{1713, "Ankh of Life"}}},
      {"Optional - HP", "Schematic: Major Recombobulator", {{18637, "Major Recombobulator"}}},
      {"Optional - MP5", "", {{20525, "Earthen Sigil"}}},
    }},
    {label = "1H Weapons", rows = {
      {"BiS", "Unknown", {{278223, "Fang of the Forlorn"}}},
      {"Great", "Rank 14 PvP Vendor", {{272857, "Premier Grand Marshal's Warhammer"}}},
      {"Great", "Onyxia (Onyxia's Lair)", {{278551, "Matron's Call"}}},
      {"Good", "Grand Crusader Dathrohan (Stratholme Live)", {{13360, "Gift of the Elven Magi"}}},
      {"Optional", "Lethtendris's Web / Lethtendris's Web (Dire Maul East)", {{18491, "Lorespinner"}}},
      {"Optional", "Crimson Hammersmith (Stratholme Live)", {{276404, "Masterwork Crimson Hammer"}}},
      {"Optional", "Gortek the Apprentice (Blackmaw Hold)", {{280077, "Fist of Revelation"}}},
      {"Optional", "Princess Theradras (Maraudon)", {{17710, "Charstone Dirk"}}},
      {"Optional", "Chest of The Seven (Blackrock Depths)", {{11923, "The Hammer of Grace"}}},
    }},
    {label = "Offhands", rows = {
      {"BiS", "Rank 14 PvP Vendor", {{278157, "Premier Grand Marshal's Tome of Restoration"}}},
      {"Great", "Thanthaldis Snowgleam / Jekyll Flandring", {{19312, "Lei of the Lifegiver"}}},
      {"Great", "Kirtonos the Herald (Scholomance)", {{15805, "Penelope's Rose"}}},
      {"Good", "Onyxia (Onyxia's Lair)", {{17067, "Ancient Cornerstone Grimoire"}}},
      {"Good", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11928, "Thaurissan's Royal Scepter"}}},
      {"Optional", "Nythus the Dreambound (Hyjal Summit)", {{278405, "Despair's End"}}},
    }},
    {label = "2H Weapons", rows = {
      {"BiS", "Khalith the Dreadspinner (The Barrow Deeps)", {{278664, "Gallowsbough"}}},
      {"Great", "World Drop", {{812, "Glowing Brightwood Staff"}}},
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
    {name = "Phase 1 BiS (Experimental)", note = "Wowhead's experimental build aims for the Grovekeeper five-piece Swiftmend bonus.", picks = {
      {"Head", "Head", {280977, "Grovekeeper Cover"}, "Unknown"},
      {"Neck", "Neck", {18723, "Animated Chain Necklace"}, "Ramstein the Gorger (Stratholme)"},
      {"Shoulders", "Shoulders", {280976, "Grovekeeper Pauldrons"}, "Unknown"},
      {"Back", "Back", {278317, "Shroud of Vitality"}, "Elder Minderel (Hyjal Summit)"},
      {"Chest", "Chest", {280974, "Grovekeeper Chestguard"}, "Unknown"},
      {"Wrist", "Wrists", {278505, "Shackles of Lost Sisters"}, "Unknown"},
      {"Hands", "Hands", {280965, "Grovekeeper Handguards"}, "Unknown"},
      {"Waist", "Waist", {278272, "Belt of Restorative Gales"}, "Sylvestris Dusksong (Hyjal Summit)"},
      {"Legs", "Legs", {280971, "Grovekeeper Legguards"}, "Unknown"},
      {"Feet", "Feet", {278522, "Footpads of the Sisterhood"}, "Unknown"},
      {"Ring 1", "Rings", {278498, "Astraea's Promise"}, "Unknown"},
      {"Ring 2", "Rings", {275983, "Warden's Signet of Resolve"}, "Unknown"},
      {"Trinket 1", "Trinkets", {272439, "Serenity Field"}, "Pix Xizzix (Stranglethorn Vale):"},
      {"Trinket 2", "Trinkets", {19288, "Darkmoon Card: Blue Dragon"}, "Darkmoon Beast Deck"},
      {"Main Hand", "1H Weapons", {278223, "Fang of the Forlorn"}, "Unknown"},
      {"Off Hand", "Offhands", {278157, "Premier Grand Marshal's Tome of Restoration"}, "Vendor:"},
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
      local drop = source == "Unknown" and "The token's raid drop is not yet confirmed."
        or ("Loot it from " .. Key(source) .. ".")
      local summary = source == "Unknown" and "Token drop unconfirmed; redeem in Mount Hyjal." or (source .. "; redeem in Mount Hyjal.")
      Route("Tier 1 raid token", summary,
        "You need " .. Item(token[2]) .. ", not a direct drop of the finished piece. " .. drop
        .. " Take it to " .. Key("Loren Ravenlock (Mount Hyjal, 68.6, 47.6, beside the tower mailbox)")
        .. " for " .. Quest(handIn[1]) .. ". " .. handIn[2] .. " Return to Loren for the Restoration piece.", gear[1])
    end
  end
end
