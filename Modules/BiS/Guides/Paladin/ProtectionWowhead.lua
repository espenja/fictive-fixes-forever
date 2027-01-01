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
  "Find " .. Key("Pix Xizzix in Booty Bay (28.4, 75.8)") .. ". Earn " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest.", 272404, 272405, 272406, 272408, 272409, 272411, 272414, 272415, 272434, 272435)
Route("Reals vendor · Booty Bay", "Pix Xizzix; equip only one Undermine trinket.",
  "Find " .. Key("Pix Xizzix in Booty Bay (28.4, 75.8)") .. ". Earn " .. Item("Tarnished Undermine Reals")
  .. " from eligible dungeon bosses or Pix's weekly quest. Undermine trinkets share a limit of one equipped.", 272437, 272438, 272440)
Route("PvP vendor · Alterac Valley", "Exalted with Stormpike Guard (Alliance) or Frostwolf Clan (Horde).",
  "Earn " .. Key("Exalted") .. " in Alterac Valley. Buy for gold from " .. Key("Thanthaldis Snowgleam") .. " (Alliance) or "
  .. Key("Jekyll Flandring") .. " (Horde) at your faction's Alterac Valley entrance in the Alterac Mountains.", 19321, 19325)
Route("PvP vendor · Alterac Valley", "Honored with Stormpike Guard or Frostwolf Clan; check your faction's cloak.",
  "Earn " .. Key("Honored") .. " in Alterac Valley and visit the entrance quartermaster in the Alterac Mountains: "
  .. Key("Thanthaldis Snowgleam") .. " (Alliance) or " .. Key("Jekyll Flandring") .. " (Horde).", 19085, 19086)
local function Arathi(standing, ...)
  Route("PvP vendor · Arathi Basin (Alliance)", standing .. " with The League of Arathor; Samuel Hawke.",
    "Earn " .. Key(standing .. " with The League of Arathor") .. " in Arathi Basin, then buy the exact item from "
    .. Key("Samuel Hawke at Refuge Pointe, Arathi Highlands") .. ". Check the level and name: the vendor carries multiple versions.", ...)
end
Arathi("Friendly", 20071)
Arathi("Honored", 20041)
Arathi("Revered", 20048)
Arathi("Exalted", 20057)
Route("PvP vendor · Warsong Gulch", "Exalted; buy your faction's level-60 plate legguards.",
  "At " .. Key("Exalted") .. ", go to " .. Key("Illiyana Moonblaze at Silverwing Grove, Ashenvale") .. " for the Alliance "
  .. Item("Sentinel's Lamellar Legguards") .. " or " .. Key("Kelm Hargunth at Mor'shan Base Camp, The Barrens")
  .. " for the Horde " .. Item("Outrider's Plate Legguards") .. ". They are distinct items.", 22753, 22651)
Route("PvP vendor · Warsong Gulch", "Exalted; buy from your faction's Warsong quartermaster.",
  "At " .. Key("Exalted") .. ", check Illiyana Moonblaze at Silverwing Grove (Alliance) or Kelm Hargunth at Mor'shan Base Camp (Horde).", 19578)
local function Theramore(standing, ...)
  Route("PvP vendor · Darkspear Islands (Alliance)", standing .. " with Theramore Expeditionary Force.",
    "Join the " .. Key("Darkspear Islands") .. " event on the Alliance side, earn " .. Key(standing .. " with Theramore Expeditionary Force")
    .. " and check the faction quartermaster for the exact item.", ...)
end
Theramore("Friendly", 271903, 271906)
Theramore("Exalted", 271940, 271957)
local function Premier(rank, ...)
  Route("PvP upgrade · Alliance", "Rank " .. rank .. "; upgrade the matching blue Honor piece.",
    "Check the " .. Key("Champions' Hall in Stormwind") .. " for the correct blue Chevalier or Luminous piece. The epic upgrade requires "
    .. Key("Rank " .. rank) .. " and the slot's " .. Item("Premier Emboldened Seal") .. ". Check current season availability before spending Honor.", ...)
end
Premier(8, 272778, 272779, 273327, 273328)
Premier(9, 272781, 273330)
Premier(10, 272780, 273329)
Premier(12, 272784, 272785, 273333, 273334)
Premier(13, 272782, 272783, 273331, 273332)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Headguard: 9,000 Honor and 15 Alterac Valley marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("9,000 Honor and 15 Alterac Valley Marks of Honor") .. ". Requires level 55; no rank required.", 272743)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Shoulders: 6,350 Honor and 10 Arathi Basin marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("6,350 Honor and 10 Arathi Basin Marks of Honor") .. ". Requires level 55; no rank required.", 272745)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Breastplate: 9,350 Honor and 15 Arathi Basin marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("9,350 Honor and 15 Arathi Basin Marks of Honor") .. ". Requires level 55; no rank required.", 272742)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Armsplints: 4,500 Honor and 10 Warsong Gulch marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("4,500 Honor and 10 Warsong Gulch Marks of Honor") .. ". Requires level 55; no rank required.", 272721)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Cinch: 6,000 Honor and 10 Arathi Basin marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("6,000 Honor and 10 Arathi Basin Marks of Honor") .. ". Requires level 55; no rank required.", 272720)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Leggings: 9,000 Honor and 15 Warsong Gulch marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("9,000 Honor and 15 Warsong Gulch Marks of Honor") .. ". Requires level 55; no rank required.", 272744)
Route("PvP vendor · Blue Honor gear (Alliance)", "Chevalier Sabatons: 7,500 Honor and 10 Darkspear Islands marks.",
  "Buy from " .. Key("Captain Dirgehammer, Champions' Hall, Stormwind") .. " with "
  .. Key("7,500 Honor and 10 Darkspear Islands Marks of Honor") .. ". Requires level 55; no rank required.", 272718)
Route("PvP vendor · Blue Honor gear (Alliance)", "Find the matching blue Luminous piece at the Honor vendor.",
  "Check " .. Key("Captain Dirgehammer in Champions' Hall, Stormwind") .. " for the exact item and required marks. The blue items are not the epic rank upgrades.",
  272854, 272855, 273364, 273365)
Route("PvP equipment · Horde", "Rank 14; check the Hall of Legends.",
  "Check " .. Key("the Hall of Legends in Orgrimmar") .. " for the " .. Key("Rank 14") .. " reward. Confirm current rank and season availability; this is not Alterac Valley reputation gear.", 272591, 272684)

