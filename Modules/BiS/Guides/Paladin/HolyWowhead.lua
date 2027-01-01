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

-- Acquisition evidence: see BiSGuideImport.md.
Route("Reals vendor · Booty Bay", "Pix Xizzix in Booty Bay, Stranglethorn Vale.",
  "Find " .. Key("Pix Xizzix in Booty Bay (28.4, 75.8)") .. ". Eligible dungeon bosses award " .. Item("Tarnished Undermine Reals")
  .. " once per boss per day; Pix also has a weekly quest.", 272405, 272406, 272407, 272413, 272436)
Route("Reals vendor · Booty Bay", "Pix Xizzix; equip only one Undermine trinket.",
  "Buy from " .. Key("Pix Xizzix in Booty Bay (28.4, 75.8)") .. ". Earn " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest. Undermine trinkets share a limit of one equipped.", 272439)
local function BlueHonor(cost, marks, alliance, ...)
  local vendor = alliance and "Captain Dirgehammer, Champions' Hall, Stormwind" or "Lady Palanseer, Hall of Legends, Orgrimmar"
  Route("PvP vendor · Blue Honor gear (" .. (alliance and "Alliance" or "Horde") .. ")", cost .. " Honor and " .. marks .. " marks.",
    "Buy from " .. Key(vendor) .. " for " .. Key(cost .. " Honor and " .. marks .. " Marks of Honor")
    .. ". Requires level 55; no rank required. Luminous is Alliance; the Horde counterpart is Lamellar.", ...)
end
BlueHonor("9,000", "15 Alterac Valley", true, 272854)
BlueHonor("6,350", "10 Arathi Basin", true, 272855)
BlueHonor("9,350", "15 Arathi Basin", true, 272852)
BlueHonor("7,500", "10 Warsong Gulch", true, 273363)
BlueHonor("9,000", "15 Warsong Gulch", true, 272853)
BlueHonor("7,500", "10 Darkspear Islands", true, 273365)
BlueHonor("9,000", "15 Alterac Valley", false, 274246)
BlueHonor("9,350", "15 Arathi Basin", false, 274244)
BlueHonor("6,350", "10 Arathi Basin", false, 274247)
BlueHonor("7,500", "10 Warsong Gulch", false, 274256)
local function LuminousUpgrade(rank, ...)
  Route("PvP upgrade · Alliance", "Rank " .. rank .. "; upgrade the matching blue Luminous piece.",
    "Buy the blue piece from " .. Key("Captain Dirgehammer in Champions' Hall, Stormwind") .. ". At " .. Key("Rank " .. rank)
    .. ", buy the slot's " .. Item("Premier Emboldened Seal") .. " and use it to upgrade. Check current season availability before spending Honor.", ...)
end
Route("PvP vendor · Alliance Rank 8", "Rank 8; check the wrist option before spending Honor.",
  "Ask " .. Key("Captain Dirgehammer in Champions' Hall, Stormwind") .. " about the level-60 Rank 8 rewards. A matching blue wrist and the exact exchange steps were not verified.", 273327)
LuminousUpgrade(9, 273330)
LuminousUpgrade(10, 273329)
LuminousUpgrade(12, 273333, 273334)
LuminousUpgrade(13, 273331)
Route("PvP vendor · Rank 14 (Horde)", "12,000 Honor and 10 Darkspear Islands marks.",
  "Check " .. Key("Sergeant Thunderhorn, Hall of Legends, Orgrimmar") .. " once you reach " .. Key("Rank 14")
  .. ". The mace costs 12,000 Honor and 10 Darkspear Islands Marks of Honor.", 272681)
Route("PvP vendor · Rank 14 (Horde)", "10,500 Honor and 10 Darkspear Islands marks.",
  "Check " .. Key("Sergeant Thunderhorn, Hall of Legends, Orgrimmar") .. " once you reach " .. Key("Rank 14")
  .. ". The off-hand tome costs 10,500 Honor and 10 Darkspear Islands Marks of Honor.", 272686)
Route("PvP vendor · Warsong Gulch (Horde)", "Honored with Warsong Outriders; Kelm Hargunth.",
  "Earn " .. Key("Honored with Warsong Outriders") .. " and buy the exact level-60 cloak from "
  .. Key("Kelm Hargunth at Mor'shan Base Camp, the Barrens") .. ".", 19526)
Route("PvP vendor · Warsong Gulch (Alliance)", "Honored with Silverwing Sentinels; Illiyana Moonblaze.",
  "Earn " .. Key("Honored with Silverwing Sentinels") .. " and buy the exact level-60 cape from "
  .. Key("Illiyana Moonblaze at Silverwing Grove, Ashenvale") .. ".", 19530)
Route("PvP vendor · Warsong Gulch", "Exalted; check your faction's Warsong quartermaster.",
  "At " .. Key("Exalted") .. ", visit Illiyana Moonblaze at Silverwing Grove, Ashenvale (Alliance), or Kelm Hargunth at Mor'shan Base Camp, the Barrens (Horde). Confirm the exact item and level before buying.", 19595)
Route("PvP vendor · Warsong Gulch (Horde)", "Exalted with Warsong Outriders; Kelm Hargunth.",
  "Reach Exalted and visit " .. Key("Kelm Hargunth at Mor'shan Base Camp in the Barrens") .. " for the Horde mail leggings.", 22676)
Route("PvP vendor · Alterac Valley", "Exalted with Stormpike Guard (Alliance) or Frostwolf Clan (Horde).",
  "At " .. Key("Exalted") .. ", buy the Lei for gold from " .. Key("Thanthaldis Snowgleam") .. " (Alliance) or "
  .. Key("Jekyll Flandring") .. " (Horde) at your Alterac Valley entrance in the Alterac Mountains. It is an off-hand frill, not an equippable shield.", 19312)
Route("PvP vendor · Darkspear Islands (Alliance)", "Exalted with Theramore Expeditionary Force.",
  "Earn " .. Key("Exalted with Theramore Expeditionary Force") .. " in Darkspear Islands. Buy the exact piece from "
  .. Key("Bryanna Embreeze at Northwatch, the Barrens") .. ".", 271945, 271957, 272957)
Route("PvP vendor · Rank 14 (Alliance)", "Grand Marshal: check Captain O'Neal in Stormwind.",
  "At level 60 and " .. Key("Rank 14") .. ", visit " .. Key("Captain O'Neal in Champions' Hall, Stormwind")
  .. ". Check the Honor and mark costs for the Barricade before buying; the price is unconfirmed.", 278468)
Route("PvP vendor · Darkspear Islands (Alliance)", "Honored with Theramore Expeditionary Force.",
  "Earn " .. Key("Honored with Theramore Expeditionary Force") .. " in Darkspear Islands. Buy the cape from " .. Key("Bryanna Embreeze at Northwatch, the Barrens") .. ".", 271907)
Route("PvP vendor · Darkspear Islands (Horde)", "Exalted with Darkspear Raiders.",
  "Earn " .. Key("Exalted with Darkspear Raiders") .. " in Darkspear Islands. Buy the mantle from " .. Key("Creeg Bothunk on the Merchant Coast, the Barrens") .. ".", 272107)
Route("PvP vendor · Alterac Valley (Horde)", "Honored with Frostwolf Clan.",
  "At " .. Key("Honored with Frostwolf Clan") .. ", visit " .. Key("Jekyll Flandring at the Horde entrance in the Alterac Mountains") .. ". Choose the Advisor's Pendant.", 19096)
Route("PvP vendor · Alterac Valley (Alliance)", "Honored with Stormpike Guard.",
  "At " .. Key("Honored with Stormpike Guard") .. ", visit " .. Key("Thanthaldis Snowgleam at the Alliance entrance in the Alterac Mountains") .. ". Choose the Sage's Pendant.", 19098)
Route("PvP vendor · Arathi Basin (Alliance)", "Exalted with The League of Arathor.",
  "Earn " .. Key("Exalted with The League of Arathor") .. " in Arathi Basin. Buy the epaulets from " .. Key("Samuel Hawke at Refuge Pointe, Arathi Highlands") .. ".", 20061)
Route("PvP vendor · Arathi Basin (Alliance)", "Honored with The League of Arathor.",
  "Earn " .. Key("Honored with The League of Arathor") .. " in Arathi Basin. Buy the mail girdle from " .. Key("Samuel Hawke at Refuge Pointe, Arathi Highlands") .. ".", 20044)

local tierStart = "At level 58+, take " .. Quest("An Earnest Proposition") .. " from "
  .. Key("Deliana in Ironforge (43.6, 52.6)") .. " or " .. Key("Mokvar in Orgrimmar (35.0, 38.3)") .. ". "
Route("Tier 0.5 quest · Stage 1", "An Earnest Proposition: exchange Lightforge Bracers for Soulforge Bindings.",
  tierStart .. "Collect 15 Winterspring Blood Samples (Alliance) or 15 Silithus Venom Samples (Horde). Bring the samples, "
  .. Key("20 gold") .. " and " .. Item("Lightforge Bracers (Lord Alexei Barov, Scholomance)") .. ". Choose Soulforge Bindings directly for Holy.", 226977)
local tierTwo = tierStart .. "After the bracer exchange, finish Mux Manascrambler's " .. Quest("A Supernatural Device") .. " chain in Gadgetzan for the Ghost Revealer. Bring "
  .. Item("Lightforge Belt (Stratholme trash) and Lightforge Gauntlets (Timmy the Cruel)") .. " to Deliana or Mokvar for " .. Quest("Just Compensation")
  .. ". Choose the "
Route("Tier 0.5 quest · Stage 2", "Just Compensation: trade Lightforge Belt and Gauntlets for the Merciful box.",
  tierTwo .. Item("Merciful Gloves and Belt Set") .. " for Soulforge Fists and Cord.", 226978, 226982)
Route("Tier 0.5 quest · Stage 2", "Just Compensation: choose the Radiant box for Gauntlets.",
  tierTwo .. Item("Radiant Gloves and Belt Set") .. " for Soulforge Gauntlets, not the Merciful box for Fists.", 226975)
local tierThree = "Use your Ghost Revealer to find " .. Key("Anthion Harmon outside Stratholme (26.1, 11.3)") .. " after Just Compensation. Finish the timed rescue, Falrin's Dire Maul quests and "
  .. Quest("The Challenge") .. " in Blackrock Depths. Trade " .. Item("Lightforge Boots (Dathrohan/Balnazzar), Legplates (Baron Rivendare), and Spaulders (The Beast, UBRS)")
  .. " to Deliana or Mokvar. Choose and open the "
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: choose the Merciful boots, legs, and shoulders box.",
  tierThree .. Item("Merciful Boots, Legs, and Shoulders Set") .. " for Treads, Leggings and Epaulets.", 226979, 226980, 226983)
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: choose the Radiant box for Warboots.",
  tierThree .. Item("Radiant Boots, Legs, and Shoulders Set") .. " for Warboots, not the Merciful box for Treads.", 226974)
