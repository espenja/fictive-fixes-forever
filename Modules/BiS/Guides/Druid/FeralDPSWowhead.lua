local _, addonTable = ...
local Highlight = addonTable.BiSHighlight
local acquisition = {}
local function Quest(text) return Highlight("quest", text) end
local function Item(text) return Highlight("item", text) end
local function Key(text) return Highlight("key", text) end

local function Route(title, instructions, detail, ...)
  local route = {title = title, instructions = instructions, detail = detail}
  for i = 1, select("#", ...) do acquisition[select(i, ...)] = route end
end

-- Acquisition research and source differences: see BiSGuideImport.md.
Route("Tier 0.5 quest · Stage 1", "An Earnest Proposition: hand in Wildheart Bracers.",
  "At level 58, start " .. Quest("An Earnest Proposition") .. " with " .. Key("Deliana (Ironforge, 43.6, 52.7)") .. " or "
  .. Key("Mokvar (Orgrimmar, 35.0, 38.3)") .. ". Bring " .. Item("Wildheart Bracers") .. ", " .. Key("20 gold")
  .. ", and 15 quest samples: Winterspring Blood Samples (Alliance) or Silithus Venom Samples (Horde). Choose the Feral DPS bands or Feral Tank wristguards to match this pick.",
  226788, 226796)
Route("Tier 0.5 quest · Stage 2", "Just Compensation: exchange Wildheart Belt and Gloves.",
  "At level 58, start " .. Quest("An Earnest Proposition") .. " with " .. Key("Deliana (Ironforge, 43.6, 52.7)") .. " or "
  .. Key("Mokvar (Orgrimmar, 35.0, 38.3)") .. ". After the bracer step, follow " .. Quest("A Supernatural Device") .. " to "
  .. Key("Mux Manascrambler") .. " in Gadgetzan and complete his Ghost Revealer chain. Return to your city quest giver for "
  .. Quest("Just Compensation") .. ". Hand in " .. Item("Wildheart Belt") .. " and " .. Item("Wildheart Gloves")
  .. "; choose the Feral DPS or Feral Tank bundle for the item shown. Keep the Ghost Revealer.",
  226789, 226793, 226797)
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: exchange Wildheart Boots, Kilt and Spaulders.",
  "At level 58, start " .. Quest("An Earnest Proposition") .. " with " .. Key("Deliana (Ironforge, 43.6, 52.7)") .. " or "
  .. Key("Mokvar (Orgrimmar, 35.0, 38.3)") .. ". After " .. Quest("Just Compensation") .. ", use the Ghost Revealer outside Stratholme to find "
  .. Key("Anthion Harmon") .. ". Finish his 45-minute Stratholme rescue and later steps, including " .. Quest("The Challenge")
  .. " in Blackrock Depths. On " .. Quest("Anthion's Parting Words") .. ", take "
  .. Item("Wildheart Boots, Wildheart Kilt and Wildheart Spaulders") .. " to Deliana or Mokvar. Choose the "
  .. Item("Feline Boots, Legs, and Shoulders Set") .. " for Feral DPS, or the Feral Tank bundle for the Hybrid pick.",
  226790, 226791, 226794, 226798, 226799, 226803)
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: exchange Wildheart Cowl and Vest.",
  "At level 58, start " .. Quest("An Earnest Proposition") .. " with " .. Key("Deliana (Ironforge, 43.6, 52.7)") .. " or "
  .. Key("Mokvar (Orgrimmar, 35.0, 38.3)") .. ". Finish the earlier upgrades and follow " .. Key("Bodley")
  .. " through the final stage, including " .. Quest("Mea Culpa, Lord Valthalak") .. " in Upper Blackrock Spire. "
  .. Key("Honored with Argent Dawn") .. " is needed to buy the Hallowed Brazier during this stage.\n\nFor " .. Quest("Saving the Best for Last")
  .. ", bring " .. Item("Wildheart Cowl") .. " (Darkmaster Gandling, Scholomance) and " .. Item("Wildheart Vest")
  .. " (General Drakkisath, UBRS) to Deliana or Mokvar. Choose the " .. Item("Feline Helm and Chestpiece Set")
  .. " for Feral DPS, or the tank bundle for the Hybrid pick. The bracers are an earlier requirement, not the final hand-in.",
  226792, 226795, 226801, 226804)
Route("Reals vendor · Booty Bay", "Pix Xizzix, Booty Bay (Stranglethorn Vale).",
  "At " .. Key("level 60") .. ", find " .. Key("Pix Xizzix") .. " in Booty Bay, Stranglethorn Vale (28.4, 75.8). Buy with "
  .. Item("Tarnished Undermine Reals") .. ", earned from eligible dungeon bosses. The item binds on pickup.",
  272396, 272408, 272414, 272427, 272437)
Route("Reputation · Darkspear Islands", "Alliance: Bryanna Embreeze, Theramore Expeditionary Force Exalted.",
  "Buy from " .. Key("Bryanna Embreeze") .. " on the beach behind Northwatch Hold, The Barrens (63.4, 58.8), at "
  .. Key("Exalted with the Theramore Expeditionary Force") .. ". The guide links the Alliance ID. Horde: buy " .. Item("Darkspear Pauldrons")
  .. " from " .. Key("Creeg Bothunk") .. ", Merchant Coast (65.0, 34.6), at Darkspear Raiders Exalted.",
  271955)
Route("Reputation · Darkspear Islands", "Alliance: Bryanna Embreeze, Theramore Expeditionary Force Exalted.",
  "Buy from " .. Key("Bryanna Embreeze") .. " on the beach behind Northwatch Hold, The Barrens (63.4, 58.8), at "
  .. Key("Exalted with the Theramore Expeditionary Force") .. ". The guide links the Alliance ID. Horde: buy " .. Item("Raider Gloves")
  .. " from " .. Key("Creeg Bothunk") .. ", Merchant Coast (65.0, 34.6), at Darkspear Raiders Exalted.",
  271948)
Route("Reputation · Warsong Gulch", "Exalted with Silverwing Sentinels or Warsong Outriders.",
  "Alliance: buy at " .. Key("Silverwing Sentinels Exalted") .. " from " .. Key("Illiyana Moonblaze")
  .. ", Silverwing Grove, Ashenvale (61.5, 83.8).\nHorde: buy the same bracers at " .. Key("Warsong Outriders Exalted") .. " from "
  .. Key("Kelm Hargunth") .. ", Mor'shan Base Camp, The Barrens (46.6, 8.4).",
  19587)
Route("Reputation · Warsong Gulch", "Alliance: Silverwing Sentinels Honored.",
  "Buy at " .. Key("Silverwing Sentinels Honored") .. " from " .. Key("Illiyana Moonblaze") .. ", Silverwing Grove, Ashenvale (61.5, 83.8).",
  19514)
Route("Reputation · Warsong Gulch", "Horde: Warsong Outriders Honored.",
  "Buy at " .. Key("Warsong Outriders Honored") .. " from " .. Key("Kelm Hargunth") .. ", Mor'shan Base Camp, The Barrens (46.6, 8.4).",
  19510, 19534)
Route("Reputation · Warsong Gulch", "Horde: Warsong Outriders Exalted.",
  "Buy at " .. Key("Warsong Outriders Exalted") .. " from " .. Key("Kelm Hargunth")
  .. ", Mor'shan Base Camp, The Barrens (46.6, 8.4). Alliance equivalent: " .. Item("Sentinel's Leather Pants") .. ".",
  22740)
