local _, addonTable = ...
local pack = addonTable.BiSGuides["druid-feral-dps"]
local preRaid = pack.wowhead
local Highlight = addonTable.BiSHighlight
local function Quest(text) return Highlight("quest", text) end
local function Item(text) return Highlight("item", text) end
local function Key(text) return Highlight("key", text) end
local acquisition = setmetatable({}, {__index = preRaid.acquisition})

local function RaidDrop(id, boss, raid)
  raid = raid or "Hyjal Summit"
  acquisition[id] = {title = "Raid drop · " .. raid, instructions = boss .. ".",
    detail = "Defeat " .. Key(boss) .. " in " .. Key(raid) .. " and loot the encounter."}
end
RaidDrop(278488, "The Wild King")
RaidDrop(278477, "The Wild King")
RaidDrop(278412, "Tracker Stillwind")
RaidDrop(278435, "Gharalis the Abyssal")
RaidDrop(278426, "Old Gloomlurker")
RaidDrop(278930, "Well of Sorrow", "The Barrow Deeps")

local function Grovekeeper(id, token, boss, quest, dungeon, raid)
  local drop = boss .. " (" .. (raid or "Hyjal Summit") .. ")"
  acquisition[id] = {title = "Tier 1 raid token", instructions = drop .. "; redeem in Mount Hyjal.",
    detail = "Obtain " .. Item("Corrupted " .. token .. " of the Warden")
      .. " from " .. Key(drop) .. "."
      .. " Take it to " .. Key("Loren Ravenlock (Mount Hyjal, beside the tower mailbox)")
      .. " for " .. Quest(quest) .. ". Complete the objectives in " .. Key(dungeon)
      .. ", then return to Loren and choose the Feral DPS piece."}
end
Grovekeeper(280993, "Pauldrons", "Kathris", "The Weight of the World", "both sides of Stratholme")
Grovekeeper(280994, "Chestguard", "The Wild King", "Heart of Flesh, Heart of Stone", "Shaper's Terrace")
Grovekeeper(280997, "Gloves", "Ravus", "Blood Pact", "Dire Maul West", "The Barrow Deeps")
Grovekeeper(280995, "Leggings", "Sonya Darkhallow", "A Kingly Tribute", "Dire Maul North", "The Barrow Deeps")
Grovekeeper(280996, "Boots", "Tracker Stillwind", "The Path of Frost", "Scholomance")

pack.phase1 = {
  raidTier = "T1",
  guide = preRaid.guide, author = preRaid.author, patch = preRaid.patch, updated = preRaid.updated,
  acquisition = acquisition, reals = preRaid.reals,
  slots = {}, -- The slot rankings still cover pre-raid gear.
  sets = {
    {name = "True BiS", note = "Highest throughput. Wowhead puts Twin Fang Mantle about 3 DPS behind Theramore Pauldrons.", picks = {
      {"Head", "Head", {278488, "Thaloruun, Crown of the Wild King"}, "The Wild King (Hyjal Summit)"},
      {"Neck", "Neck", {19491, "Amulet of the Darkmoon"}, "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:"},
      {"Shoulders", "Shoulders", {271955, "Theramore Pauldrons", faction = "Alliance"}, "Bryanna Embreeze (The Barrens), Theramore Expeditionary Force: Requires Exalted,"},
      {"Back", "Back", {278412, "Cloak of the Unerring"}, "Tracker Stillwind (Hyjal Summit)"},
      {"Chest", "Chest", {252484, "Timbermaw Tunic"}, "Timbermaw Tunic (Leatherworking): Enchanted Leather x6, Powerful Mojo x20, Living Essence x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20"},
      {"Wrist", "Wrists", {278435, "Bands of the Abyss"}, "Gharalis the Abyssal (Hyjal Summit)"},
      {"Hands", "Hands", {271948, "Theramore Gloves", faction = "Alliance"}, "Bryanna Embreeze (The Barrens), Theramore Expeditionary Force: Requires Exalted,"},
      {"Waist", "Waist", {272396, "Shifter's Belt"}, "Pix Xizzix (Stranglethorn Vale):"},
      {"Legs", "Legs", {15065, "Warbear Woolies"}, "Warbear Woolies (Leatherworking): Rugged Leather x24, Warbear Leather x14, Rune Thread"},
      {"Feet", "Feet", {278930, "Stillwater Striders"}, "Well of Sorrow (The Barrow Deeps)"},
      {"Ring 1", "Rings", {19325, "Don Julio's Band"}, "Stormpike Guard: Requires Exalted,"},
      {"Ring 2", "Rings", {278426, "Gloomrunner's Ring"}, "Old Gloomlurker (Hyjal Summit)"},
      {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}, "General Drakkisath's Demise (Blackrock Spire)"},
      {"Trinket 2", "Trinkets", {280065, "Behemoth Bones"}, "Blackmaw Behemoth"},
      {"Main Hand", "2H Weapons", {278477, "Sorlandris, Branch of a Thousand Shapes"}, "The Wild King (Hyjal Summit)"},
      {"Ranged", "Idols", {220606, "Idol of the Dream"}, "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x4, Magenta Dye x2, Cerulean Dye x2, Star Wood x4"},
    }},
    {name = "Alternative BiS", note = "Five Tier 1 pieces trade about 1.5% DPS for roughly 40 Stamina and 40 Nature Resistance.", picks = {
      {"Head", "Head", {278488, "Thaloruun, Crown of the Wild King"}, "Unknown"},
      {"Neck", "Neck", {19491, "Amulet of the Darkmoon"}, "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:"},
      {"Shoulders", "Shoulders", {280993, "Grovekeeper Mantle"}, "Unknown"},
      {"Back", "Back", {278412, "Cloak of the Unerring"}, "Tracker Stillwind (Hyjal Summit)"},
      {"Chest", "Chest", {280994, "Grovekeeper Leathers"}, "Unknown"},
      {"Wrist", "Wrists", {278435, "Bands of the Abyss"}, "Gharalis the Abyssal"},
      {"Hands", "Hands", {280997, "Grovekeeper Mitts"}, "Unknown"},
      {"Waist", "Waist", {272396, "Shifter's Belt"}, "Pix Xizzix (Stranglethorn Vale):"},
      {"Legs", "Legs", {280995, "Grovekeeper Kilt"}, "Unknown"},
      {"Feet", "Feet", {280996, "Grovekeeper Sandals"}, "Unknown"},
      {"Ring 1", "Rings", {19325, "Don Julio's Band"}, "Stormpike Guard: Requires Exalted,"},
      {"Ring 2", "Rings", {278426, "Gloomrunner's Ring"}, "Old Gloomlurker (Hyjal Summit)"},
      {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}, "General Drakkisath's Demise (Blackrock Spire)"},
      {"Trinket 2", "Trinkets", {280065, "Behemoth Bones"}, "Blackmaw Behemoth"},
      {"Main Hand", "2H Weapons", {278477, "Sorlandris, Branch of a Thousand Shapes"}, "The Wild King"},
      {"Ranged", "Idols", {220606, "Idol of the Dream"}, "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x4, Magenta Dye x2, Cerulean Dye x2, Star Wood x4"},
    }},
  },
}
