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
local tierStart = "At level 58, start " .. Quest("An Earnest Proposition") .. " with "
  .. Key("Deliana (Ironforge, 43.6, 52.7)") .. " or " .. Key("Mokvar (Orgrimmar, 35.0, 38.3)") .. ". "
Route("Tier 0.5 quest · Stage 1", "An Earnest Proposition: exchange Wildheart Bracers.",
  tierStart .. "Bring " .. Item("Wildheart Bracers") .. ", " .. Key("20 gold")
  .. " and 15 Winterspring Blood Samples (Alliance) or Silithus Venom Samples (Horde). Choose Restoration Bindings or Balance Wraps for the listed piece.",
  226782, 226775)
Route("Tier 0.5 quest · Stage 2", "Just Compensation: exchange Wildheart Belt and Gloves.",
  tierStart .. "After the bracer step, follow " .. Quest("A Supernatural Device") .. " to " .. Key("Mux Manascrambler")
  .. " in Gadgetzan for the Ghost Revealer. For " .. Quest("Just Compensation") .. ", hand in "
  .. Item("Wildheart Belt and Wildheart Gloves") .. " to Deliana or Mokvar. Choose the Mender's bundle for Restoration, or the Balance bundle for Feralheart Hands.",
  226780, 226784, 226777)
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: exchange Wildheart Boots, Kilt and Spaulders.",
  tierStart .. "After " .. Quest("Just Compensation") .. ", use the Ghost Revealer outside Stratholme to find "
  .. Key("Anthion Harmon") .. ". Complete his timed rescue and later steps, including " .. Quest("The Challenge")
  .. " in Blackrock Depths. On " .. Quest("Anthion's Parting Words") .. ", return to your city quest giver with "
  .. Item("Wildheart Boots, Wildheart Kilt and Wildheart Spaulders") .. ". Choose the Mender's bundle for Restoration or the Balance bundle for Galoshes.",
  226781, 226785, 226787, 226774)
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: exchange Wildheart Cowl and Vest.",
  tierStart .. "Finish the earlier upgrades and follow " .. Key("Bodley") .. " through the final stage, including "
  .. Quest("Mea Culpa, Lord Valthalak") .. " in Upper Blackrock Spire. Buy the Hallowed Brazier at "
  .. Key("Honored with Argent Dawn") .. ". For " .. Quest("Saving the Best for Last") .. ", hand in "
  .. Item("Wildheart Cowl and Wildheart Vest") .. ". Choose the Mender's bundle for Restoration or the Balance bundle for Feralheart Cowl.",
  226783, 226786, 226773)
Route("Reals vendor · Booty Bay", "Pix Xizzix, Booty Bay (Stranglethorn Vale).",
  "At level 60, find " .. Key("Pix Xizzix") .. " in Booty Bay (28.4, 75.8). Buy with " .. Item("Tarnished Undermine Reals")
  .. " from endgame dungeon bosses or Pix's weekly quest. Only one Undermine trinket can be equipped at a time.",
  272398, 272407, 272413, 272429, 272438, 272439)
Route("PvP vendor · Warsong Gulch", "Honored with Silverwing Sentinels (Alliance).",
  "Earn Warsong Gulch reputation to " .. Key("Honored") .. ", then buy from " .. Key("Illiyana Moonblaze")
  .. " outside the battleground entrance in Silverwing Grove, Ashenvale (61.5, 83.8). The Horde equivalent is Battle Healer's Cloak.",
  19530)
Route("PvP vendor · Warsong Gulch", "Honored with Warsong Outriders (Horde).",
  "Earn Warsong Gulch reputation to " .. Key("Honored") .. ", then buy from " .. Key("Kelm Hargunth")
  .. " outside the battleground entrance in northern Barrens. The Alliance equivalent is Caretaker's Cape.",
  19526)
Route("PvP vendor · Warsong Gulch", "Exalted with your Warsong Gulch faction.",
  "Reach " .. Key("Exalted") .. " with Silverwing Sentinels (Alliance) or Warsong Outriders (Horde). Buy from "
  .. Key("Illiyana Moonblaze (Silverwing Grove, Ashenvale)") .. " or " .. Key("Kelm Hargunth (northern Barrens)") .. ".",
  19595)
Route("PvP vendor · Alterac Valley", "Exalted with Stormpike Guard or Frostwolf Clan.",
  "Reach " .. Key("Exalted") .. " with Stormpike Guard (Alliance) or Frostwolf Clan (Horde). Look for "
  .. Key("Thanthaldis Snowgleam") .. " or " .. Key("Jekyll Flandring") .. " at your faction's Alterac Mountains entrance.",
  19312)
Route("World drop · Bind on equip", "Check the Auction House; no targeted boss route.",
  "Search for this exact piece at the " .. Key("Auction House") .. ". The published source is a random world drop; do not plan a particular boss run for it.",
  812, 1443, 1713, 11302, 14553)
Route("Summoned boss · Sunken Temple", "Shade/Avatar of Hakkar; bring Yeh'kinya's Egg of Hakkar.",
  "Follow " .. Key("Yeh'kinya (Steamwheedle Port, Tanaris)") .. " through his chain to " .. Quest("The God Hakkar")
  .. ". Bring the " .. Item("Egg of Hakkar") .. " into the Hakkar chamber in the Temple of Atal'Hakkar. Trigger the event, use Hakkari Blood on the flames and loot the boss. The robe is a drop, not the quest reward.",
  12462)
Route("Boss drop · Stratholme Living", "Grand Crusader Dathrohan / Balnazzar, not a zone drop.",
  "Take the " .. Key("Scarlet Bastion") .. " route in Stratholme and defeat " .. Key("Grand Crusader Dathrohan / Balnazzar")
  .. ". Wowhead's ranked guide names Sothos and Jarien for Band of Mending, but the Forever item record points to this encounter instead.",
  22334)