local tierFour = "After the earlier upgrades, use your Ghost Revealer to speak to " .. Key("Bodley near Blackrock Spire") .. ". Finish his chain through "
  .. Quest("Mea Culpa, Lord Valthalak") .. " and Back to the Beginning. Trade " .. Item("Lightforge Helm (Darkmaster Gandling) and Lightforge Breastplate (General Drakkisath)")
  .. " to Deliana or Mokvar. Choose and open the "
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: choose the Merciful helm and chest box.",
  tierFour .. Item("Merciful Helm and Chestpiece Set") .. " for Crown and Embrace.", 226981, 226984)
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: choose the Radiant helm and chest box.",
  tierFour .. Item("Radiant Helm and Chestpiece Set") .. " for Greathelm and Breastplate, not the Merciful box for Crown and Embrace.", 226973, 226976)
Route("Quest chain · Plaguelands", "In Dreams: follow Tirion's chain, then escort Taelan in Hearthglen.",
  "Start at " .. Key("Tirion Fordring on the west edge of Eastern Plaguelands (5.2, 35.6)") .. " with Demon Dogs, Blood Tinged Skies and Carrion Grubbage. Follow "
  .. Quest("Of Love and Family") .. " through Myranda's Scarlet Subterfuge disguise, then escort Taelan at Mardenholde Keep for "
  .. Quest("In Dreams") .. ". Choose Fordring's Seal or Shroud of the Exile; the quest awards only one choice.", 16058, 15421)
Route("Tier 0.5 quest · Dire Maul", "Falrin's Vendetta: 25 Ogre Warbeads; choose Beads of Ogre Mojo.",
  "Find " .. Key("Falrin Treeshaper in the Dire Maul Athenaeum") .. " via " .. Quest("Anthion's Old Friend")
  .. ". Collect 25 " .. Item("Ogre Warbeads") .. " from Gordok or Spirestone ogres in Dire Maul or Lower Blackrock Spire. Might and Mojo are competing rewards.", 22149)
Route("Quest · Scholomance", "Kirtonos the Herald: take the quest; the rose is not boss loot.",
  "At level 55+, complete Doctor Theolen Krastinov and Krastinov's Bag of Horrors for " .. Key("Eva Sarkhoff, Caer Darrow (70.2, 73.7)")
  .. ". Summon Kirtonos with " .. Item("Blood of Innocents") .. " at the porch brazier, then return to Eva and choose Penelope's Rose rather than Mirah's Song.", 15805)
Route("Quest chain · Alcaz Prison", "Shaw Needs To Know (Alliance) or Thrall Needs to Know (Horde).",
  "Follow the Alcaz Prison chain at level 48+. Alliance: take " .. Quest("Shaw Needs To Know") .. " from Sully McCleary and report to "
  .. Key("Master Mathias Shaw in Stormwind") .. ". Horde: follow The Honor of the Kor'kron and Bad News for Folkar, then report to "
  .. Key("Thrall in Orgrimmar") .. ". Both finales offer Courier's Clasp as a choice.", 279833)
Route("Quest · Mount Hyjal", "Return to Jereman: take the quest from Tiala Whitemane.",
  "Take " .. Quest("Return to Jereman") .. " from " .. Key("Tiala Whitemane (68.8, 50.5)") .. " and report to "
  .. Key("Jereman at the Cradle of Tranquility (43.0, 44.3)") .. " for the bauble.", 275738)
Route("Quest chain · Mount Hyjal", "Work Well Done: Ve'han's chain ends with Ketharas.",
  "Start " .. Quest("The Dying God") .. " with Velician (36.7, 78.2) and follow The Staff of the Mountain, Paying Back the Pact and Ve'han's Fall. Take "
  .. Quest("Work Well Done") .. " from Tiala Whitemane at the Summit of Eternity and turn in to " .. Key("Ketharas (73.4, 81.8)") .. ". Choose the ring; it is not boss loot.", 275740)