Route("Quest chain · Mount Hyjal", "Work Well Done: finish Ve'han's chain and turn in to Ketharas.",
  "Start " .. Quest("The Dying God") .. " with " .. Key("Velician in Mount Hyjal (36.7, 78.2)") .. ". Finish The Staff of the Mountain, Paying Back the Pact and Ve'han's Fall. Take "
  .. Quest("Work Well Done") .. " from Tiala Whitemane at the Summit of Eternity and turn in to "
  .. Key("Ketharas (73.4, 81.8)") .. ". Choose the horn; it is not a boss drop.", 275736)
Route("Tier 0.5 quest · Dire Maul", "Falrin's Vendetta: 25 Ogre Warbeads; choose one necklace.",
  "Follow the upgrade chain to " .. Quest("Anthion's Old Friend") .. " and find " .. Key("Falrin Treeshaper in the Dire Maul Athenaeum")
  .. ". For " .. Quest("Falrin's Vendetta") .. ", collect 25 " .. Item("Ogre Warbeads") .. " from Gordok or Spirestone ogres in Dire Maul or Lower Blackrock Spire. Might and Mojo are competing rewards.", 22149, 22150)
Route("Quest · Eastern Plaguelands", "Hidden Treasures: open Joseph's Chest behind Pamela's house.",
  "Start " .. Quest("Pamela's Doll") .. " with " .. Key("Pamela Redpath in Darrowshire (31.1, 78.0)")
  .. ". Follow the Darrowshire quests through the battle. Use Joseph's Key to open her family's chest during "
  .. Quest("Hidden Treasures") .. ". Choose either Ring of Protection or Archlight Talisman.", 15855, 15856)
Route("Quest exchange · Darkmoon Faire", "Gelvas Grimegate: trade 1,200 Darkmoon Faire Prize Tickets.",
  "When the Faire is open, bring " .. Item("1,200 Darkmoon Faire Prize Tickets") .. " to " .. Key("Gelvas Grimegate")
  .. " for the ticket exchange with the item's name. This is not a Darkmoon Deck turn-in.", 19426, 19491)
local function Deck(suit, card, id)
  Route("Darkmoon Faire · Deck turn-in", suit .. " Deck: trade it to Professor Thaddeus Paleo for " .. card .. ".",
    "Combine the Ace through Eight of " .. Key(suit) .. ". Use the " .. Item(suit .. " Deck") .. " to start its quest, then turn it in to "
    .. Key("Professor Thaddeus Paleo at the Darkmoon Faire") .. " while the Faire is open. The trinket binds on pickup.", id)
end
Deck("Elementals", "Maelstrom", 19289)
Deck("Warlords", "Heroism", 19287)
Route("Quest chain · Plaguelands", "In Dreams: follow Tirion's chain, then escort Taelan in Hearthglen.",
  "Begin with " .. Key("Tirion Fordring on the west edge of Eastern Plaguelands (5.2, 35.6)") .. ": Demon Dogs, Blood Tinged Skies and Carrion Grubbage. Follow "
  .. Quest("Of Love and Family") .. " through Scarlet Subterfuge. Use Myranda's Scarlet Illusion to reach Taelan at Mardenholde Keep. For "
  .. Quest("In Dreams") .. ", escort him and choose the breastplate at the final Tirion turn-in.", 15413)
Route("Quest chain · Blackrock Depths (Horde)", "The Princess Saved? Kill Dagran and leave Moira alive.",
  "Start " .. Quest("Disharmony of Flame") .. " in Kargath; follow the chain through Commander Gor'shak to Thrall. For "
  .. Quest("The Royal Rescue") .. ", kill Dagran but leave Moira alive. Speak to her for " .. Quest("The Princess Saved?")
  .. " and return to Thrall. Choose Thrall's Resolve rather than Eye of Orgrimmar.", 12544)
Route("Quest · Blackmaw Hold", "Blackmaw Reclamation: complete Blackmaw Counter-Offensive first.",
  "After " .. Quest("Blackmaw Counter-Offensive") .. ", take " .. Quest("Blackmaw Reclamation")
  .. " from " .. Key("Gatekeeper Rageroar in Ursolan (42.1, 20.2)") .. " before entering Blackmaw Hold. Loot Varrox Bleakhoof's head, return to Rageroar and choose Ouroboros Ring.", 260216)
Route("Quest · Upper Blackrock Spire", "General Drakkisath's Demise (Alliance) or For The Horde! (Horde).",
  "Alliance: loot " .. Item("General Drakkisath's Command") .. " from Overlord Wyrmthalak in LBRS, take it to "
  .. Key("Marshal Maxwell at Morgan's Vigil") .. " and defeat Drakkisath in UBRS.\n\nHorde: start " .. Quest("Warlord's Command")
  .. " from Goretooth in Kargath, complete Eitrigg's Wisdom and bring Rend Blackhand's head to Thrall for " .. Quest("For The Horde!") .. ". Choose Blackhand's Breadth.", 13965)
Route("Quest · The Hinterlands (Horde)", "Job Opening: take the Call to Arms! notice in Revantusk Village.",
  "Take " .. Quest("Job Opening: Guard Captain of Revantusk Village") .. " from the " .. Key("Call to Arms! board in Revantusk Village")
  .. ". Kill 20 each of the listed Vilebranch trolls at Jintha'Alor. Turn in to Primal Torntusk; check the reward for Rune of the Guard Captain.", 19120)
Route("Quest · The Hinterlands (Alliance)", "Saving Sharpbeak: Gryphon Master Talonaxe, Aerie Peak.",
  "Start " .. Quest("Witherbark Cages") .. " at " .. Key("Gryphon Master Talonaxe in Aerie Peak (9.7, 44.5)")
  .. ". Follow the chain through Zul'Farrak for Nekrum's Medallion, then loot Vile Priestess Hexx's key at Jintha'Alor, free Sharpbeak and return to Talonaxe. Choose the Cleansed Vilebranch Medallion.", 270275)
Route("Dungeon drop · Sunken Temple", "Weaver, Dreamscythe, Morphaz or Hazzas; look for the Defender roll.",
  "Wowhead's slot table names " .. Key("Weaver") .. "; its Forever loot record also lists Dreamscythe, Morphaz and Hazzas in the "
  .. Key("Temple of Atal'Hakkar") .. ". The ring's suffix rolls randomly. The guide wants " .. Item("of the Defender") .. ".", 10795)
