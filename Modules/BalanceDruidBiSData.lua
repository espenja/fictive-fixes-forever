local _, addonTable = ...

-- Pre-raid gear tables only; source names and tier labels follow this guide revision.
addonTable.BalanceDruidBiSData = {
  guide = "https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear",
  author = "DrWonder",
  updated = "2026-12-03",
  patch = "1.60.1",
  reals = {[272411] = 75, [272430] = 50, [272438] = 125, [272406] = 75},
  slots = {
    {
      label = "Head",
      note = "Use Feralheart Cowl for the Tier 0.5 six-piece bonus. Spellweaver's Turban leads without the set.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226773, "Feralheart Cowl"}}},
        {"Great", "General Drakkisath in Blackrock Spire", {{22267, "Spellweaver's Turban"}}},
        {"Good", "BoE world drop", {{10250, "Master's Hat of Magic"}}},
        {"Option", "The Unforgiven in Stratholme", {{13404, "Mask of the Unforgiven"}}},
      },
    },
    {
      label = "Shoulders",
      note = "Feralheart Spaulders are also strong on their own. Wear Ironfeather Shoulders only with the Ironfeather Breastplate.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226778, "Feralheart Spaulders"}}},
        {"Great", "Tailoring: Mantle of the Timbermaw", {{19050, "Mantle of the Timbermaw"}}},
        {"Good", "Tailoring: Argent Shoulders", {{19059, "Argent Shoulders"}}},
        {"Option", "Leatherworking: Ironfeather Shoulders", {{15067, "Ironfeather Shoulders"}}, companion = {15066, "Ironfeather Breastplate"}},
      },
    },
    {
      label = "Back",
      note = "Arcanoweave Cloak is the guide's first Undermine Reals purchase. Its alternatives are close to one another.",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale", {{272411, "Arcanoweave Cloak"}}},
        {"Great", "Archivist Galford in Stratholme", {{13386, "Archivist Cape of Magic"}}},
        {"Good", "BoE world drop", {{10249, "Master's Cloak of Magic"}}},
        {"Option", "Leatherworking: Hide of the Wild", {{18510, "Hide of the Wild"}}},
      },
    },
    {
      label = "Chest",
      note = "Use Feralheart Vest for the Tier 0.5 six-piece bonus. Without the set, target Robes of Dark Summons or pair the Ironfeather pieces.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226776, "Feralheart Vest"}}},
        {"Great", "Impaan the Imprisoner in Blackmaw Hold", {{280057, "Robes of Dark Summons"}}},
        {"Good", "Leatherworking: Ironfeather Breastplate", {{15066, "Ironfeather Breastplate"}}, companion = {15067, "Ironfeather Shoulders"}},
        {"Option", "Immol'thar in Dire Maul", {{18385, "Robe of Everlasting Night"}}},
      },
    },
    {
      label = "Wrists",
      note = "Use Feralheart Wraps for the six-piece bonus. Outside the set, the guide treats the Great and Good rolls as equal.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226775, "Feralheart Wraps"}}},
        {"Great", "BoE world drop", {{10248, "Master's Bracers of Magic"}}},
        {"Good", "The Unforgiven in Stratholme", {{13409, "Tearfall Bracers of Magic"}}},
        {"Option", "Atal'alarion in The Temple of Atal'Hakkar", {{10800, "Darkwater Bracers of Magic"}}},
      },
    },
    {
      label = "Hands",
      note = "Use Feralheart Hands for the six-piece bonus. The other three are close, with Slaghide Gauntlets leading outside the set.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226777, "Feralheart Hands"}}},
        {"Great", "Urok Doomhowl in Blackrock Spire", {{13258, "Slaghide Gauntlets of Magic"}}},
        {"Good", "Quartermaster Zigris in Blackrock Spire", {{13253, "Hands of Power"}}},
        {"Option", "BoE world drop", {{10251, "Master's Gloves of Magic"}}},
      },
    },
    {
      label = "Waist",
      note = "Belt of the Archmage is crafted. Ban'thok Sash is the best drop; Feralheart Sash is not required for the recommended six-piece set.",
      rows = {
        {"BiS", "Tailoring: Belt of the Archmage", {{18405, "Belt of the Archmage"}}},
        {"Great", "Ok'thor the Breaker in Blackrock Depths", {{11662, "Ban'thok Sash"}}},
        {"Good", "Deliana (Alliance) or Mokvar (Horde)", {{226772, "Feralheart Sash"}}},
        {"Option", "BoE world drop", {{10255, "Master's Belt of Magic"}}},
      },
    },
    {
      label = "Legs",
      note = "Prioritize crafting Ironfeather Leggings. They do not count toward the Ironfeather Armor set bonus.",
      rows = {
        {"BiS", "Leatherworking: Ironfeather Leggings", {{252486, "Ironfeather Leggings"}}},
        {"Great", "BoE world drop", {{10252, "Master's Leggings of Magic"}}},
        {"Good", "Highlord Omokk in Blackrock Spire", {{13170, "Skyshroud Leggings"}}},
        {"Option", "BoE world drop", {{10217, "Elegant Leggings of Magic"}}},
      },
    },
    {
      label = "Feet",
      note = "Feralheart Galoshes are part of the six-piece set. The top-tier of Magic roll is comparable outside it.",
      rows = {
        {"BiS", "Deliana (Alliance) or Mokvar (Horde)", {{226774, "Feralheart Galoshes"}}},
        {"Great", "BoE world drop", {{15435, "Supreme Shoes of Magic"}}},
        {"Good", "Hydrospawn in Dire Maul", {{18322, "Waterspout Boots"}}},
        {"Option", "Golem Lord Argelmach in Blackrock Depths", {{11822, "Omnicast Boots"}}},
      },
    },
    {
      label = "Neck",
      note = "The two alternatives are close to Orb of the Darkmoon; use either while collecting tickets.",
      rows = {
        {"BiS", "1200 Tickets - Orb of the Darkmoon", {{19426, "Orb of the Darkmoon"}}},
        {"Great", "Cannon Master Willey in Stratholme", {{22403, "Nacreous Shell Necklace"}}},
        {"Good", "Balzaphon in Stratholme", {{23125, "Chains of the Lich"}}},
      },
    },
    {
      label = "Rings",
      note = "BiS is your faction's quest ring plus Rune Band of Wizardry. Channeler's Ring is close enough to replace either.",
      rows = {
        {"BiS", "The Princess's Surprise (Alliance) or The Princess Saved? (Horde), and Lord Valthalak in Blackrock Spire", {{12543, "Songstone of Ironforge", faction = "Alliance", source = "The Princess's Surprise"}, {12545, "Eye of Orgrimmar", faction = "Horde", source = "The Princess Saved?"}, {22339, "Rune Band of Wizardry", source = "Lord Valthalak in Blackrock Spire"}}},
        {"Great", "Pix Xizzix in Stranglethorn Vale", {{272406, "Channeler's Ring"}}},
        {"Good", "Gaelden Hammersmith (Alliance) or Grunnda Wolfheart (Horde) in Alterac Valley", {{19325, "Don Julio's Band"}}},
        {"Option", "Darkmaster Gandling in Scholomance", {{22433, "Don Mauricio's Band of Domination"}}},
      },
    },
    {
      label = "Trinkets",
      note = "BiS is Weakness Analyzer plus Eye of the Beast. Briarwood Reed is the closest replacement for either.",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale and General Drakkisath's Demise", {{272438, "Weakness Analyzer", source = "Pix Xizzix in Stranglethorn Vale"}, {13968, "Eye of the Beast", source = "General Drakkisath's Demise"}}},
        {"Great", "Jed Runewatcher in Blackrock Spire", {{12930, "Briarwood Reed"}}},
        {"Good", "Mother Smolderweb in Blackrock Spire", {{13213, "Smolderweb's Eye"}}},
        {"Option", "Enchanting", {{249469, "Frozen Heart of the Mountain"}}},
      },
    },
    {
      label = "1H Weapons",
      note = "Ranks are for single-target damage. The guide suggests a Revelation one-hander plus off-hand for Hurricane packs, but notes that those procs still need confirmation.",
      rows = {
        {"BiS", "The League of Arathor or The Defilers Exalted", {{20070, "Sageclaw", faction = "Alliance", source = "The League of Arathor Exalted"}, {20214, "Mindfang", faction = "Horde", source = "The Defilers Exalted"}}},
        {"Great", "World drop", {{2243, "Hand of Edward the Odd"}}},
        {"Good", "Darkmaster Gandling in Scholomance", {{13964, "Witchblade"}}},
        {"Good", "Goraluk Anvilcrack in Blackrock Spire", {{18048, "Mastersmith's Hammer"}}},
        {"Good", "Azshara", {{287034, "Grove Subjugator's Blade"}}},
        {"Option", "Theramore Expeditionary Force Revered", {{271928, "Clever Expeditionary's Spellblade"}}},
        {"Option", "Alzzin the Wildshaper in Dire Maul", {{18321, "Energetic Rod"}}},
        {"Option", "Princess Theradras in Maraudon", {{17780, "Blade of Eternal Darkness"}}},
      },
    },
    {
      label = "2H Weapons",
      note = "The guide favors a two-handed staff with a spell power enchant for bosses. The non-reputation staves marked Good are close to each other.",
      rows = {
        {"BiS", "The League of Arathor or The Defilers Exalted", {{20069, "Ironbark Staff", faction = "Alliance", source = "The League of Arathor Exalted"}, {20220, "Ironbark Staff", faction = "Horde", source = "The Defilers Exalted"}}},
        {"Good", "Darkmaster Gandling in Scholomance", {{13937, "Headmaster's Charge"}}},
        {"Good", "Nanaya in The Shaper's Terrace", {{280023, "Nanaya's Control Spire"}}},
        {"Good", "Cho'Rush the Observer in Dire Maul (Tribute run)", {{18534, "Rod of the Ogre Magi"}}},
        {"Good", "Lord Valthalak in Blackrock Spire", {{22335, "Lord Valthalak's Staff of Command"}}},
        {"Good", "Mopes in Blackmaw Hold", {{280082, "Staff of Sorrow"}}},
        {"Good", "Tendris Warpwood in Dire Maul", {{18353, "Stoneflower Staff"}}},
        {"Option", "Malor the Zealous in Stratholme", {{276397, "Hand of the Zealous"}}},
        {"Option", "World drop", {{873, "Staff of Jordan"}}},
        {"Option", "Gaelden Hammersmith in Alterac Valley", {{19102, "Crackling Staff"}}},
        {"Option", "Grunnda Wolfheart in Alterac Valley", {{19101, "Whiteout Staff"}}},
      },
    },
    {
      label = "Offhands",
      note = "Pair the off-hand with a one-handed weapon. Therazane's Touch leads, with the other three close to each other.",
      rows = {
        {"BiS", "Gaelden Hammersmith (Alliance) or Grunnda Wolfheart (Horde) in Alterac Valley", {{19315, "Therazane's Touch"}}},
        {"Great", "Pusillin in Dire Maul", {{18316, "Obsidian Bauble"}}},
        {"Good", "It's Dangerous to Go Alone", {{11904, "Spirit of Aquementas"}}},
        {"Option", "General Drakkisath in Blackrock Spire", {{22253, "Tome of the Lost"}}},
      },
    },
    {
      label = "Idols",
      note = "Swarming Idol is the guide's second Undermine Reals purchase and leads by a wide margin.",
      rows = {
        {"BiS", "Pix Xizzix in Stranglethorn Vale", {{272430, "Swarming Idol"}}},
        {"Great", "Dire Maul", {{23197, "Idol of the Moon"}}},
        {"Good", "Enchanting", {{249441, "Talons of Wrath"}}},
      },
    },
  },
}