Route("Reputation · Arathi Basin", "Alliance: League of Arathor Exalted.",
  "Buy from " .. Key("Samuel Hawke") .. " at Refuge Pointe, Arathi Highlands, when " .. Key("Exalted with The League of Arathor")
  .. ". WoW Forever has separate Horde rewards from the Defilers.",
  20059, 20073)
Route("Reputation · Alterac Valley", "Stormpike Guard (Alliance) or Frostwolf Clan (Horde): Exalted.",
  "Earn " .. Key("Exalted") .. " in Alterac Valley. Buy from " .. Key("Thanthaldis Snowgleam") .. " (Alliance) or " .. Key("Jekyll Flandring")
  .. " (Horde) near your faction's Alterac Valley entrance in Hillsbrad Foothills.",
  19323, 19325)
Route("Crafted · Leatherworking", "Leatherworking 300 at a Sewing Machine; finished tunic is BoE.",
  "Use a " .. Key("Sewing Machine") .. ". Look for "
  .. Item("Enchanted Leather x6, Powerful Mojo x20, Living Essence x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20")
  .. " from " .. Key("Blackmaw Druids")
  .. " in Blackmaw Hold (Azshara), or on the Auction House. This is not a Timbermaw reputation pattern. The finished tunic is BoE.\n\nMaterials: Pattern",
  252484)
Route("Crafted · Leatherworking", "Leatherworking 300 at a Sewing Machine; finished armor is BoE.",
  "Use a " .. Key("Sewing Machine") .. ". Look for " .. Item("Pattern: Dawn Armor") .. " from " .. Key("Gordok Ogre-Mages")
  .. " in Feralas near Dire Maul, or on the Auction House. A leatherworker can craft the tradeable finished piece for you.",
  252483)
Route("Crafted · Leatherworking", "Leatherworking 295; pattern requires Timbermaw Hold Revered.",
  "Use a " .. Key("Sewing Machine") .. ". At " .. Key("Revered with Timbermaw Hold") .. ", buy the BoP pattern from " .. Key("Meilosh")
  .. ", beneath the tunnel junction bridge in Timbermaw Hold. The finished gloves are BoE, so only the crafter needs the reputation.\n\nMaterials: Enchanted Leather x8, Powerful Mojo x6, Living Essence x6, Cured Rugged Hide x2, Ironweb Spider Silk x2",
  19049)
Route("Crafted · Availability uncertain", "Leatherworking 300. Pattern source unverified; recipe uses a raid-linked reagent.",
  "The BoP " .. Item("Pattern: Outlaw's Collar") .. " teaches the BoE helm, but its source could not be verified. The recipe uses "
  .. Item("Malleable Essence of Nature x3")
  .. ", documented from disenchanting raid gear, plus Fel Hide x2 and Fel Leather x22. Do not count on obtaining it before raids open.",
  279253)
Route("Self-craft · Enchanting", "Enchanting 300, Arcane Forge. Formula: 240 Merchant’s Favor at Honored.",
  "The idol binds on pickup; " .. Key("craft it yourself") .. " at an " .. Key("Arcane Forge")
  .. ". At Honored with your faction's commerce reputation, buy the BoP formula for " .. Key("240 Merchant's Favor") .. ": " .. Key("Alynsia")
  .. " at Three Corners, Redridge Mountains (Alliance), or " .. Key("Beneris")
  .. " west of the Crossroads, The Barrens (Horde).\n\nMaterials: Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x8, Magenta Dye x4, Cerulean Dye x2, Star Wood x4",
  220606)
Route("Self-craft · Blacksmithing", "Blacksmithing 300, Master Forge. Plans: 120 Merchant’s Favor at Honored.",
  "The glaive binds on pickup; " .. Key("craft it yourself") .. " at a " .. Key("Master Forge")
  .. ". At Honored with your faction's commerce reputation, buy the BoP plans for " .. Key("120 Merchant's Favor") .. ": "
  .. Key("Stondry Darkhammer") .. " at Three Corners (Alliance) or " .. Key("Gor'mak")
  .. " west of the Crossroads (Horde).\n\nMaterials: Legionite Bar x15, Heavy Thorium Bar x8, Azerothium Bar x10, Torbernite x4, Death Lotus",
  250619)
Route("Crafted · Leatherworking", "Pattern: Golden Mantle of the Dawn.",
  "Look up the recipe in " .. Key("Leatherworking")
  .. ". Wowhead lists: Leatherworking: Pattern: Golden Mantle of the Dawn. Check the finished item's binding before commissioning it.",
  19058)
Route("Crafted · Leatherworking", "Might of the Timbermaw.",
  "Look up the recipe in " .. Key("Leatherworking")
  .. ". Wowhead lists: Might of the Timbermaw (Leatherworking): Rugged Leather x30, Powerful Mojo x2, Living Essence x4, Cured Rugged Hide x2, Rune Thread x2. Check the finished item's binding before commissioning it.",
  19044)
Route("Crafted · Leatherworking", "Warbear Woolies.",
  "Look up the recipe in " .. Key("Leatherworking")
  .. ". Wowhead lists: Warbear Woolies (Leatherworking): Rugged Leather x24, Warbear Leather x14, Rune Thread. Check the finished item's binding before commissioning it.",
  15065)
Route("Crafted · Leatherworking", "Mongoose Boots.",
  "Look up the recipe in " .. Key("Leatherworking")
  .. ". Wowhead lists: Mongoose Boots (Leatherworking): Rugged Leather x12, Essence of Air x6, Black Diamond x4, Cured Rugged Hide x2, Rune Thread x4. Check the finished item's binding before commissioning it.",
  18506)
Route("Crafted · Leatherworking", "Skulker's Leather Waistguard.",
  "Look up the recipe in " .. Key("Leatherworking")
  .. ". Wowhead lists: Skulker's Leather Waistguard (Leatherworking): Rugged Leather x12, Cured Thick Hide x4, Pristine Hide x10, Heavy Silken Thread x2, Spider's Silk x8, Pristine Leather x5. Check the finished item's binding before commissioning it.",
  252474)
Route("Crafted · Enchanting", "Molten Heart of the Mountain.",
  "Look up the recipe in " .. Key("Enchanting")
  .. ". Wowhead lists: Molten Heart of the Mountain (Enchanting): Blood of the Mountain, Essence of Earth, Small Brilliant Shard x3. Check the finished item's binding before commissioning it.",
  249470)
Route("Boss drop · Blackmaw Hold", "Blackmaw Behemoth (Azshara); kill Clawbert first.",
  "Enter " .. Key("Blackmaw Hold") .. " via the furbolg tunnel in Azshara (38.7, 33.4). In the chamber above the drop to Varrox Bleakhoof, kill "
  .. Key("Clawbert") .. " first so he cannot heal the Behemoth. Kill and loot " .. Key("Blackmaw Behemoth") .. ". Not a quest reward.",
  280065)
Route("Boss drop · Blackmaw Hold", "Unbound Spirit (Azshara); trigger the encounter with Elder Bramblesnap.",
  "Talk to " .. Key("Elder Bramblesnap") .. " in the side chamber inside Blackmaw Hold. Kill each of the three " .. Key("Profane Totems")
  .. " as it becomes vulnerable and handle the adds. Then kill and loot " .. Key("Unbound Spirit") .. ".",
  280071)