Route("Dungeon drop · Upper Blackrock Spire", "Gyth is Rend Blackhand's mount in the UBRS arena.",
  "Complete the arena waves and loot " .. Key("Gyth") .. ". The ranked row does not specify a particular resistance roll.", 12952)
Route("Tribute chest · Dire Maul North", "Kill King Gordok and claim the tribute from Mizzle the Crafty.",
  "Ask for a " .. Key("tribute run") .. " and leave the guards alive. After defeating King Gordok, speak to " .. Key("Mizzle the Crafty")
  .. " and loot the tribute chest. These are not normal guard drops.", 18495)
Route("Summoned boss · Upper Blackrock Spire", "Lord Valthalak: Tier 0.5 finale summon, not a regular boss.",
  "Bring a group with someone on " .. Quest("Mea Culpa, Lord Valthalak") .. " or with the reward brazier from the Tier 0.5 chain. Summon him in "
  .. Key("the Beast's room in Upper Blackrock Spire") .. ".", 22336, 22339, 22340)
Route("Dungeon drop · Krol'dok Stronghold", "Krol'dok Centurions; not a boss or a quest reward.",
  "Look for " .. Key("Krol'dok Centurions in Krol'dok Stronghold") .. "; Wowhead's Forever item record names them as the drop source.", 287013)
Route("Dungeon trash · Alcaz Prison", "Clear Alcaz Prison trash or buy the bind-on-equip cuffs.",
  "Clear the trash in " .. Key("Alcaz Prison on Alcaz Island, Dustwallow Marsh") .. ". The cuffs bind on equip, so compare the Auction House before farming.", 287023)
Route("Dungeon drop · Lower Blackrock Spire", "Urok Doomhowl: bring a Pike and Omokk's Head.",
  "Collect " .. Item("Roughshod Pike and Highlord Omokk's Head") .. " and use the pile near the trolls to trigger " .. Key("Urok's tribute event") .. ". Loot Urok after the waves.", 13259)
Route("Dungeon drop · Shaper's Terrace", "Titanosaur patrols the main paved road; no summon needed.",
  "Find " .. Key("Titanosaur on the main paved road inside Shaper's Terrace") .. ". This encounter does not require the crystal panels.", 280010)
Route("Summoned boss · Shaper's Terrace", "Cinder (15 red crystals) or Vitrix (15 green crystals).",
  "Bring " .. Item("15 Red Power Crystals") .. " to the west mountain Archival Panel for " .. Key("Cinder")
  .. ", or " .. Item("15 Green Power Crystals") .. " to the north cave panel for " .. Key("Vitrix") .. ". Defeat the summoned boss.", 280028)
Route("Outdoor rare · Winterspring", "Azurous; check for the rare instead of clearing a dungeon.",
  "Look for " .. Key("Azurous in Winterspring") .. ". These are not the similarly named crafted Enriched Thorium Leggings.", 284261)
Route("World BoE · Auction House", "Bind-on-equip world drop; check the Auction House.",
  "Look for the exact item on the " .. Key("Auction House") .. ". The guides do not establish a guaranteed boss or quest source. For a random-enchant item, check the exact suffix before buying.",
  871, 1168, 1169, 2243, 2246, 10388, 13091, 14552, 14554, 14557, 15219, 23203)

local tierStart = "At level 58+, take " .. Quest("An Earnest Proposition") .. " from "
  .. Key("Deliana in Ironforge (43.6, 52.6)") .. " or " .. Key("Mokvar in Orgrimmar (34.8, 37.9)") .. ". "
Route("Tier 0.5 quest · Stage 1", "An Earnest Proposition: exchange Lightforge Bracers.",
  tierStart .. "Collect 15 Winterspring Blood Samples (Alliance) or 15 Silithus Venom Samples (Horde). Bring the samples, "
  .. Key("20 gold") .. " and " .. Item("Lightforge Bracers (Lord Alexei Barov, Scholomance)") .. ". Choose Soulforge Wristguards directly for Protection, not Bindings or Bracers.",
  226970, 226977, 226985)
Route("Tier 0.5 quest · Stage 2", "Just Compensation: exchange Lightforge Belt and Gauntlets.",
  tierStart .. "After the bracer exchange, follow " .. Quest("A Supernatural Device") .. " to Mux Manascrambler in Gadgetzan and finish his Ghost Revealer chain. Return with "
  .. Item("Lightforge Belt (Stratholme trash) and Lightforge Gauntlets (Timmy the Cruel)") .. " for " .. Quest("Just Compensation")
  .. ". Choose the " .. Item("Divine Will Gloves and Belt Set") .. " for the Handguards and Waistguard, or Radiant for Soulforge Gauntlets and Belt.",
  226971, 226975, 226986, 226990)
Route("Tier 0.5 quest · Stage 3", "Anthion's Parting Words: exchange Lightforge Boots, Legplates and Spaulders.",
  "After Just Compensation, use your Ghost Revealer to find " .. Key("Anthion Harmon outside Stratholme (26.1, 11.3)")
  .. ". Finish the timed rescue, Falrin's Dire Maul quests and " .. Quest("The Challenge") .. " in the Blackrock Depths arena. Bring "
  .. Item("Lightforge Boots (Balnazzar), Legplates (Baron Rivendare), and Spaulders (The Beast, UBRS)")
  .. " to Deliana or Mokvar. Choose the " .. Item("Divine Will Boots, Legs, and Shoulders Set")
  .. " for Sabatons, Legguards and Pauldrons; Radiant gives Warboots and Spaulders, and Merciful gives Treads and Epaulets.",
  226969, 226974, 226979, 226983, 226987, 226988, 226991)
Route("Tier 0.5 quest · Stage 4", "Saving the Best for Last: exchange Lightforge Helm and Breastplate.",
  "After the earlier upgrades, use your Ghost Revealer near Blackrock Spire to meet " .. Key("Bodley") .. ". Finish his chain through "
  .. Quest("Mea Culpa, Lord Valthalak") .. " and Back to the Beginning. Trade "
  .. Item("Lightforge Helm (Darkmaster Gandling) and Lightforge Breastplate (General Drakkisath)")
  .. " to Deliana or Mokvar. Choose the " .. Item("Divine Will Helm and Chestpiece Set")
  .. " for the Faceguard and Chestguards. Greathelm/Breastplate are Radiant; Crown/Embrace are Merciful.",
  226973, 226976, 226981, 226984, 226989, 226992)
