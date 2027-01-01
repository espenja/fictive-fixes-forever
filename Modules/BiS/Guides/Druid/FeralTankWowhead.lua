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
local tierStart = "At level 58, start " .. Quest("An Earnest Proposition") .. " with "
  .. Key("Deliana (Ironforge, 43.6, 52.7)") .. " or " .. Key("Mokvar (Orgrimmar, 35.0, 38.3)") .. ". "
Route("Tier 0.5 quest · Stage 1", "An Earnest Proposition: exchange Wildheart Bracers.",
  tierStart .. "Bring " .. Item("Wildheart Bracers") .. ", " .. Key("20 gold")
  .. " and 15 Winterspring Blood Samples (Alliance) or Silithus Venom Samples (Horde). Choose the Feral Tank wristguards or Feral DPS bands for the item shown.",
  226796, 226788)
Route("Tier 0.5 quest · Stage 2", "Just Compensation: exchange Wildheart Belt and Gloves.",
  tierStart .. "After the bracer step, follow " .. Quest("A Supernatural Device") .. " to " .. Key("Mux Manascrambler")
  .. " in Gadgetzan for the Ghost Revealer. For " .. Quest("Just Compensation") .. ", give "
  .. Item("Wildheart Belt and Wildheart Gloves") .. " to Deliana or Mokvar. Choose the tank bundle for Waistguard or Grips, or the Feral DPS bundle for Girdle or Fists.",
  226797, 226802, 226789, 226793)
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: exchange Wildheart Boots, Kilt and Spaulders.",
  tierStart .. "Use the Ghost Revealer outside Stratholme to find " .. Key("Anthion Harmon")
  .. ". Complete the timed rescue and later steps, including " .. Quest("The Challenge") .. " in Blackrock Depths. For "
  .. Quest("Anthion's Parting Words") .. ", hand " .. Item("Wildheart Boots, Wildheart Kilt and Wildheart Spaulders")
  .. " in to Deliana or Mokvar. Choose the tank bundle for Treads, Legguards or Pauldrons; choose Feral DPS for Walkers, Trousers or Epaulets.",
  226798, 226799, 226803, 226790, 226791, 226794)
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: exchange Wildheart Cowl and Vest.",
  tierStart .. "Finish the earlier upgrades and follow " .. Key("Bodley") .. " through the final stage, including "
  .. Quest("Mea Culpa, Lord Valthalak") .. " in Upper Blackrock Spire. Buy the Hallowed Brazier at " .. Key("Honored with Argent Dawn")
  .. ". For " .. Quest("Saving the Best for Last") .. ", turn in " .. Item("Wildheart Cowl") .. " (Darkmaster Gandling, Scholomance) and "
  .. Item("Wildheart Vest") .. " (General Drakkisath, UBRS). Choose the tank bundle for Faceguard or Armor, or Feral DPS for Cap or Tunic.",
  226801, 226804, 226792, 226795)
