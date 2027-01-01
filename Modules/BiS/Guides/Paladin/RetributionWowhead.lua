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
local tierStart = "At level 58+, take " .. Quest("An Earnest Proposition") .. " from "
  .. Key("Deliana in Ironforge (43.6, 52.6)") .. " or " .. Key("Mokvar in Orgrimmar (34.8, 37.9)") .. ". "
Route("Tier 0.5 quest · Stage 1", "An Earnest Proposition: exchange Lightforge Bracers.",
  tierStart .. "After accepting, collect 15 Winterspring Blood Samples (Alliance) or 15 Silithus Venom Samples (Horde). Bring the samples, "
  .. Key("20 gold") .. " and " .. Item("Lightforge Bracers") .. " (Lord Alexei Barov, Scholomance). Choose Soulforge Bracers for Retribution, not Bindings or Wristguards.",
  226970, 226977, 226985)
Route("Tier 0.5 quest · Stage 2", "Just Compensation: exchange Lightforge Belt and Gauntlets.",
  tierStart .. "After the bracer exchange, follow " .. Quest("A Supernatural Device") .. " to " .. Key("Mux Manascrambler in Gadgetzan")
  .. " and finish his chain for the Ghost Revealer. Keep it for later. Return to Deliana or Mokvar with "
  .. Item("Lightforge Belt (Stratholme trash) and Lightforge Gauntlets (Timmy the Cruel)") .. " for " .. Quest("Just Compensation")
  .. ". For Retribution, choose the " .. Item("Radiant Gloves and Belt Set") .. "; match other variants to their own reward boxes.",
  226971, 226975, 226978, 226986, 226990)
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: exchange Lightforge Boots, Legplates and Spaulders.",
  "After Just Compensation, use your Ghost Revealer outside Stratholme to find " .. Key("Anthion Harmon (26.1, 11.3)")
  .. ". Complete the timed Stratholme rescue, then Falrin's Dire Maul quests and " .. Quest("The Challenge")
  .. " in the Blackrock Depths arena. Pick up " .. Quest("Anthion's Parting Words") .. " from Anthion and give "
  .. Item("Lightforge Boots (Balnazzar), Legplates (Baron Rivendare), and Spaulders (The Beast, UBRS)")
  .. " to Deliana or Mokvar. For Retribution, choose the " .. Item("Radiant Boots, Legs, and Shoulders Set") .. "; match other variants to their own reward boxes.",
  226969, 226974, 226983, 226991)
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: exchange Lightforge Helm and Breastplate.",
  "After the earlier upgrades, use your Ghost Revealer near Blackrock Spire to meet " .. Key("Bodley") .. ". Follow the final chain (including "
  .. Quest("Three Kings of Flame") .. " and the " .. Key("Honored Argent Dawn Hallowed Brazier") .. ") through "
  .. Quest("Mea Culpa, Lord Valthalak") .. " and Back to the Beginning. At Deliana or Mokvar, trade "
  .. Item("Lightforge Helm (Darkmaster Gandling) and Lightforge Breastplate (General Drakkisath)")
  .. ". For Retribution, choose the " .. Item("Radiant Helm and Chestpiece Set") .. "; match other variants to their own reward boxes.",
  226973, 226976, 226992)
Route("Quest chain · Plaguelands", "In Dreams: follow Tirion's chain, then escort Taelan in Hearthglen.",
  "Begin with " .. Key("Tirion Fordring on the west edge of Eastern Plaguelands (5.2, 35.6)") .. ": Demon Dogs, Blood Tinged Skies and Carrion Grubbage. Follow "
  .. Quest("Of Love and Family") .. " through Scarlet Subterfuge. Use Myranda's Scarlet Illusion to reach Taelan at Mardenholde Keep in Hearthglen. For "
  .. Quest("In Dreams") .. ", escort him and choose either the Mark or the cloak from Lord Tirion at the Western Plaguelands event turn-in.", 15411)
Route("Quest chain · Mount Hyjal", "Work Well Done: Tiala Whitemane to Ketharas's grove.",
  "Start " .. Quest("The Dying God") .. " with " .. Key("Velician in Mount Hyjal (36.7, 78.2)") .. ". Finish The Staff of the Mountain, Paying Back the Pact and Ve'han's Fall. Take "
  .. Quest("Work Well Done") .. " from Tiala Whitemane at the Summit of Eternity and turn in to "
  .. Key("Ketharas (73.4, 81.8)") .. ". Choose the pauldron or Horn of Ve'han. These are competing rewards, not boss loot.", 275736, 275737)
Route("Quest · Blackrock Depths", "A Taste of Flame: use the altered molt on Bael'Gar.",
  "See " .. Key("Cyrus Therepentous in eastern Burning Steppes (95, 31.7)") .. ". Get a " .. Item("Black Dragonflight Molt")
  .. " from nearby Frenzied Black Drakes for the lead-in. Take " .. Quest("A Taste of Flame")
  .. ", kill Bael'Gar in Blackrock Depths and use the provided altered molt on his corpse. Bring the encased essence to Cyrus and choose the shoulders.", 12082)
Route("Tier 0.5 quest · Dire Maul", "Falrin's Vendetta: 25 Ogre Warbeads; choose one necklace.",
  "Follow the upgrade chain to " .. Quest("Anthion's Old Friend") .. " and find " .. Key("Falrin Treeshaper in the Dire Maul Athenaeum")
  .. ". For " .. Quest("Falrin's Vendetta") .. ", collect 25 " .. Item("Ogre Warbeads") .. " from Gordok or Spirestone ogres in Dire Maul or Lower Blackrock Spire. Might and Mojo are competing rewards.", 22150)
Route("Quest chain · Blackrock Depths (Alliance)", "The Princess's Surprise: kill Dagran and leave Moira alive.",
  "Start " .. Quest("The Smoldering Ruins of Thaurissan") .. " in Ironforge. Follow the chain through Kharan's Tale and The Bearer of Bad News. For "
  .. Quest("The Fate of the Kingdom") .. ", kill Emperor Dagran Thaurissan but leave Moira alive. Take " .. Quest("The Princess's Surprise")
  .. " from her and return to " .. Key("King Magni in Ironforge") .. ". Choose Magni's Will instead of Songstone of Ironforge.", 12548)
Route("Quest chain · Azshara (Alliance)", "Your Final Reward: choose the trinket from Saria's Knapsack.",
  "Start " .. Quest("Slay the Spitelash") .. " with " .. Key("Commander Truesong at Talrendis Point (11.8, 78.4)")
  .. ". Follow Saria's chain through Making Contact and A Monumental Task. After defeating Saria, choose the tablet from "
  .. Key("Saria's Knapsack (49.4, 41.8)") .. " for " .. Quest("Your Final Reward") .. ". Highborne Tablets is an earlier step.", 260205)