Route("Legacy Tier 0.5 record · Route unverified", "This is the old item ID, not the current Soulforge variant.",
  "Wowhead ranks a legacy direct reward. Current Forever quests award different item IDs. Choose "
  .. Item("Soulforge Wristguards or the Divine Will Helm and Chestpiece Set") .. " at the appropriate step for Protection; do not farm the old item as if it were the same reward.", 22088, 22089)
Route("Quest chain · Sunken Temple (Alliance Paladin)", "Forging the Mightstone: choose Sanctified Orb in Chillwind Camp.",
  "At level 50+, start " .. Quest("Chillwind Point") .. " and finish Dispelling Evil and Inert Scourgestones. For "
  .. Quest("Forging the Mightstone") .. ", loot two of each Voodoo Feather color from the six trolls in Sunken Temple. Return to "
  .. Key("Commander Ashlam Valorfist in Chillwind Camp, Western Plaguelands (42.8, 84.0)") .. " and choose the Orb; the Holy Mightstone is separate.", 20512)
Route("Quest chain · Eastern Plaguelands (Alliance Paladin verified)", "A Thane's Gratitude: look for the Mysterious Chest, not a boss drop.",
  "At level 54+, loot " .. Item("Orthas' Favorite Gold Tooth") .. " from the Slack-Jawed Ghoul near the Undercroft and use it to start Oi! Follow Orthas's chain through Maleki's runestone in Stratholme Undead and Send Me On Me Way. Claim the hammer from the "
  .. Key("Mysterious Chest in Eastern Plaguelands (23.1, 73.5)") .. " for " .. Quest("A Thane's Gratitude") .. ". Horde access is unverified.", 227935)
Route("Quest · Mount Hyjal (Horde)", "Head Scratcher: finish Feathers in Flight at Zet'gan first.",
  "At level 54+, turn in nine Hyjal Owl Feathers to " .. Key("Zet'gan in Mount Hyjal (13.9, 54.8)")
  .. ". Accept " .. Quest("Head Scratcher") .. ", use the Rabbit Carcass in the woods to the south to lure the elite bear, then return with its Scratchers and choose the hammer.", 281586)
Route("Quest · Stratholme", "Aurius' Reckoning: bring the Medallion of Faith from the Live wing to the Undead wing.",
  "Loot the " .. Item("Medallion of Faith") .. " from Malor's Strongbox in Stratholme Live. Give it to Aurius at the chapel in Stratholme Undead before pulling Baron Rivendare. After the kill, talk to Aurius in the Slaughter House and choose the ring for "
  .. Quest("Aurius' Reckoning") .. ", not Will of the Martyr.", 17045)
Route("Quest chain · Upper Blackrock Spire", "Breastplate of the Chromatic Flight: find Jeziba's catalogue in the Plaguelands.",
  "Start " .. Quest("The Matron Protectorate") .. " with Awbee in UBRS and follow Haleh and Jeziba to the "
  .. Key("Catalogue of the Wayward in Western Plaguelands (39.4, 66.6)") .. ". Bring Jeziba "
  .. Item("1 Chromatic Carapace (Gyth), 10 Brilliant Chromatic Scales (UBRS), 10 Blood of Heroes (Plaguelands ground spawns), and 10 Frayed Abomination Stitchings (Stratholme)") .. ".", 12895)
Route("Quest chain · Winterspring and Burning Steppes", "Return to Tinkee: Felnok in Everlook to Tinkee in Burning Steppes.",
  "Finish " .. Quest("Broodling Essence, Felnok Steelspring and Chillwind Horns") .. ". Take the package from "
  .. Key("Felnok in Everlook (61.6, 38.6)") .. " to " .. Key("Tinkee in Burning Steppes (65.2, 24.0)") .. " and choose Grave Scepter over Blitzcleaver.", 15863)
Route("Quest · Light's Hope Chapel", "The Argent Hold: finish Above and Beyond and choose the shield from the chest.",
  "After " .. Quest("Above and Beyond") .. ", speak to " .. Key("Lord Maxwell Tyrosus at Light's Hope Chapel")
  .. " and open the reward chest for " .. Quest("The Argent Hold") .. ". Choose Argent Defender; it is not direct loot from Baron Rivendare.", 13243)
Route("Summoned bosses · Stratholme Live", "Sothos and Jarien: loot their heirlooms after the Tier 0.5 summon.",
  "Bring a group with the appropriate " .. Quest("Components of Importance") .. " step or a completed Tier 0.5 brazier. Summon "
  .. Key("Sothos and Jarien in Balnazzar's room") .. ", defeat both and loot their heirlooms chest.", 22328)
Route("Summoned boss · Scholomance", "Kormok: summon with a Tier 0.5 brazier in Ras Frostwhisper's room.",
  "Bring a group with the appropriate " .. Quest("Components of Importance") .. " step or a completed Tier 0.5 brazier. Defeat "
  .. Key("Kormok in Ras Frostwhisper's room") .. "; he is not a normal room spawn.", 22332)
Route("Summoned boss · Lower Blackrock Spire", "Mor Grayhoof: summon with a Tier 0.5 brazier in Voone's room.",
  "Bring the appropriate " .. Quest("Components of Importance") .. " step or a completed Tier 0.5 brazier to " .. Key("War Master Voone's room") .. ". Defeat Mor Grayhoof for the mace.", 22322)

local function Crafted(title, instructions, detail, ...)
  Route(title, instructions, "The finished item binds on equip: commission a crafter or check the Auction House. " .. detail, ...)
end
Crafted("Blacksmithing · Master Forge", "Stalwart Helm: smith must loot the plans from Bloodaxe Veterans.",
  "The bind-on-pickup plans drop from " .. Key("Bloodaxe Veterans in Lower Blackrock Spire") .. ". The craft requires "
  .. Key("Blacksmithing 300 and a camp Master Forge") .. "; materials include 12 Legionite Bars and 80 Thorium Bars.", 250599)
Crafted("Blacksmithing · Master Forge", "Sageblade: commission a Master Swordsmith.",
  "The tradable plans are rare high-level drops, including in Shaper's Terrace. Use a " .. Key("Blacksmithing 300 Master Swordsmith with a camp Master Forge")
  .. " and bring 12 Arcanite Bars, 2 Nexus Crystals, 2 Flasks of Supreme Power and 4 Enchanted Leather.", 22383)