Route("Quest · Upper Blackrock Spire", "General Drakkisath's Demise (Alliance) or For The Horde! (Horde).",
  "Alliance: loot " .. Item("General Drakkisath's Command") .. " from Overlord Wyrmthalak in LBRS, see Marshal Maxwell at Morgan's Vigil, and defeat Drakkisath in UBRS.\n\nHorde: start "
  .. Quest("Warlord's Command") .. " from Goretooth in Kargath, then bring Rend Blackhand's head to Thrall after Eitrigg's Wisdom. Choose Eye of the Beast at the final turn-in.", 13968)
Route("Quest · Lower Blackrock Spire", "Maxwell's Mission (Alliance) or Warlord's Command (Horde).",
  "Alliance: start with " .. Quest("Bijou's Belongings") .. " and follow Message to Maxwell to Morgan's Vigil. Horde: speak to "
  .. Key("Warlord Goretooth in Kargath") .. ". Both quests require Omokk, Voone and Wyrmthalak; Horde also needs the Blackrock Documents. Choose the listed reward; the shackles and muzzle are separate choices.", 13958, 13961)
Route("Quest · Blackmaw Hold", "Blackmaw Reclamation: complete Blackmaw Counter-Offensive first.",
  "After " .. Quest("Blackmaw Counter-Offensive") .. ", take " .. Quest("Blackmaw Reclamation") .. " from "
  .. Key("Gatekeeper Rageroar in Ursolan (42.1, 20.2)") .. ". Loot Varrox Bleakhoof's head, return to Rageroar and choose Malefactor's End.", 260218)
Route("Quest chain · Mount Hyjal (Horde)", "Head Scratcher: finish Feathers in Flight at Zet'gan first.",
  "At level 54+, bring nine Hyjal Owl Feathers to " .. Key("Zet'gan (13.9, 54.8)") .. ". Take " .. Quest("Head Scratcher")
  .. ", use the Rabbit Carcass south of camp to lure the elite bear, return with its Scratchers and choose the hammer.", 281586)
Route("Quest chain · Eastern Plaguelands (Alliance Paladin verified)", "A Thane's Gratitude: loot the Mysterious Chest at the end of Orthas's chain.",
  "Loot " .. Item("Orthas' Favorite Gold Tooth") .. " from the Slack-Jawed Ghoul near the Undercroft and start Oi! Follow Orthas through Maleki's runestone in Stratholme Undead and Send Me On Me Way. Claim the hammer from the "
  .. Key("Mysterious Chest in Eastern Plaguelands (23.1, 73.5)") .. ". Horde access is unverified.", 227935)
Route("Quest chain · Sunken Temple (Alliance Paladin)", "Forging the Mightstone: choose Sanctified Orb in Chillwind Camp.",
  "At level 50+, start " .. Quest("Chillwind Point") .. " and finish Dispelling Evil and Inert Scourgestones. Loot two of each Voodoo Feather color from the six troll guardians. Turn in to "
  .. Key("Commander Ashlam Valorfist, Chillwind Camp (42.8, 84.0)") .. " and choose Sanctified Orb.", 20512)
Route("Shaman-only quest · Not a Paladin route", "WoWTBC lists the helm, but the quest is Shaman-only.",
  Quest("The Darkreaver Menace") .. " is a Shaman-only quest. The guide's placement is retained, but a Paladin cannot claim the bind-on-pickup helm this way.", 18807)
Route("Deck quest · Darkmoon Faire", "Turn in the Beasts Deck to Professor Thaddeus Paleo during the Faire.",
  "Combine the Ace through Eight of Beasts or buy the complete " .. Item("Beasts Deck") .. ". Use it to start " .. Quest("Darkmoon Beast Deck")
  .. " and bring it to " .. Key("Professor Thaddeus Paleo at the Darkmoon Faire") .. ". Deck turn-ins unlocked with Phase 1.", 19288)

local function Dungeon(wing, boss, ...)
  Route("Dungeon drop · " .. wing, boss .. ".", "Loot " .. Key(boss) .. " in " .. Key(wing) .. ".", ...)
end
Dungeon("Upper Blackrock Spire", "Gyth, Rend Blackhand's mount", 12960)
Dungeon("Upper Blackrock Spire", "Warchief Rend Blackhand", 22247, 18103, 18102)
Dungeon("Upper Blackrock Spire", "General Drakkisath", 13141, 16690, 16688, 16706)
Dungeon("Upper Blackrock Spire", "Jed Runewatcher (rare)", 12930)
Dungeon("Lower Blackrock Spire", "Spirestone Lord Magus (rare)", 13282)
Dungeon("Lower Blackrock Spire", "Crystal Fang (rare)", 13184, 13185)
Dungeon("Lower Blackrock Spire", "Mother Smolderweb", 13244)
Dungeon("Lower Blackrock Spire", "Gizrul the Slavener", 13205, 13208, 16718)
Dungeon("Stratholme Live", "Malor the Zealous", 276399)
Dungeon("Stratholme Live", "Cannon Master Willey", 22405)
Dungeon("Stratholme Undead", "Baron Rivendare", 13346, 16694, 13345, 22409)
Dungeon("Dire Maul North", "Captain Kromcrush", 18507)
Dungeon("Dire Maul West", "Immol'thar", 18389, 18391)
Dungeon("Dire Maul West", "Tendris Warpwood", 18390)
Dungeon("Dire Maul West", "Illyanna Ravenoak", 18386)
Dungeon("Dire Maul West", "Magister Kalendris", 18371, 18397)
Dungeon("Dire Maul East", "Alzzin the Wildshaper", 18327, 18318)
Dungeon("Scholomance", "Vectus", 276072, 276073)
Dungeon("Scholomance", "Marduk Blackpool", 276069)
Dungeon("Scholomance", "Ras Frostwhisper", 14522, 16689)
Dungeon("Scholomance", "Rattlegore", 14528)
Dungeon("Scholomance", "Jandice Barov", 14545, 14548)
Dungeon("Blackrock Depths", "Golem Lord Argelmach", 11819, 11823)
Dungeon("Blackrock Depths", "Ambassador Flamelash", 11832)
Dungeon("Shaper's Terrace", "Tor'Rel (paired with Izha'Rel)", 280013)
Route("Dungeon drop · Shaper's Terrace", "Snowtalon (15 blue crystals) or Vitrix (15 green); King Op also listed.",
  "Bring " .. Item("15 Blue Power Crystals for Snowtalon or 15 Green Power Crystals for Vitrix") .. " to the correct Archival Panels in "
  .. Key("Shaper's Terrace in northern Un'Goro Crater") .. ". Wowhead's Forever loot record also names the rare " .. Key("King Op")
  .. ". These are boss drops, not a general trash farm.", 280027)
Route("Dungeon drop · Shaper's Terrace", "Cinder (15 red crystals) or Vitrix (15 green).",
  "Use " .. Item("15 Red Power Crystals for Cinder or 15 Green Power Crystals for Vitrix") .. " at the correct Archival Panels. Defeat the summoned boss and loot it.", 280028)
Route("Dungeon drop · Shaper's Terrace", "Titanosaur; no crystal summon needed.",
  "Find " .. Key("Titanosaur on the main paved road inside Shaper's Terrace") .. ". This encounter does not require the Archival Panels.", 280011)
Route("Dungeon drop · Stratholme Live", "Grand Crusader Dathrohan / Balnazzar, the end of the Live wing.",
  "Fight " .. Key("Grand Crusader Dathrohan in the Scarlet Bastion") .. ". He transforms into Balnazzar; finish the fight and loot the boss. The Forever loot record names this encounter, not general trash.",
  16725, 18720)
Route("Dungeon drop · Stratholme Undead", "Ramstein the Gorger in Slaughter Square.",
  "Clear the three ziggurats, then the abominations in Slaughter Square to bring out " .. Key("Ramstein the Gorger") .. ". Loot him before proceeding to Baron Rivendare.", 18723)