Route("Quest chain · Azshara", "Blackmaw Counter-Offensive: choose the boots; not a dungeon drop.",
  "Follow the Timbermaw Azshara storyline to " .. Quest("Chieftain Bloodmaw") .. ". For " .. Quest("Blackmaw Counter-Offensive")
  .. ", take the banner from " .. Key("Gorn One Eye in north Felwood (65.2, 2.7)")
  .. ", plant it in the Legashi Stronghold summoning circle and kill Prince Halanox. Return to Gatekeeper Rageroar at Ursolan to choose the boots.", 260185)
Route("Quest · Blackmaw Hold", "Blackmaw Reclamation: complete Blackmaw Counter-Offensive first.",
  "After " .. Quest("Blackmaw Counter-Offensive") .. ", take " .. Quest("Blackmaw Reclamation")
  .. " from " .. Key("Gatekeeper Rageroar in Ursolan (42.1, 20.2)") .. " before entering Blackmaw Hold. Loot Varrox Bleakhoof's head and return to Rageroar; choose Engraved Band from the rewards.", 260219)
Route("Quest · The Hinterlands (Horde)", "Job Opening: take the Call to Arms! notice in Revantusk Village.",
  "Take " .. Quest("Job Opening: Guard Captain of Revantusk Village") .. " from the " .. Key("Call to Arms! board in Revantusk Village")
  .. ". Kill 20 each of the Vilebranch Berserkers, Shadow Hunters, Blood Drinkers and Soul Eaters at Jintha'Alor. Turn in to Primal Torntusk; you receive the Rune and Jewel together.", 19120, 270225)