local smiths = Key("Stondry Darkhammer (Three Corners, Redridge)") .. " or " .. Key("Gor'mak (Crossroads west gate, the Barrens)")
Route("Blacksmithing · Master Forge", "Enriched Thorium: self-craft; Honored and 120 Merchant's Favor per plan.",
  "Both the plan and the finished armor bind on pickup. At " .. Key("Honored with Azeroth Commerce Authority or Durotar Supply and Logistics")
  .. ", buy the exact plan from " .. smiths .. ". Use " .. Key("Blacksmithing 300 and a camp Master Forge")
  .. ", not the BRD Black Forge. Golem Lord Argelmach drops the blueprint for the station, not the armor plans.", 250595, 250596, 250597)
local function VendorPlan(skill, standing, cost, ...)
  Route("Blacksmithing · Anvil", "Self-craft: " .. standing .. " and " .. cost .. " Merchant's Favor for the plans.",
    "Both the plan and the finished piece bind on pickup. Buy the exact plan from " .. smiths .. " at "
    .. Key(standing .. " with your faction's supply reputation") .. ". Use " .. Key("Blacksmithing " .. skill .. " at an anvil") .. ".", ...)
end
VendorPlan(210, "Friendly", 60, 250578)
VendorPlan(225, "Honored", 90, 250583)
VendorPlan(240, "Honored", 90, 250563, 250565)
VendorPlan(250, "Honored", 90, 250573, 250575)
local function GlovePlan(bosses, id)
  Route("Blacksmithing · Dropped plans", "Self-craft at skill 250; farm the exact Gloves plan, not Gauntlets.",
    "Both the plans and the finished gloves bind on pickup. The plans have been listed or observed from " .. Key(bosses)
    .. "; the full drop pool is unconfirmed. Use " .. Key("Blacksmithing 250 at an anvil") .. ".", id)
end
GlovePlan("Archaedas (Uldaman) and Landslide (Maraudon)", 250553)
GlovePlan("Celebras the Cursed, Rotgrip or Landslide (Maraudon)", 250552)
Crafted("Blacksmithing · Anvil", "Blessed Plate Bracers: plans from Jadefire satyrs in Felwood.",
  "The crafter needs " .. Key("Blacksmithing 255") .. ". The bound plans drop from Jadefire Betrayers and Tricksters. Bring 16 Thorium Bars and 1 Blue Sapphire.", 250590)
Crafted("Leatherworking · Sewing Machine", "Shifting Cloak: free Knot Thimblejack for a chance at the pattern.",
  "Use a " .. Item("Gordok Shackle Key") .. " to free Knot in Dire Maul North and loot his cache, not the tribute chest. Commission an "
  .. Key("Elemental Leatherworker (300) with a camp Sewing Machine") .. ". The crafter must bring their own four bind-on-pickup Skin of Shadow from Scholomance.", 18511)
Route("Enchanting · Self-craft", "Tenets of the Silver Hand: buy the formula for 45 Merchant's Favor.",
  "Buy the formula from " .. Key("Alynsia in Three Corners, Redridge") .. " or " .. Key("Beneris at the Crossroads west gate")
  .. ". Both the formula and libram bind on pickup. Self-craft at " .. Key("Enchanting 130") .. " with 1 Large Glimmering Shard, 1 Greater Magic Essence, 2 Strange Dust and 5 Scrolls of Protection.", 249397)
Route("Enchanting · Raid reagent required", "Steadfast Libram: Enchanting 300 at a camp Arcane Forge.",
  "The bind-on-pickup formula's source is unverified. It requires " .. Key("Enchanting 300 and a camp Arcane Forge")
  .. ", plus " .. Item("Malleable Essence of Nature") .. " from disenchanting Hyjal Summit or Barrow Deeps gear.", 279247)
Route("Engineering · Requires Engineering 300 to equip", "Force Reactive Disk: only plan around it if you have Engineering.",
  "Check the " .. Item("Schematic: Force Reactive Disk") .. " and the finished shield on the Auction House. The equipped item requires " .. Key("Engineering (300)") .. ".", 18168)
Route("Blacksmithing · Availability unconfirmed", "Champion's Legplates: no verified pre-raid source for the plans.",
  "WoWTBC lists the craft, but a pre-raid plan source is not confirmed. Check the finished item or the exact plan in game before buying materials.", 250598)

Route("PvP vendor · Orgrimmar (Horde)", "Premier Sergeant's Cape: Rank 3, 4,500 Honor and 10 Arathi Basin marks.",
  "Visit " .. Key("Brave Stonehide in Orgrimmar") .. " at " .. Key("Rank 3") .. ". Bring 4,500 Honor and 10 Arathi Basin Marks of Honor.", 272589)
Route("Reputation · Mount Hyjal", "Burrow Barricade: Revered with Barkskin Burrow.",
  "Reach " .. Key("Revered with Barkskin Burrow") .. ", then buy the shield from " .. Key("Dala Fairmaw in Mount Hyjal (20.9, 78.7)") .. ".", 274418)
Route("Quest · Sunken Temple", "Guardian Talisman: complete your faction's temple quest in the Swamp of Sorrows.",
  "Alliance: take 10 " .. Item("Atal'ai Tablets") .. " to " .. Key("Brohann Caskbelly in Stormwind") .. " for " .. Quest("Into The Temple of Atal'Hakkar")
  .. ". Horde: follow " .. Key("Fel'zerul in Stonard") .. " through the exile step. Collect the fetishes for " .. Quest("The Temple of Atal'Hakkar") .. " and return to him.", 1490)
Route("Quest · Library donations", "Greater Friend of the Library: choose the pendant from the level 58 quest.",
  "Return Library Books to " .. Key("Garion Wendell in Stormwind or Owen Thadd in Undercity") .. ". At level 50 or higher, check "
  .. Key("Jennea Cannon or Oran Snakewrithe") .. " for " .. Quest("Greater Friend of the Library (84394)") .. ". The earlier quests with this name have different rewards.", 277202)
Route("Quest reward bag · Silithus", "Abyssal War Beads: a possible reward from a Sack of Spoils.",
  "Collect Abyssal Signets from summoned Twilight dukes in Silithus. Turn in " .. Quest("Signet of the Dukes") .. " or the repeatable "
  .. Quest("Abyssal Signets") .. " to " .. Key("Bor Wildmane at Cenarion Hold") .. ". Open the " .. Item("Sack of Spoils") .. "; the beads are not guaranteed.", 20695)