Route("Dungeon drop · Stratholme Undead", "Stonespine is a rare gargoyle, not a guaranteed boss.",
  "Look for " .. Key("Stonespine near the ziggurats in Stratholme's Undead wing") .. ". He does not appear every run.", 13954)
Route("Dungeon drop · Stratholme Undead", "Black Guard Swordsmith; not a random trash drop.",
  "Look for the smith's blacksmithing plans near the Undead-side ziggurats. Kill the " .. Key("Black Guard Swordsmith") .. " and loot the skullcap.", 276434)
Route("Dungeon drop · Dire Maul North", "King Gordok himself, not the tribute chest.",
  "Loot " .. Key("King Gordok") .. " directly. The Forever item records list the king, not Mizzle's separate tribute chest.", 18523, 18525, 18526, 18527)
Route("Dungeon drop · Dire Maul North", "Kill Cho'Rush instead of leaving him alive for tribute.",
  "Tell your group before the run that you need " .. Key("Cho'Rush the Observer") .. "'s direct loot. Full tribute runs leave him alive.", 18490, 18485)
Route("Dungeon drop · Dire Maul North", "Ask for a tribute run and loot the tribute chest.",
  "Leave the guards alive and kill King Gordok, then speak to " .. Key("Mizzle the Crafty") .. " for the tribute. This robe is not direct loot from the king.", 18532)
Route("Dungeon drop · Dire Maul North", "Guard Slip'kik or Guard Mol'dar, not ordinary trash.",
  "The Forever item record lists " .. Key("Guard Slip'kik and Guard Mol'dar") .. " directly. A tribute run that skips the guards will not give these drops.", 18496)
Route("Summoned boss · Scholomance", "Kirtonos the Herald: use Blood of Innocents at the porch brazier.",
  "Bring someone with " .. Item("Blood of Innocents") .. ". Eva Sarkhoff gives it on " .. Quest("Kirtonos the Herald")
  .. " after her Krastinov quests. Summon him at the porch brazier and loot him; these items are drops, not Eva's quest reward.", 13960, 13969)
Route("Dungeon drop · Scholomance", "Clear the six side bosses before Darkmaster Gandling.",
  "The Forever loot record lists " .. Key("Doctor Theolen Krastinov, Lord Alexei Barov, Lady Illucia Barov, The Ravenian, Instructor Malicia and Lorekeeper Polkelt")
  .. ". Clear the side rooms; do not assume these drop from general trash.", 18682, 23201)
Route("Dungeon trash · Scholomance", "Scholomance trash or the Auction House.",
  "The Forever item record names the " .. Key("Scholomance Adept") .. " among the trash. The belt binds on equip; compare the Auction House before farming.", 18702)
Route("Dungeon drop · Scholomance", "Lord Alexei Barov; save these for the Tier 0.5 starter.",
  "Loot " .. Item("Lightforge Bracers") .. " from " .. Key("Lord Alexei Barov") .. ". Keep them to exchange for Soulforge Bindings during " .. Quest("An Earnest Proposition") .. ".", 16722)
Route("Summoned boss · Scholomance", "Kormok: use the Tier 0.5 brazier in Ras Frostwhisper's room.",
  "Bring a player with the appropriate Lord Valthalak's Amulet step or the completed Tier 0.5 " .. Item("Brazier of Invocation")
  .. ". Summon and loot " .. Key("Kormok in Ras Frostwhisper's room") .. ".", 22326, 22333)
Route("Summoned boss · Dire Maul East", "Isalien: use the Tier 0.5 brazier near Alzzin.",
  "Bring a player with the appropriate Lord Valthalak's Amulet quest or the completed Tier 0.5 " .. Item("Brazier of Invocation")
  .. ". Summon and kill " .. Key("Isalien in Alzzin's room") .. ". This one-handed mace can be paired with an off-hand.", 22315)
Route("Summoned bosses · Stratholme Live", "Sothos and Jarien: loot their heirlooms after the Tier 0.5 summon.",
  "Bring the brazier from the appropriate Lord Valthalak's Amulet step or the completed chain to " .. Key("Balnazzar's room")
  .. ". Defeat both spirits and loot their heirlooms chest.", 22327, 22329)
Route("Summoned boss · Lower Blackrock Spire", "Mor Grayhoof: summon with a Tier 0.5 brazier in Voone's room.",
  "Bring a player with the appropriate Tier 0.5 quest or completed brazier to " .. Key("War Master Voone's room") .. ". Defeat Mor Grayhoof for the off-hand.", 22319)
Route("Summoned boss · Lower Blackrock Spire", "Urok Doomhowl: bring a Pike and Omokk's Head.",
  "Collect " .. Item("Roughshod Pike and Highlord Omokk's Head") .. " and use the pile near the trolls to trigger " .. Key("Urok's tribute event") .. ". Loot Urok after the waves.", 13178)
Route("Dungeon drop · Blackrock Depths", "Phalanx in the Grim Guzzler, not the arena.",
  "Go to the " .. Key("Grim Guzzler") .. " and trigger the bar event so Phalanx becomes hostile. Defeat him and loot the shield.", 276879)
Route("Dungeon trash · Blackmaw Hold", "Blackmaw Hold trash or Auction House.",
  "The Forever loot record lists the necklace on Blackmaw and Legashi trash. It is not a guaranteed quest or boss reward, and it binds on equip.", 287035)
Route("World BoE · Auction House", "Bind-on-equip world drop; check the Auction House.",
  "Look for the exact item on the " .. Key("Auction House") .. ". Neither guide establishes a guaranteed boss or quest source.",
  940, 1443, 2243, 14553, 14558, 23203)

Route("Quest · Azshara", "Deadliest Catch: kill a Mammoth Shark and choose Bad Hat.",
  "At level 50+, see " .. Key("Berdun Cliffbrew at Talrendis Point (12.6, 77.4)") .. " on Alliance or "
  .. Key("Kurll at Valormok (21.8, 52.1)") .. " on Horde. Loot " .. Item("Mammoth Shark Steak")
  .. " from a Mammoth Shark off Azshara; this is a kill drop, not fishing. Alliance does Winter Frontier Fishery first. On Horde, check Kurll's earlier fishing quests if it isn't offered.", 260212)
Route("Paladin quest · Dire Maul (Alliance verified)", "Turn the Paladin book in to Lorekeeper Mykos in the library.",
  "At level 54+, use " .. Item("The Light and How to Swing It") .. " (item 18359) and turn it in to "
  .. Key("Lorekeeper Mykos in the Dire Maul Athenaeum") .. ". This is the Paladin version of the seal. Alliance is verified for item 18472; the Horde same-name quest does not confirm this item ID.", 18472)
Route("Quest · Mount Hyjal", "The Dying Ancients: finish Bark Bite first, then return to Fraxinus.",
  "At level 55+, take " .. Quest("The Dying Ancients") .. " from " .. Key("Fraxinus (53.4, 84.3)")
  .. ". Strike the corrupted tree by the pool east of him, kill Sunderbark, plant the seed in his remains, and return to Fraxinus. This shield is a quest reward, not boss loot.", 276754)
Route("Quest · Blackmaw Hold", "The Twin Bears: choose Wisdom of Ursol at Ursolan.",
  "At level 47+ and Neutral or better with Timbermaw Hold, take " .. Quest("The Twin Bears") .. " from "
  .. Key("Lorekeeper Nok in Ursolan, Azshara (41.3, 20.1)") .. ". Collect both totems inside Blackmaw Hold and choose Wisdom of Ursol over Guidance of Ursoc on turn-in.", 279892)