Route("Reals vendor · Booty Bay", "Pix Xizzix, Booty Bay (Stranglethorn Vale).",
  "Find " .. Key("Pix Xizzix in Booty Bay (28.4, 75.8)") .. ". Earn " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest.", 272404, 272406, 272408, 272411, 272414, 272415, 272435)
Route("Reals vendor · Booty Bay", "Pix Xizzix; equip only one Undermine trinket.",
  "Find " .. Key("Pix Xizzix in Booty Bay (28.4, 75.8)") .. ". Earn " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest. Undermine trinkets share a limit of one equipped.", 272437, 272438)
Route("PvP vendor · Alterac Valley", "Exalted with Stormpike Guard (Alliance) or Frostwolf Clan (Horde).",
  "Earn " .. Key("Exalted") .. " in Alterac Valley. Buy for gold from " .. Key("Thanthaldis Snowgleam") .. " (Alliance) or "
  .. Key("Jekyll Flandring") .. " (Horde) at your faction's Alterac Valley entrance in the Alterac Mountains.", 19323, 19325)
local function Arathi(standing, alliance, ...)
  local faction = alliance and "The League of Arathor" or "The Defilers"
  local seller = alliance and "Samuel Hawke at Refuge Pointe" or "Rutherford Twing at Hammerfall"
  Route("PvP vendor · Arathi Basin", standing .. " with " .. faction .. "; " .. seller .. ".",
    "Earn " .. Key(standing .. " with " .. faction) .. " through Arathi Basin, then buy the exact item from "
    .. Key(seller .. " in the Arathi Highlands") .. ". Check the level and name: the vendor can carry multiple versions.", ...)
end
Arathi("Exalted", true, 20058, 20073)
Arathi("Exalted", false, 20184, 20068)
Arathi("Honored", true, 20042)
Arathi("Honored", false, 20177)
Arathi("Revered", true, 20049)
Arathi("Revered", false, 20181)
Route("PvP vendor · Warsong Gulch", "Exalted; check your Warsong quartermaster's level-60 stock.",
  "Earn " .. Key("Exalted") .. " in Warsong Gulch. Check " .. Key("Illiyana Moonblaze at Silverwing Grove, Ashenvale")
  .. " for Alliance or " .. Key("Kelm Hargunth at Mor'shan Base Camp, The Barrens") .. " for Horde. Check the exact item before purchasing.",
  19578, 19587, 19595, 22753, 22651)
Route("PvP vendor · Darkspear Islands (Alliance)", "Exalted with Theramore Expeditionary Force.",
  "Join the " .. Key("Darkspear Islands") .. " event on the Alliance side; earn " .. Key("Exalted with Theramore Expeditionary Force")
  .. " and buy the exact item from the Alliance quartermaster. Theramore Pauldrons and Epaulets are different picks.", 271940, 271955, 271956)
Route("PvP vendor · Darkspear Islands (Horde)", "Exalted with Darkspear Raiders.",
  "Join the " .. Key("Darkspear Islands") .. " event on the Horde side; earn " .. Key("Exalted with Darkspear Raiders")
  .. " and buy the epaulets from the Horde quartermaster.", 272106)
local function Chevalier(rank, ...)
  Route("PvP upgrade · Alliance", "Rank " .. rank .. "; upgrade the matching blue Chevalier piece.",
    "Check the " .. Key("Champions' Hall in Stormwind") .. " for the matching blue Honor piece. The epic upgrade requires "
    .. Key("Rank " .. rank) .. " and the slot's " .. Item("Premier Emboldened Seal") .. ". Check current season availability before spending Honor.", ...)
end
Chevalier(9, 272781)
Chevalier(12, 272784)
Chevalier(13, 272782, 272783)
Route("PvP vendor · Horde", "Brave Stonehide: 4,500 Honor and 10 Arathi Basin marks.",
  "Check " .. Key("Brave Stonehide in Orgrimmar") .. ". The listed cost is " .. Key("4,500 Honor Points and 10 Arathi Basin Marks of Honor") .. ".", 272578)
Route("PvP weapon · Rank 14", "22,500 Honor and 20 Alterac Valley Marks of Honor.",
  "Reach " .. Key("Rank 14") .. " and take " .. Item("20 Alterac Valley Marks of Honor") .. " and " .. Key("22,500 Honor")
  .. " to Champions' Hall in Stormwind (Alliance) or the Hall of Legends in Orgrimmar (Horde). This is not a reputation reward.", 272858, 272682, 272601)

Route("Quest · Blackrock Spire", "Maxwell's Mission (Alliance) or Warlord's Command (Horde).",
  "Alliance: begin with " .. Quest("Bijou's Belongings") .. " in Lower Blackrock Spire, then follow Message to Maxwell to "
  .. Key("Marshal Maxwell in Morgan's Vigil") .. ". Horde: speak to " .. Key("Warlord Goretooth in Kargath") .. " for "
  .. Quest("Warlord's Command") .. ". Both quests require Omokk, Voone and Wyrmthalak in LBRS; Horde also needs the Blackrock Documents. The belt and Vice Grips are competing quest rewards.", 13959, 13963)
Route("Quest · Upper Blackrock Spire", "General Drakkisath's Demise (Alliance) or For The Horde! (Horde).",
  "Alliance: loot " .. Item("General Drakkisath's Command") .. " from Overlord Wyrmthalak in LBRS and take it to "
  .. Key("Marshal Maxwell at Morgan's Vigil") .. ". Kill Drakkisath in UBRS for " .. Quest("General Drakkisath's Demise")
  .. ".\n\nHorde: start " .. Quest("Warlord's Command") .. " from Goretooth in Kargath, then complete Eitrigg's Wisdom. Bring Rend Blackhand's head to Thrall for "
  .. Quest("For The Horde!") .. ". Choose Blackhand's Breadth rather than the other trinkets.", 13965)
Route("Quest · Dire Maul", "Unfinished Gordok Business: keep Captain Kromcrush alive on a tribute run.",
  "Kill King Gordok without killing " .. Key("Captain Kromcrush") .. ". Once you are king, take " .. Quest("Unfinished Gordok Business")
  .. " from Kromcrush. Retrieve the " .. Item("Gauntlet of Gordok Might") .. " from the Prince's chest in Dire Maul West, then return to Kromcrush for one of the glove rewards.", 18367)
Route("Quest exchange · Darkmoon Faire", "Gelvas Grimegate: trade 1,200 Darkmoon Faire Prize Tickets.",
  "When the Faire is open, bring " .. Item("1,200 Darkmoon Faire Prize Tickets") .. " to " .. Key("Gelvas Grimegate")
  .. " for the ticket exchange with the item's name. This is not a deck turn-in.", 19491)
Route("Darkmoon Faire · Deck turn-in", "Turn in the Elementals Deck to Professor Thaddeus Paleo.",
  "Combine the Ace through Eight of Elementals, or buy a complete " .. Item("Elementals Deck") .. ". Use the deck to start "
  .. Quest("Darkmoon Elementals Deck") .. " and turn it in to " .. Key("Professor Thaddeus Paleo at the Darkmoon Faire")
  .. " while the Faire is open. Deck turn-ins unlocked in Phase 1.", 19289)
Route("Quest · Sunken Temple", "The Essence of Eranikus: use the font in Eranikus's room.",
  "Loot the " .. Item("Essence of Eranikus") .. " from the Shade of Eranikus. Start " .. Quest("The Essence of Eranikus")
  .. " from the item and use the Essence Font in the same room. Sources disagree on whether Forever still gives the chained trinket; check the reward preview before committing to this route.", 10455)
Route("Quest · The Hinterlands (Alliance)", "Saving Sharpbeak: Gryphon Master Talonaxe, Aerie Peak.",
  "Start " .. Quest("Witherbark Cages") .. " at " .. Key("Gryphon Master Talonaxe, Aerie Peak (9.7, 44.5)")
  .. ". Follow the chain through Zul'Farrak for Nekrum's Medallion. For " .. Quest("Saving Sharpbeak")
  .. ", loot Vile Priestess Hexx's key at Jintha'Alor, free Sharpbeak and return to Talonaxe for the Cleansed Vilebranch trinkets.", 270275, 270276)
Route("Quest · Dire Maul West", "Treasure of the Shen'dralar: check the Athenaeum chest's rewards.",
  "Talk to the " .. Key("Shen'dralar Ancient in Dire Maul West") .. ", defeat Prince Tortheldrin, then look for the chest below the stairs in the Athenaeum. Sources disagree on whether the chest still offers the Backwood Helm in Forever; check before planning around it.", 18421)
Route("Shaman-only quest · Not a Paladin route", "WoWTBC lists the helm, but the quest is Shaman-only.",
  Quest("The Darkreaver Menace") .. " rewards the bind-on-pickup helm and is restricted to Shaman. The card preserves the guide's ordering, but a Paladin cannot use that quest route.", 18807)

Route("Dungeon drop · Upper Blackrock Spire", "The Beast in Upper Blackrock Spire, not Lower.",
  "Loot the shoulders from " .. Key("The Beast in Upper Blackrock Spire") .. ". Save them for " .. Quest("Anthion's Parting Words")
  .. ". Wowhead's ranked source cell says Lower; The Beast is in Upper.", 16729)
Route("Dungeon drop · Dire Maul North", "Kill Guard Slip'kik or Guard Mol'dar; not a tribute run.",
  "Both " .. Key("Guard Slip'kik and Guard Mol'dar") .. " are listed as direct drops in the Forever item record. Tell the group before the run: skipping the guards for tribute means passing up their loot.", 18496)
local tribute = "Ask for a " .. Key("tribute run") .. " and leave the guards alive. After defeating King Gordok, speak to "
  .. Key("Mizzle the Crafty") .. " to claim the tribute."
Route("Tribute chest · Dire Maul North", "Kill King Gordok and claim the Gordok Tribute chest.", tribute, 18500)
Route("Tribute chest · Dire Maul North", "Kill King Gordok and claim the Gordok Tribute chest.",
  tribute .. " WoWTBC's mastiff listing conflicts with the Forever item record and Wowhead's tribute route.", 18530)
Route("Summoned boss · Upper Blackrock Spire", "Lord Valthalak: Tier 0.5 finale summon, not a regular boss.",
  "Bring a group with someone on the relevant Tier 0.5 quest, " .. Quest("Mea Culpa, Lord Valthalak")
  .. ", or with the reward brazier from the chain. Summon " .. Key("Lord Valthalak in The Beast's room") .. " and loot the boss.", 22337, 22339, 22340)
Route("Summoned boss · Lower Blackrock Spire", "Urok Doomhowl: use the pike and Omokk's Head.",
  "For " .. Quest("Urok Doomhowl") .. ", collect the " .. Item("Roughshod Pike and Highlord Omokk's Head")
  .. " and use them at Urok's Tribute Pile near the ogres beyond the spider area. Defeat the waves, then loot Urok.", 22232)
Route("Summoned boss · Stratholme", "Postmaster Malown: open the postboxes to summon him.",
  "Bring the group to the " .. Key("Stratholme postboxes") .. ". Use the postbox keys from the Stratholme Courier and open the boxes to trigger the Postmaster encounter. Loot Malown for the mace.", 13393)
Route("Dungeon drop · Scholomance", "Lady Illucia Barov; WoWTBC labels it trash loot.",
  "The Forever item record lists " .. Key("Lady Illucia Barov") .. ". Clear the side rooms; ordinary trash is not a confirmed route.", 14615)
Route("Dungeon drop · Scholomance (source disputed)", "Wowhead lists side bosses; WoWTBC says trash.",
  "The guides disagree about the drop. Clear Scholomance's side rooms rather than planning a trash-only farm.", 14616)
Route("Event loot · Stratholme (unconfirmed)", "Balzaphon; not a confirmed repeatable Forever farm.",
  "Wowhead lists " .. Key("Balzaphon") .. ", but the item record falls back to Classic Era loot. Check whether the event boss is active in Forever before planning a farm.", 23125)
Route("Summoned boss · Silithus", "Prince Skaldrenox: organize a Greater Wind Stone summon.",
  "Wowhead lists " .. Key("Prince Skaldrenox") .. " in Silithus. Plan a group wind-stone summon rather than looking for a normal respawn; confirm the current Twilight summoning requirements first.", 20682)
Route("Dungeon drop · Gnomeregan", "Crowd Pummeler 9-60; the weapon has limited charges.",
  "Loot it from " .. Key("Crowd Pummeler 9-60") .. ". The weapon has limited uses. The Forever " .. Item("9-60 Battery Pack") .. " can recharge it.", 9449)
Route("World BoE · Auction House", "Bind-on-equip world drop; check the Auction House.",
  "Look for the exact item on the " .. Key("Auction House") .. ". The ranked guide does not establish a guaranteed boss or quest source; compare the price against a dungeon or reputation alternative first.",
  647, 1263, 2801, 2915, 3475, 14554, 14558, 23203)

local function Crafted(title, instructions, detail, ...)
  Route(title, instructions, "The finished item binds on equip: commission a crafter or look on the Auction House. " .. detail, ...)
end
Crafted("Blacksmithing", "Commission a smith with Plans: Lionheart Helm.",
  "Ask the smith to confirm their recipe and the current station and material requirements before buying the mats.", 12640)
Crafted("Blacksmithing · Master Forge", "Stalwart Helm: smith must loot the plans from Bloodaxe Veterans.",
  "The bind-on-pickup plans drop from " .. Key("Bloodaxe Veterans in Lower Blackrock Spire") .. ". The craft requires "
  .. Key("Blacksmithing 300 and a Master Forge") .. "; materials include 12 Legionite Bars and 80 Thorium Bars.", 250599)
Crafted("Blacksmithing · Master Forge", "Stormcarver: plans from Meilosh at Timbermaw Hold Revered.",
  "The smith buys the bind-on-pickup plans from " .. Key("Meilosh at the Felwood end of Timbermaw Hold (65.7, 2.9)")
  .. " for 10 gold at Revered. Bring 20 Legionite Bars, 10 Azerothium Bars and 2 Dense Grinding Stones to a "
  .. Key("Blacksmithing 300 crafter with a Master Forge") .. ". Buyers don't need the reputation.", 250617)
local function Sewing(instructions, pattern, materials, id)
  Crafted("Leatherworking · Sewing Machine", instructions,
    "The pattern " .. pattern .. ". A " .. Key("Leatherworking 300 crafter using a Sewing Machine") .. " needs " .. Item(materials) .. ".", id)
end
Sewing("Black Dragonscale Helm: pattern from Blackhand Assassins (UBRS).",
  "can be traded and drops from Blackhand Assassins in Upper Blackrock Spire",
  "40 Black Dragonscales, 12 Enchanted Leather, 4 Cured Rugged Hides, 2 Rune Thread, plus 20 Rugged Leather, 10 Pristine Scales and 20 Fel Leather", 252605)
Sewing("Blue Dragonscale Helm: pattern from Shaper's Terrace trash.",
  "can be traded and drops from mobs such as Azurepetal Flayers and Emerald Seedlings in Shaper's Terrace",
  "40 Blue Dragonscales, 12 Enchanted Leather, 6 Cured Rugged Hides, 2 Rune Thread, plus 20 Rugged Leather, 10 Pristine Scales and 20 Fel Leather", 252604)
Sewing("Pristine Scorpid Leggings: pattern from Spectral Researchers (Scholomance).",
  "can be traded and drops from Spectral Researchers in Scholomance",
  "40 Heavy Scorpid Scales, 12 Enchanted Leather, 4 Cured Rugged Hides, 2 Rune Thread, plus 20 Rugged Leather, 10 Pristine Scales and 20 Fel Leather", 252606)
Sewing("Ironfeather Leggings: pattern from Firebrand Invokers (LBRS).",
  "can be traded and drops from Firebrand Invokers in Lower Blackrock Spire",
  "120 Ironfeathers, 4 Jade, 2 Cured Rugged Hides, 4 Rune Thread, plus 20 Rugged Leather, 10 Pristine Scales and 20 Fel Leather", 252486)
Route("Leatherworking · No verified pre-raid route", "Pattern source unknown; a reagent comes from raid gear.",
  "The bind-on-pickup pattern has no confirmed source. The item needs a " .. Key("Sewing Machine") .. " and "
  .. Item("Malleable Essence of Nature") .. " from disenchanting Hyjal Summit or Barrow Deeps gear. Retained as Wowhead's pick, not a confirmed pre-raid farm.", 279253)
Crafted("Leatherworking · Sewing Machine", "Timbermaw Tunic or Dawn Armor: commission the matching craft.",
  "Use a Leatherworking crafter who knows the exact pattern and has access to a " .. Key("Sewing Machine")
  .. ". The finished piece can be traded; don't assume you need the pattern or reputation yourself.", 252483, 252484)
Crafted("Leatherworking · Devilsaur set", "Commission the Devilsaur piece; check the cost of the two-piece set.",
  "Use a crafter who knows the exact pattern. The gloves and leggings both use Devilsaur Leather; buy or skin it in Un'Goro Crater before commissioning.", 15062, 15063)
Crafted("Crafted · Timbermaw Hold", "Commission a crafter with the Timbermaw recipe.",
  "The recipe is tied to the crafter's " .. Key("Timbermaw Hold reputation")
  .. ". Compare buying the finished piece with paying for mats and a commission; the buyer does not need the recipe.", 19044, 19049, 19050)
Route("Summoned boss · Shaper's Terrace", "Cinder (15 red crystals) or Vitrix (15 green crystals).",
  "Bring " .. Item("15 Red Power Crystals") .. " to the west mountain Archival Panel for " .. Key("Cinder")
  .. ", or " .. Item("15 Green Power Crystals") .. " to the north cave panel for " .. Key("Vitrix") .. ". Kill the summoned boss and loot it.", 280028)
Route("Dungeon drop · Shaper's Terrace", "Titanosaur patrols the main paved road; no summon needed.",
  "Find " .. Key("Titanosaur on the main paved road inside Shaper's Terrace") .. ". This encounter does not require the crystal panels.", 280010)
Route("Outdoor boss · Blasted Lands", "Teremus the Devourer; the ranked table says Unknown.",
  "Find " .. Key("Teremus the Devourer in the Blasted Lands") .. " and bring a group. The Forever item record lists this bind-on-pickup chest on his loot table.", 282027)
Route("Outdoor rare · Feralas", "Arash-ethis near the Twin Colossals; also check the Auction House.",
  "Look for " .. Key("Arash-ethis, a rare wind serpent near the Twin Colossals") .. ". The cloak is bind on equip, so you can also buy it from another player.", 284866)
Route("Outdoor rare · Western Plaguelands", "Scarlet Executioner near Hearthglen, not the Stratholme helm.",
  "Look for the " .. Key("Scarlet Executioner, a rare elite near Hearthglen") .. ". The helm binds on pickup.", 284086)
Route("Craft · Availability disputed", "WoWTBC lists the craft; Wowhead says availability is unconfirmed.",
  "WoWTBC includes " .. Item("Champion's Legplates") .. " as a Blacksmithing alternative. Wowhead's leg notes say it did not appear to be obtainable at this revision. Check the finished item or pattern in game before buying materials.", 250598)

Route("Dungeon trash · Blackmaw Hold", "Clear Blackmaw Hold trash or buy the bind-on-equip drop.",
  "The Forever loot record lists this on trash in " .. Key("Blackmaw Hold")
  .. ". It isn't a guaranteed boss or quest reward. Check the Auction House for the exact item.", 287030)

Route("Quest · Winterspring", "Breastplate of Bloodthirst: bring the hide and 50 gold to Everlook.",
  "Take a " .. Item("Pristine Hide of the Beast") .. " from The Beast in Upper Blackrock Spire to " .. Key("Malyfous Darkhammer in Everlook")
  .. ". For " .. Quest("Breastplate of Bloodthirst") .. ", bring the hide, 10 Frayed Abomination Stitchings, 5 Arcanite Bars, 5 Skin of Shadow and " .. Key("50 gold") .. ".", 12757)
Route("Quest · Alterac Valley", "Defeat the enemy general, then choose Ice Barbed Spear from the Hero quest.",
  "In Alterac Mountains, take " .. Quest("The Battle of Alterac") .. " from Prospector Stonehewer (Alliance) or " .. Quest("The Battle for Alterac")
  .. " from Voggah Deathgrip (Horde). Defeat Drek'Thar or Vanndar respectively. Check your faction's general's room in the next match for the turn-in and "
  .. Quest("Hero of the Stormpike / Hero of the Frostwolf") .. ". Check the spear in the reward preview. WoWTBC's Korrak routes are unconfirmed.", 19106)
Route("Summoned boss · Scholomance", "Kormok in Ras Frostwhisper's room; bring a Tier 0.5 summoner.",
  "Bring a player with the Tier 0.5 brazier for " .. Key("Kormok") .. ". Summon him in Ras Frostwhisper's room and loot the boss, not the quest turn-in.", 22333)
Route("Summoned boss · Scholomance", "Kirtonos the Herald; use Blood of Innocents on the porch.",
  "Bring " .. Item("Blood of Innocents") .. " from the Barov quest chain. Use it at the brazier on the porch in Scholomance and loot " .. Key("Kirtonos the Herald") .. ".", 13956, 13967)
Route("Dungeon drops · Zul'Farrak", "Combine the two swords from Antu'sul and Chief Ukorz Sandscalp.",
  "Loot " .. Item("Sang'thraze the Deflector") .. " from Antu'sul and " .. Item("Jang'thraze the Protector") .. " from Chief Ukorz Sandscalp. With both in your bags, use Jang'thraze to make the two-handed sword.", 9372)
Route("World BoE · Random enchantment", "Look for Shin Blade of Healing on the Auction House.",
  "Check the full name before buying. The guide favors " .. Item("Shin Blade of Healing") .. " for Shockadin. Other rolls are close but do not match this pick.", 15257)
Route("Engineering · Gnomish", "Craft the chicken yourself; it requires Engineering 230 to use.",
  "Learn the Gnomish Engineering recipe and craft the bind-on-pickup trinket. Keep it equipped after summoning the chicken to benefit from its party buff.", 10725)
Route("Craft · Enchanting", "Craft Frozen Heart of the Mountain yourself at the Black Forge.",
  "Learn the recipe at " .. Key("Enchanting 265") .. ". Take 1 Blood of the Mountain, 1 Essence of Undeath and 3 Small Brilliant Shards to the "
  .. Key("Black Forge in Blackrock Depths") .. ". The trinket binds on pickup.", 249469)
Crafted("Enchanting · Shockadin", "Commission an enchanter with the formula. A reagent comes from raid gear.",
  "The formula requires " .. Key("Enchanting 300") .. ". Bring 1 Malleable Essence of Nature, 1 Nexus Crystal, 2 Greater Eternal Essence and 12 Illusion Dust. The formula source is unconfirmed.", 279248)

addonTable.BiSGuides["paladin-retribution"] = {
  class = "PALADIN", className = "Paladin", spec = "Retribution", rangedSlot = "Relics",
  wowhead = {
    guide = "https://www.wowhead.com/forever/guide/classes/paladin/retribution/bis-gear",
    author = "Surveillant", updated = "2026-12-21", patch = "1.60.1",
    acquisition = acquisition,
    reals = {
      [272404] = 100,
      [272406] = 75,
      [272408] = 75,
      [272411] = 75,
      [272414] = 75,
      [272415] = 75,
      [272435] = 50,
      [272437] = 125,
      [272438] = 125,
    },
    slots = {
      {label = "Head", note = "Lionheart leads on one target. Stalwart is better for Shockadin and cleave. Use Soulforge Greathelm only to complete a set bonus.", rows = {
        {"BiS", "Blacksmithing", {{12640, "Lionheart Helm"}}},
        {"BiS", "Blacksmithing", {{250599, "Stalwart Helm"}}},
        {"Great - Set", "Saving the Best for Last / Saving the Best for Last", {{226976, "Soulforge Greathelm"}}},
        {"Great", "Leatherworking", {{252605, "Black Dragonscale Helm"}}},
        {"Great - Hit", "The Unforgiven (Stratholme)", {{13404, "Mask of the Unforgiven"}}},
        {"Great", "Leatherworking", {{252604, "Blue Dragonscale Helm"}}},
        {"Great - Hit", "Scarlet Executioner (Western Plaguelands)", {{284086, "Scarlet Executioner's Guise"}}},
        {"Great - Hit", "Baron Rivendare (Stratholme)", {{22411, "Helm of the Executioner"}}},
        {"Good", "Warchief Rend Blackhand (Upper Blackrock Spire)", {{12587, "Eye of Rend"}}},
        {"Good", "Leatherworking", {{279253, "Outlaw's Collar"}}},
        {"Good", "General Drakkisath (Upper Blackrock Spire)", {{22267, "Spellweaver's Turban"}}},
      }},
      {label = "Shoulders", note = "Soulforge Spaulders contribute to all three sets. The Exalted shoulders take longer to earn.", rows = {
        {"BiS - Set", "Anthion's Parting Words / Anthion's Parting Words", {{226969, "Soulforge Spaulders"}}},
        {"Great", "Exalted with The Defilers / Exalted with The League of Arathor", {{20184, "Defiler's Lamellar Spaulders", faction = "Horde", source = "Exalted with The Defilers"}, {20058, "Highlander's Lamellar Spaulders", faction = "Alliance", source = "Exalted with The League of Arathor"}}},
        {"Great", "Exalted with Theramore Expeditionary Force / Exalted with Darkspear Raiders", {{271955, "Theramore Pauldrons", faction = "Alliance", source = "Exalted with Theramore Expeditionary Force"}, {272106, "Darkspear Epaulets", faction = "Horde", source = "Exalted with Darkspear Raiders"}}},
        {"Great - Hit", "Pyroguard Emberseer (Upper Blackrock Spire)", {{12927, "Truestrike Shoulders"}}},
        {"Great", "The Beast (Lower Blackrock Spire)", {{16729, "Lightforge Spaulders"}}},
        {"Great - Hit", "A Taste of Flame", {{12082, "Wyrmhide Spaulders"}}},
        {"Great - Hit", "Work Well Done", {{275737, "Hermit's Pauldron"}}},
        {"Good", "Ramstein the Gorger (Stratholme)", {{13374, "Soulstealer Mantle"}}},
        {"Good", "Ras Frostwhisper (Scholomance)", {{14503, "Death's Clutch"}}},
        {"Good", "Grizzle (Blackrock Depths)", {{277117, "Savage Gladiator Shoulders"}}},
        {"Good", "Trash Drop - Alcaz Prison", {{287022, "Spaulders of Containment"}}},
        {"Good", "Tailoring", {{19050, "Mantle of the Timbermaw"}}},
      }},
      {label = "Back", note = "Arcanoweave Cloak is the guide’s first Reals priority. Heliotrope needs a non-tribute Dire Maul North run.", rows = {
        {"BiS", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272411, "Arcanoweave Cloak"}}},
        {"Near BiS", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272414, "Howler's Furs"}}},
        {"Great", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272415, "Stalwart Cloak"}}},
        {"Great", "Guard Slip'kik, Guard Mol'dar (Dire Maul North)", {{18496, "Heliotrope Cloak"}}},
        {"Great", "World Drop (BoE)", {{286994, "Tattered Kirin Tor Cloak"}}},
        {"Great", "Arash-ethis (Feralas)", {{284866, "Windserpent Scaled Cloak"}}},
        {"Great", "Baron Rivendare (Stratholme)", {{13340, "Cape of the Black Baron"}}},
        {"Good", "Maleki the Pallid (Stratholme)", {{18734, "Pale Moon Cloak"}}},
        {"Good", "Lord Valthalak (Upper Blackrock Spire - T0.5 Set Summon)", {{22337, "Shroud of Domination"}}},
        {"Good", "Exalted with The Defilers / Exalted with The League of Arathor", {{20068, "Deathguard's Cloak", faction = "Horde", source = "Exalted with The Defilers"}, {20073, "Cloak of the Honor Guard", faction = "Alliance", source = "Exalted with The League of Arathor"}}},
      }},
      {label = "Chest", note = "Timbermaw Tunic wins without Soulforge bonuses. The 6-set build uses Soulforge Breastplate.", rows = {
        {"BiS", "Leatherworking", {{252484, "Timbermaw Tunic"}}},
        {"BiS - Set", "Saving the Best for Last / Saving the Best for Last", {{226973, "Soulforge Breastplate"}}},
        {"Near BiS", "Leatherworking", {{252483, "Dawn Armor"}}},
        {"Great - Hit", "Impaan the Imprisoner (Blackmaw Hold)", {{280057, "Robes of Dark Summons"}}},
        {"Great - Hit", "Sabella No-Eyes (Blackmaw Hold)", {{280084, "Furbolg Rib Protector"}}},
        {"Great", "Gorosh the Dervish (Blackrock Depths)", {{11726, "Savage Gladiator Chain"}}},
        {"Great", "Tribute Cache (Dire Maul North)", {{18530, "Ogre Forged Hauberk"}}},
        {"Great", "Darkmaster Gandling (Scholomance)", {{13944, "Tombstone Breastplate"}}},
        {"Good", "Unknown", {{282027, "Scales of the Devourer"}}},
        {"Good", "Highlord Omokk (Lower Blackrock Spire)", {{13168, "Plate of the Shaman King"}}},
      }},
      {label = "Wrists", note = "Soulforge Bracers are the first upgrade reward. Use a hit alternative if needed.", rows = {
        {"BiS - Set", "An Earnest Proposition / An Earnest Proposition", {{226970, "Soulforge Bracers"}}},
        {"Great", "Exalted with Silverwing Sentinels / Exalted with Warsong Outriders", {{19578, "Berserker Bracers"}}},
        {"Great", "Exalted with Silverwing Sentinels / Exalted with Warsong Outriders", {{19587, "Forest Stalker's Bracers", source = "Exalted with Silverwing Sentinels"}, {19595, "Dryad's Wrist Bindings", source = "Exalted with Warsong Outriders"}}},
        {"Great", "Timmy the Cruel (Stratholme)", {{13400, "Vambraces of the Sadist"}}},
        {"Great - Hit", "Bonesnout the Unbroken (Blackmaw Hold)", {{280061, "Spike Crested Bracers"}}},
        {"Good - Hit", "Titanosaur (Border of Thousand Needles & Feralas)", {{280010, "Gargantuan Wristguards"}}},
        {"Good - Hit", "The Beast (Upper Blackrock Spire)", {{12966, "Blackmist Armguards"}}},
        {"Good - Hit", "Warchief Rend Blackhand (Upper Blackrock Spire)", {{12936, "Battleborn Armbraces"}}},
        {"Good - Hit", "Halycon (Lower Blackrock Spire)", {{13211, "Slashclaw Bracers"}}},
      }},
      {label = "Hands", note = "Soulforge Gauntlets support all three sets. Theramore and Heartflame are close alternatives.", rows = {
        {"BiS - Set", "Just Compensation / Just Compensation", {{226975, "Soulforge Gauntlets"}}},
        {"Near BiS", "Exalted with Theramore Expeditionary Force", {{271940, "Theramore Gauntlets", faction = "Alliance"}}},
        {"Near BiS", "Cinder or Vitrix", {{280028, "Heartflame Gauntlets"}}},
        {"Great", "Unfinished Gordok Business", {{18367, "Gordok's Gauntlets"}}},
        {"Great - Hit", "Leatherworking", {{12632, "Storm Gauntlets"}}},
        {"Great", "Various Bosses (Scholomance)", {{14615, "Bloodmail Gauntlets"}}},
        {"Good", "Leatherworking", {{15063, "Devilsaur Gauntlets"}}},
        {"Good - Hit", "Leatherworking", {{21278, "Stormshroud Gloves"}}},
        {"Good - Hit", "Magistrate Barthilas (Stratholme)", {{18722, "Death Grips"}}},
      }},
      {label = "Waist", note = "Soulforge Belt supports all three sets. The Lower Blackrock Spire quest belt is a budget pick.", rows = {
        {"BiS - Set", "Just Compensation / Just Compensation", {{226971, "Soulforge Belt"}}},
        {"Near BiS", "Tailoring", {{18405, "Belt of the Archmage"}}},
        {"Near BiS", "Sold by Pix Xizzix for 100x Tarnished Undermine Real", {{272404, "Vindicator's Belt"}}},
        {"Great", "Honored with The League of Arathor / Honored with The Defilers", {{20042, "Highlander's Lamellar Girdle", faction = "Alliance", source = "Honored with The League of Arathor"}, {20177, "Defiler's Lamellar Girdle", faction = "Horde", source = "Honored with The Defilers"}}},
        {"Great", "Leatherworking", {{19044, "Might of the Timbermaw"}}},
        {"Great", "Warlord's Command / Maxwell's Mission", {{13959, "Omokk's Girth Restrainer"}}},
        {"Great", "Tendris Warpwood (Dire Maul West)", {{18393, "Warpwood Binding"}}},
        {"Good", "Trash Drop (Blackmaw Hold)", {{287032, "Den Champion's Binding"}}},
        {"Good - Hit", "Urok Doomhowl (Lower Blackrock Spire)", {{22232, "Marksman's Girdle"}}},
        {"Good", "Trash Drop (Stratholme)", {{16723, "Lightforge Belt"}}},
        {"Good - Hit", "General Drakkisath (Upper Blackrock Spire)", {{13142, "Brigam Girdle"}}},
      }},
      {label = "Legs", note = "Pristine Scorpid leads; crafted Ironfeather is the cheaper alternative.", rows = {
        {"BiS", "Leatherworking", {{252606, "Pristine Scorpid Leggings"}}},
        {"Near BiS", "Leatherworking", {{252486, "Ironfeather Leggings"}}},
        {"Near BiS", "Exalted with Silverwing Sentinels", {{22753, "Sentinel's Lamellar Legguards", faction = "Alliance"}}},
        {"Great", "Exalted with Warsong Outriders", {{22651, "Outrider's Plate Legguards", faction = "Horde"}}},
        {"Great", "Goraluk Anvilcrack (Upper Blackrock Spire)", {{13498, "Handcrafted Mastersmith Leggings"}}},
        {"Great", "World Drop - BoE", {{14554, "Cloudkeeper Legplates"}}},
        {"Good", "Leatherworking", {{15065, "Warbear Woolies"}}},
        {"Good - Set", "Leatherworking", {{15062, "Devilsaur Leggings"}}},
        {"Okay", "The Beast (Upper Blackrock Spire)", {{12963, "Blademaster Leggings"}}},
        {"Okay", "Trash Drop (Stratholme)", {{18736, "Plaguehound Leggings"}}},
      }},
      {label = "Feet", note = "Use Soulforge Warboots for six pieces or Furbolg Berserker’s Boots for four.", rows = {
        {"BiS", "Anthion's Parting Words / Anthion's Parting Words", {{226974, "Soulforge Warboots"}}},
        {"Near BiS", "Trash Drop (Blackmaw Hold)", {{287033, "Furbolg Berserker's Boots"}}},
        {"Great - Hit", "Various Bosses (Scholomance)", {{14616, "Bloodmail Boots"}}},
        {"Great", "Revered with The League of Arathor / Revered with The Defilers", {{20049, "Highlander's Lamellar Greaves", source = "Revered with The League of Arathor"}, {20181, "Defiler's Lamellar Greaves", source = "Revered with The Defilers"}}},
        {"Great - Hit", "Kirtonos the Herald (Scholomance)", {{13967, "Windreaver Greaves"}}},
        {"Good", "Marduk Blackpool (Scholomance)", {{18692, "Death Knight Sabatons"}}},
        {"Good", "Blackmaw Counter-Offensive", {{260185, "Hippogryph Hide Boots"}}},
        {"Good - Hit", "War Master Voone (Lower Blackrock Spire)", {{22231, "Kayser's Boots of Precision"}}},
      }},
      {label = "Neck", note = "Nacreous Shell is best if you can use the hit. Mark of Fordring and Amulet of the Darkmoon are close.", rows = {
        {"BiS", "Cannon Master Willey (Stratholme)", {{22403, "Nacreous Shell Necklace"}}},
        {"Near BiS", "In Dreams", {{15411, "Mark of Fordring"}}},
        {"Near BiS", "1200 Tickets - Amulet of the Darkmoon", {{19491, "Amulet of the Darkmoon"}}},
        {"Great - Hit", "Falrin's Vendetta", {{22150, "Beads of Ogre Might"}}},
        {"Great", "World Drop - BoE", {{14558, "Lady Maye's Pendant"}}},
        {"Great", "Pyroguard Emberseer (Upper Blackrock Spire)", {{12929, "Emberfury Talisman"}}},
        {"Good", "Hydrospawn (Dire Maul East)", {{18317, "Tempest Talisman"}}},
        {"Good", "Balzaphon (Stratholme)", {{23125, "Chains of the Lich"}}},
        {"Good - Hit", "Balnazzar (Stratholme)", {{12103, "Star of Mystaria"}}},
      }},
      {label = "Rings", note = "Pair Channeler’s Ring with Don Julio’s Band for Unsealed Wrath or Rune Band of Wizardry for Shockadin.", rows = {
        {"BiS - Hit", "Exalted with Stormpike Guard / Exalted with Frostwolf Clan", {{19325, "Don Julio's Band"}}},
        {"BiS - Hit", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272406, "Channeler's Ring"}}},
        {"Great", "Prince Skaldrenox (Silithus)", {{20682, "Elemental Focus Band"}}},
        {"Great - Hit", "Lord Valthalak (Upper Blackrock Spire - T0.5 Summon)", {{22339, "Rune Band of Wizardry"}}},
        {"Great", "Darkmaster Gandling (Scholomance)", {{22433, "Don Mauricio's Band of Domination"}}},
        {"Great - Hit", "Sold by Pix Xizzix for 75x Tarnished Undermine Real", {{272408, "Cutthroat's Signet"}}},
        {"Good - Hit", "Princess Theradras (Maraudon)", {{17713, "Blackstone Ring"}}},
        {"Good - Hit", "Tribute Cache (Dire Maul North)", {{18500, "Tarnished Elven Ring"}}},
        {"Good", "The Princess's Surprise", {{12548, "Magni's Will"}}},
      }},
      {label = "Trinkets", note = "Several trinkets are close. Shockadin favors Weakness Analyzer. Equip only one Undermine trinket at a time.", rows = {
        {"BiS", "Overlord Wyrmthalak (Lower Blackrock Spire)", {{22321, "Heart of Wyrmthalak"}}},
        {"BiS", "For The Horde! / General Drakkisath's Demise", {{13965, "Blackhand's Breadth"}}},
        {"BiS - Shockadin", "Sold by Pix Xizzix for 125x Tarnished Undermine Real", {{272438, "Weakness Analyzer"}}},
        {"BiS", "Sold by Pix Xizzix for 125x Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
        {"BiS", "Elementals Deck", {{19289, "Darkmoon Card: Maelstrom"}}},
        {"BiS", "Emperor Dagran Thaurissan (Blackrock Depths)", {{11815, "Hand of Justice"}}},
        {"Great", "Your Final Reward", {{260205, "Highborne Research Tablet"}}},
        {"Good", "Mother Smolderweb (Lower Blackrock Spire)", {{13213, "Smolderweb's Eye"}}},
        {"Okay", "Job Opening: Guard Captain of Revantusk Village / Saving Sharpbeak", {{19120, "Rune of the Guard Captain", source = "Job Opening: Guard Captain of Revantusk Village"}, {270275, "Cleansed Vilebranch Medallion", source = "Saving Sharpbeak"}}},
        {"Okay", "Job Opening: Guard Captain of Revantusk Village / Saving Sharpbeak", {{270225, "Jewel of the Guard Captain", source = "Job Opening: Guard Captain of Revantusk Village"}, {270276, "Cleansed Vilebranch Icon", source = "Saving Sharpbeak"}}},
        {"Optional - Engi", "Engineering (Gnomish)", {{10725, "Gnomish Battle Chicken"}}},
      }},
      {label = "2H Weapons", note = "Destiny leads overall. Stoneslayer excels against earth elementals, golems and titan-forged targets. The last five picks, from Blade of Hanna to Shin Blade, are fast weapons for Shockadin only.", rows = {
        {"BiS", "World Drop - BoE", {{647, "Destiny"}}},
        {"BiS - Type", "Archaedas (Uldaman)", {{9418, "Stoneslayer"}}},
        {"Near BiS", "General Drakkisath (Upper Blackrock Spire)", {{12592, "Blackblade of Shahram"}}},
        {"Great", "Spirestone Battle Lord (Lower Blackrock Spire)", {{13285, "The Blackrock Slicer"}}},
        {"Great", "Warchief Rend Blackhand (Upper Blackrock Spire)", {{12583, "Blackhand Doomsaw"}}},
        {"Great", "Balnazzar (Stratholme)", {{13348, "Demonshear"}}},
        {"Great", "Postmaster Malown (Stratholme)", {{13393, "Malown's Slam"}}},
        {"Great", "World Drop - BoE", {{2915, "Taran Icebreaker"}}},
        {"Great", "Exalted with Stormpike Guard / Exalted with Frostwolf Clan", {{19323, "The Unstoppable Force"}}},
        {"Great - Hit", "Impaan the Imprisoner (Blackmaw Hold)", {{280056, "Flameslash Crescent"}}},
        {"Good", "World Drop - BoE", {{1263, "Brain Hacker"}}},
        {"Good", "Blacksmithing", {{12790, "Arcanite Champion"}}},
        {"Good", "Blacksmithing", {{12784, "Arcanite Reaper"}}},
        {"Good", "Blacksmithing", {{12796, "Hammer of the Titans"}}},
        {"Good", "Blacksmithing", {{250617, "Stormcarver"}}},
        {"Optional", "Crowd Pummeler 9-60 (Gnomeregan)", {{9449, "Manual Crowd Pummeler"}}},
        {"BiS", "World Drop - BoE", {{2801, "Blade of Hanna"}}},
        {"Great", "Kormok (Scholomance)", {{22333, "Hammer of Divine Might"}}},
        {"Great", "Jandice Barov (Scholomance)", {{14541, "Barovian Family Sword"}}},
        {"Great", "Combine Jang'thraze the Protector and Sang'thraze the Deflector (Zul'Farrak)", {{9372, "Sul'thraze the Lasher"}}},
        {"Great", "Random World Drop - BoE", {{15257, "Shin Blade of Healing", suffix = " of Healing"}}},
      }},
      {label = "Relics", note = "Fervor boosts Judgement of the Crusader. Law costs 50 Reals. Infusion is a Shockadin option.", rows = {
        {"BiS", "World Drop - BoE", {{23203, "Libram of Fervor"}}},
        {"Great", "Sold by Pix Xizzix for 50x Tarnished Undermine Real", {{272435, "Libram of Law"}}},
        {"Great - Shockadin", "Enchanting - BoE", {{279248, "Libram of Infusion"}}},
      }},
    },
    sets = {
      {name = "Pre-Raid: 6pc - UW", note = "The six-piece and four-piece Soulforge builds perform similarly.", picks = {
        {"Head", "Head", {12640, "Lionheart Helm"}},
        {"Neck", "Neck", {15411, "Mark of Fordring"}},
        {"Shoulders", "Shoulders", {226969, "Soulforge Spaulders"}},
        {"Chest", "Chest", {226973, "Soulforge Breastplate"}},
        {"Waist", "Waist", {226971, "Soulforge Belt"}},
        {"Legs", "Legs", {252606, "Pristine Scorpid Leggings"}},
        {"Feet", "Feet", {226974, "Soulforge Warboots"}},
        {"Wrists", "Wrists", {226970, "Soulforge Bracers"}},
        {"Hands", "Hands", {226975, "Soulforge Gauntlets"}},
        {"Ring 1", "Rings", {19325, "Don Julio's Band"}},
        {"Ring 2", "Rings", {272406, "Channeler's Ring"}},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}},
        {"Trinket 2", "Trinkets", {22321, "Heart of Wyrmthalak"}},
        {"Back", "Back", {272411, "Arcanoweave Cloak"}},
        {"Main Hand", "2H Weapons", {647, "Destiny"}},
        {"Relics", "Relics", {23203, "Libram of Fervor"}},
      }},
      {name = "Pre-Raid: 4pc - UW", note = "The four-piece build swaps in Timbermaw Tunic and Furbolg Berserker’s Boots.", picks = {
        {"Head", "Head", {12640, "Lionheart Helm"}},
        {"Neck", "Neck", {15411, "Mark of Fordring"}},
        {"Shoulders", "Shoulders", {226969, "Soulforge Spaulders"}},
        {"Chest", "Chest", {252484, "Timbermaw Tunic"}},
        {"Waist", "Waist", {226971, "Soulforge Belt"}},
        {"Legs", "Legs", {252606, "Pristine Scorpid Leggings"}},
        {"Feet", "Feet", {287033, "Furbolg Berserker's Boots"}},
        {"Wrists", "Wrists", {226970, "Soulforge Bracers"}},
        {"Hands", "Hands", {226975, "Soulforge Gauntlets"}},
        {"Ring 1", "Rings", {19325, "Don Julio's Band"}},
        {"Ring 2", "Rings", {272406, "Channeler's Ring"}},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}},
        {"Trinket 2", "Trinkets", {22321, "Heart of Wyrmthalak"}},
        {"Back", "Back", {272411, "Arcanoweave Cloak"}},
        {"Main Hand", "2H Weapons", {647, "Destiny"}},
        {"Relics", "Relics", {23203, "Libram of Fervor"}},
      }},
      {name = "Pre-Raid: Shockadin", note = "Use the six-piece Soulforge bonus and favor spell power. Blade of Hanna and Destiny are close for Shockadin.", picks = {
        {"Head", "Head", {250599, "Stalwart Helm"}},
        {"Neck", "Neck", {22403, "Nacreous Shell Necklace"}},
        {"Shoulders", "Shoulders", {226969, "Soulforge Spaulders"}},
        {"Chest", "Chest", {226973, "Soulforge Breastplate"}},
        {"Waist", "Waist", {226971, "Soulforge Belt"}},
        {"Legs", "Legs", {252606, "Pristine Scorpid Leggings"}},
        {"Feet", "Feet", {226974, "Soulforge Warboots"}},
        {"Wrists", "Wrists", {226970, "Soulforge Bracers"}},
        {"Hands", "Hands", {226975, "Soulforge Gauntlets"}},
        {"Ring 1", "Rings", {22339, "Rune Band of Wizardry"}},
        {"Ring 2", "Rings", {272406, "Channeler's Ring"}},
        {"Trinket 1", "Trinkets", {13965, "Blackhand's Breadth"}},
        {"Trinket 2", "Trinkets", {272438, "Weakness Analyzer"}},
        {"Back", "Back", {272411, "Arcanoweave Cloak"}},
        {"Main Hand", "2H Weapons", {647, "Destiny"}},
        {"Relics", "Relics", {23203, "Libram of Fervor"}},
      }},
    },
  },
}