Route("Dungeon drop · Scholomance", "Deathbone armor: clear the six bosses before Darkmaster Gandling.",
  "Clear the rooms around the " .. Key("Headmaster's Study in Scholomance") .. ", including Doctor Theolen Krastinov and Lord Alexei Barov. Check all six bosses for Deathbone pieces.",
  14620, 14621, 14622, 14623, 14624)
Route("Dungeon drop · Blackrock Depths", "Grizzle: random opponent in the Ring of Law.",
  "Start the " .. Key("Ring of Law") .. " event in Blackrock Depths. The boss varies. Defeat " .. Key("Grizzle") .. " if he appears.", 11703, 22270)
Route("Dungeon drop · Dire Maul North", "Observer's Shield: kill Cho'Rush, not a tribute chest reward.",
  "Agree on a non-tribute kill before pulling King Gordok. Defeat " .. Key("Cho'Rush the Observer") .. " instead of keeping him alive.", 18485)
Route("Rare spawn · Lower Blackrock Spire", "Backusarian Gauntlets: look for Bannok Grimaxe.",
  "Check for " .. Key("Bannok Grimaxe") .. " among the orcs in Lower Blackrock Spire. He is not present on every run.", 12637)
Route("Rare spawn · Un'Goro Crater", "Clutchmother's Guards: look for Clutchmother Zavas.",
  "Check the " .. Key("Slithering Scar in southern Un'Goro Crater") .. " for " .. Key("Clutchmother Zavas") .. ". She is a rare spawn.", 286618)
Route("Elemental invasion · Azshara", "Avalanchion's Stony Hide: check for the earth invasion.",
  "Look for " .. Key("Avalanchion in Azshara") .. " during an earth elemental invasion. The event schedule in Forever is unconfirmed.", 18673)
Route("Enchanting · Self-craft", "Frozen Heart of the Mountain: Enchanting 265 at the Black Forge.",
  "Learn " .. Item("Formula: Frozen Heart of the Mountain") .. " at " .. Key("Enchanting 265") .. ". Use the Black Forge in Blackrock Depths yourself. The trinket binds on pickup.", 249469)
Crafted("Blacksmithing · Plate", "Goregasher Grips: buy the finished gloves or commission a smith.",
  "Look for a smith who knows " .. Item("Plans: Goregasher Grips") .. ". The plan's drop location is not confirmed.", 275622)