Route("Quest · Mount Hyjal", "Drum Up Trouble: finish Siegecraft and return to Kaylaena.",
  "At level 54+, finish " .. Quest("Siegecraft") .. " and take " .. Quest("Drum Up Trouble") .. " from "
  .. Key("Kaylaena Springwhisper (60.1, 61.2)") .. ". Use the drum on the ridge south of her workshop to lure Ghansurok into glaive-thrower range. Return and choose the mace. Bait the Beast is the follow-up.", 275698)
Route("Raid-gated quest · No verified pre-raid route", "The Only Prescription requires raid drops; do not plan a pre-raid farm.",
  "The recorded route is " .. Quest("The Only Prescription") .. " from Narain Soothfancy in Tanaris. It requires all eight Draconic for Dummies chapters, including ones from "
  .. Key("Onyxia and Ragnaros") .. ". No alternate pre-raid route is verified; the first raid unlock does not include Molten Core.", 21517)
Route("Quest · Blackrock Depths (Horde)", "The Rise of the Machines: choose the cloak at Lotwil's final turn-in.",
  "Follow the Horde chain from " .. Key("Hierophant Theodora Mulvadania in Burning Steppes") .. " to " .. Key("Lotwil Veriatus in Badlands (25.8, 45.1)")
  .. ". For the final step bring him Golem Lord Argelmach's Head and 10 Intact Elemental Cores from the golems in Blackrock Depths.", 12110)
Route("Quest · Western Plaguelands", "Legplates of the Chromatic Defier: choose the plate Legplates, not the mail Legguards.",
  "Start " .. Quest("The Matron Protectorate") .. " from Awbee in UBRS and follow Haleh and Jeziba to the "
  .. Key("Catalogue of the Wayward in Western Plaguelands (39.4, 66.6)") .. ". Bring Jeziba 1 Chromatic Carapace (Gyth), 10 Brilliant Chromatic Scales (UBRS), 10 Blood of Heroes (Plaguelands) and 5 Skin of Shadow (Scholomance).", 12945)
Route("Dungeon event · Blackrock Depths", "Clear the Seven in the Summoners' Tomb; check the reward chest.",
  "Defeat " .. Key("Doom'rel and the other Dark Iron dwarves in the Summoners' Tomb") .. ". The Forever record associates the hammer with this encounter and its chest, not routine trash.", 11923)

Route("Craft · Leatherworking 300", "Living Crown: buy or commission; pattern from Dire Maul East.",
  "Loot or buy " .. Item("Pattern: Living Crown") .. " from Warpwood Treants in Dire Maul East. The crown is BoE. Use a camp " .. Key("Sewing Machine")
  .. " with 20 Rugged Leather, 20 Living Essence, 20 Essence of Water, 10 Pristine Scale, 4 Cured Rugged Hide, 10 Rune Thread and 20 Fel Leather.", 252561)
Route("Craft · Elemental Leatherworking 245", "Living Shoulders: buy the BoE shoulders or commission a crafter.",
  "Look for the shoulders or tradable pattern on the Auction House. Bring 12 Rugged Leather, 4 Living Essence and 1 Rune Thread. The old Feralas vendor listing is not confirmed as current stock.", 15061)
Route("Craft · Blacksmithing 300", "Martyr's Legplates: Gordok Brutes drop the BoP plans.",
  "Buy the BoE legs or commission a smith with " .. Item("Plans: Martyr's Legplates") .. " from Dire Maul North. Use a camp " .. Key("Master Forge")
  .. " with 12 Legionite Bars, 20 Heavy Thorium Bars, 10 Essence of Fire and 2 Flasks of Distilled Wisdom.", 250600)
Route("Craft · Blacksmithing 300", "Breastplate of Salvation: plans from Legashi Summoners in Blackmaw Hold.",
  "Buy the BoE chest or commission a smith with the BoP plans. Use a camp " .. Key("Master Forge")
  .. " with 12 Legionite Bars, 80 Thorium Bars, 10 Blue Sapphires, 4 Azerothian Diamonds and 20 BoP Demonic Runes supplied by the smith.", 250601)
Route("Craft · Enchanting 265 · BoP", "Dormant Heart: formula from Mother Smolderweb; craft at the Black Forge.",
  "Loot the formula in " .. Key("Lower Blackrock Spire") .. ". Self-craft at the " .. Key("Black Forge near the end of the lower Molten Bridge in Blackrock Depths")
  .. " (not the Black Anvil) with 1 Blood of the Mountain, 1 Essence of Water and 3 Small Brilliant Shards. Buy the Blood on the Auction House or mine Dark Iron Deposits; no raid is required.", 249473)
Route("Craft · Enchanting 300 · BoP", "Libram of Holy Alacrity: Honored supply faction; 240 Merchant's Favor for the formula.",
  "At Honored with " .. Key("Azeroth Commerce Authority (Alliance) or Durotar Supply and Logistics (Horde)") .. ", buy the formula for " .. Key("240 Merchant's Favor")
  .. " from " .. Key("Alynsia, Three Corners, Redridge") .. " or " .. Key("Beneris, outside the Crossroads' west gate") .. ". "
  .. "Use a camp " .. Key("Arcane Forge") .. " with 4 Large Brilliant Shards, 3 Greater Eternal Essence, 4 Illusion Dust, 8 Viridian Dye, 4 Magenta Dye, 2 Cerulean Dye and 4 Scrolls of Intellect IV. Some databases list the finished libram at Pix Xizzix for 15 Reals, but live stock is unconfirmed.", 228175)
Route("Craft · Tailoring", "Timbermaw armor: Meilosh sells the pattern.",
  "Commission a tailor with the matching pattern from " .. Key("Meilosh in Timbermaw Hold") .. ". The crafter needs Honored for Wisdom or Revered for the Mantle. The finished item is BoE.", 19047, 19050)
Route("Craft · Tailoring", "Mooncloth armor: buy or commission a tailor.",
  "Compare the BoE finished piece with a commission. Each slot uses a separate tailoring pattern, so verify the crafter knows the exact recipe.", 14138, 15802, 18409, 18486)
Route("Craft · Tailoring 295", "Belt of the Archmage: buy or commission.",
  "Look for the pattern in " .. Key("Knot Thimblejack's cache in Dire Maul North") .. " or buy the BoE belt. The recipe uses Mooncloth, elemental essences, Large Brilliant Shards and Viridian Dye.", 18405)
Route("Craft · Leatherworking", "Ironfeather armor: buy or commission.",
  "Look for the exact finished piece on the Auction House or commission a crafter who knows the corresponding Ironfeather pattern. The shoulders use a different pattern from the chest.", 15067)
Route("Craft · Tribal Leatherworking 300", "Hide of the Wild: buy or commission; pattern from Knot's cache.",
  "In Dire Maul North, free " .. Key("Knot Thimblejack") .. " with a Gordok Shackle Key and check his cache for the pattern. Use a camp Sewing Machine; the finished cloak is BoE.", 18510)
Route("Craft · Leatherworking 290", "Girdle of Insight: buy or commission; pattern from Dire Maul North.",
  "Look for the pattern in " .. Key("Knot Thimblejack's cache") .. ". Bring 12 Rugged Leather, 12 Powerful Mojo, 2 Cured Rugged Hides and 4 Rune Thread or buy the BoE girdle.", 18504)
Route("Craft · Blacksmithing 290", "Whitesoul Helm: buy or commission; look for the dropped plans.",
  "Ask a smith with " .. Item("Plans: Whitesoul Helm") .. ". Bring 20 Thorium Bars, 4 Enchanted Thorium Bars, 6 Truesilver Bars, 6 Gold Bars and 2 Azerothian Diamonds, or buy the BoE helm.", 12633)