Route("Quest · Azshara (Alliance)", "Your Final Reward: follow Commander Truesong and Saria Fairmoon’s chain.",
  "Start " .. Quest("Making Contact") .. " with " .. Key("Commander Truesong") .. ", Talrendis Point (11.8, 78.4). If needed, finish "
  .. Quest("Slay the Spitelash") .. " first. Find " .. Key("Saria Fairmoon") .. " on the Shattered Strand and follow her chain through "
  .. Quest("A Monumental Task") .. ". On " .. Quest("Your Final Reward") .. ", finish the event and choose the tablet at "
  .. Key("Saria's Knapsack") .. " (49.4, 41.8). " .. Quest("Highborne Tablets") .. " is an earlier step, not the reward.",
  260205)
Route("Quest · Azshara", "Deadliest Catch: Berdun Cliffbrew (Alliance) or Kurll (Horde).",
  "Alliance: start at " .. Key("Berdun Cliffbrew") .. ", Talrendis Point (12.6, 77.4). Follow " .. Quest("Home on the Range") .. " and "
  .. Quest("Winter Frontier Fishery") .. " to " .. Quest("Deadliest Catch") .. ".\n\nHorde: see " .. Key("Kurll")
  .. ", Valormok (21.8, 52.1). If " .. Quest("Deadliest Catch")
  .. " is missing, check the equivalent chain; the exact unlock for Horde is not confirmed.\n\nKill an elite " .. Key("Mammoth Shark")
  .. " in deep Azshara coastal water (one search point: 81.6, 78.7). Loot a " .. Item("Mammoth Shark Steak")
  .. "; this is not a fishing catch. Return and choose the gloves.",
  260211)
Route("Quest · Shaper’s Terrace", "Mapping the Way Forward (Alliance) or The Dark Crystal (Horde).",
  "Enter " .. Key("Shaper's Terrace") .. " from northern Un'Goro Crater (48.1, 6.1).\n\nAlliance: take " .. Quest("Mapping the Way Forward")
  .. " from " .. Key("Curator Thorius") .. ", Hall of Explorers, Ironforge. Use the " .. Item("Cartographer's Kit")
  .. " at the Western Gates, Unearthed Stone Watcher, Regrowth Vestibule, Pillar of Assimilation and Achromatic Crystal.\n\nHorde: take "
  .. Quest("The Dark Crystal") .. " from " .. Key("Master Apothecary Faranell") .. ", Apothecarium, Undercity. Pick up a "
  .. Item("Drained Crystal Fragment") .. " beside the Achromatic Crystal.\n\nReturn to your giver and choose the trident.",
  279910)
Route("Quest · Plaguelands", "In Dreams: start Tirion Fordring’s chain in the Eastern Plaguelands.",
  "Start with " .. Key("Tirion Fordring")
  .. " by the Thondroril River (7.6, 43.7). Complete his three opening quests and follow the chain through " .. Quest("Of Love and Family")
  .. " (retrieve the painting from Stratholme's Scarlet Bastion).\n\nFor " .. Quest("Scarlet Subterfuge") .. ", take Myranda's disguise to "
  .. Key("Highlord Taelan Fordring") .. " at Mardenholde Keep, Hearthglen. Accept " .. Quest("In Dreams")
  .. ", escort Taelan and stay through the scripted scene. Turn in to " .. Key("Lord Tirion Fordring")
  .. " on the road and choose the reward shown.",
  15411, 15418)
Route("Quest · Dire Maul East", "Lethtendris’s Web: Latronicus Moonspear (Alliance) or Talo Thornhoof (Horde).",
  "Pick up " .. Quest("Lethtendris's Web") .. " in Feralas from " .. Key("Latronicus Moonspear") .. " at Feathermoon Stronghold (Alliance) or "
  .. Key("Talo Thornhoof") .. " at Camp Mojache (Horde). Kill " .. Key("Lethtendris") .. " in Dire Maul East and bring back her web. Choose "
  .. Item("Warpwood Bracers") .. ", not Satyrhide Armbands.",
  270124)
Route("Quest · Dire Maul West", "The Treasure of the Shen’dralar: chest below the Athenaeum stairs.",
  "Take " .. Quest("The Madness Within") .. " from " .. Key("Shen'dralar Ancient")
  .. " in Dire Maul West. Clear the guardians at all five pylons, kill " .. Key("Immol'thar") .. ", then " .. Key("Prince Tortheldrin")
  .. ". Return to the Ancient for " .. Quest("The Treasure of the Shen'dralar") .. " and choose " .. Item("Bonecrusher")
  .. " at the chest below the Athenaeum stairs. The guide links two quest records; use the in-game quest offered to you.",
  18420)
Route("Quest · Upper Blackrock Spire", "General Drakkisath’s Demise (Alliance) or For The Horde! (Horde).",
  "Alliance: loot " .. Item("General Drakkisath's Command") .. " from " .. Key("Overlord Wyrmthalak") .. " in Lower Blackrock Spire. Take it to "
  .. Key("Marshal Maxwell") .. " at Morgan's Vigil, Burning Steppes, and accept " .. Quest("General Drakkisath's Demise")
  .. ". Kill Drakkisath in Upper Blackrock Spire and return to Maxwell.\n\nHorde: start " .. Quest("Warlord's Command") .. " with "
  .. Key("Warlord Goretooth") .. " in Kargath and follow " .. Quest("Eitrigg's Wisdom") .. " to " .. Quest("For The Horde!") .. ". Bring "
  .. Item("Head of Rend Blackhand") .. " from UBRS to " .. Key("Thrall") .. " in Orgrimmar.\n\nChoose " .. Item("Blackhand's Breadth")
  .. " instead of the other trinket rewards.",
  13965)
Route("Quest exchange · Darkmoon Faire", "Gelvas Grimegate: trade 1,200 Darkmoon Faire Prize Tickets.",
  "When the " .. Key("Darkmoon Faire") .. " is open, bring " .. Item("1,200 Darkmoon Faire Prize Tickets") .. " to " .. Key("Gelvas Grimegate")
  .. " and choose " .. Quest("1200 Tickets - Amulet of the Darkmoon")
  .. ". Check this month's Faire location before collecting or turning in tickets.",
  19491)
Route("Quest · Alterac Valley", "Korrak or Hero quest reward; check your faction’s Alterac Valley quest giver.",
  "WoWTBC.gg names " .. Quest("The Legend of Korrak") .. ", " .. Quest("Korrak the Bloodrager") .. ", " .. Quest("Hero of the Stormpike")
  .. " and " .. Quest("Hero of the Frostwolf") .. ". Check the available quests and reward preview at your faction's " .. Key("Alterac Valley")
  .. " entrance. Choose the spear instead of the other weapons. The live unlock variant is not confirmed.",
  19106)
Route("Quest · The Hinterlands (Alliance)", "Saving Sharpbeak: Gryphon Master Talonaxe, Aerie Peak.",
  "Follow " .. Key("Gryphon Master Talonaxe") .. "'s chain at Aerie Peak to " .. Quest("Saving Sharpbeak")
  .. ". The rescue is at Jintha'Alor in the Hinterlands. Check the turn-in reward list and choose the item shown, not the other alternative.",
  270275, 9652)