Route("Reals vendor · Booty Bay", "Pix Xizzix, Booty Bay (Stranglethorn Vale).",
  "At level 60, find " .. Key("Pix Xizzix") .. " in Booty Bay (28.4, 75.8). Buy with " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest.", 272396, 272408, 272409, 272414, 272415, 272428)
Route("Reals vendor · Booty Bay", "Pix Xizzix; equip only one Undermine trinket.",
  "At level 60, find " .. Key("Pix Xizzix") .. " in Booty Bay (28.4, 75.8). Earn " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest. These trinkets share a limit of one equipped Undermine trinket.", 272437, 272440)
Route("Quest chain · Eastern Plaguelands", "Hidden Treasures: open Joseph's Chest behind Pamela's house.",
  "Start " .. Quest("Pamela's Doll") .. " with " .. Key("Pamela Redpath in Darrowshire (31.1, 78.0)")
  .. ". Follow the Marlene, Chromie and Carlin quests to " .. Quest("The Battle of Darrowshire")
  .. ". Complete the battle, speak to Joseph's spirit, then return to Pamela. On " .. Quest("Hidden Treasures")
  .. ", use Joseph's Key to open the chest behind her house. The ring is a guaranteed reward.", 15855)
Route("Quest · Blackmaw Hold", "Blackmaw Reclamation: finish Azshara's Timbermaw chain before entering.",
  "At level 47+ and Neutral with Timbermaw Hold, start " .. Quest("The Legashi Threat") .. " at " .. Key("Ekkal, Azshara (41.9, 38.9)")
  .. ". Follow the chain through " .. Quest("Chieftain Bloodmaw") .. " and " .. Quest("Blackmaw Counter-Offensive")
  .. ". Accept " .. Quest("Blackmaw Reclamation") .. " from " .. Key("Gatekeeper Rageroar, Ursolan (42.1, 20.2)")
  .. " before the dungeon. Loot the head from " .. Key("Varrox Bleakhoof") .. " and return to Rageroar to choose the ring.", 260216)
Route("Quest · Blackrock Depths (Horde)", "The Princess Saved? Kill Dagran, leave Moira alive, then speak to her.",
  "Start " .. Quest("Disharmony of Flame") .. " with " .. Key("Thunderheart in Kargath, Badlands")
  .. ". After Overmaster Pyron, follow Galamav's " .. Quest("Commander Gor'shak") .. " and the prison steps to Thrall. On "
  .. Quest("The Royal Rescue") .. ", kill Emperor Dagran Thaurissan but leave Moira alive. Speak to her for " .. Quest("The Princess Saved?")
  .. " and return to Thrall in Orgrimmar. Choose " .. Item("Thrall's Resolve") .. ", not Eye of Orgrimmar.", 12544)
local hyjalRoute = "Start " .. Quest("The Dying God") .. " with " .. Key("Velician in Mount Hyjal (36.7, 78.3)")
  .. ". Follow the Hyjal storyline to Ketharas's grove, then finish " .. Quest("The Staff of the Mountain")
  .. ", " .. Quest("Paying Back the Pact") .. " and " .. Quest("Ve'han's Fall") .. ". Take " .. Quest("Work Well Done")
  .. " from Tiala Whitemane at the Summit of Eternity and turn in to Ketharas. "
Route("Quest chain · Mount Hyjal", "Work Well Done: Tiala Whitemane to Ketharas's grove.",
  hyjalRoute .. "Choose the " .. Item("Horn of Ve'han") .. "; the ring and bracers are competing choices.", 275736)
Route("Quest chain · Mount Hyjal", "Work Well Done: choose the wristguards instead of the horn or ring.",
  hyjalRoute .. "Choose the " .. Item("Wild Wristguards") .. "; the ring and horn are competing choices.", 275739)
Route("Tier 0.5 quest · Dire Maul", "Falrin's Vendetta: collect 25 Ogre Warbeads.",
  tierStart .. "Follow the upgrade chain to " .. Quest("Anthion's Old Friend") .. " and find " .. Key("Falrin Treeshaper")
  .. " in the Dire Maul Athenaeum. Collect 25 " .. Item("Ogre Warbeads") .. " from ogres in Dire Maul or Blackrock Spire for "
  .. Quest("Falrin's Vendetta") .. ". Choose Beads of Ogre Might, not Beads of Ogre Mojo.", 22150)
Route("Quest · The Hinterlands (Alliance)", "Saving Sharpbeak: Gryphon Master Talonaxe, Aerie Peak.",
  "Start " .. Quest("Witherbark Cages") .. " at " .. Key("Gryphon Master Talonaxe, Aerie Peak (9.7, 44.5)")
  .. ". Follow the chain through Zul'Farrak for Nekrum's Medallion. For " .. Quest("Saving Sharpbeak")
  .. ", loot Vile Priestess Hexx's key at Jintha'Alor, free Sharpbeak and return to Talonaxe. The trinket is guaranteed.", 270275)
Route("Quest · The Hinterlands (Horde)", "Job Opening: use the Call to Arms! notice in Revantusk Village.",
  "Take " .. Quest("Job Opening: Guard Captain of Revantusk Village") .. " from the " .. Key("Call to Arms! notice")
  .. " in Revantusk Village. Kill 20 each of the Vilebranch Berserkers, Shadow Hunters, Blood Drinkers and Soul Eaters at Jintha'Alor. Turn in to Primal Torntusk; the rune is guaranteed.", 19120)
Route("Quest · Upper Blackrock Spire", "General Drakkisath's Demise (Alliance) or For The Horde! (Horde).",
  "Alliance: loot " .. Item("General Drakkisath's Command") .. " from Overlord Wyrmthalak in LBRS. Take it to " .. Key("Marshal Maxwell in Morgan's Vigil")
  .. ", kill Drakkisath in UBRS for " .. Quest("General Drakkisath's Demise") .. " and return to Maxwell.\n\nHorde: start "
  .. Quest("Warlord's Command") .. " with Warlord Goretooth in Kargath. Finish it and Eitrigg's Wisdom, then bring Rend Blackhand's head to Thrall for "
  .. Quest("For The Horde!") .. ". Both factions must choose " .. Item("Mark of Tyranny") .. " instead of the other trinkets.", 13966)
Route("Quest · Blacksmithing", "Did You Lose This? Requires Blacksmithing 210.",
  "At level 40+ with " .. Key("Blacksmithing 210") .. ", follow the Mithril Order path via McGavan (Booty Bay) and Galvan the Ancient (Stranglethorn Vale). Finish Trenton's three ornate mithril hand-ins, then complete "
  .. Quest("Did You Lose This?") .. " with " .. Key("Trenton Lighthammer in Gadgetzan (51.4, 28.8)")
  .. ". Expert Blacksmith! is the follow-up, not the trinket reward.", 10418)
Route("PvP vendor · Arathi Basin (Alliance)", "Friendly with the League of Arathor; buy the level-58 version.",
  "Earn Arathi Basin reputation to " .. Key("Friendly") .. " and buy the level-58 " .. Item("Talisman of Arathor") .. " from "
  .. Key("Samuel Hawke, Refuge Pointe (46.0, 45.2)") .. " in the Arathi Highlands. Lower-level versions use the same name.", 20071)
Route("PvP vendor · Arathi Basin (Horde)", "Friendly with The Defilers; buy the level-58 version.",
  "Earn Arathi Basin reputation to " .. Key("Friendly") .. " and buy the level-58 " .. Item("Defiler's Talisman") .. " from "
  .. Key("Rutherford Twing, Hammerfall (73.4, 29.8)") .. " in the Arathi Highlands. Lower-level versions use the same name.", 20072)
Route("PvP vendor · Warsong Gulch (Horde)", "Exalted with the Warsong Outriders; Kelm Hargunth.",
  "Earn Warsong Gulch reputation to " .. Key("Exalted") .. ", then buy the exact item from "
  .. Key("Kelm Hargunth at Mor'shan Base Camp, The Barrens (46.6, 8.4)") .. ".", 22741, 22740)
Route("PvP vendor · Warsong Gulch (Alliance)", "Exalted with the Silverwing Sentinels; Illiyana Moonblaze.",
  "Earn Warsong Gulch reputation to " .. Key("Exalted") .. ", then buy from "
  .. Key("Illiyana Moonblaze at Silverwing Grove, Ashenvale (61.5, 83.8)") .. ".", 22750)
Route("PvP vendor · Alterac Valley", "Exalted with Stormpike Guard (Alliance) or Frostwolf Clan (Horde).",
  "Earn " .. Key("Exalted") .. " in Alterac Valley. Buy for gold from " .. Key("Thanthaldis Snowgleam") .. " (Alliance) or "
  .. Key("Jekyll Flandring") .. " (Horde) at your faction's Alterac Valley entrance in the Alterac Mountains.", 19323, 19325)
Route("Quest · Alterac Valley", "Win the Battle of/for Alterac; choose the spear in the Hero follow-up.",
  "At level 58+ take " .. Quest("The Battle of Alterac") .. " from Prospector Stonehewer (Alliance) or " .. Quest("The Battle for Alterac")
  .. " from Voggah Deathgrip (Horde) before queuing. Kill the enemy general and return for " .. Quest("Hero of the Stormpike / Hero of the Frostwolf")
  .. ". Choose the spear; the victory route does not require Exalted.", 19106)
Route("Quest exchange · Darkmoon Faire", "Turn in the Elementals Deck to Professor Thaddeus Paleo.",
  "Combine the Ace through Eight of Elementals or buy the complete " .. Item("Elementals Deck") .. ". Use the deck to start "
  .. Quest("Darkmoon Elementals Deck") .. " and visit " .. Key("Professor Thaddeus Paleo") .. " while the Faire is in Elwynn Forest or Mulgore.", 19289)
Route("Quest exchange · Darkmoon Faire", "Gelvas Grimegate: trade 1,200 Darkmoon Faire Prize Tickets.",
  "When the Faire is open, bring " .. Item("1,200 Darkmoon Faire Prize Tickets") .. " to " .. Key("Gelvas Grimegate")
  .. " for " .. Quest("1200 Tickets - Amulet of the Darkmoon") .. ". This is a ticket exchange, not a deck turn-in.", 19491)
Route("Quest · Azshara (Alliance)", "Your Final Reward: follow Commander Truesong and Saria Fairmoon.",
  "Start " .. Quest("Making Contact") .. " at " .. Key("Talrendis Point (11.8, 78.4)") .. ". Follow Saria Fairmoon's chain through "
  .. Quest("A Monumental Task") .. ", complete the event and choose the tablet from Saria's Knapsack (49.4, 41.8) for "
  .. Quest("Your Final Reward") .. ". Highborne Tablets is an earlier step, not the reward.", 260205)
Route("Quest · Sunken Temple", "The Essence of Eranikus: use the Font after defeating the Shade.",
  "Loot and use " .. Item("Essence of Eranikus") .. " from the Shade. Check the reward at the " .. Key("Essence Font in the back-left of his room")
  .. ": player reports show the trinket there, but databases disagree. If received, do not hand it in to Itharius if you want to keep it.", 10455)
Route("Quest · Stratholme (verify reward)", "The Active Agent: check Betina Bigglezink's reward preview.",
  "Complete " .. Quest("The Flesh Does Not Lie") .. " at " .. Key("Betina Bigglezink in Eastern Plaguelands (71.7, 49.9)")
  .. ", then collect Scourge Data in Stratholme for " .. Quest("The Active Agent")
  .. ". Server-cache and datamined records disagree about whether the Seal remains a choice. Verify before committing to the chain.", 13209)
Route("Quest · Feralas", "Maul or Nothing!: collect trophies from three rares in The Maul.",
  "On " .. Quest("Maul or Nothing!") .. ", kill " .. Key("Mushgog, The Razza and Skarr the Unbreakable")
  .. " in The Maul, Feralas (around 62.5, 30). Turn in the three trophies for the relic. The quest giver is not confirmed.", 277559)
Route("Quest · Mount Hyjal (Horde)", "Head Scratcher: Zet'gan in Mount Hyjal.",
  "At level 54+, take " .. Quest("Head Scratcher") .. " from " .. Key("Zet'gan (13.8, 54.4)")
  .. ". Kill Head Scratcher (34.8, 72.9), loot the Scratchers, return to Zet'gan and choose Nature's Cull.", 281588)
Route("Source not listed", "WoWTBC.gg lists no confirmed acquisition.",
  "This item is retained in the published order. Its Forever client record is not proof that it drops or can be earned. Do not plan a farm without a confirmed source.", 19986, 20522)

Route("Boss drop · Gnomeregan", "Crowd Pummeler 9-60; keep the mace and recharge it.",
  "Kill " .. Key("Crowd Pummeler 9-60") .. " in Gnomeregan. The mace is Unique and has three charges. A "
  .. Item("9-60 Battery Pack") .. " restores three charges; the same boss drops the pack. Wowhead recommends using the haste, then swapping back to a normal tank weapon after it expires.", 9449)
Route("Tribute chest · Dire Maul North", "Spare the guards; loot Gordok Tribute after killing King Gordok.",
  "Run " .. Key("Dire Maul North as a Tribute run") .. ". Bypass the guards and other optional bosses, defeat King Gordok, then speak to Mizzle the Crafty to claim "
  .. Item("Gordok Tribute") .. ". The maul is tribute chest loot, not a direct drop from Mizzle.", 18531)
Route("Boss drop · Blackrock Depths", "Ambassador Flamelash, past the Grim Guzzler.",
  "Defeat " .. Key("Ambassador Flamelash") .. " in the Chamber of Enchantment past the Grim Guzzler. This weapon is the guide's AoE swap: its proc damages nearby targets and grants a short fire shield.", 11809)
Route("Boss drop · Blackmaw Hold", "Bonesnout the Unbroken: clear the four ritualists first.",
  "Enter " .. Key("Blackmaw Hold in Azshara") .. " and reach Bonesnout's Thicket. Kill the four Legashi Ritualists to remove Bonesnout's damage resistance, then kill and loot "
  .. Key("Bonesnout the Unbroken") .. ". The halberd is boss loot, not a quest reward.", 280059)
Route("Zone drop · The Shaper's Terrace", "Tradeable belt from mobs in The Shaper's Terrace; check the Auction House.",
  "Loot non-boss enemies inside " .. Key("The Shaper's Terrace in Un'Goro Crater") .. " or buy the BoE belt on the Auction House.", 287040)
Route("Zone drop · Alcaz Prison", "Loot non-boss enemies in Alcaz Prison or check the Auction House.",
  "Run " .. Key("Alcaz Prison in Dustwallow Marsh") .. " and loot the regular enemies. WoWTBC.gg lists a trash drop, not a specific boss. The item binds on equip.", 287019, 287024)
Route("Miniboss drops · Sunken Temple", "Six balcony minibosses; check the random suffix.",
  "Kill the six Atal'ai balcony minibosses in " .. Key("The Temple of Atal'Hakkar") .. ": Gasher, Zolo, Zul'Lor, Mijan, Loro and Hukku. The shoulders bind on pickup and have random stats.", 10783)
Route("Summoned boss drop · Lower Blackrock Spire", "Urok Doomhowl: Omokk's Head and a Roughshod Pike on the tribute pile.",
  "In Lower Blackrock Spire, loot " .. Item("Omokk's Head") .. " and pick up a " .. Item("Roughshod Pike")
  .. ". Use them at Urok's Tribute Pile past Mother Smolderweb and clear the waves. Loot the gloves from " .. Key("Urok Doomhowl")
  .. ", not the Warosh quest turn-in.", 13258)
Route("Summoned boss drop · Dire Maul East", "Isalien; arrange a Tier 0.5 summon before the run.",
  "Bring a player able to summon " .. Key("Isalien") .. " in Alzzin's room in Dire Maul East. Bodley's Tier 0.5 chain uses the Brazier and Starbreeze Village Relic route for this spirit. The boots are boss loot.", 22472)
Route("Boss drop · Lower Blackrock Spire", "Overlord Wyrmthalak, the final boss of LBRS.",
  "Run " .. Key("Lower Blackrock Spire") .. " to the final boss, " .. Key("Overlord Wyrmthalak") .. ". These trinkets drop directly from him.", 22321, 13164)
Route("Boss drop · The Shaper's Terrace", "Bolt & Vitrix encounter in The Shaper's Terrace.",
  "Defeat " .. Key("Bolt & Vitrix") .. " in The Shaper's Terrace, Un'Goro Crater, and check the encounter loot for the trinket.", 280032)
local function Drop(zone, source, ...)
  Route("Boss drop · " .. zone, source .. ".", "Defeat and loot " .. Key(source) .. " in " .. Key(zone) .. ".", ...)
end
Drop("Stratholme", "The Unforgiven", 13404)
Drop("Upper Blackrock Spire", "Pyroguard Emberseer", 12927)
Drop("Upper Blackrock Spire", "The Beast", 12966)
Drop("Stratholme", "Hearthsinger Forresten", 13378)
Drop("Lower Blackrock Spire", "Quartermaster Zigris", 13252)
Drop("Stratholme Undead", "Ramstein the Gorger", 13373)
Drop("Blackrock Depths", "Golem Lord Argelmach", 11669)
Drop("Stratholme Undead", "Magistrate Barthilas", 23198, 18726)
Drop("Dire Maul West", "Immol'thar", 18370)
Drop("Blackrock Depths", "Emperor Dagran Thaurissan", 11815)
Drop("Stratholme Living", "Cannon Master Willey", 13382)
Route("World drop · Bind on equip", "Check the Auction House; no targeted boss route.",
  "Search for the named piece at the " .. Key("Auction House") .. ". The published source is a random world drop; it does not identify a boss farm.",
  14557, 13091, 3475, 2246)
Route("Crafted · Leatherworking", "Leatherworking 300 and a Sewing Machine; finished helm is BoE.",
  "Buy the helm or commission a leatherworker. " .. Item("Pattern: Warbear Helm") .. " drops from "
  .. Key("Eldreth Seethers in Dire Maul West") .. "; check the Auction House for the pattern too. This is not a Timbermaw reputation recipe.", 252485)
Route("Crafted · Leatherworking", "Leatherworking 300 and a Sewing Machine; finished tunic is BoE.",
  "Buy the tunic or commission a leatherworker. " .. Item("Pattern: Timbermaw Tunic") .. " drops from "
  .. Key("Blackmaw Druids in Blackmaw Hold") .. "; check the Auction House for the pattern too. The pattern does not list a Timbermaw reputation gate.", 252484)
Route("Crafted · Tailoring", "Tailoring 280 at a Spinning Wheel; finished cloak is BoE.",
  "The crafter needs the BoP " .. Item("Pattern: Cloak of Warding") .. " from " .. Key("Knot Thimblejack's Cache in Dire Maul North")
  .. ". Use a Gordok Shackle Key for Free Knot! to open his cache. This is not the Tribute chest. Buy or commission the finished cloak.", 18413)
Route("Crafted · Leatherworking", "Leatherworking 250; bind on pickup, so craft it yourself.",
  "Buy or farm " .. Item("Pattern: Warden's Leather Gauntlets") .. ". It can drop in several dungeons, including Sunken Temple, Maraudon and Uldaman. Learn it and craft the BoP gauntlets yourself; the Gloves are a separate recipe.", 252549)
local function Warden(id, skill, reputation, favor)
  Route("Crafted · Leatherworking", "Leatherworking " .. skill .. "; bind on pickup, so craft it yourself.",
    "Buy the pattern for " .. Key(favor .. " Merchant's Favor") .. " at " .. Key(reputation) .. " from "
    .. Key("Daniel Stitchsong at Three Corners, Redridge") .. " (Alliance) or " .. Key("Pawani at the Barrens depot west of the Crossroads")
    .. " (Horde). The finished item binds on pickup.", id)
end
Warden(252475, 250, "Honored", 90)
Warden(252470, 235, "Honored", 90)
Warden(252527, 175, "Friendly", 60)
Warden(252536, 210, "Friendly", 60)
Warden(252541, 225, "Honored", 90)
local function Timbermaw(id, skill, reputation)
  Route("Crafted · Leatherworking", "Leatherworking " .. skill .. "; finished piece is BoE.",
    "Buy or commission the piece. The crafter gets the pattern from " .. Key("Meilosh in the Timbermaw Hold tunnels")
    .. " at " .. Key(reputation .. " with Timbermaw Hold") .. ". Only the crafter needs the reputation.", id)
end
Timbermaw(15064, 250, "Friendly")
Timbermaw(15065, 260, "Friendly")
Timbermaw(19044, 265, "Honored")
Timbermaw(19049, 295, "Revered")
Route("Crafted · Leatherworking", "Leatherworking 295, Argent Dawn Revered; finished shoulders are BoE.",
  "Buy or commission the finished shoulders. The crafter needs " .. Key("Argent Dawn Revered")
  .. " for the Golden Mantle pattern and a " .. Key("Sewing Machine") .. ". Check the Argent Dawn quartermasters for the pattern.", 19058)
Route("Crafted · Tribal Leatherworking", "Tribal Leatherworking 290 at a Sewing Machine; finished leggings are BoE.",
  "Buy the leggings or commission a tribal leatherworker. The crafter can look for " .. Item("Pattern: Devilsaur Leggings")
  .. " on the Auction House or from Glutinous Oozes in Un'Goro.", 15062)
Route("Crafted · Enchanting", "Enchanting 265, Black Forge; binds on pickup.",
  "Loot the formula from " .. Key("Mor Grayhoof in Lower Blackrock Spire") .. " and learn it yourself. Craft at the "
  .. Key("Black Forge in Blackrock Depths") .. " with Blood of the Mountain, Essence of Undeath and three Small Brilliant Shards.", 249469)
local pvpHall = "Check " .. Key("Champions' Hall in Stormwind") .. " (Alliance) or " .. Key("Hall of Legends in Orgrimmar") .. " (Horde). "
Route("Honor vendor · Premier blue gear", "Level 55; buy with Honor Points and battleground marks, no rank gate.",
  pvpHall .. "Buy the matching blue Dragonhide piece with " .. Key("Honor Points and battleground marks") .. ". The type and quantity of marks depend on the slot.",
  272471, 272469, 272472, 272582, 272614, 272463, 272470, 272462)
Route("PvP rank upgrade · Horde", "Rank-gated: upgrade the matching blue piece with an Emboldened Seal.",
  pvpHall .. "On Horde, obtain the blue piece and matching Premier Emboldened Seal. "
  .. Key("Rank 8: bracers/belt; 9: boots; 10: gloves; 12: legs/shoulders; 13: chest/helm") .. ". The listed item is the upgrade, not the blue base.",
  272515, 272516, 272514, 272518, 272520, 272521, 272517, 272519)
Route("Honor vendor · Rank 14 (Horde)", "High Warlord: 22,500 Honor and 20 Alterac Valley Marks.",
  pvpHall .. "For the Horde pulverizer, reach " .. Key("Rank 14") .. " and bring 22,500 Honor Points and 20 Alterac Valley Marks of Honor.", 272601)
Route("Honor vendor · Premier cape", "Rank 3: 4,500 Honor and 10 Arathi Basin Marks.",
  pvpHall .. "At " .. Key("Rank 3") .. ", buy the Premier Sergeant's Cape with 4,500 Honor Points and 10 Arathi Basin Marks of Honor.", 272589)

Route("Quest · Winterspring", "Breastplate of Bloodthirst: Malyfous's Catalogue in Everlook.",
  "After killing The Beast in Upper Blackrock Spire, complete " .. Quest("Finkle Einhorn, At Your Service!")
  .. ". Read " .. Key("Malyfous's Catalogue (Everlook, 61.0, 38.8)") .. " for " .. Quest("Breastplate of Bloodthirst")
  .. ". Give Malyfous Darkhammer 1 Pristine Hide of the Beast, 10 Frayed Abomination Stitchings, 5 Arcanite Bars, 5 Skin of Shadow and " .. Key("50 gold") .. ".", 12757)
Route("Raid quest · Onyxia's Lair", "Turn in the Head of Onyxia; choose one reward.",
  "Start the quest from the " .. Item("Head of Onyxia") .. ". Finish " .. Quest("For All To See") .. " with "
  .. Key("Overlord Runthak in Orgrimmar") .. " or " .. Quest("Celebrating Good Times") .. " with " .. Key("Major Mattingly in Stormwind")
  .. ". The tooth pendant and blood talisman are separate choices.", 18404, 18406)
Route("Quest · Blasted Lands", "You Are Rakh'likh, Demon: defeat Razelikh the Defiler.",
  "Follow the chain from the " .. Key("Fallen Hero of the Horde") .. " to " .. Quest("You Are Rakh'likh, Demon")
  .. ". Return the Severed Horn and Ward of the Defiler to the Fallen Hero for the trinket.", 10779)
Route("Quest exchange · Darkmoon Faire", "Turn in the Warlords Deck at the Faire.",
  "Combine the Ace through Eight of Warlords or buy the completed deck. Use it to start " .. Quest("Darkmoon Warlords Deck")
  .. " and turn it in during the " .. Key("Darkmoon Faire") .. ".", 19287)
Route("Reputation · Warsong Gulch", "Revered with Warsong Outriders (Horde).",
  "Reach Revered in Warsong Gulch and buy the staff from " .. Key("Kelm Hargunth in the northern Barrens") .. ".", 19566)
Route("Reputation · Alliance", "Honored with Theramore Expeditionary Force.",
  "Reach Honored with the Theramore Expeditionary Force and buy the signet from " .. Key("Bryanna Embreeze in the Barrens") .. ".", 271908)

local tankRolls = {
  " of the Champion", " of the Monkey", " of the Bear", " of the Beast", " of the Bandit", " of Stamina",
}

addonTable.BiSGuides["druid-feral-tank"] = {
  class = "DRUID", className = "Druid", spec = "Feral Tank", rangedSlot = "Idols",
  tankRolls = tankRolls,
  wowhead = {
    guide = "https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-tank",
    author = "L0uki", updated = "2026-12-04", patch = "1.60.1",
    acquisition = acquisition,
    reals = {[272396] = 100, [272408] = 75, [272409] = 75, [272414] = 75, [272415] = 75, [272428] = 50, [272437] = 125, [272440] = 125},
    slots = {
      {label = "2H Weapons", note = "Wowhead separates threat, mitigation, and AoE; these are not one ranking.", rows = {
        {"BiS - Again", "Crowd Pummeler 9-60", {{9449, "Manual Crowd Pummeler"}}},
        {"BiS - Defensive", "Gordok Tribute", {{18531, "Unyielding Maul"}}},
        {"BiS - AoE", "Ambassador Flamelash", {{11809, "Flame Wrath"}}},
        {"BiS - Offensive", "Bonesnout the Unbroken", {{280059, "Tuskblade Halberd"}}},
        {"Great - Offensive", "Frostwolf Clan / Stormpike Guard", {{19323, "The Unstoppable Force"}}},
      }},
      {label = "Head", rows = {
        {"BiS", "T0.5 Questline", {{226801, "Feralheart Faceguard"}}},
        {"Great", "Warbear Helm", {{252485, "Warbear Helm"}}},
        {"Great - Hit", "The Unforgiven", {{13404, "Mask of the Unforgiven"}}},
      }},
      {label = "Shoulders", rows = {
        {"BiS", "T0.5 Questline", {{226798, "Feralheart Pauldrons"}}},
        {"Great", "The Temple of Atal'Hakkar Balcony Bosses", {{10783, "Atal'ai Spaulders", suffix = tankRolls, bonus = 13026}}},
        {"Good - Hit", "Pyroguard Emberseer", {{12927, "Truestrike Shoulders"}}},
      }},
      {label = "Back", note = "Both top cloaks give hit; Stalwart is defensive and Howler’s is offensive.", rows = {
        {"BiS - Hit, Defensive", "75 Tarnished Undermine Real", {{272415, "Stalwart Cloak"}}},
        {"BiS - Hit, Offensive", "75 Tarnished Undermine Real", {{272414, "Howler's Furs"}}},
        {"Option", "Cloak of Warding", {{18413, "Cloak of Warding"}}},
      }},
      {label = "Chest", rows = {
        {"BiS - Defensive", "T0.5 Questline", {{226804, "Feralheart Armor"}}},
        {"BiS - Offensive", "Timbermaw Tunic", {{252484, "Timbermaw Tunic"}}},
        {"Good", "Hearthsinger Forresten", {{13378, "Songbird Blouse"}}},
      }},
      {label = "Wrists", rows = {
        {"BiS", "T0.5 Questline", {{226796, "Feralheart Wristguards"}}},
        {"Good - Hit", "The Beast", {{12966, "Blackmist Armguards"}}},
      }},
      {label = "Hands", rows = {
        {"BiS", "Urok Doomhowl", {{13258, "Slaghide Gauntlets", suffix = tankRolls, bonus = 13026}}},
        {"Great", "Warden's Leather Gauntlets (Leatherworking BOP)", {{252549, "Warden's Leather Gauntlets"}}},
        {"Great", "T0.5 Questline", {{226802, "Feralheart Grips"}}},
      }},
      {label = "Waist", rows = {
        {"BiS", "The Shaper's Terrace (Zone Drop BOE)", {{287040, "Dinosaur Hide Belt"}}},
        {"Great", "Warden's Leather Waistguard (Leatherworking BOP)", {{252475, "Warden's Leather Waistguard"}}},
        {"Great", "Quartermaster Zigris", {{13252, "Cloudrunner Girdle"}}},
        {"Good", "T0.5 Questline", {{226797, "Feralheart Waistguard"}}},
        {"Good - Hit", "T0.5 Questline", {{226789, "Feralheart Girdle"}}},
      }},
      {label = "Legs", rows = {
        {"BiS", "T0.5 Questline", {{226799, "Feralheart Legguards"}}},
        {"Great", "Warsong Outriders (Exalted) / Silverwing Sentinels (Exalted)", {
          {22741, "Outrider's Lizardhide Pants", source = "Warsong Outriders (Exalted)", faction = "Horde"},
          {22750, "Sentinel's Lizardhide Pants", source = "Silverwing Sentinels (Exalted)", faction = "Alliance"},
        }},
        {"Good", "Warbear Woolies (Leatherworking BOE)", {{15065, "Warbear Woolies"}}},
      }},
      {label = "Feet", rows = {
        {"BiS", "T0.5 Questline", {{226803, "Feralheart Treads"}}},
        {"Great", "Warden's Leather Boots (Leatherworking BOP)", {{252470, "Warden's Leather Boots"}}},
        {"Option", "Isalien", {{22472, "Boots of Ferocity"}}},
      }},
      {label = "Rings", rows = {
        {"BiS", "Hidden Treasures", {{15855, "Ring of Protection"}}},
        {"BiS", "Blackmaw Reclamation", {{260216, "Ouroboros Ring"}}},
        {"BiS", "The Princess Saved?", {{12544, "Thrall's Resolve", faction = "Horde"}}},
        {"Great", "Ramstein the Gorger", {{13373, "Band of Flesh"}}},
        {"Great - AoE Tanking", "Golem Lord Argelmach", {{11669, "Naglering"}}},
        {"Great - Hit", "Frostwolf Clan (Exalted) / Stormpike Guard (Exalted)", {{19325, "Don Julio's Band"}}},
        {"Great - Hit", "75 Tarnished Undermine Real", {{272408, "Cutthroat's Signet"}}},
      }},
      {label = "Neck", rows = {
        {"BiS - Hit", "Work Well Done", {{275736, "Horn of Ve'han"}}},
        {"BiS", "1200 Tickets - Amulet of the Darkmoon", {{19491, "Amulet of the Darkmoon"}}},
        {"Great - Hit", "Falrin's Vendetta / T0.5 Questline", {{22150, "Beads of Ogre Might"}}},
      }},
      {label = "Idols", rows = {
        {"BiS", "Magistrate Barthilas", {{23198, "Idol of Brutality"}}},
        {"BiS", "50 Tarnished Undermine Real", {{272428, "Enraged Idol"}}},
      }},
      {label = "Trinkets", note = "General-purpose picks. Choose Situational Trinkets for niche uses.", rows = {
        {"BiS", "125 Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
        {"Great - Defensive", "The Defilers / The League of Arathor", {
          {20072, "Defiler's Talisman", source = "The Defilers", faction = "Horde"},
          {20071, "Talisman of Arathor", source = "The League of Arathor", faction = "Alliance"},
        }},
        {"Great - Defensive, Passive", "Did You Lose This? (Blacksmithing)", {{10418, "Glimmering Mithril Insignia"}}},
        {"Great - Defensive, On-Use", "For The Horde! / General Drakkisath's Demise", {{13966, "Mark of Tyranny"}}},
        {"Great - Defensive, On-Use", "Immol'thar", {{18370, "Vigilance Charm"}}},
        {"Great - Defensive, Proc", "BoE World Drop", {{14557, "The Lion Horn of Stormwind"}}},
        {"Great - Offensive, Proc", "Overlord Wyrmthalak", {{22321, "Heart of Wyrmthalak"}}},
        {"Great - Offensive, Proc", "Elementals Deck Darkmoon Faire", {{19289, "Darkmoon Card: Maelstrom"}}},
        {"Great - Offensive, Passive", "Saving Sharpbeak / Job Opening: Guard Captain of Revantusk Village", {
          {270275, "Cleansed Vilebranch Medallion", source = "Saving Sharpbeak", faction = "Alliance"},
          {19120, "Rune of the Guard Captain", source = "Job Opening: Guard Captain of Revantusk Village", faction = "Horde"},
        }},
      }},
    },
    sets = {
      {name = "Pre-Raid BIS", note = "Wowhead's embedded build, including exact ring and trinket slots.", picks = {
        {"Head", "Head", {226801, "Feralheart Faceguard"}},
        {"Neck", "Neck", {275736, "Horn of Ve'han"}},
        {"Shoulders", "Shoulders", {226798, "Feralheart Pauldrons"}},
        {"Chest", "Chest", {226804, "Feralheart Armor"}},
        {"Waist", "Waist", {287040, "Dinosaur Hide Belt"}},
        {"Legs", "Legs", {226799, "Feralheart Legguards"}},
        {"Feet", "Feet", {226803, "Feralheart Treads"}},
        {"Wrists", "Wrists", {226796, "Feralheart Wristguards"}},
        {"Hands", "Hands", {13258, "Slaghide Gauntlets of the Champion", suffix = " of the Champion", bonus = 13026}},
        {"Ring 1", "Rings", {260216, "Ouroboros Ring"}},
        {"Ring 2", "Rings", {15855, "Ring of Protection"}},
        {"Trinket 1", "Trinkets", {272437, "Adaptive Combat Assistant"}},
        {"Trinket 2", "Trinkets", {20071, "Talisman of Arathor", faction = "Alliance"}},
        {"Back", "Back", {272415, "Stalwart Cloak"}},
        {"Main Hand", "2H Weapons", {18531, "Unyielding Maul"}},
        {"Idols", "Idols", {23198, "Idol of Brutality"}},
      }},
      {name = "Situational Trinkets", contextLabel = "Niche", note = "Wowhead's picks for specific enemies or encounters.", picks = {
        {"Heavy AoE, Trolls", "Trinkets", {10455, "Chained Essence of Eranikus"}, "Shade of Eranikus / The Essence of Eranikus"},
        {"Heavy AoE", "Trinkets", {13164, "Heart of the Scale"}, "Overlord Wyrmthalak"},
        {"Orcs", "Trinkets", {22321, "Heart of Wyrmthalak"}, "Overlord Wyrmthalak"},
        {"Aquatic", "Trinkets", {19289, "Darkmoon Card: Maelstrom"}, "Elementals Deck Darkmoon Faire"},
        {"Naga / Satyrs", "Trinkets", {260205, "Highborne Research Tablet", faction = "Alliance"}, "Your Final Reward"},
        {"Undead", "Trinkets", {13209, "Seal of the Dawn"}, "The Active Agent"},
        {"Dwarves", "Trinkets", {11815, "Hand of Justice"}, "Emperor Dagran Thaurissan"},
        {"Undead Hit", "Trinkets", {13382, "Cannonball Runner"}, "Cannon Master Willey"},
        {"Dinosaur", "Trinkets", {280032, "Bolt's Charged Eyeball"}, "Bolt & Vitrix"},
      }},
    },
  },
}