Route("Craft · Blacksmithing 265", "Dawnbringer Shoulders: Revered Argent Dawn plans; commission or buy.",
  "At Revered with Argent Dawn, check " .. Key("Argent Quartermaster Lightspark at Chillwind Camp") .. " for " .. Item("Plans: Dawnbringer Shoulders") .. ". Bring 20 Thorium Bars, 4 Arcanite Bars, 2 Huge Emeralds and 2 Essence of Water to an Armorsmith who knows the plans.", 12625)
Route("Craft · Blacksmithing 300", "Sageblade: commission a Master Swordsmith with a camp Master Forge.",
  "The tradable plans are rare high-level drops, including in Shaper's Terrace. Use a camp " .. Key("Master Forge")
  .. " with 12 Arcanite Bars, 2 Nexus Crystals, 2 Flasks of Supreme Power and 4 Enchanted Leather, or buy the BoE sword.", 22383)
Route("Craft · Alchemy 275 · BoP", "Alchemist's Stone: recipe from Dala Fairmaw; self-craft.",
  "Check " .. Key("Dala Fairmaw in Mount Hyjal") .. " for Recipe: Alchemist's Stone. Craft with 8 each of Essence of Fire, Earth, Air, Water and Living Essence, plus 2 Black Vitriol and 4 Black Lotus. You need Alchemy 275 to use it.", 13503)
Route("Craft · Engineering 275", "Major Recombobulator: buy or craft; Engineering 275 to use.",
  "The tradable gadget can be bought. For the schematic, check the " .. Key("Gordok Tribute chest in Dire Maul North")
  .. ". Craft with 2 Thorium Tubes, 1 Truesilver Transformer and 2 Runecloth.", 18637)

Dungeon("Upper Blackrock Spire", "Solakar Flamewreath (Rookery event)", 16695, 12606)
Dungeon("Lower Blackrock Spire", "Shadow Hunter Vosh'gajin", 12626)
Dungeon("Scholomance", "Darkmaster Gandling", 16693, 16686, 22433)
Dungeon("Dire Maul East", "Hydrospawn", 18317)
Dungeon("Dire Maul East", "Pusillin", 18316)
Dungeon("Dire Maul North", "Guard Fengus", 18459)
Dungeon("Dire Maul West", "Prince Tortheldrin", 18395)
Dungeon("Stratholme Live", "Hearthsinger Forresten (rare)", 13383, 16682)
Dungeon("Blackrock Depths", "Lord Roccor", 22234)
Dungeon("Blackrock Depths", "Princess Moira Bronzebeard", 12554)
Dungeon("Blackrock Depths", "Magmus", 22400)
Dungeon("Blackrock Depths", "Emperor Dagran Thaurissan", 11928)
Dungeon("Blackrock Depths", "Panzor the Invincible (rare)", 22245)
Dungeon("Blackrock Depths", "Hurley Blackbreath (Grim Guzzler event)", 22275)
Dungeon("Razorfen Downs", "Mordresh Fire Eye", 10769)
Dungeon("The Drowned City", "Var'Taka", 274613)
Dungeon("Maraudon", "Tinkerer Gizlock", 17718)
Dungeon("Scarlet Monastery Cathedral", "High Inquisitor Whitemane", 7721)
Route("Dungeon event · Stratholme", "Postmaster Malown: use the mailboxes to summon him.",
  "Collect mailbox keys and open mailboxes in Stratholme until " .. Key("Postmaster Malown") .. " spawns. Loot him for the headpiece or trousers.", 13390, 13389)
Route("Dungeon trash · Stratholme", "Check Stratholme trash or the Auction House.",
  "The published list points to Stratholme trash. The item is BoE; compare the Auction House rather than targeting a specific boss.", 18741, 18743, 16697, 16714)
Route("Dungeon trash · Blackrock Spire", "Check Blackrock Spire trash or the Auction House.",
  "The published list points to Blackrock Spire trash. The item is BoE and can be bought.", 16696)
Route("Dungeon drop · Stratholme Live", "Target Dathrohan / Balnazzar; older sources list summoned spirits.",
  "The Forever item record and WoWTBC.gg point to " .. Key("Grand Crusader Dathrohan / Balnazzar in the Scarlet Bastion")
  .. ". The pre-raid Wowhead guide gives only the zone. Older Jarien/Sothos loot tables conflict; don't assume that summon is required.", 22334)
Route("Dungeon drop · Stratholme Live", "Crimson Hammersmith in the Scarlet Bastion; one-handed mace.",
  "Look for the blacksmithing plans in the Scarlet Bastion to call out the " .. Key("Crimson Hammersmith")
  .. ". Kill and loot the smith. The mace is a drop, not crafted from the plans. Wowhead suggests pairing it with " .. Item("Lei of the Lifegiver") .. " if you lack the two-handed healing enchant.", 276404)
Route("Dungeon drop · Stratholme Live", "Dathrohan / Balnazzar; two-handed, so it uses both weapon slots.",
  "Defeat " .. Key("Grand Crusader Dathrohan / Balnazzar in the Scarlet Bastion")
  .. ". The pre-raid Wowhead guide favors this mace with Mighty Healing Power. Without that enchant it recommends " .. Item("Masterwork Crimson Hammer and Lei of the Lifegiver") .. ".", 18717)

Dungeon("Maraudon", "Princess Theradras", 17715)
Dungeon("Upper Blackrock Spire", "Pyroguard Emberseer", 12929)
Dungeon("Stratholme Undead", "Magistrate Barthilas", 13376)
Dungeon("Stratholme Live", "Timmy the Cruel (clear the courtyard)", 13403)
Dungeon("Sunken Temple", "Shade of Eranikus", 10833)
Dungeon("Blackrock Depths", "Verek beside Warder Stilgiss in the Vault", 276884)
Route("Dungeon drop · Dire Maul", "Tsu'zee, a rare spawn. Check Dire Maul West first.",
  "WoWTBC.gg places " .. Key("Tsu'zee") .. " in the West wing. EverlookDB lists North instead; the wing is disputed. The gloves are a boss drop, not a tribute reward.", 18387)
Route("Dungeon loot · Dire Maul North", "Check the Gordok tribute chest; sources disagree.",
  "Leave the guards alive, kill " .. Key("King Gordok") .. " and ask Mizzle for the tribute chest. EverlookDB lists the chest for these leggings; WoWTBC.gg lists Gordok Mastiff instead.", 18477)
Route("Dungeon trash · Blackrock Depths", "Blackrock Depths trash or the Auction House.",
  "Check the " .. Key("Auction House") .. " for the BoE cuffs or clear Blackrock Depths trash. No single boss is listed.", 12546)
Route("Dungeon trash · Blackmaw Hold", "Blackmaw Hold trash or the Auction House.",
  "Clear trash in " .. Key("Blackmaw Hold") .. " or buy these BoE legguards on the Auction House. WoWTBC.gg does not list a specific enemy.", 287029)
Route("Dungeon loot · Scholomance", "Clear the rooms before Gandling; exact source uncertain.",
  "WoWTBC.gg lists trash. EverlookDB also lists " .. Key("Lorekeeper Polkelt and Doctor Theolen Krastinov") .. " using older loot estimates. These gauntlets bind on pickup.", 14615)
Route("Rare spawn · Felwood", "Alshirr Banebreath or the Auction House.",
  "Hunt " .. Key("Alshirr Banebreath in Felwood") .. " for the vial or buy the BoE off-hand on the Auction House.", 284228)