Route("Quest · The Hinterlands (Horde)", "Job Opening: Guard Captain of Revantusk Village.",
  "Pick up " .. Quest("Job Opening: Guard Captain of Revantusk Village") .. " from the " .. Key("Call to Arms! notice")
  .. " at Revantusk Village (79.1, 79.0), not from an NPC. Defeat 20 each of the four listed Vilebranch troll types in Jintha'Alor, then return to "
  .. Key("Primal Torntusk") .. " for the rune.",
  19120)
Route("Quest · Felwood (Alliance)", "Ancient Spirit: rescue Arei after A Final Blow.",
  "Start the corrupted-water chain with " .. Key("Greta Mosshoof") .. " at Emerald Sanctuary, Felwood. After " .. Quest("A Final Blow")
  .. ", find " .. Key("Arei") .. " in Irontree Woods and escort him on " .. Quest("Ancient Spirit") .. ". Choose the mantle at turn-in.",
  11874)
Route("Class quest · Druid", "A Better Ingredient: Torwa Pathfinder, Un’Goro Crater.",
  "Start " .. Quest("Torwa Pathfinder") .. " at level 50 with " .. Key("Torwa Pathfinder")
  .. " near the Tanaris entrance to Un'Goro Crater. Follow his Druid chain to " .. Quest("A Better Ingredient")
  .. ", then loot the required item from " .. Key("Atal'alarion") .. " in the Temple of Atal'Hakkar. Return to Torwa and choose "
  .. Item("Grizzled Pelt") .. " over his other rewards.",
  22274)
Route("Quest · Blackmaw Hold", "Blackmaw Reclamation: Gatekeeper Rageroar near Ursolan, Azshara.",
  "At " .. Key("Neutral with Timbermaw Hold") .. ", begin the chain with " .. Key("Ekkal") .. " (41.9, 38.9). After "
  .. Quest("Blackmaw Counter-Offensive") .. ", get " .. Quest("Blackmaw Reclamation") .. " from " .. Key("Gatekeeper Rageroar")
  .. " (42.1, 20.2). Kill " .. Key("Varrox Bleakhoof") .. " in Blackmaw Hold, bring his head back and choose the ring.",
  260219)
Route("Quest · Mount Hyjal", "Bait the Beast: Fayran Elthas, Mount Hyjal.",
  "Follow " .. Key("Fayran Elthas") .. "'s chain through " .. Quest("Drum Up Trouble") .. ", and finish " .. Quest("Twisted Tools") .. " and "
  .. Quest("A Thorn in the Paw") .. ". For " .. Quest("Bait the Beast")
  .. ", take a haunch from a Nightsaber Guardian and use it on the summit's northern ridge. Kill " .. Key("Ghansurok")
  .. "; bring its heart to Fayran (68.7, 46.8).",
  275708)
Route("Quest · Blasted Lands (Horde)", "Vek’zol: final step of the Betrayed chain.",
  "Follow " .. Quest("Betrayed") .. " through " .. Quest("Sin'dorei Tome of Summoning") .. ". Take " .. Quest("Vek'zol") .. " from "
  .. Key("Zevrost")
  .. ", Orgrimmar (48.2, 45.4). Use the tome at the Altar of Storms, Blasted Lands, then bring Vek'zol's heart back to Zevrost and choose the belt.",
  260196)
Route("Quest · Greater Friend of the Library", "Follow Friend of the Library to the pendant reward step.",
  "Check " .. Quest("Friend of the Library") .. " and its upgrade quests. The " .. Quest("Greater Friend of the Library")
  .. " reward record offers " .. Item("Artifact Seeker's Pendant")
  .. "; check the reward preview before turning in. The faction-specific unlock path is not fully confirmed.",
  277202)
Route("Quest · Blackrock Depths (Alliance)", "The Princess’s Surprise: keep Princess Moira alive.",
  "Start " .. Quest("The Smoldering Ruins of Thaurissan") .. " with " .. Key("Royal Historian Archesonus") .. ", Ironforge. Follow "
  .. Quest("Kharan's Tale") .. " and the rescue steps. On " .. Quest("The Fate of the Kingdom") .. ", kill " .. Key("Emperor Dagran Thaurissan")
  .. " but keep Moira alive and speak to her afterward. Turn in " .. Quest("The Princess's Surprise") .. " to " .. Key("King Magni Bronzebeard")
  .. ", Ironforge, and choose " .. Item("Magni's Will") .. ".",
  12548)
Route("Trash drop · Alcaz Prison", "Alcaz Prison trash (Dustwallow Marsh); BoE.",
  "Wowhead and Forever drop records place the chest on " .. Key("Alcaz Prison trash")
  .. ". The piece binds on equip, so check the Auction House too.",
  287020)
Route("Boss drop · Blackrock Depths", "Princess Moira Bronzebeard, Imperial Seat.",
  "In the final throne room of " .. Key("Blackrock Depths") .. ", the Forever drop record names " .. Key("Princess Moira Bronzebeard")
  .. ". If someone is doing the princess rescue quest, their objective requires keeping her alive; agree on the route before pulling.",
  12553)
Route("Chest · Blackrock Depths", "Chest of the Seven after the Summoners’ Tomb encounter.",
  "Defeat the seven Dark Iron dwarves in the " .. Key("Summoners' Tomb") .. ", then loot the " .. Key("Chest of the Seven")
  .. ". WoWTBC.gg names Anger'rel, one of the Seven.",
  11925)
Route("Chest · Blackrock Depths", "Wowhead: Secret Safe in the Black Vault.",
  "Start with the " .. Key("Secret Safe")
  .. " in Blackrock Depths' Black Vault; Wowhead names the safe, while WoWTBC.gg lists trash. The current item record did not verify both routes.",
  22255)
Route("Tribute chest · Dire Maul North", "Complete a Tribute run and loot the Gordok Tribute chest.",
  "Skip the other guards and bosses on a " .. Key("Dire Maul North Tribute run") .. ". Kill " .. Key("King Gordok")
  .. " without killing Cho'Rush, then talk to " .. Key("Mizzle the Crafty") .. " and loot the Tribute chest.",
  18537, 18500)
Route("Summoned boss · Upper Blackrock Spire", "Lord Valthalak; bring a player with the Tier 0.5 summon.",
  "In Upper Blackrock Spire, use the " .. Item("Brazier of Beckoning") .. " in The Beast's room to summon " .. Key("Lord Valthalak")
  .. ". Arrange the summon with a player at the appropriate " .. Key("Tier 0.5 quest stage")
  .. " or with the later reusable brazier; this boss does not spawn on a normal clear.",
  22337, 22340)
Route("Boss drop · Shaper’s Terrace", "Bolt, in the Bolt and Vitrix encounter.",
  "Enter " .. Key("Shaper's Terrace") .. " from northern Un'Goro Crater. Kill and loot " .. Key("Bolt") .. " in the Bolt and Vitrix encounter.",
  280032)
Route("Elite drop · Krol’dok Stronghold", "Twilight Outrider, Krol’dok Stronghold.",
  "Farm " .. Key("Twilight Outriders") .. " inside " .. Key("Krol'dok Stronghold")
  .. " in the Riverglades. The Forever drop record lists these elites for this item.",
  287010)
Route("Drop · Upper Blackrock Spire", "Warchief Rend Blackhand.",
  "Loot " .. Key("Warchief Rend Blackhand") .. " in " .. Key("Upper Blackrock Spire") .. ".",
  12587)