Route("Boss drop · Stratholme Living", "Grand Crusader Dathrohan / Balnazzar, Scarlet Bastion.",
  "Take the living side of Stratholme through the " .. Key("Scarlet Bastion") .. " and defeat "
  .. Key("Grand Crusader Dathrohan / Balnazzar") .. ". The set table's zone drop entry is less specific than the item record.",
  13360, 18717)
Route("Boss drop · Stratholme Living", "Archivist Galford; look for the exact of Healing roll.",
  "Kill " .. Key("Archivist Galford") .. " in the living side of Stratholme. Wowhead recommends the "
  .. Item("of Healing") .. " version, not every Archivist Cape. The exact roll has not been independently confirmed in Forever.",
  13386)
Route("Boss drop · Scholomance", "Vectus in the Viewing Room; arrange Dawn's Gambit.",
  "Bring a player with " .. Quest("Dawn's Gambit") .. ". Loot the " .. Item("Viewing Room Key") .. " from Rattlegore, use "
  .. Item("Dawn's Gambit") .. " inside the Viewing Room and defeat " .. Key("Vectus") .. ".",
  276072, 276073)
Route("Summoned boss · Scholomance", "Kirtonos the Herald; Blood of Innocents at the porch brazier.",
  "In Scholomance, use " .. Item("Blood of Innocents") .. " at the porch brazier and defeat " .. Key("Kirtonos the Herald")
  .. ". This necklace drops from Kirtonos; it is not the turn-in reward for the quest of the same name.",
  13960)
Route("Summoned boss · Lower Blackrock Spire", "Urok Doomhowl; bring Omokk's Head and a Roughshod Pike.",
  "Loot " .. Item("Omokk's Head") .. " and pick up a " .. Item("Roughshod Pike")
  .. ". Use them at the pike mound in Lower Blackrock Spire, defeat the ogre waves and loot " .. Key("Urok Doomhowl") .. ".",
  13178)
Route("Summoned boss · Lower Blackrock Spire", "Mor Grayhoof; bring a player with the Tier 0.5 summon.",
  "Use the " .. Item("Brazier of Beckoning") .. " in War Master Voone's room in Lower Blackrock Spire. Bring someone on the relevant "
  .. Key("Tier 0.5 amulet step") .. " or with the later reusable brazier; loot Mor Grayhoof after the fight.",
  22398, 22319)
Route("Summoned boss · Dire Maul East", "Isalien; arrange a Tier 0.5 Brazier of Beckoning summon.",
  "Bring someone with the " .. Item("Brazier of Beckoning") .. " for Isalien's amulet step or with the reusable brazier. Use it in "
  .. Key("Alzzin the Wildshaper's room") .. " and loot Isalien.",
  22315)
Route("Summoned encounter · Stratholme Living", "Jarien and Sothos; bring a Tier 0.5 brazier.",
  "Have a player with the appropriate Tier 0.5 amulet quest or the reusable " .. Item("Brazier of Beckoning")
  .. " summon " .. Key("Jarien and Sothos") .. " in Balnazzar's room. Loot their heirlooms after the fight.",
  22327, 22329)
Route("Boss drop · Blackrock Depths", "Princess Moira Bronzebeard, Imperial Seat.",
  "The Forever drop source names " .. Key("Princess Moira Bronzebeard") .. " in the final throne room. If someone is doing the princess rescue quest, their objective requires sparing her; agree before pulling.",
  12554)
Route("Boss drop · Dire Maul North", "Captain Kromcrush; kill him instead of sparing him for Tribute.",
  "Take the north wing of Dire Maul and loot " .. Key("Captain Kromcrush")
  .. ". Do not bypass him for a full Tribute run if this is the item you want.",
  18507)
Route("Chest · Blackrock Depths", "Chest of the Seven after the Summoners' Tomb encounter.",
  "Defeat the seven Dark Iron dwarves in the " .. Key("Summoners' Tomb") .. ", then loot the " .. Item("Chest of the Seven") .. ".",
  11923)
Route("Dungeon drop · Bind on equip", "Blackrock Spire trash or the Auction House.",
  "WoWTBC.gg lists " .. Key("Blackrock Spire trash") .. " in both wings. Wowhead also lists The Unforgiven in Stratholme. The gloves are BoE and can be bought for the " .. Quest("Just Compensation") .. " hand-in.",
  16717)
Route("Rare drop · Western Plaguelands", "Scarlet High Clerist, Hearthglen.",
  "Look for the rare " .. Key("Scarlet High Clerist") .. " around Hearthglen in northern Western Plaguelands. This is a rare-spawn drop, not a quest reward.",
  284079)
Route("Quest turn-in · Darkmoon Faire", "Turn in the Beasts Deck to Professor Thaddeus Paleo.",
  "Collect the Ace through Eight of Beasts and combine them into a " .. Item("Beasts Deck") .. ", or buy the completed deck. When the Faire is open, turn it in to "
  .. Key("Professor Thaddeus Paleo") .. " for " .. Quest("Darkmoon Beast Deck") .. ". Deck turn-ins unlocked with the Phase 1 rollout.",
  19288)
Route("Source unconfirmed", "Wowhead does not publish an acquisition route for Earthen Sigil.",
  "The guide lists " .. Item("Earthen Sigil") .. " for mana regen, but leaves its source blank. A live Forever source was not verified; plan around a confirmed alternative.",
  20525)

Route("Craft · Leatherworking 300", "Living Crown: buy or commission; pattern from Dire Maul East.",
  "Loot or buy " .. Item("Pattern: Living Crown") .. " (Warpwood Treants in Dire Maul East). The finished crown is BoE. Have a "
  .. Key("Leatherworker (300)") .. " use a camp " .. Key("Sewing Machine")
  .. ". Bring 20 Rugged Leather, 20 Living Essence, 20 Essence of Water, 10 Pristine Scale, 4 Cured Rugged Hide, 10 Rune Thread and 20 Fel Leather. Fel Leather can be skinned in Mount Hyjal or bought.",
  252561)