Route("Quest · Dire Maul North and West", "Unfinished Gordok Business: return the gauntlet to Captain Kromcrush.",
  "Spare " .. Key("Captain Kromcrush in Dire Maul North") .. ", defeat King Gordok and take " .. Quest("Unfinished Gordok Business")
  .. " from Kromcrush. Loot the " .. Item("Gauntlet of Gordok Might") .. " from the Prince's Chest in Dire Maul West. Return to Kromcrush and choose one pair of gloves.", 18367, 18368, 18369)
Route("Quest · Blackrock Depths", "The Love Potion: choose Manacle Cuffs at the Grim Guzzler.",
  "Take " .. Quest("The Love Potion") .. " from " .. Key("Mistress Nagmara at the Grim Guzzler") .. ". Fill her vial in Un'Goro Crater (31.7, 50.0). Return with the vial, 4 Gromsblood and 10 Giant Silver Veins.", 11962)
Route("Quest · Winterspring", "Leggings of Arcana: bring materials and 50 gold to Malyfous Darkhammer.",
  "Start " .. Quest("Leggings of Arcana") .. " at " .. Key("Malyfous's Catalogue in Everlook") .. ". Bring 1 Pristine Hide of the Beast, 5 Frayed Abomination Stitchings, 5 Arcanite Bars, 5 Frostwhisper's Embalming Fluid and 50 gold to Malyfous Darkhammer.", 12756)
Route("Quest · The Hinterlands (Horde)", "Job Opening: Guard Captain of Revantusk Village. Choose the Jewel, not the Rune.",
  "Read " .. Key("Call to Arms! in Revantusk Village (79.1, 79.0)") .. ". Kill 20 each of Vilebranch Berserkers, Shadow Hunters, Blood Drinkers and Soul Eaters. Return to " .. Key("Primal Torntusk") .. " and choose the Jewel.", 270225)
Route("Quest chain · The Hinterlands (Alliance)", "Saving Sharpbeak: free Sharpbeak and return to Talonaxe.",
  "Finish " .. Quest("Return to the Hinterlands") .. " at " .. Key("Gryphon Master Talonaxe in Aerie Peak") .. ". Take " .. Quest("Saving Sharpbeak") .. ", kill Vile Priestess Hexx atop Jintha'Alor, unlock the cage and return to Talonaxe for the icon.", 270276)
Route("Craft · Leatherworking 300", "Commission a leatherworker or buy the BoE Black Dragonscale Helm.",
  "EverlookDB lists the pattern on " .. Key("Blackhand Assassins in Upper Blackrock Spire") .. ". Bring 20 Rugged Leather, 40 Black Dragonscales, 12 Enchanted Leather, 4 Cured Rugged Hides, 10 Pristine Scales, 2 Rune Thread and 20 Fel Leather.", 252605)
Route("Craft · Leatherworking 260", "Commission a leatherworker or buy the BoE Blue Dragonscale Breastplate.",
  "The pattern is listed at " .. Key("Blimo Gadgetspring in Azshara") .. ". Bring 28 Rugged Leather, 30 Blue Dragonscales, 1 Cured Rugged Hide and 1 Rune Thread.", 15048)