Route("Drop · Blackrock Depths · Grim Guzzler", "Hurley Blackbreath.",
  "Loot " .. Key("Hurley Blackbreath") .. " in " .. Key("Blackrock Depths · Grim Guzzler") .. ".",
  11735)
Route("Drop · Stratholme · Undead side", "The Unforgiven.",
  "Loot " .. Key("The Unforgiven") .. " in " .. Key("Stratholme · Undead side") .. ".",
  13404)
Route("Drop · Blackrock Depths · Black Vault", "Warder Stilgiss.",
  "Loot " .. Key("Warder Stilgiss") .. " in " .. Key("Blackrock Depths · Black Vault") .. ".",
  22241)
Route("Drop · Scholomance", "Ras Frostwhisper.",
  "Loot " .. Key("Ras Frostwhisper") .. " in " .. Key("Scholomance") .. ".",
  14503)
Route("Drop · Stratholme · Undead side", "Baron Rivendare.",
  "Loot " .. Key("Baron Rivendare") .. " in " .. Key("Stratholme · Undead side") .. ".",
  13340)
Route("Drop · Blackrock Depths · Detention Block", "High Interrogator Gerstahn.",
  "Loot " .. Key("High Interrogator Gerstahn") .. " in " .. Key("Blackrock Depths · Detention Block") .. ".",
  11626)
Route("Drop · Upper Blackrock Spire", "General Drakkisath.",
  "Loot " .. Key("General Drakkisath") .. " in " .. Key("Upper Blackrock Spire") .. ".",
  22269)
Route("Drop · Scholomance", "Darkmaster Gandling.",
  "Loot " .. Key("Darkmaster Gandling") .. " in " .. Key("Scholomance") .. ".",
  13944)
Route("Drop · Dire Maul West", "Prince Tortheldrin.",
  "Loot " .. Key("Prince Tortheldrin") .. " in " .. Key("Dire Maul West") .. ".",
  18375)
Route("Drop · Blackrock Depths · Imperial Seat", "Emperor Dagran Thaurissan.",
  "Loot " .. Key("Emperor Dagran Thaurissan") .. " in " .. Key("Blackrock Depths · Imperial Seat") .. ".",
  22204)
Route("Drop · Lower Blackrock Spire", "Quartermaster Zigris.",
  "Loot " .. Key("Quartermaster Zigris") .. " in " .. Key("Lower Blackrock Spire") .. ".",
  13252)
Route("Drop · Zul’Farrak", "Zerillis.",
  "Loot " .. Key("Zerillis") .. " in " .. Key("Zul’Farrak") .. ". This is a rare spawn; it may not be up in every run.",
  12470)
Route("Drop · Lower Blackrock Spire", "Overlord Wyrmthalak.",
  "Loot " .. Key("Overlord Wyrmthalak") .. " in " .. Key("Lower Blackrock Spire") .. ".",
  22321)
Route("Drop · Blackrock Depths · Imperial Seat", "Emperor Dagran Thaurissan.",
  "Loot " .. Key("Emperor Dagran Thaurissan") .. " in " .. Key("Blackrock Depths · Imperial Seat") .. ".",
  11815)
Route("Drop · Blackrock Depths", "Lord Roccor.",
  "Loot " .. Key("Lord Roccor") .. " in " .. Key("Blackrock Depths") .. ".",
  22397)
Route("Drop · Stratholme · Undead side", "Stonespine.",
  "Loot " .. Key("Stonespine") .. " in " .. Key("Stratholme · Undead side") .. ". This is a rare spawn; it may not be up in every run.",
  13397)
Route("Trash drop · Stratholme", "Drops from dungeon trash, not a specific boss.",
  "Clear " .. Key("Stratholme") .. " trash. The guides list a zone or trash drop rather than a boss.",
  18736)
Route("Random world drop · Level 50+", "Check the Auction House for this base item with the “of the Tiger” roll.",
  "Wowhead labels this a level 50+ " .. Item("of the Tiger")
  .. " green and links this exact base item. Search the Auction House or loot high-level enemies; do not buy a different roll.",
  15439, 10263, 10267, 10264, 10256, 10260, 10259, 10152, 15435, 12048, 12017)
Route("Random world drop", "Check the Auction House; no specific boss is listed.",
  "The guides list this as a " .. Key("world drop") .. ", not a targeted boss farm. Check the Auction House for the named item.",
  13120)
Route("Random world drop", "Check the Auction House; no specific boss is listed.",
  "The guides list this as a " .. Key("world drop") .. ", not a targeted boss farm. Check the Auction House for the named item.",
  13089)
Route("Random world drop", "Check the Auction House; no specific boss is listed.",
  "The guides list this as a " .. Key("world drop") .. ", not a targeted boss farm. Check the Auction House for the named item.",
  2246)
Route("Quest · Dire Maul North", "Unfinished Gordok Business: Captain Kromcrush on a Tribute run.",
  "Spare " .. Key("Captain Kromcrush") .. " and kill " .. Key("King Gordok") .. " to become king. Speak to Kromcrush for "
  .. Quest("Unfinished Gordok Business") .. "; retrieve the " .. Item("Gauntlet of Gordok Might")
  .. " from Dire Maul West, then return to him and choose the leather gloves.",
  18368)
Route("Quest · Dire Maul Athenaeum", "Falrin’s Vendetta: collect 25 Ogre Warbeads.",
  "During the Tier 0.5 chain, follow " .. Quest("Anthion's Old Friend") .. " to " .. Key("Falrin Treeshaper")
  .. " in the Dire Maul Athenaeum. For " .. Quest("Falrin's Vendetta") .. ", collect 25 " .. Item("Ogre Warbeads")
  .. " from ogres in Dire Maul or Blackrock Spire, and return to Falrin for the reward.",
  22150)
Route("Quest · Tanaris", "Rescue OOX-17/TN!: find the distress beacon, then escort the robot.",
  "Loot " .. Item("OOX-17/TN Distress Beacon") .. " in Tanaris and find the " .. Key("Homing Robot OOX-17/TN")
  .. ". Activate it and escort it to safety for " .. Quest("Rescue OOX-17/TN!") .. ".",
  270102)
Route("Quest exchange · Darkmoon Faire", "Complete a Darkmoon Elementals Deck and turn it in at the Faire.",
  "Assemble the " .. Item("Elementals Deck")
  .. " from the Ace through Eight of Elementals. Use the deck to start its quest and hand it in at the " .. Key("Darkmoon Faire")
  .. " for the trinket.",
  19289)

Route("Quest · Winterspring", "Breastplate of Bloodthirst: Malyfous's Catalogue in Everlook.",
  "After killing The Beast in Upper Blackrock Spire, complete " .. Quest("Finkle Einhorn, At Your Service!")
  .. ". Read " .. Key("Malyfous's Catalogue (Everlook, 61.0, 38.8)") .. " for " .. Quest("Breastplate of Bloodthirst")
  .. ". Give Malyfous Darkhammer 1 Pristine Hide of the Beast, 10 Frayed Abomination Stitchings, 5 Arcanite Bars, 5 Skin of Shadow and " .. Key("50 gold") .. ".", 12757)
Route("Raid quest · Onyxia's Lair", "Turn in the Head of Onyxia and choose the pendant.",
  "Start the quest from the " .. Item("Head of Onyxia") .. ". Finish " .. Quest("For All To See") .. " with "
  .. Key("Overlord Runthak in Orgrimmar") .. " or " .. Quest("Celebrating Good Times") .. " with " .. Key("Major Mattingly in Stormwind")
  .. ". Choose the tooth pendant, not the blood talisman.", 18404)