Route("Craft · Tribal Leatherworking 300", "Hide of the Wild: buy or commission; pattern from Knot's cache.",
  "In Dire Maul North, loot a " .. Item("Gordok Shackle Key") .. ", free " .. Key("Knot Thimblejack")
  .. " and open his cache for a chance at the pattern. Craft at a camp " .. Key("Sewing Machine")
  .. " with 30 Rugged Leather, 12 Living Essence, 10 Essence of Water, 8 Larval Acid, 3 Cured Rugged Hide and 8 Rune Thread. The cloak is BoE.",
  18510)
Route("Craft · Tailoring 260", "Earthenweave Crown: pattern from Searing Ghouls; BoE.",
  "Buy or commission the crown, or farm " .. Item("Pattern: Earthenweave Crown") .. " from "
  .. Key("Searing Ghouls (Western Plaguelands)") .. ". Materials: 6 Bolts of Runecloth, 3 Essence of Earth and 1 Rune Thread.",
  254137)
Route("Craft · Tailoring 255", "Wisdom of the Timbermaw: Meilosh sells the pattern at Honored.",
  "The crafter needs " .. Key("Honored with Timbermaw Hold") .. " to buy the pattern from " .. Key("Meilosh")
  .. " in Timbermaw Hold. Use a camp " .. Key("Spinning Wheel")
  .. " with 8 Bolts of Runecloth, 3 Essence of Earth, 3 Living Essence and 2 Ironweb Spider Silk. The belt is BoE; the wearer does not need the reputation.",
  19047)
Route("Craft · Tailoring 235 · BoP", "Gilded Gloves: dungeon pattern; craft for yourself.",
  "The pattern drops from multiple dungeon bosses, including " .. Key("Hukku (Sunken Temple)") .. " and " .. Key("Noxxion (Maraudon)")
  .. ". Craft at a camp " .. Key("Spinning Wheel") .. " with 8 Bolts of Runecloth, 4 Heavy Silken Thread, 4 Magenta Dye, 4 Cerulean Dye and 4 Gold Bars.",
  254095)
Route("Craft · Leatherworking 250 · BoP", "Mender's Leather Gauntlets: dungeon pattern; craft for yourself.",
  "Find the pattern from dungeon bosses such as " .. Key("Hukku (Sunken Temple)") .. " or " .. Key("Lord Roccor (Blackrock Depths)")
  .. ". Craft with 16 Thick Leather, 2 Cured Thick Hide and 4 Iridescent Pearls. These are separate from the Mender's Tier 0.5 quest bundle.",
  252551)
local formulaVendors = " from " .. Key("Alynsia (Three Corners, Redridge Mountains)") .. " on Alliance or "
  .. Key("Beneris (outside the Crossroads' west gate, the Barrens)") .. " on Horde. "
Route("Craft · Enchanting 130 · BoP", "Mystic Mushroom formula: 45 Merchant's Favor.",
  "Buy the formula for " .. Key("45 Merchant's Favor") .. formulaVendors
  .. "No reputation gate. Craft with 1 Small Glimmering Shard, 2 Greater Magic Essence, 5 Strange Dust and 1 Red-speckled Mushroom.",
  249396)
Route("Craft · Enchanting 210 · BoP", "Talons of Wrath formula: 120 Merchant's Favor at Friendly.",
  "At " .. Key("Friendly") .. " with Azeroth Commerce Authority or Durotar Supply and Logistics, buy the formula for "
  .. Key("120 Merchant's Favor") .. formulaVendors
  .. "Craft with 2 Large Radiant Shards, 4 Greater Nether Essence, 6 Dream Dust, 2 Magenta Dye, 1 Cerulean Dye and 1 Star Wood.",
  249441)
Route("Craft · Enchanting 265 · BoP", "Formula from Mother Smolderweb; craft at the Black Forge.",
  "Loot the formula from " .. Key("Mother Smolderweb (Lower Blackrock Spire)") .. ". Then go to the "
  .. Key("Black Forge (Blackrock Depths)") .. " and craft with 1 Blood of the Mountain, 1 Essence of Water and 3 Small Brilliant Shards.",
  249473)
Route("Craft · Leatherworking", "Living Shoulders: buy or commission the BoE shoulders.",
  "Look for " .. Item("Pattern: Living Shoulders") .. " or commission a leatherworker who already knows it. Bring 12 Rugged Leather, 4 Living Essence and 1 Rune Thread.",
  15061)
Route("Craft · Tailoring", "Mooncloth armor: buy finished or commission a tailor.",
  "Look for the specific " .. Item("Mooncloth armor pattern") .. " or buy the BoE piece from the Auction House. Each slot uses a separate tailoring pattern.",
  14137, 14138, 14139, 14140, 15802)
Route("Craft · Engineering 275", "Major Recombobulator: schematic from the Gordok Tribute chest.",
  "Learn " .. Item("Schematic: Major Recombobulator") .. " from the Tribute chest in Dire Maul North and craft it with Engineering. You need " .. Key("Engineering 275") .. " to use the trinket.",
  18637)
Route("Craft · Alchemy 275 · BoP", "Alchemist's Stone: craft on your alchemist.",
  "Learn the recipe and craft the BoP trinket on the intended wearer. It requires " .. Key("Alchemy 275") .. " to use.",
  13503)

Route("Quest · Mount Hyjal", "Work Well Done: Tiala Whitemane to Ketharas's grove.",
  "Start the Hyjal storyline with " .. Quest("The Dying God") .. " from " .. Key("Velician (36.7, 78.3)")
  .. ". Finish the branches ending in Stolen Life, A Bit of the Sky and Ashes of the Legion Ascent. Follow "
  .. Quest("The Staff of the Mountain") .. ", Paying Back the Pact and Ve'han's Fall. Then take " .. Quest("Work Well Done")
  .. " from " .. Key("Tiala Whitemane (Summit of Eternity, 68.9, 50.6)") .. " and choose the ring in Ketharas's grove (73.3, 81.9).",
  275740)