addonTable.BiSGuides["paladin-holy"] = {
  class = "PALADIN", className = "Paladin", spec = "Holy", rangedSlot = "Relics", weaponSlot = "Weapons",
  wowhead = {
    guide = "https://www.wowhead.com/forever/guide/classes/paladin/holy/bis-gear",
    author = "Harreks", updated = "2026-12-02", patch = "1.60.1",
    acquisition = acquisition,
    reals = {[272405] = 100, [272406] = 75, [272407] = 75, [272413] = 75, [272436] = 50, [272439] = 125},
    slots = {
      {label = "Head", rows = {
        {"BiS", "Living Crown ( Leatherworking)", {{252561, "Living Crown"}}},
        {"Great", "Tier 0.5", {{226981, "Soulforge Crown"}}},
        {"Great", "Deadliest Catch (Azshara)", {{260212, "Bad Hat"}}},
        {"Good", "Gyth (Blackrock Spire)", {{12960, "Tribal War Feathers"}}},
        {"Good", "Cho'Rush the Observer (Dire Maul)", {{18490, "Insightful Hood"}}},
        {"Good", "Black Guard Swordsmith (Stratholme)", {{276434, "Black Guard Skullcap"}}},
      }},
      {label = "Shoulders", note = "The first pick assumes the two-piece blue Honor set bonus. Without it, consider the alternatives.", rows = {
        {"BiS", "PvP", {{272855, "Premier Luminous Shoulders", faction = "Alliance"}}},
        {"Great", "Living Shoulders ( Leatherworking)", {{15061, "Living Shoulders"}}},
        {"Great", "Tier 0.5", {{226979, "Soulforge Epaulets"}}},
        {"Good", "Jandice Barov (Scholomance)", {{14548, "Royal Cap Spaulders"}}},
        {"Good", "Cannon Master Willey (Stratholme)", {{22405, "Mantle of the Scarlet Crusade"}}},
      }},
      {label = "Back", rows = {
        {"BiS", "Pix Xizzix (Stranglethorn Vale): 75", {{272413, "Drape of Recovery"}}},
        {"Great", "Vendor: 8 54 92", {{19526, "Battle Healer's Cloak", faction = "Horde"}, {19530, "Caretaker's Cape", faction = "Alliance"}}},
        {"Good", "Immol'thar (Dire Maul)", {{18389, "Cloak of the Cosmos"}}},
        {"Good", "Vectus (Scholomance)", {{276072, "Soulwoven Drape"}}},
      }},
      {label = "Chest", rows = {
        {"BiS", "Drop", {{280027, "Crownroar Chestplate"}}},
        {"Great", "Baron Rivendare (Stratholme)", {{13346, "Robes of the Exalted"}}},
        {"Great", "Tier 0.5", {{226984, "Soulforge Embrace"}}},
        {"Great", "Tor'Rel (The Shaper's Terrace)", {{280013, "Frostfang Mail Vest"}}},
        {"Great", "Snowtalon, Vitrix & King Op (The Shaper's Terrace)", {{280027, "Crownroar Chestplate"}}},
        {"Good", "Malor the Zealous (Stratholme)", {{276399, "Plate of the Scarlet Bastion"}}},
      }},
      {label = "Wrists", rows = {
        {"BiS", "Kirtonos the Herald (Scholomance)", {{13969, "Loomguard Armbraces"}}},
        {"Great", "King Gordok (Dire Maul)", {{18525, "Bracers of Prosperity"}}},
        {"Option", "Lord Alexei Barov (Scholomance)", {{16722, "Lightforge Bracers"}}},
      }},
      {label = "Hands", note = "The first pick assumes the two-piece blue Honor set bonus. Without it, consider the alternatives.", rows = {
        {"BiS", "PvP", {{273363, "Premier Luminous Gauntlets", faction = "Alliance"}}},
        {"Great", "Tier 0.5", {{226982, "Soulforge Fists"}}},
        {"Great", "King Gordok (Dire Maul)", {{18527, "Harmonious Gauntlets"}}},
        {"Great", "Mother Smolderweb (Blackrock Spire)", {{13244, "Gilded Gauntlets"}}},
        {"Good", "Cinder & Vitrix (The Shaper's Terrace)", {{280028, "Heartflame Gauntlets"}}},
        {"Good", "Crystal Fang (Blackrock Spire)", {{13184, "Fallbrush Handgrips"}}},
      }},
      {label = "Waist", rows = {
        {"BiS", "Drop", {{14553, "Sash of Mercy"}}},
        {"Great", "Alzzin the Wildshaper (Dire Maul)", {{18327, "Whipvine Cord"}}},
        {"Great", "Immol'thar (Dire Maul)", {{18391, "Eyestalk Cord"}}},
        {"Great", "Zone Drop (Scholomance)", {{18702, "Belt of the Ordained"}}},
      }},
      {label = "Legs", rows = {
        {"BiS", "Martyr's Legplates ( Blacksmithing)", {{250600, "Martyr's Legplates"}}},
        {"Great", "Illyanna Ravenoak (Dire Maul)", {{18386, "Padre's Trousers"}}},
        {"Great", "Scholomance", {{18682, "Ghoul Skin Leggings"}}},
        {"Great", "Tier 0.5", {{226980, "Soulforge Leggings"}}},
        {"Good", "Tendris Warpwood (Dire Maul)", {{18390, "Tanglemoss Leggings"}}},
        {"Good", "Ras Frostwhisper (Scholomance)", {{14522, "Maelstrom Leggings"}}},
      }},
      {label = "Feet", rows = {
        {"BiS", "Stonespine (Stratholme)", {{13954, "Verdant Footpads"}}},
        {"Good", "Tier 0.5", {{226983, "Soulforge Treads"}}},
        {"Good", "Captain Kromcrush (Dire Maul)", {{18507, "Boots of the Full Moon"}}},
        {"Good", "Spirestone Lord Magus (Blackrock Spire)", {{13282, "Ogreseer Tower Boots"}}},
        {"Good", "Warchief Rend Blackhand (Blackrock Spire)", {{22247, "Faith Healer's Boots"}}},
        {"Option", "Grand Crusader Dathrohan (Stratholme)", {{16725, "Lightforge Boots"}}},
      }},
      {label = "Neck", rows = {
        {"BiS", "Ramstein the Gorger (Stratholme)", {{18723, "Animated Chain Necklace"}}},
        {"Good", "Kirtonos the Herald (Scholomance)", {{13960, "Heart of the Fiend"}}},
        {"Option", "General Drakkisath (Blackrock Spire)", {{13141, "Tooth of Gnarr"}}},
        {"Option", "Falrin's Vendetta (Dire Maul)", {{22149, "Beads of Ogre Mojo"}}},
      }},
      {label = "Rings", rows = {
        {"BiS", "Zone Drop (Stratholme)", {{22334, "Band of Mending"}}},
        {"BiS", "In Dreams (Western Plaguelands)", {{16058, "Fordring's Seal"}}},
        {"Great", "Pix Xizzix (Stranglethorn Vale): 75", {{272407, "Blessed Band of Light"}}},
      }},
      {label = "Trinkets", rows = {
        {"BiS", "Pix Xizzix (Stranglethorn Vale): 125", {{272439, "Serenity Field"}}},
        {"BiS", "The Light and How To Swing It (Dire Maul)", {{18472, "Royal Seal of Eldre'Thalas"}}},
        {"Great", "Golem Lord Argelmach (Blackrock Depths)", {{11819, "Second Wind"}}},
        {"Great", "Ambassador Flamelash (Blackrock Depths)", {{11832, "Burst of Knowledge"}}},
        {"Good", "Dormant Heart of the Mountain ( Enchanting)", {{249473, "Dormant Heart of the Mountain"}}},
        {"Option", "Jed Runewatcher (Blackrock Spire)", {{12930, "Briarwood Reed"}}},
      }},
      {label = "Weapons", note = "With Mighty Healing Power, Wowhead favors the two-handed Hammer of the Grand Crusader. Otherwise, pair Masterwork Crimson Hammer with Lei of the Lifegiver.", rows = {
        {"BiS", "Grand Crusader Dathrohan (Stratholme)", {{18717, "Hammer of the Grand Crusader"}}},
        {"Great", "Crimson Hammersmith (Stratholme)", {{276404, "Masterwork Crimson Hammer"}}},
        {"Good", "Kormok (Scholomance)", {{22333, "Hammer of Divine Might"}}},
        {"Option", "Marduk Blackpool (Scholomance)", {{276069, "Gravetoll Gavel"}}},
      }},
      {label = "Offhands", note = "Held-in-off-hand items and shields require a one-handed weapon.", rows = {
        {"Great", "Frostwolf Clan / Stormpike Guard (Exalted)", {{19312, "Lei of the Lifegiver"}}},
        {"Great", "King Gordok (Dire Maul)", {{18523, "Brightly Glowing Stone"}}},
        {"Good", "Phalanx (Blackrock Depths)", {{276879, "Backroom Bulwark"}}},
        {"Good", "The Dying Ancients (Mount Hyjal)", {{276754, "Sunderbark Vigil"}}},
        {"Good", "Rattlegore (Scholomance)", {{14528, "Rattlecage Buckler"}}},
      }},
      {label = "Relics", rows = {
        {"BiS", "Pix Xizzix (Stranglethorn Vale): 50", {{272436, "Libram of Economy"}}},
        {"Good", "Scholomance", {{23201, "Libram of Divinity"}}},
      }},
    },
    sets = {
      {name = "Overall BiS", note = "Wowhead's pre-raid build uses a two-handed mace and leaves the off-hand empty.", picks = {
        {"Head", "Head", {252561, "Living Crown"}, "Living Crown ( Leatherworking): Rugged Leather x20, Living Essence x20, Essence of Water x20, Pristine Scale x10, Cured Rugged Hide x4, Rune Thread x10, Fel Leather x20"},
        {"Neck", "Neck", {18723, "Animated Chain Necklace"}, "Ramstein the Gorger (Stratholme)"},
        {"Shoulders", "Shoulders", {274247, "Premier Lamellar Shoulders", faction = "Horde"}, "PvP"},
        {"Back", "Back", {272413, "Drape of Recovery"}, "Pix Xizzix (Stranglethorn Vale): 75"},
        {"Chest", "Chest", {280027, "Crownroar Chestplate"}, "Zone Drop (The Shaper's Terrace)"},
        {"Wrist", "Wrists", {13969, "Loomguard Armbraces"}, "Kirtonos the Herald (Scholomance)"},
        {"Hands", "Hands", {274256, "Premier Lamellar Gauntlets", faction = "Horde"}, "PvP"},
        {"Waist", "Waist", {14553, "Sash of Mercy"}, "Drop"},
        {"Legs", "Legs", {250600, "Martyr's Legplates"}, "Martyr's Legplates ( Blacksmithing): Legionite Bar x12, Heavy Thorium Bar x20, Essence of Fire x10, Flask of Distilled Wisdom x2"},
        {"Feet", "Feet", {13954, "Verdant Footpads"}, "Stonespine (Stratholme)"},
        {"Ring 1", "Rings", {22334, "Band of Mending"}, "Zone Drop (Stratholme)"},
        {"Ring 2", "Rings", {16058, "Fordring's Seal"}, "In Dreams (Western Plaguelands)"},
        {"Trinket 1", "Trinkets", {272439, "Serenity Field"}, "Pix Xizzix (Stranglethorn Vale): 125"},
        {"Trinket 2", "Trinkets", {18472, "Royal Seal of Eldre'Thalas"}, "The Light and How To Swing It (Dire Maul)"},
        {"Main Hand", "Weapons", {18717, "Hammer of the Grand Crusader"}, "Zone Drop (Stratholme)"},
        {"Ranged", "Relics", {272436, "Libram of Economy"}, "Pix Xizzix (Stranglethorn Vale): 50"},
      }},
    },
  },
}