addonTable.BiSGuides["paladin-protection"] = {
  class = "PALADIN", className = "Paladin", spec = "Protection", rangedSlot = "Relics",
  wowhead = {
    guide = "https://www.wowhead.com/forever/guide/classes/paladin/protection/bis-gear",
    author = "Riyani", updated = "2026-11-29", patch = "1.60.1",
    acquisition = acquisition,
    reals = {
      [272404] = 100,
      [272405] = 100,
      [272406] = 75,
      [272408] = 75,
      [272409] = 75,
      [272411] = 75,
      [272414] = 75,
      [272415] = 75,
      [272434] = 50,
      [272435] = 50,
      [272437] = 125,
      [272438] = 125,
      [272440] = 125,
    },
    -- The 2026-11-29 tables rank pre-raid gear; the two sets below are from 2026-12-30.
    slots = {
      {label = "Head", note = "Stalwart for threat; Enriched Thorium or Soulforge Faceguard for Defense. The Black Helm is the budget build pick.", rows = {
        {"BiS", "Blacksmithing", {{250599, "Stalwart Helm"}}},
        {"Great", "Blacksmithing", {{250597, "Enriched Thorium Helm"}}},
        {"Good", "Tier 0.5 Questline", {{226989, "Soulforge Faceguard"}}},
        {"Good", "9000 Honor Points & 15x Alterac Valley Mark of Honor", {{272743, "Premier Chevalier Headguard", faction = "Alliance"}}},
        {"Good", "Marduk Blackpool (Scholomance)", {{276071, "The Black Helm"}}},
        {"Option", "Gyth (UBRS)", {{12952, "Gyth's Skull"}}},
        {"Option", "Balnazzar (Strat Live)", {{18718, "Grand Crusader's Helm"}}},
        {"Option", "World Drop", {{10388, "Hyperion Helm of the Defender", suffix = " of the Defender"}}},
      }},
      {label = "Shoulders", note = "Stockade for Defense; Soulforge Spaulders are the offensive BiS.", rows = {
        {"BiS", "World Drop", {{14552, "Stockade Pauldrons"}}},
        {"BiS Offensive", "Tier 0.5 Questline", {{226969, "Soulforge Spaulders"}}},
        {"Great", "Tier 0.5 Questline", {{226987, "Soulforge Pauldrons"}}},
        {"Good", "Blacksmithing", {{250578, "Warder's Pauldrons"}}},
        {"Option", "Warchief Rend Blackhand (UBRS)", {{16733, "Spaulders of Valor"}}},
        {"Option", "Immol'thar (Dire Maul West)", {{18384, "Bile-etched Spaulders"}}},
        {"Option", "Princess Moira Bronzebeard (BRD)", {{12557, "Ebonsteel Spaulders"}}},
      }},
      {label = "Back", note = "Arcanoweave for threat; Redoubt is the cloak in the Pre-Raid BIS and Budget Pre-Raid builds.", rows = {
        {"BiS", "75 Tarnished Undermine Real", {{272411, "Arcanoweave Cloak"}}},
        {"Great", "Leatherworking", {{18511, "Shifting Cloak"}}},
        {"Good", "Mizzle the Crafty (Dire Maul Tribute)", {{18495, "Redoubt Cloak"}}},
        {"Option", "75 Tarnished Undermine Real", {{272415, "Stalwart Cloak"}}},
        {"Option", "Direhorn Matriarch (Shaper's Terrace)", {{280045, "Regal Direhorn Drape"}}},
      }},
      {label = "Chest", note = "Soulforge Chestguards are the tank variant. Deathbone Chestplate is the Budget pick.", rows = {
        {"BiS", "Tier 0.5 Questline", {{226992, "Soulforge Chestguards"}}},
        {"Great", "Breastplate of the Chromatic Flight", {{12895, "Breastplate of the Chromatic Flight"}}},
        {"Great", "Blacksmithing", {{250595, "Enriched Thorium Breastplate"}}},
        {"Great", "Tier 0.5 Questline", {{22089, "Soulforge Breastplate"}}},
        {"Good", "Multiple Scholomance Bosses", {{14624, "Deathbone Chestplate"}}},
        {"Option", "Alzzin the Wildshaper (Dire Maul East)", {{18312, "Energized Chestplate"}}},
      }},
      {label = "Wrists", note = "Soulforge Wristguards are the tank variant. Warder’s Wristguards are in the Budget build.", rows = {
        {"BiS", "Tier 0.5 Questline", {{226985, "Soulforge Wristguards"}}},
        {"Great", "Blacksmithing", {{250583, "Warder's Wristguards"}}},
        {"Good", "An Earnest Proposition", {{22088, "Soulforge Bracers"}}},
        {"Option", "Alcaz Prison", {{287023, "Iron-Wrought Cuffs"}}},
        {"Option", "Blacksmithing", {{250590, "Blessed Plate Bracers"}}},
      }},
      {label = "Hands", note = "Soulforge Handguards are the tank variant; Radiant Gauntlets favor threat.", rows = {
        {"BiS", "Tier 0.5 Questline", {{226990, "Soulforge Handguards"}}},
        {"Great", "Blacksmithing", {{250553, "Warder's Gloves"}}},
        {"Great", "Tier 0.5 Questline", {{226975, "Soulforge Gauntlets"}}},
        {"Good", "Multiple Scholomance Bosses", {{14622, "Deathbone Gauntlets"}}},
        {"Option", "Illyanna Ravenoak (Dire Maul West)", {{18383, "Force Imbued Gauntlets"}}},
        {"Option", "Blacksmithing", {{12639, "Stronghold Gauntlets"}}},
      }},
      {label = "Waist", note = "Warder’s Waistguard is the defensive pick; Vindicator’s Belt is the offensive pick.", rows = {
        {"BIS Defensive", "Blacksmithing", {{250573, "Warder's Waistguard"}}},
        {"BiS Offensive", "100 Tarnished Undermine Real", {{272404, "Vindicator's Belt"}}},
        {"Great", "Multiple Scholomance Bosses", {{14620, "Deathbone Girdle"}}},
        {"Great", "Tier 0.5 Questline", {{226971, "Soulforge Belt"}}},
        {"Good", "Tier 0.5 Questline", {{226986, "Soulforge Waistguard"}}},
      }},
      {label = "Legs", note = "Sentinel’s Lamellar Legguards favor offense. Soulforge Legguards and Enriched Thorium are defensive alternatives.", rows = {
        {"BiS", "Exalted with Silverwing Sentinels", {{22753, "Sentinel's Lamellar Legguards", faction = "Alliance"}}},
        {"Great", "Tier 0.5 Questline", {{226988, "Soulforge Legguards"}}},
        {"Great", "Blacksmithing", {{250596, "Enriched Thorium Leggings"}}},
        {"Great", "Sothos and Jarien's Heirlooms (Strat Live)", {{22328, "Legplates of Vigilance"}}},
        {"Great", "Multiple Scholomance Bosses", {{14623, "Deathbone Legguards"}}},
        {"Good", "Doom'rel (BRD)", {{11927, "Legplates of the Eternal Guardian"}}},
        {"Good", "Azurous (Winterspring Rare)", {{284261, "Magically Fortified Legguards"}}},
        {"Option", "Jandice Barov (Scholomance)", {{18690, "Wraithplate Leggings"}}},
        {"Option", "Krol'dok Stronghold", {{287013, "Krol'dok Warplate Legplates"}}},
      }},
      {label = "Feet", note = "Soulforge Warboots favor offense; Deathbone Sabatons are used in both pre-raid builds.", rows = {
        {"BiS", "Tier 0.5 Questline", {{226974, "Soulforge Warboots"}}},
        {"Great", "Blacksmithing", {{250563, "Warder's Sabatons"}}},
        {"Good", "Multiple Scholomance Bosses", {{14621, "Deathbone Sabatons"}}},
        {"Good", "Tier 0.5 Questline", {{226991, "Soulforge Sabatons"}}},
        {"Option", "Grizzle (BRD)", {{22270, "Entrenching Boots"}}},
      }},
      {label = "Neck", note = "Horn of Ve’han for Defense; Orb of the Darkmoon for threat.", rows = {
        {"BiS", "Work Well Done", {{275736, "Horn of Ve'han"}}},
        {"Great", "1200 Tickets - Orb of the Darkmoon", {{19426, "Orb of the Darkmoon"}}},
        {"Good", "Cannon Master Willey (Strat Live)", {{22403, "Nacreous Shell Necklace"}}},
        {"Good", "Falrin's Vendetta", {{22149, "Beads of Ogre Mojo"}}},
        {"Good", "World BOE", {{13091, "Medallion of Grand Marshal Morris"}}},
        {"Good", "Hidden Treasures", {{15856, "Archlight Talisman"}}},
        {"Option", "War Master Voone (LBRS)", {{13177, "Talisman of Evasion"}}},
      }},
      {label = "Rings", note = "Ring of Awareness supports Defense; Don Julio’s Band is a threat pick. Look for the Defender roll on Drakeclaw Band.", rows = {
        {"BIS", "Exalted with Stormpike Guard", {{19325, "Don Julio's Band"}}},
        {"BIS", "75x Tarnished Undermine Real", {{272409, "Ring of Awareness"}}},
        {"Great", "Weaver (Sunken Temple)", {{10795, "Drakeclaw Band of the Defender", suffix = " of the Defender"}}},
        {"Great", "Lord Valthalak (UBRS)", {{22339, "Rune Band of Wizardry"}}},
        {"Great", "Darkmaster Gandling (Scholomance)", {{22433, "Don Mauricio's Band of Domination"}}},
        {"Good", "Golem Lord Argelmach (BRD)", {{11669, "Naglering"}}},
        {"Option", "Aurius' Reckoning", {{17045, "Blood of the Martyr"}}},
        {"Option", "75x Tarnished Undermine Real", {{272408, "Cutthroat's Signet"}}},
      }},
      {label = "Trinkets", note = "Match the trinket to the threat or survival goal. Only one Undermine vendor trinket can be equipped.", rows = {
        {"Defensive BiS", "World BOE", {{14557, "The Lion Horn of Stormwind"}}},
        {"Offensive BIS", "125x Tarnished Undermine Real", {{272437, "Adaptive Combat Assistant"}}},
        {"Defensive Great", "125x Tarnished Undermine Real", {{272440, "Defender's Grip Stabilizer"}}},
        {"Offensive Great", "Overlord Wyrmthalak (LBRS)", {{22321, "Heart of Wyrmthalak"}}},
        {"Offensive Great", "Forging the Mightstone (Alliance Only)", {{20512, "Sanctified Orb", faction = "Alliance"}}},
        {"Offensive Great", "Jed Runewatcher (UBRS)", {{12930, "Briarwood Reed"}}},
        {"Defensive Good", "General Angerforge (BRD)", {{11810, "Force of Will"}}},
        {"Defensive Good", "Friendly with The League of Arathor", {{20071, "Talisman of Arathor", faction = "Alliance"}}},
        {"Offensive Good", "Darkmoon Elementals Deck", {{19289, "Darkmoon Card: Maelstrom"}}},
      }},
      {label = "1H Weapons", note = "Sageblade favors spell damage. Hand of Edward the Odd and Flurry Axe favor threat.", rows = {
        {"BiS", "Blacksmithing", {{22383, "Sageblade"}}},
        {"BiS", "World BOE", {{2243, "Hand of Edward the Odd"}}},
        {"Great", "World BOE", {{871, "Flurry Axe"}}},
        {"Good", "Kormok (Scholomance)", {{22332, "Blade of Necromancy"}}},
        {"Good", "Ras Frostwhisper (Scholomance)", {{13952, "Iceblade Hacker"}}},
        {"Good", "Goraluk Anvilcrack (UBRS)", {{18048, "Mastersmith's Hammer"}}},
        {"Good", "A Thane's Gratitude (Paladin Questline)", {{227935, "Hammer of the Fallen Thane"}}},
        {"Good", "Head Scratcher (Horde only)", {{281586, "Elderwild Construction Hammer", faction = "Horde"}}},
        {"Option", "World BOE", {{15219, "Dimensional Blade of the Sorcerer", suffix = " of the Sorcerer"}}},
        {"Option", "Return to Tinkee", {{15863, "Grave Scepter"}}},
        {"Option", "Warder Stilgiss (BRD)", {{11784, "Arbiter's Blade"}}},
      }},
      {label = "Offhands", note = "The Immovable Object is the primary defensive shield. Blackskull Shield favors offense.", rows = {
        {"BiS", "Exalted with Stormpike Guard", {{19321, "The Immovable Object"}}},
        {"Offensive BiS", "World BOE", {{1169, "Blackskull Shield"}}},
        {"Great", "General Drakkisath (UBRS)", {{12602, "Draconian Deflector"}}},
        {"Great", "Lord Valthalak (UBRS)", {{22336, "Draconian Aegis of the Legion"}}},
        {"Great", "World BOE", {{1168, "Skullflame Shield"}}},
        {"Good", "Ras Frostwhisper (Scholomance)", {{18696, "Intricately Runed Shield"}}},
        {"Good", "Withermaw (Blackmaw Hold)", {{280063, "Bloodfur Bulwark"}}},
      }},
      {label = "Relics", note = "Fervor is a shared raid debuff; Law is the Budget pick. Tenets applies only against Undead.", rows = {
        {"BiS", "World BOE", {{23203, "Libram of Fervor"}}},
        {"Great", "50 Tarnished Undermine Real", {{272435, "Libram of Law"}}},
        {"Good", "Enchanting", {{279247, "Steadfast Libram"}}},
        {"BIS vs Undead", "Enchanting", {{249397, "Tenets of the Silver Hand"}}},
      }},
    },
    sets = {
      {name = "Pre-Raid BIS", note = "Aim for 440 Defense against boss crits without giving up threat.", picks = {
        {"Head", "Head", {250597, "Enriched Thorium Helm"}},
        {"Neck", "Neck", {275736, "Horn of Ve'han"}},
        {"Shoulders", "Shoulders", {14552, "Stockade Pauldrons"}},
        {"Chest", "Chest", {226992, "Soulforge Chestguards"}},
        {"Waist", "Waist", {14620, "Deathbone Girdle"}},
        {"Legs", "Legs", {226988, "Soulforge Legguards"}},
        {"Feet", "Feet", {14621, "Deathbone Sabatons"}},
        {"Wrists", "Wrists", {226985, "Soulforge Wristguards"}},
        {"Hands", "Hands", {226990, "Soulforge Handguards"}},
        {"Ring 1", "Rings", {272409, "Ring of Awareness"}},
        {"Ring 2", "Rings", {10795, "Drakeclaw Band of the Defender", suffix = " of the Defender"}},
        {"Trinket 1", "Trinkets", {14557, "The Lion Horn of Stormwind"}},
        {"Trinket 2", "Trinkets", {272440, "Defender's Grip Stabilizer"}},
        {"Back", "Back", {18495, "Redoubt Cloak"}},
        {"Main Hand", "1H Weapons", {22383, "Sageblade"}},
        {"Off Hand", "Offhands", {19321, "The Immovable Object"}},
        {"Relics", "Relics", {23203, "Libram of Fervor"}},
      }},
      {name = "Budget Pre-Raid", note = "Aim for 440 Defense at low cost. The published set includes the Arathi Basin trinket.", picks = {
        {"Head", "Head", {276071, "The Black Helm"}},
        {"Neck", "Neck", {275736, "Horn of Ve'han"}},
        {"Shoulders", "Shoulders", {14552, "Stockade Pauldrons"}},
        {"Chest", "Chest", {14624, "Deathbone Chestplate"}},
        {"Waist", "Waist", {14620, "Deathbone Girdle"}},
        {"Legs", "Legs", {14623, "Deathbone Legguards"}},
        {"Feet", "Feet", {14621, "Deathbone Sabatons"}},
        {"Wrists", "Wrists", {250583, "Warder's Wristguards"}},
        {"Hands", "Hands", {14622, "Deathbone Gauntlets"}},
        {"Ring 1", "Rings", {272409, "Ring of Awareness"}},
        {"Ring 2", "Rings", {10795, "Drakeclaw Band of the Defender", suffix = " of the Defender"}},
        {"Trinket 1", "Trinkets", {20071, "Talisman of Arathor", faction = "Alliance"}},
        {"Trinket 2", "Trinkets", {272440, "Defender's Grip Stabilizer"}},
        {"Back", "Back", {18495, "Redoubt Cloak"}},
        {"Main Hand", "1H Weapons", {22332, "Blade of Necromancy"}},
        {"Off Hand", "Offhands", {12602, "Draconian Deflector"}},
        {"Relics", "Relics", {272435, "Libram of Law"}},
      }},
    },
  },
}