Route("Quest · Lower Blackrock Spire", "Warlord's Command (Horde) / Maxwell's Mission (Alliance).",
  "Horde: talk to " .. Key("Warlord Goretooth (Kargath watchtower)") .. " and use his letter to start " .. Quest("Warlord's Command")
  .. ". Kill Omokk, Voone and Wyrmthalak in Lower Blackrock Spire and get the Important Blackrock Documents. Choose the Shackles at turn-in.\n\nAlliance: finish Bijou's Belongings and Message to Maxwell, then take "
  .. Quest("Maxwell's Mission") .. " from " .. Key("Marshal Maxwell (Morgan's Vigil)")
  .. ". Kill the same three bosses; no documents needed. Guides list the Shackles, but the Alliance reward was not independently confirmed in live Forever.",
  13958)
Route("Quest · Azshara", "Deadliest Catch: Berdun Cliffbrew (Alliance) or Kurll (Horde).",
  "Alliance: finish " .. Quest("Winter Frontier Fishery") .. " with " .. Key("Berdun Cliffbrew (Talrendis Point, 12.6, 77.4)")
  .. ". Horde: check " .. Key("Kurll (Valormok, 21.8, 52.1)") .. "; the exact unlock is unconfirmed. Both versions of "
  .. Quest("Deadliest Catch") .. " require a " .. Item("Mammoth Shark Steak")
  .. " from an elite Mammoth Shark in deep Azshara coastal water. Kill and loot a shark, then turn in and choose Bad Hat.",
  260212)
Route("Druid quest · Dire Maul Athenaeum", "The Emerald Dream: trade the Druid book to Lorekeeper Javon.",
  "Buy " .. Item("The Emerald Dream") .. " on the Auction House or loot it in Dire Maul. Use the book to start "
  .. Quest("The Emerald Dream...") .. " and deliver it to " .. Key("Lorekeeper Javon")
  .. " in the Athenaeum via Dire Maul North or West. Arrange door access with a Crescent Key holder. The reward is the Druid version of the Seal.",
  18470)
Route("Quest · Scholomance", "Kirtonos the Herald: choose Penelope's Rose from Eva Sarkhoff.",
  "Speak with " .. Key("Eva Sarkhoff (outside Scholomance, 70.2, 73.7)") .. " and finish Doctor Theolen Krastinov and Krastinov's Bag of Horrors. For "
  .. Quest("Kirtonos the Herald") .. ", use " .. Item("Blood of Innocents")
  .. " at the porch brazier, kill Kirtonos, then choose the Rose when you return to Eva. It is not a boss drop.",
  15805)
Route("Quest · Dire Maul East", "Lethtendris's Web: take the quest before the run.",
  "Take " .. Quest("Lethtendris's Web") .. " from " .. Key("Latronicus Moonspear (Feathermoon Stronghold)")
  .. " on Alliance or " .. Key("Talo Thornhoof (Camp Mojache)")
  .. " on Horde. Kill Lethtendris in Dire Maul East, loot the web and return to the same NPC for Lorespinner.",
  18491)
Route("Quest · Mount Hyjal", "Yashiro's Windwalk: choose the bead after killing Doomguard Xarkul.",
  "Start " .. Quest("Blademaster's Bonfires") .. " at " .. Key("Yashiro (49.4, 32.7)")
  .. " and light the two bonfires in Dae'gun. For " .. Quest("Yashiro's Windwalk")
  .. ", defeat Doomguard Xarkul and return to Yashiro. Choose the bead rather than Polished Doomguard Edge.",
  276336)
Route("Quest · Azshara (Alliance)", "The Head of the Serpent: choose the orb from Commander Truesong.",
  "See " .. Key("Commander Truesong (Talrendis Point, 11.8, 78.2)") .. " for Preserving Eldarath and Reclaiming Ravencrest. On "
  .. Quest("The Head of the Serpent") .. ", kill Warlord Krellian in the Temple of Zin-Malor, return his head and choose the orb.",
  260208)
Route("Quest · Azshara (Horde)", "Revenge Exacted: finish the Forever Betrayed chain.",
  "Start " .. Quest("Betrayed") .. " at " .. Key("Belgrom Rockmaul (Orgrimmar)")
  .. ". Follow Seals of the Sin'dorei and An Explosive Gambit. After killing Magus Rimtori, take " .. Quest("Revenge Exacted")
  .. " from " .. Key("Ag'tor Bloodfist (Azshara, 22.3, 51.5)") .. ", bring Rimtori's head to Belgrom and choose the orb.",
  10709)
Route("Quest · Mount Hyjal", "Return to Jereman: Tiala Whitemane to the Cradle of Tranquility.",
  "Take " .. Quest("Return to Jereman") .. " from " .. Key("Tiala Whitemane (Summit of Eternity, 68.9, 50.6)")
  .. ". Find " .. Key("Jereman near the bridge (Cradle of Tranquility, around 42, 46)") .. " and choose the bauble. The exact unlock for this quest is unconfirmed.",
  275738)
Route("Quest · Azshara (Alliance)", "Your Final Reward: follow Commander Truesong and Saria Fairmoon's chain.",
  "Start " .. Quest("Making Contact") .. " with " .. Key("Commander Truesong (Talrendis Point)")
  .. ". Follow Saria through Highborne Tablets and A Monumental Task. On " .. Quest("Your Final Reward")
  .. ", choose the crystal at " .. Key("Saria's Knapsack (49.4, 41.8)") .. ". Highborne Tablets is an earlier step, not the reward.",
  260201)