addonTable.BiSGuides["druid-feral-dps"] = {
  class = "DRUID", className = "Druid", spec = "Feral DPS", rangedSlot = "Idols",
  wowhead = {
    guide = "https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-dps",
    author = "Lexolas", updated = "2026-12-18", patch = "1.60.1",
    acquisition = acquisition,
    reals = {[272396] = 100, [272408] = 75, [272414] = 75, [272427] = 50, [272437] = 125},
    slots = {
      {label = "Head", note = "Eye of Rend is Wowhead’s cheaper recommendation, slightly behind the other top head picks.", rows = {
        {"BiS", "End of Tier 0.5 Questchain", {{226792, "Feralheart Cap"}}},
        {"Alternative BiS", "Leatherworking: Pattern: Outlaw's Collar", {{279253, "Outlaw's Collar"}}},
        {"Alternative BiS", "Upper Blackrock Spire: Warchief Rend Blackhand", {{12587, "Eye of Rend"}}},
        {"Great", "Random World Drop", {{15439, "Supreme Crown of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Good", "Blackrock Depths: Chest of The Seven", {{11925, "Ghostshroud"}}},
        {"Option", "Blackrock Depths: Hurley Blackbreath", {{11735, "Ragefury Eyepatch"}}},
        {"Option", "Stratholme: The Unforgiven", {{13404, "Mask of the Unforgiven"}}},
      }},
      {label = "Shoulders", note = "Theramore Pauldrons lead; Dark Warder’s Pauldrons avoid the reputation grind.", rows = {
        {"BiS", "Exalted with Theramore Expeditionary Force/Darkspear Raiders (Darkspear Islands)", {{271955, "Theramore Pauldrons", faction = "Alliance"}}},
        {"Great", "Exalted with The League of Arathor/The Defilers (Arathi Basin)", {{20059, "Highlander's Leather Shoulders", faction = "Alliance"}}},
        {"Great", "Blackrock Depths: Warder Stilgiss", {{22241, "Dark Warder's Pauldrons"}}},
        {"Good", "Random World Drop", {{10263, "Adventurer's Shoulders of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Good", "Scholomance: Ras Frostwhisper", {{14503, "Death's Clutch"}}},
        {"Good", "Tier 0.5 Questchain", {{226790, "Feralheart Epaulets"}}},
        {"Option", "Leatherworking: Pattern: Golden Mantle of the Dawn", {{19058, "Golden Mantle of the Dawn"}}},
        {"Option", "Ancient Spirit", {{11874, "Clouddrift Mantle", faction = "Alliance"}}},
      }},
      {label = "Back", note = "Cape of the Black Baron leads; Wowhead’s Great picks are close.", rows = {
        {"BiS", "Stratholme: Baron Rivendare", {{13340, "Cape of the Black Baron"}}},
        {"Great", "Blackrock Depths: High Interrogator Gerstahn", {{11626, "Blackveil Cape"}}},
        {"Great", "Pix Xizzix; 75 Tarnished Undermine Real", {{272414, "Howler's Furs"}}},
        {"Great", "Exalted with The League of Arathor/The Defilers (Arathi Basin)", {{20073, "Cloak of the Honor Guard", faction = "Alliance"}}},
        {"Great", "Random World Drop", {{10267, "Masterwork Cape of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Good", "Upper Blackrock Spire; General Drakkisath", {{22269, "Shadow Prowler's Cloak"}}},
        {"Good", "Upper Blackrock Spire; Lord Valthalak (T0.5 Summon Item Required)", {{22337, "Shroud of Domination"}}},
      }},
      {label = "Chest", note = "Timbermaw Tunic edges out Dawn Armor; both crafted pieces lead the alternatives.", rows = {
        {"BiS", "Leatherworking: Pattern: Timbermaw Tunic", {{252484, "Timbermaw Tunic"}}},
        {"Alternative BiS", "Leatherworking: Pattern: Dawn Armor", {{252483, "Dawn Armor"}}},
        {"Great", "End of Tier 0.5 Questchain", {{226795, "Feralheart Tunic"}}},
        {"Great", "Random World Drop", {{10264, "Adventurer's Tunic of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Great", "Zone Drop (Alcaz Prison)", {{287020, "Defias Enforcer's Chest"}}},
        {"Great", "Scholomance: Darkmaster Gandling", {{13944, "Tombstone Breastplate"}}},
        {"Good", "A Better Ingredient", {{22274, "Grizzled Pelt"}}},
      }},
      {label = "Wrists", note = "Forest Stalker’s Bracers lead, but require Exalted. The Great picks are close.", rows = {
        {"BiS", "Exalted with Silverwing Sentinels/Warsong Outriders (Warsong Gulch)", {{19587, "Forest Stalker's Bracers"}}},
        {"Great", "Lethtendris's Web/Lethtendris's Web", {{270124, "Warpwood Bracers"}}},
        {"Great", "Random World Drop", {{10256, "Adventurer's Bracers of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Great", "Dire Maul West: Prince Tortheldrin", {{18375, "Bracers of the Eclipse"}}},
        {"Great", "Random World Drop", {{13120, "Deepfury Bracers"}}},
        {"Great", "Blackrock Depths: Emperor Dagran Thaurissan", {{22204, "Wristguards of Renown"}}},
        {"Great", "An Earnest Proposition/An Earnest Proposition", {{226788, "Feralheart Bands"}}},
      }},
      {label = "Hands", rows = {
        {"BiS", "Bryanna Embreeze (The Barrens), Theramore Expeditionary Force: Requires Exalted,", {{271948, "Theramore Gloves", faction = "Alliance"}}},
        {"Alternative BiS", "Timbermaw Brawlers (Leatherworking): Enchanted Leather x8, Powerful Mojo x6, Living Essence x6, Cured Rugged Hide x2, Ironweb Spider Silk x2", {{19049, "Timbermaw Brawlers"}}},
        {"Great", "Random World Drop", {{10260, "Adventurer's Gloves of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Great", "Deadliest Catch (Alliance) (Azshara) Deadliest Catch (Horde) (Azshara)", {{260211, "Panic Hands"}}},
      }},
      {label = "Waist", rows = {
        {"BiS", "Pix Xizzix (Stranglethorn Vale):", {{272396, "Shifter's Belt"}}},
        {"Great", "Might of the Timbermaw (Leatherworking): Rugged Leather x30, Powerful Mojo x2, Living Essence x4, Cured Rugged Hide x2, Rune Thread x2", {{19044, "Might of the Timbermaw"}}},
        {"Good", "Quartermaster Zigris (Blackrock Spire)", {{13252, "Cloudrunner Girdle"}}},
        {"Good", "Skulker's Leather Waistguard (Leatherworking): Rugged Leather x12, Cured Thick Hide x4, Pristine Hide x10, Heavy Silken Thread x2, Spider's Silk x8, Pristine Leather x5", {{252474, "Skulker's Leather Waistguard"}}},
        {"Good", "Random World Drop", {{10259, "Adventurer's Belt of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
      }},
      {label = "Legs", rows = {
        {"BiS", "Warbear Woolies (Leatherworking): Rugged Leather x24, Warbear Leather x14, Rune Thread", {{15065, "Warbear Woolies"}}},
        {"Great", "Kelm Hargunth (The Barrens), Warsong Outriders: Requires Exalted,", {{22740, "Outrider's Leather Pants", faction = "Horde"}}},
        {"Great", "Zone Drop (Stratholme)", {{18736, "Plaguehound Leggings"}}},
        {"Good", "Random World Drop", {{10152, "Mighty Leggings of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
      }},
      {label = "Feet", rows = {
        {"BiS", "Princess Moira Bronzebeard (Blackrock Depths)", {{12553, "Swiftwalker Boots"}}},
        {"Alternative BiS", "Random World Drop", {{15435, "Supreme Shoes of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Great", "Mongoose Boots (Leatherworking): Rugged Leather x12, Essence of Air x6, Black Diamond x4, Cured Rugged Hide x2, Rune Thread x4", {{18506, "Mongoose Boots"}}},
        {"Great", "Zerillis (Zul'Farrak)", {{12470, "Sandstalker Ankleguards"}}},
      }},
      {label = "Neck", rows = {
        {"BiS", "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:", {{19491, "Amulet of the Darkmoon"}}},
        {"Great", "In Dreams (Western Plaguelands)", {{15411, "Mark of Fordring"}}},
        {"Great", "Random World Drop", {{12048, "Prismatic Pendant of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Good", "Lord Valthalak (Blackrock Spire)", {{22340, "Pendant of Celerity"}}},
        {"Good", "Random World Drop", {{13089, "Skibi's Pendant"}}},
      }},
      {label = "Rings", rows = {
        {"BiS", "Stormpike Guard (Alliance): Requires Exalted, Frostwolf Clan (Horde): Requires Exalted,", {{19325, "Don Julio's Band"}}},
        {"BiS", "Pix Xizzix (Stranglethorn Vale):", {{272408, "Cutthroat's Signet"}}},
        {"Alternative BiS", "Illiyana Moonblaze (Ashenvale), Silverwing Sentinels: Requires Honored, / Kelm Hargunth (The Barrens), Warsong Outriders: Requires Honored,", {{19514, "Protector's Band", faction = "Alliance", source = "Illiyana Moonblaze (Ashenvale), Silverwing Sentinels: Requires Honored,"}, {19510, "Legionnaire's Band", faction = "Horde", source = "Kelm Hargunth (The Barrens), Warsong Outriders: Requires Honored,"}}},
        {"Great", "Random World Drop", {{12017, "Prismatic Band of the Tiger", suffix = " of the Tiger", bonus = 12727, publishedName = "Level 50+ \"of the Tiger\" Greens"}}},
        {"Good", "Secret Safe (Blackrock Depths)", {{22255, "Magma Forged Band"}}},
        {"Good", "Random World Drop", {{2246, "Myrmidon's Signet"}}},
      }},
      {label = "Trinkets", note = "Wowhead ranks trinkets with no biome or enemy-type bonus active.", rows = {
        {"BiS", "For The Horde! (Horde) (Blackrock Spire) General Drakkisath's Demise (Alliance) (Blackrock Spire)", {{13965, "Blackhand's Breadth"}}},
        {"BiS", "Blackmaw Behemoth (Blackmaw Hold)", {{280065, "Behemoth Bones"}}},
        {"Alternative BiS", "Unbound Spirit (Blackmaw Hold)", {{280071, "Flamebreak Talisman"}}},
        {"Alternative BiS", "Overlord Wyrmthalak (Blackrock Spire)", {{22321, "Heart of Wyrmthalak"}}},
        {"Alternative BiS", "Tribute Chest (Dire Maul)", {{18537, "Counterattack Lodestone"}}},
        {"Alternative BiS", "Saving Sharpbeak (Alliance) (The Hinterlands)/Job Opening: Guard Captain of Revantusk Village (Horde) (The Hinterlands)", {{270275, "Cleansed Vilebranch Medallion", faction = "Alliance", source = "Saving Sharpbeak (Alliance) (The Hinterlands)"}, {19120, "Rune of the Guard Captain", faction = "Horde", source = "Job Opening: Guard Captain of Revantusk Village (Horde) (The Hinterlands)"}}},
        {"Alternative BiS", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11815, "Hand of Justice"}}},
        {"Great", "Pix Xizzix (Stranglethorn Vale):", {{272437, "Adaptive Combat Assistant"}}},
        {"Great", "Bolt (The Shaper's Terrace)", {{280032, "Bolt's Charged Eyeball"}}},
        {"Great", "Your Final Reward (Azshara)", {{260205, "Highborne Research Tablet", faction = "Alliance"}}},
        {"Great", "Molten Heart of the Mountain (Enchanting): Blood of the Mountain, Essence of Earth, Small Brilliant Shard x3", {{249470, "Molten Heart of the Mountain"}}},
      }},
      {label = "2H Weapons", rows = {
        {"BiS", "Stormpike Guard (Alliance): Requires Exalted, Frostwolf Clan (Horde): Requires Exalted,", {{19323, "The Unstoppable Force"}}},
        {"Alternative BiS", "Legionite Glaive (Blacksmithing): Legionite Bar x15, Heavy Thorium Bar x8, Azerothium Bar x10, Torbernite x4, Death Lotus", {{250619, "Legionite Glaive"}}},
        {"Great", "Quest (Alterac Valley)", {{19106, "Ice Barbed Spear"}}},
        {"Great", "The Treasure of the Shen'dralar (Dire Maul) The Treasure of the Shen'dralar (Dire Maul)", {{18420, "Bonecrusher"}}},
        {"Great", "Mapping the Way Forward (Alliance) () The Dark Crystal (Horde) ()", {{279910, "Beastslayer's Trident"}}},
      }},
      {label = "Idols", rows = {
        {"BiS", "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x8, Magenta Dye x4, Cerulean Dye x2, Star Wood x4", {{220606, "Idol of the Dream"}}},
        {"Great", "Lord Roccor (Blackrock Depths)", {{22397, "Idol of Ferocity"}}},
        {"Great", "Pix Xizzix (Stranglethorn Vale):", {{272427, "Howling Idol"}}},
      }},
    },
    sets = {
      {name = "Recommended Pre-BiS", note = "Cat DPS without the Tier 0.5 chain; still targets Alterac Valley Exalted.", picks = {
        {"Head", "Head", {12587, "Eye of Rend"}, "Warchief Rend Blackhand (Blackrock Spire)"},
        {"Neck", "Neck", {19491, "Amulet of the Darkmoon"}, "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:"},
        {"Shoulders", "Shoulders", {22241, "Dark Warder's Pauldrons"}, "Warder Stilgiss (Blackrock Depths)"},
        {"Back", "Back", {13340, "Cape of the Black Baron"}, "Baron Rivendare (Stratholme)"},
        {"Chest", "Chest", {252484, "Timbermaw Tunic"}, "Timbermaw Tunic (Leatherworking): Enchanted Leather x6, Powerful Mojo x20, Living Essence x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20"},
        {"Wrist", "Wrists", {270124, "Warpwood Bracers"}, "Lethtendris's Web (Dire Maul)"},
        {"Hands", "Hands", {19049, "Timbermaw Brawlers"}, "Timbermaw Brawlers (Leatherworking): Enchanted Leather x8, Powerful Mojo x6, Living Essence x6, Cured Rugged Hide x2, Ironweb Spider Silk x2"},
        {"Waist", "Waist", {272396, "Shifter's Belt"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Legs", "Legs", {15065, "Warbear Woolies"}, "Warbear Woolies (Leatherworking): Rugged Leather x24, Warbear Leather x14, Rune Thread"},
        {"Feet", "Feet", {12553, "Swiftwalker Boots"}, "Zone Drop (Blackrock Depths)"},
        {"Ring 1", "Rings", {272408, "Cutthroat's Signet"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Ring 2", "Rings", {19325, "Don Julio's Band"}, "Stormpike Guard: Requires Exalted,"},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}, "General Drakkisath's Demise (Blackrock Spire)"},
        {"Trinket 2", "Trinkets", {280065, "Behemoth Bones"}, "Blackmaw Behemoth"},
        {"Main Hand", "2H Weapons", {19323, "The Unstoppable Force"}, "Stormpike Guard: Requires Exalted,"},
        {"Ranged", "Idols", {220606, "Idol of the Dream"}, "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x8, Magenta Dye x4, Cerulean Dye x2, Star Wood x4"},
      }},
      {name = "T0.5 BiS", note = "Cat DPS with Tier 0.5. Wowhead estimates about 1% more DPS than Recommended.", picks = {
        {"Head", "Head", {226792, "Feralheart Cap"}, "Vendor:"},
        {"Neck", "Neck", {19491, "Amulet of the Darkmoon"}, "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:"},
        {"Shoulders", "Shoulders", {226790, "Feralheart Epaulets"}, "Vendor:"},
        {"Back", "Back", {13340, "Cape of the Black Baron"}, "Baron Rivendare (Stratholme)"},
        {"Chest", "Chest", {252484, "Timbermaw Tunic"}, "Timbermaw Tunic (Leatherworking): Enchanted Leather x6, Powerful Mojo x20, Living Essence x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20"},
        {"Wrist", "Wrists", {226788, "Feralheart Bands"}, "An Earnest Proposition (Ironforge) Vendor:"},
        {"Hands", "Hands", {19049, "Timbermaw Brawlers"}, "Timbermaw Brawlers (Leatherworking): Enchanted Leather x8, Powerful Mojo x6, Living Essence x6, Cured Rugged Hide x2, Ironweb Spider Silk x2"},
        {"Waist", "Waist", {272396, "Shifter's Belt"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Legs", "Legs", {15065, "Warbear Woolies"}, "Warbear Woolies (Leatherworking): Rugged Leather x24, Warbear Leather x14, Rune Thread"},
        {"Feet", "Feet", {226794, "Feralheart Walkers"}, "Vendor:"},
        {"Ring 1", "Rings", {272408, "Cutthroat's Signet"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Ring 2", "Rings", {19325, "Don Julio's Band"}, "Vendor:"},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}, "General Drakkisath's Demise (Blackrock Spire)"},
        {"Trinket 2", "Trinkets", {280065, "Behemoth Bones"}, "Blackmaw Behemoth"},
        {"Main Hand", "2H Weapons", {19323, "The Unstoppable Force"}, "Vendor:"},
        {"Ranged", "Idols", {220606, "Idol of the Dream"}, "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x8, Magenta Dye x4, Cerulean Dye x2, Star Wood x4"},
      }},
      {name = "True BiS", note = "Wowhead’s highest-throughput set, with longer reputation grinds.", picks = {
        {"Head", "Head", {226792, "Feralheart Cap"}, "Vendor:"},
        {"Neck", "Neck", {19491, "Amulet of the Darkmoon"}, "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:"},
        {"Shoulders", "Shoulders", {271955, "Theramore Pauldrons", faction = "Alliance"}, "Bryanna Embreeze (The Barrens), Theramore Expeditionary Force (Exalted):"},
        {"Back", "Back", {13340, "Cape of the Black Baron"}, "Baron Rivendare (Stratholme)"},
        {"Chest", "Chest", {252484, "Timbermaw Tunic"}, "Timbermaw Tunic (Leatherworking): Enchanted Leather x6, Powerful Mojo x20, Living Essence x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20"},
        {"Wrist", "Wrists", {19587, "Forest Stalker's Bracers"}, "Vendor:"},
        {"Hands", "Hands", {271948, "Theramore Gloves", faction = "Alliance"}, "Bryanna Embreeze (The Barrens), Theramore Expeditionary Force (Exalted):"},
        {"Waist", "Waist", {272396, "Shifter's Belt"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Legs", "Legs", {15065, "Warbear Woolies"}, "Warbear Woolies (Leatherworking): Rugged Leather x24, Warbear Leather x14, Rune Thread"},
        {"Feet", "Feet", {15435, "Supreme Shoes of the Tiger", suffix = " of the Tiger"}, "Zone Drop (Winterspring)"},
        {"Ring 1", "Rings", {272408, "Cutthroat's Signet"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Ring 2", "Rings", {19325, "Don Julio's Band"}, "Vendor:"},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}, "General Drakkisath's Demise (Blackrock Spire)"},
        {"Trinket 2", "Trinkets", {280065, "Behemoth Bones"}, "Blackmaw Behemoth"},
        {"Main Hand", "2H Weapons", {19323, "The Unstoppable Force"}, "Vendor:"},
        {"Ranged", "Idols", {220606, "Idol of the Dream"}, "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x8, Magenta Dye x4, Cerulean Dye x2, Star Wood x4"},
      }},
      {name = "Hybrid BiS", note = "Cat DPS with some tanking: more stamina and armor, about 4% below Recommended.", picks = {
        {"Head", "Head", {226801, "Feralheart Faceguard"}, "Vendor:"},
        {"Neck", "Neck", {19491, "Amulet of the Darkmoon"}, "1200 Tickets - Amulet of the Darkmoon Gelvas Grimegate:"},
        {"Shoulders", "Shoulders", {226798, "Feralheart Pauldrons"}, "Vendor:"},
        {"Back", "Back", {13397, "Stoneskin Gargoyle Cape"}, "Stonespine (Stratholme)"},
        {"Chest", "Chest", {226804, "Feralheart Armor"}, "Vendor:"},
        {"Wrist", "Wrists", {226796, "Feralheart Wristguards"}, "An Earnest Proposition (Ironforge) Vendor:"},
        {"Hands", "Hands", {19049, "Timbermaw Brawlers"}, "Timbermaw Brawlers (Leatherworking): Enchanted Leather x8, Powerful Mojo x6, Living Essence x6, Cured Rugged Hide x2, Ironweb Spider Silk x2"},
        {"Waist", "Waist", {272396, "Shifter's Belt"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Legs", "Legs", {226799, "Feralheart Legguards"}, "Vendor:"},
        {"Feet", "Feet", {226803, "Feralheart Treads"}, "Vendor:"},
        {"Ring 1", "Rings", {272408, "Cutthroat's Signet"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Ring 2", "Rings", {19325, "Don Julio's Band"}, "Vendor:"},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}, "General Drakkisath's Demise (Blackrock Spire)"},
        {"Trinket 2", "Trinkets", {280065, "Behemoth Bones"}, "Blackmaw Behemoth"},
        {"Main Hand", "2H Weapons", {19323, "The Unstoppable Force"}, "Vendor:"},
        {"Ranged", "Idols", {220606, "Idol of the Dream"}, "Idol of the Dream (Enchanting): Large Brilliant Shard x2, Greater Eternal Essence x4, Illusion Dust x6, Viridian Dye x8, Magenta Dye x4, Cerulean Dye x2, Star Wood x4"},
      }},
    },
  },
}