Route("Quest · Western Plaguelands", "In Dreams: finish Tirion Fordring's chain and escort Taelan.",
  "Start Tirion's chain at " .. Key("Tirion Fordring (Thondroril River)") .. ". Follow Of Forgotten Memories, Of Lost Honor, Of Love and Family and Scarlet Subterfuge. Finish "
  .. Quest("In Dreams") .. " by escorting Taelan out of Hearthglen and choose the listed reward from Tirion.",
  16058, 15421)
Route("Druid quest · Sunken Temple", "A Better Ingredient: bring a Putrid Vine to Torwa Pathfinder.",
  "At level 50, visit " .. Key("Torwa Pathfinder (Un'Goro Crater)") .. " for Bloodpetal Poison and Toxic Test. For "
  .. Quest("A Better Ingredient") .. ", go to the bottom of Sunken Temple, unlock the altar guardian and loot the "
  .. Item("Putrid Vine") .. ". Return to Torwa and choose Forest's Embrace.",
  22272)
Route("Ticket exchange · Darkmoon Faire", "Buy from Gelvas Grimegate for 1,200 Darkmoon Prize Tickets.",
  "Take " .. Key("1,200 Darkmoon Prize Tickets") .. " to " .. Key("Gelvas Grimegate")
  .. " at the Darkmoon Faire. This is a ticket purchase, not a disabled deck turn-in.",
  19426)
Route("Quest · Sunken Temple", "The God Hakkar: return the Filled Egg of Hakkar to Yeh'kinya.",
  "Follow " .. Key("Yeh'kinya (Steamwheedle Port, Tanaris)") .. " through his chain to " .. Quest("The God Hakkar")
  .. ". Summon and defeat Hakkar in Sunken Temple, fill the egg with its essence and return to Yeh'kinya for the circlet.",
  10751)

Route("Summoned boss · Stratholme Living", "Crimson Hammersmith; activate the Blacksmithing Plans.",
  "Clear the area around the " .. Item("Blacksmithing Plans") .. " in the " .. Key("Scarlet Bastion")
  .. ". Activate the plans to summon the Crimson Hammersmith and loot the hammer from him, not from the plans.",
  276404)
Route("Boss drop · Dire Maul North", "King Gordok's own loot, not the Tribute chest.",
  "Defeat " .. Key("King Gordok") .. " at the end of Dire Maul North and loot him for Bracers of Prosperity.",
  18525)
Route("Boss drop · Stratholme Undead", "Baron Rivendare, final boss of the undead route.",
  "Enter via the service gate, clear the ziggurats and Slaughter Square, then loot " .. Key("Baron Rivendare")
  .. ". The boss is the confirmed route; the Wowhead set table also mentions Black Market for the skirt.",
  16694)
Route("Rare drop · Upper Blackrock Spire", "Jed Runewatcher; confirm the rare spawn before planning the run.",
  "Look for " .. Key("Jed Runewatcher") .. " in Upper Blackrock Spire. He is not guaranteed in every instance, and the trinket is his loot rather than a quest reward.",
  12930)
Route("Rare drop · Lower Blackrock Spire", "Spirestone Lord Magus, optional rare ogre.",
  "Look for " .. Key("Spirestone Lord Magus") .. " in the ogre section of Lower Blackrock Spire; he may not spawn on every run.",
  13282)
Route("Rare drop · Blackrock Depths", "Panzor the Invincible, optional rare golem.",
  "Look for " .. Key("Panzor the Invincible") .. " in Blackrock Depths. These boots are loot from the rare, not a fixed dungeon reward.",
  22245)
Route("Rare drop · Stratholme Undead", "Stonespine, optional gargoyle patrol.",
  "Check the " .. Key("Gauntlet") .. " on the undead side of Stratholme for Stonespine. Loot him if he's present.",
  13954)
Route("Boss drop · Blackrock Depths", "Verek; take the Houndmaster Grebmar route.",
  "Look for " .. Key("Verek") .. " with Houndmaster Grebmar in Blackrock Depths. The wraps are Verek's loot.",
  276884)

local function Drop(dungeon, boss, id)
  Route("Boss drop · " .. dungeon, boss .. ".", "Defeat " .. Key(boss) .. " in " .. Key(dungeon) .. " and loot the boss.", id)
end
Drop("Stratholme Living", "Cannon Master Willey", 22405)
Drop("Lower Blackrock Spire", "Gizrul the Slavener", 16718)
Drop("Dire Maul West", "Magister Kalendris", 18350)
Drop("Stratholme Undead", "Baron Rivendare", 13346)
Drop("Lower Blackrock Spire", "Gizrul the Slavener", 13208)
Drop("Stratholme Living", "Archivist Galford", 16692)
Drop("Dire Maul East", "Alzzin the Wildshaper", 18309)
Drop("Dire Maul East", "Alzzin the Wildshaper", 18327)
Drop("Dire Maul West", "Immol'thar", 18391)
Drop("Dire Maul West", "Illyanna Ravenoak", 18386)
Drop("Blackrock Depths", "Fineous Darkvire", 11841)
Drop("Dire Maul West", "Tendris Warpwood", 18390)
Drop("Upper Blackrock Spire", "Warchief Rend Blackhand", 22247)
Drop("Stratholme Undead", "Ramstein the Gorger", 18723)
Drop("The Temple of Atal'Hakkar", "Shade of Eranikus", 10829)
Drop("Dire Maul West", "Prince Tortheldrin", 18395)
Drop("Blackrock Depths", "Ambassador Flamelash", 11832)
Drop("Dire Maul West", "Magister Kalendris", 18371)
Drop("Blackrock Depths", "Golem Lord Argelmach", 11819)
Drop("Blackmaw Hold", "Gortek the Apprentice", 280077)
Drop("Maraudon", "Princess Theradras", 17710)
Drop("Blackrock Depths", "Emperor Dagran Thaurissan", 11928)
Drop("Scholomance", "Jandice Barov", 22394)
Drop("Stratholme Living", "Cannon Master Willey", 22406)

Route("Quest · Dire Maul North", "Unfinished Gordok Business: spare Captain Kromcrush on a tribute run.",
  "Kill King Gordok without killing " .. Key("Captain Kromcrush") .. ". Take " .. Quest("Unfinished Gordok Business")
  .. " from Kromcrush. Retrieve the " .. Item("Gauntlet of Gordok Might") .. " in Dire Maul West, return to him and choose the cloth handwraps.", 18369)

addonTable.BiSGuides["druid-restoration"] = {
  class = "DRUID", className = "Druid", spec = "Restoration", rangedSlot = "Idols",
  wowhead = {
    guide = "https://www.wowhead.com/forever/guide/classes/druid/restoration/bis-gear",
    author = "Frankensteak", updated = "2026-12-30", ranksUpdated = "2026-12-01", patch = "1.60.1",
    acquisition = acquisition,
    reals = {[272398] = 100, [272407] = 75, [272413] = 75, [272429] = 50, [272438] = 125, [272439] = 125},
    slots = {
      {label = "Head", rows = {
        {"BiS", "Pattern: Living Crown", {{252561, "Living Crown"}}},
        {"Great", "T0.5 Questline", {{226786, "Feralheart Headdress"}}},
        {"Good", "Deadliest Catch / Deadliest Catch", {{260212, "Bad Hat"}}},
        {"Optional", "Pattern: Mooncloth Circlet", {{14140, "Mooncloth Circlet"}}},
        {"Optional", "Pattern: Earthenweave Crown", {{254137, "Earthenweave Crown"}}},
      }},
      {label = "Shoulders", rows = {
        {"BiS", "T0.5 Questline", {{226785, "Feralheart Mantle"}}},
        {"Great", "Pattern: Mooncloth Shoulders", {{14139, "Mooncloth Shoulders"}}},
        {"Good", "Pattern: Living Shoulders", {{15061, "Living Shoulders"}}},
        {"Optional", "Cannon Master Willey (Stratholme Live)", {{22405, "Mantle of the Scarlet Crusade"}}},
        {"Optional", "Gizrul the Slavener (Lower Blackrock Spire)", {{16718, "Wildheart Spaulders"}}},
      }},
      {label = "Back", rows = {
        {"BiS", "Pattern: Hide of the Wild", {{18510, "Hide of the Wild"}}},
        {"Great", "Archivist Galford (Stratholme Live)", {{13386, "Archivist Cape of Healing", suffix = " of Healing"}}},
        {"Good", "Vectus (Scholomance)", {{276072, "Soulwoven Drape"}}},
        {"Optional", "Magister Kalendris (Dire Maul West)", {{18350, "Amplifying Cloak"}}},
        {"Optional", "Pix Xizzix (75 )", {{272413, "Drape of Recovery"}}},
        {"Optional", "Illiyana Moonblaze Kelm Hargunth", {{19530, "Caretaker's Cape", faction = "Alliance", source = "Illiyana Moonblaze"}, {19526, "Battle Healer's Cloak", faction = "Horde", source = "Kelm Hargunth"}}},
      }},
      {label = "Chest", rows = {
        {"BiS", "Shade of Hakkar (The Temple of Atal'Hakkar)", {{12462, "Embrace of the Wind Serpent"}}},
        {"Great", "Baron Rivendare (Stratholme Undead)", {{13346, "Robes of the Exalted"}}},
        {"Good", "A Better Ingredient (The Temple of Atal'Hakkar)", {{22272, "Forest's Embrace"}}},
        {"Optional", "Pattern: Mooncloth Vest", {{14138, "Mooncloth Vest"}}},
        {"Optional", "T0.5 Questline", {{226783, "Feralheart Embrace"}}},
      }},
      {label = "Wrists", rows = {
        {"BiS", "T0.5 Questline", {{226782, "Feralheart Bindings"}}},
        {"Great", "Gizrul the Slavener (Lower Blackrock Spire)", {{13208, "Bleak Howler Armguards"}}},
        {"Good", "Maxwell's Mission / Warlord's Command (Blackrock Spire)", {{13958, "Wyrmthalak's Shackles"}}},
        {"Optional", "Verek (Blackrock Depths)", {{276884, "Verek's Loyal Wraps"}}},
        {"Optional", "Illiyana Moonblaze / Kelm Hargunth", {{19595, "Dryad's Wrist Bindings"}}},
        {"Optional", "King Gordok (Dire Maul North)", {{18525, "Bracers of Prosperity"}}},
      }},
      {label = "Hands", rows = {
        {"BiS", "T0.5 Questline", {{226784, "Feralheart Gauntlets"}}},
        {"Great", "Princess Moira Bronzebeard (Blackrock Depths)", {{12554, "Hands of the Exalted Herald"}}},
        {"Good", "The Unforgiven (Stratholme Undead)", {{16717, "Wildheart Gloves"}}},
        {"Optional", "Pattern: Mender's Leather Gauntlets", {{252551, "Mender's Leather Gauntlets"}}},
        {"Optional", "Archivist Galford (Stratholme Live)", {{16692, "Devout Gloves"}}},
        {"Optional", "Pattern: Gilded Gloves", {{254095, "Gilded Gloves"}}},
        {"Optional", "Alzzin the Wildshaper (Dire Maul East)", {{18309, "Gloves of Restoration"}}},
      }},
      {label = "Waist", rows = {
        {"BiS", "World Drop", {{14553, "Sash of Mercy"}}},
        {"Great", "Pix Xizzix (100 )", {{272398, "Caretaker's Cord"}}},
        {"Good", "Pattern: Wisdom of the Timbermaw", {{19047, "Wisdom of the Timbermaw"}}},
        {"Optional", "T0.5 Questline", {{226780, "Feralheart Cord"}}},
        {"Optional", "Alzzin the Wildshaper (Dire Maul East)", {{18327, "Whipvine Cord"}}},
        {"Optional", "Immol'thar (Dire Maul West)", {{18391, "Eyestalk Cord"}}},
      }},
      {label = "Legs", rows = {
        {"BiS", "Baron Rivendare (Stratholme Undead)", {{16694, "Devout Skirt"}}},
        {"Great", "T0.5 Questline", {{226787, "Feralheart Pants"}}},
        {"Good", "Illyanna Ravenoak (Dire Maul West)", {{18386, "Padre's Trousers"}}},
        {"Optional", "Fineous Darkvire (Blackrock Depths)", {{11841, "Senior Designer's Pantaloons"}}},
        {"Optional", "Tendris Warpwood (Dire Maul West)", {{18390, "Tanglemoss Leggings"}}},
      }},
      {label = "Feet", rows = {
        {"BiS", "T0.5 Questline", {{226781, "Feralheart Sandals"}}},
        {"Great", "Spirestone Lord Magus (Lower Blackrock Spire)", {{13282, "Ogreseer Tower Boots"}}},
        {"Good", "Mooncloth Boots", {{15802, "Mooncloth Boots"}}},
        {"Optional", "Captain Kromcrush (Dire Maul North)", {{18507, "Boots of the Full Moon"}}},
        {"Optional", "Warchief Rend Blackhand (Upper Blackrock Spire)", {{22247, "Faith Healer's Boots"}}},
        {"Optional", "Panzor the Invincible (Blackrock Depths)", {{22245, "Soot Encrusted Footwear"}}},
        {"Optional", "Stonespine (Stratholme Undead)", {{13954, "Verdant Footpads"}}},
      }},
      {label = "Neck", rows = {
        {"BiS", "Ramstein the Gorger (Stratholme Undead)", {{18723, "Animated Chain Necklace"}}},
        {"Great", "Kirtonos the Herald (Scholomance)", {{13960, "Heart of the Fiend"}}},
        {"Good", "World Drop", {{1443, "Jeweled Amulet of Cainwyn"}}},
        {"Optional", "Shade of Eranikus (The Temple of Atal'Hakkar)", {{10829, "Dragon's Eye"}}},
      }},
      {label = "Rings", rows = {
        {"BiS", "Sothos and Jarien (Stratholme Live)", {{22334, "Band of Mending"}}},
        {"BiS", "Pix Xizzix (75 )", {{272407, "Blessed Band of Light"}}},
        {"Great", "Work Well Done", {{275740, "Ring of Nature's Cycles"}}},
        {"Good", "In Dreams", {{16058, "Fordring's Seal"}}},
        {"Optional", "Urok Doomhowl (Lower Blackrock Spire)", {{13178, "Rosewine Circle"}}},
        {"Optional", "Scarlet High Clerist", {{284079, "High Clerist's Seal"}}},
        {"Optional", "Prince Tortheldrin (Dire Maul West)", {{18395, "Emerald Flame Ring"}}},
      }},
      {label = "Trinkets", note = "HP = healing power; MP5 = mana per 5 sec. Wowhead ranks them separately.", rows = {
        {"BiS - HP", "Pix Xizzix (125 )", {{272439, "Serenity Field"}}},
        {"BiS - HP", "The Emerald Dream...", {{18470, "Royal Seal of Eldre'Thalas"}}},
        {"BiS- MP5", "Ambassador Flamelash (Blackrock Depths)", {{11832, "Burst of Knowledge"}}},
        {"BiS- MP5", "Magister Kalendris (Dire Maul West)", {{18371, "Mindtap Talisman"}}},
        {"Great - MP5", "(Not Currently Available) Darkmoon Beast Deck", {{19288, "Darkmoon Card: Blue Dragon"}}},
        {"Good - HP", "Pix Xizzix (125 )", {{272438, "Weakness Analyzer"}}},
        {"Optional - HP", "Formula: Dormant Heart of the Mountain", {{249473, "Dormant Heart of the Mountain"}}},
        {"Optional - HP", "Jed Runewatcher (Upper Blackrock Spire)", {{12930, "Briarwood Reed"}}},
        {"Optional - HP", "World Drop", {{11302, "Uther's Strength"}}},
        {"Optional - HP", "Golem Lord Argelmach (Blackrock Depths)", {{11819, "Second Wind"}}},
        {"Optional - HP", "World Drop", {{1713, "Ankh of Life"}}},
        {"Optional - HP", "Schematic: Major Recombobulator", {{18637, "Major Recombobulator"}}},
        {"Optional - MP5", "", {{20525, "Earthen Sigil"}}},
      }},
      {label = "1H Weapons", rows = {
        {"BiS", "Grand Crusader Dathrohan (Stratholme Live)", {{13360, "Gift of the Elven Magi"}}},
        {"Great", "Lethtendris's Web / Lethtendris's Web (Dire Maul East)", {{18491, "Lorespinner"}}},
        {"Good", "Crimson Hammersmith (Stratholme Live)", {{276404, "Masterwork Crimson Hammer"}}},
        {"Optional", "Gortek the Apprentice (Blackmaw Hold)", {{280077, "Fist of Revelation"}}},
        {"Optional", "Princess Theradras (Maraudon)", {{17710, "Charstone Dirk"}}},
        {"Optional", "Chest of The Seven (Blackrock Depths)", {{11923, "The Hammer of Grace"}}},
      }},
      {label = "Offhands", rows = {
        {"BiS", "Thanthaldis Snowgleam / Jekyll Flandring", {{19312, "Lei of the Lifegiver"}}},
        {"Great", "Kirtonos the Herald (Scholomance)", {{15805, "Penelope's Rose"}}},
        {"Good", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11928, "Thaurissan's Royal Scepter"}}},
      }},
      {label = "2H Weapons", rows = {
        {"BiS", "World Drop", {{812, "Glowing Brightwood Staff"}}},
        {"Great", "Grand Crusader Dathrohan (Stratholme Live)", {{18717, "Hammer of the Grand Crusader"}}},
        {"Good", "Jandice Barov (Scholomance)", {{22394, "Staff of Metanoia"}}},
        {"Optional", "Cannon Master Willey (Stratholme Live)", {{22406, "Redemption"}}},
      }},
      {label = "Idols", rows = {
        {"BiS", "Pix Xizzix (50 )", {{272429, "Idol of Synthesis"}}},
        {"Great", "Formula: Mystic Mushroom", {{249396, "Mystic Mushroom"}}},
        {"Good", "Mor Grayhoof", {{22398, "Idol of Rejuvenation"}}},
        {"Optional", "Formula: Talons of Wrath", {{249441, "Talons of Wrath"}}},
      }},
    },
    sets = {
      {name = "Best Options", note = "Wowhead’s strongest picks, including expensive crafts and Tier 0.5.", picks = {
        {"Head", "Head", {252561, "Living Crown"}, "Living Crown (Leatherworking): Rugged Leather x20, Living Essence x20, Essence of Water x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20"},
        {"Neck", "Neck", {18723, "Animated Chain Necklace"}, "Ramstein the Gorger (Stratholme)"},
        {"Shoulders", "Shoulders", {226785, "Feralheart Mantle"}, "Mender's Boots, Legs, and Shoulders Set Vendor:"},
        {"Back", "Back", {18510, "Hide of the Wild"}, "Hide of the Wild (Leatherworking): Rugged Leather x30, Living Essence x12, Essence of Water x10, Larval Acid x8, Cured Rugged Hide x3, Rune Thread x8"},
        {"Chest", "Chest", {12462, "Embrace of the Wind Serpent"}, "Shade of Hakkar (The Temple of Atal'Hakkar)"},
        {"Wrist", "Wrists", {226782, "Feralheart Bindings"}, "An Earnest Proposition (Ironforge) Vendor:"},
        {"Hands", "Hands", {226784, "Feralheart Gauntlets"}, "Mender's Gloves and Belt Set Vendor:"},
        {"Waist", "Waist", {14553, "Sash of Mercy"}, "Drop"},
        {"Legs", "Legs", {16694, "Devout Skirt"}, "Baron Rivendare (Stratholme) Black Market"},
        {"Feet", "Feet", {226781, "Feralheart Sandals"}, "Mender's Boots, Legs, and Shoulders Set Vendor:"},
        {"Ring 1", "Rings", {22334, "Band of Mending"}, "Zone Drop (Stratholme)"},
        {"Ring 2", "Rings", {272407, "Blessed Band of Light"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Trinket 1", "Trinkets", {272439, "Serenity Field"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Trinket 2", "Trinkets", {19288, "Darkmoon Card: Blue Dragon"}, "Darkmoon Beast Deck"},
        {"Main Hand", "1H Weapons", {13360, "Gift of the Elven Magi"}, "Zone Drop (Stratholme)"},
        {"Off Hand", "Offhands", {19312, "Lei of the Lifegiver"}, "Stormpike Guard: Requires Exalted,"},
        {"Ranged", "Idols", {272429, "Idol of Synthesis"}, "Pix Xizzix (Stranglethorn Vale):"},
      }},
      {name = "Low Effort", note = "Lower-effort picks: skip expensive crafts and Tier 0.5, but keep the guide’s Reals purchases.", picks = {
        {"Head", "Head", {260212, "Bad Hat"}, "Deadliest Catch (Azshara)"},
        {"Neck", "Neck", {18723, "Animated Chain Necklace"}, "Ramstein the Gorger (Stratholme)"},
        {"Shoulders", "Shoulders", {15061, "Living Shoulders"}, "Living Shoulders (Leatherworking): Rugged Leather x12, Living Essence x4, Rune Thread"},
        {"Back", "Back", {272413, "Drape of Recovery"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Chest", "Chest", {13346, "Robes of the Exalted"}, "Baron Rivendare (Stratholme)"},
        {"Wrist", "Wrists", {13208, "Bleak Howler Armguards"}, "Gizrul the Slavener (Blackrock Spire)"},
        {"Hands", "Hands", {12554, "Hands of the Exalted Herald"}, "Zone Drop (Blackrock Depths)"},
        {"Waist", "Waist", {19047, "Wisdom of the Timbermaw"}, "Wisdom of the Timbermaw (Tailoring): Bolt of Runecloth x8, Essence of Earth x3, Living Essence x3, Ironweb Spider Silk x2"},
        {"Legs", "Legs", {16694, "Devout Skirt"}, "Baron Rivendare (Stratholme) Black Market"},
        {"Feet", "Feet", {18507, "Boots of the Full Moon"}, "Captain Kromcrush (Dire Maul)"},
        {"Ring 1", "Rings", {275740, "Ring of Nature's Cycles"}, "Work Well Done (Mount Hyjal)"},
        {"Ring 2", "Rings", {16058, "Fordring's Seal"}, "In Dreams (Western Plaguelands)"},
        {"Trinket 1", "Trinkets", {272439, "Serenity Field"}, "Pix Xizzix (Stranglethorn Vale):"},
        {"Trinket 2", "Trinkets", {11832, "Burst of Knowledge"}, "Ambassador Flamelash (Blackrock Depths)"},
        {"Main Hand", "1H Weapons", {13360, "Gift of the Elven Magi"}, "Zone Drop (Stratholme)"},
        {"Off Hand", "Offhands", {15805, "Penelope's Rose"}, "Kirtonos the Herald (Scholomance)"},
        {"Ranged", "Idols", {272429, "Idol of Synthesis"}, "Pix Xizzix (Stranglethorn Vale):"},
      }},
    },
  },
}
