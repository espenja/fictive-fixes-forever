# Importing a WoW Forever BiS guide

Use this procedure to import one or more **WoW Forever BiS gear** guides for
one class and spec. Import pre-raid by default. When a request includes raids,
keep the published raid and pre-raid lists in separate views. See Balance and
Restoration below for examples. Exclude unrelated raid phases, lower-level
lists, enchants, and gear from other WoW clients.

For an omp-assisted import, start omp in `FictiveFixesForever` (or launch it
from `AddOns` with `omp --cwd FictiveFixesForever`), then invoke
`/skill:import-bis-spec <Wowhead URL> <WoWTBC.gg URL>`. Either URL can be
omitted if you only have one guide. The [skill](.omp/skills/import-bis-spec/SKILL.md)
uses this playbook for extraction, acquisition research, and source audits.

Balance Druid is a worked example, not a required format or sequence. Start by
mapping each supplied guide's actual pre-raid sections, slot groupings, ranks,
and alternatives. Inspect the visible page and its raw HTML or published data
as needed. Choose extraction and audit methods after that inspection. Missing
Balance headings, fields, or modes are not errors by themselves; verify what
the new guide publishes and do not invent what it doesn't.

## Balance Druid: sources and provenance

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Balance Druid BiS](https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear) | DrWonder, updated 2026-12-28, patch 1.60.1 | 105 ranked picks across 16 gear slots, 34 picks in Active BiS and Pre-Raid BiS, nine situational picks, and four Undermine Reals prices. Counts include faction variants. |
| [WoWTBC.gg: Balance Druid](https://wowtbc.gg/warcraftforever/bis-list/balance-druid/) and its [published page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/balance-druid/page-data.json) | Pre-Raid, Realistic, and T1 | 168 Pre-Raid, 167 Realistic, and 167 T1 placements. T1 includes ten off-hand alternatives for use with a one-handed weapon. |

Wowhead is the primary list in **All guides**. A Wowhead row has its own tier
(`BiS`, `Great`, `Good`, or `Option`); items sharing a row share its position.
WoWTBC.gg publishes separate Pre-Raid and Realistic lists. Realistic is intended
to omit epics and BoE world drops; it was imported as published, not derived by
filtering Pre-Raid. A WoWTBC.gg number is a position in one list, not a measured
DPS rank. Ring 1/2 and Trinket 1/2 are independent placements; a combined weapon
list retains its original numbers even when displayed in 1H and 2H slots.

Wowhead keeps the full sets and situational picks separate from its ranked slot
tables. WoWTBC.gg lists Soulrip Staff for T1, so it leaves the off-hand slot
empty in the main build and publishes the alternatives under `offHandOptions`.
[Warcraft Maps](https://warcraftmaps.com/raids/hyjal-summit/the-wild-king)
confirms that Valdrus Blackthorne and The Wild King are the same encounter.
[WoWSims](https://github.com/wowsims/forever/pull/1795) also lists Umbrinoth for
Destructive Bindings. The [Wowhead item record](https://www.wowhead.com/forever/item=278254)
lists Vaelorian for Footwraps of the Fallen Watch, as does the class guide.

### 1. Capture the original data

**Wowhead.** Identify the relevant pre-raid section and its scope. Save raw
HTML when the rendered text omits data or item links. For Balance, the initial
reader view did not expose all the gear tables. The raw HTML identified them by
slot heading and `Rank | Item | Source` columns, and identified the vendor
table by `Item | Slot | Reals`. Balance included pre-raid dungeons (including
UBRS), quests, crafting, vendors, world drops, and PvE/PvP reputation, but not
Rank 14 rewards. Check actual columns and scope anew for each guide.

- Capture the canonical guide URL, author, published update date, and patch
  when supplied, so later refreshes can be compared to the same revision.
- Read each item ID from its `/forever/item=<id>` link, not from its title or
  from a similarly named item on another client. Keep the published name
  with the ID. The ID drives item lookup, icons, tooltips, and the item URL;
  the bundled name is readable when the client has not cached the item yet.
- Record each slot's rows in published order, including rank, original source
  text, and every actual recommendation in the row. Preserve faction labels
  and per-item source text on rows that present multiple variants. Record a
  companion item separately; it is not automatically another pick. For
  example, the Ironfeather Shoulders recommendation references Ironfeather
  Breastplate as a set partner.
- Preserve specified random enchants as explicit suffixes. Master's Hat of
  Magic is item ID `10250` plus the ` of Magic` roll, not a unique item ID for
  that roll. The base ID supports links and icons; the suffix prevents marking
  or guarding the wrong roll in a bag or quest. Record set bonuses and other
  conditional advice as slot notes, not new ranks. Record Reals prices by item
  ID rather than embedding them in copied guide rows.

**WoWTBC.gg.** Inspect the visible tabs, toggles, and alternatives. For Balance,
the Gatsby payload at `/page-data/<page-path>/page-data.json` exposed the spec
in `result.pageContext.spec` and the class and spec in `bisList`. Its two gear
lists were `bisList["pre-raid"].gear` and `bisList["pre-raid-realistic"].gear`,
with expanded picks marked `alternative` and metadata in `gearData` by item
ID. Check the actual keys and flags against the visible list before relying
on them. Keep source name/type, distinct requirements (for Balance,
`other_stats.requirement`), handedness, and verified faction restrictions.
Do not renumber after splitting placements or reorder by guessed power.

### 2. Research how to get each item

Keep acquisition research separate from the guide snapshot. The original source
might only name a quest or NPC; a useful card says what kind of source it is and
where to go. A detailed route should give the next actionable step and any
non-obvious failure conditions. Start with the Forever item record's quest,
NPC, drop, or vendor links, then follow the relevant chain or check a second
Forever-specific source. Do not substitute Classic-era mechanics without
checking that they apply. If the exact source cannot be confirmed, retain the
guide's claim as such and flag the uncertainty rather than inventing a route.

| Source type | Questions to answer |
| --- | --- |
| Quest | Who starts it, where, which faction, what is the prerequisite, where is the turn-in, and which reward must be chosen? |
| Drop | Which dungeon, wing, boss or mob? Is it rare, summoned, or restricted to an event? |
| Vendor / reputation | Which NPC and location, what faction or standing, and what price or currency? |
| Crafting / world drop | Which recipe or profession, must you craft it yourself, and is the Auction House an option? |

Examples from Balance:

- **BRD rings:** [The Princess's Surprise](https://www.wowhead.com/forever/quest=4363/the-princesss-surprise)
  and [The Princess Saved?](https://www.wowhead.com/forever/quest=4004/the-princess-saved)
  are end-of-chain reward quests. The route follows each faction's earlier
  steps (including [Kharan's Tale](https://www.wowhead.com/forever/quest=4342/kharans-tale)
  or [Commander Gor'shak](https://www.wowhead.com/forever/quest=3981/commander-gorshak))
  and calls out keeping Princess Moira alive rather than just repeating the
  quest name from the guide.
- **Feralheart Cowl:** [Saving the Best for Last](https://www.wowhead.com/forever/quest=84195/saving-the-best-for-last)
  is the final Tier 0.5 hand-in. Cross-checking
  [An Earnest Proposition](https://www.wowhead.com/forever/quest=84147/an-earnest-proposition)
  and the [Forever Tier 0.5 chain](https://warcraftmaps.com/guides/tier-0-5)
  separated the starting bracers from the cowl and vest needed at the final
  step. The bracers belong in a clearly labeled prerequisite, not the Cowl's
  turn-in list.
- **Idol of the Moon:** the [Forever item record](https://www.wowhead.com/forever/item=23197/idol-of-the-moon)
  supported a Dire Maul mob drop; the route names example mobs rather than
  assigning the drop to an unverified boss. The Stratholme Balzaphon note flags
  uncertain event availability instead of promising a farmable drop.
- **Reals vendor:** the guide's vendor table supplied the four separate prices;
  the route identifies Pix Xizzix in Booty Bay. Keeping the fields separate
  lets the UI show seller, location, and cost both on the card and in the route.

### 3. Add a guide pack

Keep guide data under `Modules/BiS/Guides/<Class>/`, with one file per spec
and source. Use [BalanceWowhead.lua](Modules/BiS/Guides/Druid/BalanceWowhead.lua)
and [BalanceWoWTBC.lua](Modules/BiS/Guides/Druid/BalanceWoWTBC.lua) as examples.
Register a stable `class-spec` key in `addonTable.BiSGuides`, such as `paladin-retribution`.
Set `class` to the `UnitClass` token (`PALADIN`), `className` to the displayed
class, and `spec` to the displayed spec. Use `rangedSlot = "Idols"` or
`"Relics"` when that spec's WoWTBC.gg `ranged` placement is not a ranged weapon;
the default label is `Ranged`. Use `weaponSlot = "Weapons"` when both sources
rank one- and two-handed weapons together and the pack preserves that grouping.
Add the data file(s) in [BiS.xml](Modules/BiS/BiS.xml) after `BiSGuides.lua`
and before `Catalog.lua`, which indexes the registered packs.
Load the file that creates the pack before a second file that adds to it.

- **`wowhead`:** `guide`, optional `author`, `updated`, `patch`, and ordered
  `slots`. Each slot has a `label`, optional `note`, and `rows`; each row is
  `{rank, originalSource, items, companion = {id, name}}` (omit `companion`
  if absent). Each item is `{id, name, faction = ..., source = ..., suffix = ...}`
  with optional named fields. Use the supported slot labels in `INVENTORY_SLOTS`
  in [`ItemList.lua`](Modules/BiS/ItemList.lua), not raw page headings. Optional `reals[id]`
  is a number. Optional `acquisition[id]` is `{title, instructions, detail}`
  using named fields: short type/location, plain card summary, and full route.
  Use `addonTable.BiSHighlight("quest" | "item" | "key", text)` for gold
  quests, green referenced items, and blue names/costs/requirements in the
  route. Without an enriched route, the original source is shown.
  `suffix` is one exact suffix or an ordered list of accepted suffixes; `bonus`
  is the variant used by the published Wowhead link, if any. An embedded set
  can specify a single exact roll for a pick even when the ranked row allows
  multiple rolls. Use an optional `sets` list for distinct published gear sets.
  A one-slot situational list uses the same structure with `contextLabel` and
  uses each pick's position field for its context instead of an equipment slot.
- **`wowtbc`:** `guide`, `items[id] = {name, source, sourceType, ...}` with
  optional named `twoHanded`, `requirement`, `faction`, and `suffix`; and
  `lists[1]` for Pre-Raid, `lists[2]` for Realistic, and `lists[3]` for T1. Each list contains ordered
  arrays `{publishedPlacement, firstID, alternativeID, ...}`. Omit a list if
  it isn't published. Check whether the first entry is the primary pick. Use
  `alternativesOnly = true` for conditional off-hands with no primary pick.
  Use placements mapped by [`Catalog.lua`](Modules/BiS/Catalog.lua).
- Keep current raid rankings in `phase1` with `raidTier = "T1"` when the
  pre-raid rankings stay in `wowhead`. If the raid guide publishes a second
  ranking for another build, put it in `phase1.alternate` and give both
  editions a `variant` name. A raid guide with builds but no rankings uses
  `slots = {}`. In a mixed guide, mark pre-raid sets with `preRaid = true`
  so set membership alone does not turn a PRE badge into T1.
- Match by slot and item ID when comparing sources. Check overlaps for differing
  factions, rolls, or conflicting sources before merging. The UI lists an
  overlapping pick once per slot and keeps each guide's own badge and order.
  A pick can appear in separate main- and off-hand slots; its bag warning uses
  the first listed placement. Protect all listed alternatives as well as BiS.
  Do not add a new module, command, or bag/quest hook for the new spec.

### Feral DPS: ranked slots and gear sets

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Feral DPS BiS](https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-dps) | Lexolas, updated 2026-12-18, patch 1.60.1 | 85 pre-raid picks across 14 ranked slots, including faction pairs and 11 linked `of the Tiger` examples. Three current builds: 32 raid placements and 16 pre-raid placements. |
| [WoWTBC.gg: Feral DPS BiS](https://wowtbc.gg/warcraftforever/bis-list/feral-dps-druid/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/feral-dps-druid/page-data.json) | Captured 2027-01-01; no published revision | 155 Pre-Raid, 156 Realistic and 156 T1 placements across 251 distinct items. |

Wowhead lists two Phase 1 builds (`True BiS` and `Alternative BiS`) and
`Recommended Pre-BiS`. Import each Gear table, not its Enchants table. The
rankings still match the December 4 pre-raid rows. Don't assign raid ranks
from the sets. Keep the earlier pre-raid `T0.5 BiS`, `True BiS`, and `Hybrid BiS`
for tracking, but exclude those 48 historical placements from the current
HTML audit. The older `True BiS` uses the same `of the Tiger` roll on Supreme
Shoes as the slot table. The other Tiger rows use a
generic link label: keep the label in `publishedName`, the linked base item as
the display name plus `suffix`, and the URL's `bonus` for the item link.

Optional `wowhead.sets` contains ordered `{name, note, picks}` records. A pick
is `{publishedPosition, slotLabel, item, originalSource}`: separate Ring 1/2 and
Trinket 1/2 positions, grouped under one slot label in the addon. A set pick
shares the ranked card, when present, without replacing its source or rank.
`wowhead.acquisition[id]` can also enrich a WoWTBC.gg-only pick in the same pack.

Feral route evidence, kept separate from published recommendations:

- **Phase 1:** [Method's raid tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair)
  cover the six direct drops. [Method's Tier 1 guide](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests)
  maps the five Grovekeeper pieces to Warden tokens and Loren Ravenlock's
  quests. The [Restoration guide](https://www.wowhead.com/forever/guide/classes/druid/restoration/bis-gear)
  identifies Ravus and Sonya Darkhallow as the sources of the shared glove
  and leg tokens. Keep the DPS guide's `Unknown` cells separate from these routes.
- **Both Feral lists:** [Breastplate of Bloodthirst](https://www.wowhead.com/forever/quest=5068/breastplate-of-bloodthirst)
  lists the materials and 50 gold cost. The Onyxia rewards come from
  [For All To See](https://www.wowhead.com/forever/quest=7491/for-all-to-see) or
  [Celebrating Good Times](https://www.wowhead.com/forever/quest=7496/celebrating-good-times).

- **Feralheart upgrades:** the [Forever druid Tier 0.5 chain](https://www.foreverwiki.net/tier-0-5/druid/)
  and [Feline helm/chest bundle](https://www.foreverwiki.net/w/Feline_Helm_and_Chestpiece_Set/)
  distinguish the DPS and tank rewards. Wildheart Bracers are the opener;
  Wildheart Cowl and Vest are the final hand-in. Wildheart Boots, Kilt and
  Spaulders are the earlier hand-in for Walkers/Epaulets and their tank variants.
- **New dungeons and quests:** the [Blackmaw Hold encounters](https://www.warcrafttavern.com/forever/guides/blackmaw-hold/)
  distinguish Behemoth Bones and Flamebreak Talisman from quest rewards.
  The [Blackmaw quest guide](https://www.warcrafttavern.com/forever/guides/blackmaw-hold-quests/),
  [Shaper's Terrace quest walkthrough](https://playermanual.com/games/world-of-warcraft/forever/dungeons-raids/shapers-terrace-quests/),
  and Forever quest records for [Your Final Reward](https://www.wowhead.com/forever/quest=89053),
  [Alliance Deadliest Catch](https://www.wowhead.com/forever/quest=89015), and
  [Horde Deadliest Catch](https://www.wowhead.com/forever/quest=91611) verify the
  reward steps. The exact Horde fishing-chain gate is still uncertain.
- **Crafts:** [Timbermaw Tunic](https://www.wowhead.com/forever/item=252893),
  [Dawn Armor](https://www.wowhead.com/forever/item=252892), and
  [Timbermaw Brawlers](https://www.wowhead.com/forever/item=19327) can be
  commissioned; only the Brawlers pattern requires Timbermaw reputation.
  The [Idol of the Dream formula](https://www.wowhead.com/forever/item=249529)
  and [Legionite Glaive plans](https://www.wowhead.com/forever/item=251471) are
  paid in Merchant's Favor; the finished gear is BoP. The [Outlaw's Collar
  pattern](https://www.wowhead.com/forever/item=279302) has no verified source
  and [one reagent comes from raid gear](https://foreverdb.net/article/level-60-epic-profession-crafts-client-files).
  The addon keeps Wowhead's ranking but calls out the availability risk.
- **Vendors and factions:** compare [Pix Xizzix's stock](https://www.wowhead.com/forever/npc=227853/pix-xizzix)
  with the five published prices. [Blizzard's faction rules](https://worldofwarcraft.blizzard.com/en-us/news/24307308/battle-for-the-darkspear-islands-in-world-of-warcraft-forever)
  and [quartermaster stock](https://conquestcapped.com/guides/wow-forever/wow-forever-darkspear-islands-reputation/)
  distinguish the Alliance Theramore IDs from the matched Horde Darkspear gear;
  the latter are route suggestions, not extra ranked picks. The [Warsong stock](https://conquestcapped.com/guides/wow-forever/warsong-gulch-reputation/)
  lists the same Forest Stalker's Bracers for both factions.
- **Source disagreements:** prefer the [Moira drop record](https://www.wowhead.com/forever/item=12553/swiftwalker-boots)
  over the set table's generic Blackrock Depths source, and the [Alcaz Prison
  trash record](https://forever-hub.com/en/database/items/287020) for the chest.
  The Magma Forged Band's two source claims are shown
  as a disagreement, not two confirmed routes.

Audit this pack with `--feral-guide <wowhead-html>` and
`--feral-wowtbc <page-data-json>` using the same BiS Fengari test below.

### Restoration: pre-raid and Phase 1

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Restoration BiS](https://www.wowhead.com/forever/guide/classes/druid/restoration/bis-gear) | Frankensteak, patch 1.60.1 | December 1: 94 pre-raid ranked picks across 16 slots. December 30: 155 Phase 1 ranked picks across the same slots, 16 Phase 1 set placements, and 34 pre-raid set placements. Six Tier 1 token references and six Reals prices. |
| [WoWTBC.gg: Restoration BiS](https://wowtbc.gg/warcraftforever/bis-list/restoration-druid/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/restoration-druid/page-data.json) | Captured 2027-01-01; no published revision | 163 Pre-Raid, 164 Realistic and 164 T1 placements across 236 distinct items. Taldramir is already a weapon alternative, not a second placement. |

The December 30 page publishes three Gear tables alongside separate Enchants
tables. Import only Gear. The Phase 1 BiS set uses the two-handed Taldramir in
Main Hand and has no Off Hand. Both pre-raid sets still have 17 placements.
Keep the December 1 pre-raid rankings separate. The newer slot tables mix raid,
PvP, and dungeon gear. They rank Sayaadstep Sandals as `xxx`.
Keep `BiS - HP` and `BiS- MP5` as published. The Alliance/Horde cloaks are two
item links with different vendors; the link in parentheses beside a Grovekeeper
piece is its token, not another gear pick. Archivist Cape's `of Healing` is
outside the item link and has no bonus ID, so use the base ID and exact suffix.

Restoration route evidence and caveats:

- **Gordok's Handwraps:** [Unfinished Gordok Business](https://www.wowhead.com/forever/quest=7703/unfinished-gordok-business)
  sends you back to Captain Kromcrush with the Gauntlet of Gordok Might.

- **Tier 0.5:** the [Forever druid upgrade chain](https://www.foreverwiki.net/tier-0-5/druid/)
  identifies the four Restoration hand-ins and Mender's bundles. WoWTBC.gg also
  recommends some Balance variants; retain those distinct IDs and reward choices.
- **Vendor costs:** [Pix Xizzix's stock and currency guide](https://www.method.gg/wow-forever/tarnished-undermine-reals-in-wow-forever-how-to-farm-them-and-all-items)
  independently confirms all six prices. The [Warsong stock](https://conquestcapped.com/guides/wow-forever/warsong-gulch-reputation/#warsong-gulch-reputation-rewards-by-rank)
  distinguishes Honored faction cloaks from the shared Exalted bracers.
- **Crafts:** [Living Crown Pattern](https://www.wowhead.com/forever/item=252891/pattern-living-crown)
  and [Hide of the Wild Pattern](https://www.wowhead.com/forever/item=18518/pattern-hide-of-the-wild)
  are separate from the BoE finished gear. Verify the [Sewing Machine requirement](https://www.wow-professions.com/forever/sewing-machine),
  and [which vendor sells the Enchanting formulas](https://www.wow-professions.com/forever/npc/alynsia).
  [Dormant Heart's formula](https://www.wowhead.com/forever/item=249521/formula-dormant-heart-of-the-mountain)
  is from Lower Blackrock Spire, but the craft uses the Black Forge in Blackrock Depths.
- **Quest versus boss loot:** [Kirtonos the Herald](https://www.wowhead.com/forever/quest=5384)
  rewards Penelope's Rose at turn-in, while Heart of the Fiend is his loot.
  [Work Well Done](https://www.wowhead.com/forever/quest=93848/work-well-done)
  rewards Ring of Nature's Cycles. The [Mor Grayhoof quest](https://warcraftmaps.com/quest/8989/the-right-piece-of-lord-valthalaks-amulet)
  locates the summon for Idol of Rejuvenation.
  [Revenge Exacted](https://warcraftmaps.com/quest/91531/revenge-exacted#quest-chain)
  is the Forever-specific turn-in for Pyrestone Orb, not the Classic Betrayed finale.
- **Conflicting or incomplete sources:** the [Band of Mending item record](https://www.wowhead.com/forever/item=22334/band-of-mending)
  points to the Dathrohan/Balnazzar encounter rather than the listed Tier 0.5
  spirits. Keep the published ranks and mark the disagreement in the route.
  The December 1 snapshot marked Blue Dragon unavailable, but [Blizzard announced
  that deck turn-ins would unlock with Phase 1](https://us.forums.blizzard.com/en/wow/t/darkmoon-decks-still-cant-be-used/2443604/16).
  Earthen Sigil still has no verified route; the Archivist Cape healing roll is a
  published recommendation rather than independently confirmed loot.
- **Grovekeeper and raid drops:** [Method's Tier 1 guide](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests)
  confirms the Loren Ravenlock redemption quests. The [Warden helm quest](https://nether.wowhead.com/tooltip/quest/98970?dataEnv=16&locale=0)
  confirms the two Upper Blackrock Spire eyes. The ranked tables now list all
  six token drops, including Ravus for gloves and Sonya Darkhallow for legs.
  [Method's Umbrinoth loot table](https://www.method.gg/wow-forever/raids/the-barrow-deeps/umbrinoth)
  lists Drape of the Black March. Keep Wowhead's unknown source in the ranked row.
- **Taldramir:** [Wowhead's walkthrough](https://www.wowhead.com/forever/guide/raids/taldramir-the-whispering-wood-legendary-walkthrough)
  and the [three staff stages](https://wowforever.be/guides/raids/taldramir/)
  identify the Twisted Bough from Nythus as the starting drop. The exact upgrade
  hand-ins for the Bough and Taldramir remain unconfirmed.
- **Other Phase 1 routes:** [The Watchers reputation guide](https://www.zockify.com/forever/reputation/the-watchers/)
  maps the four Resolve signet upgrades. The Forever spells for [Idol of Swiftness](https://www.wowhead.com/forever/spell=1306524),
  [Elderwild Waistcord](https://www.wowhead.com/forever/spell=1306526), and [Elderwild Pants](https://www.wowhead.com/forever/spell=1306528)
  verify the reagents and profession stations. Method reports the Waistcord
  pattern from Well of Sorrow. The [Pants pattern](https://www.wowhead.com/forever/item=279303/pattern-elderwild-pants)
  drops from [Doomed Naturalist](https://www.wowhead.com/forever/npc=260455/doomed-naturalist).
  The [Ironfeather Breastplate pattern](https://www.wowhead.com/forever/item=15760/pattern-ironfeather-breastplate)
  requires Tribal Leatherworking. The Idol formula source and exact Rank 14
  item costs are unconfirmed. [Leggings of Arcana](https://www.wowhead.com/forever/quest=5067)
  are a Winterspring quest reward, not a crafted pattern.

Audit with `--resto-guide <december-30-wowhead-html>` and
`--resto-wowtbc <page-data-json>`. The December 30 page no longer exposes the
original December 1 pre-raid slot rankings.

### Feral Tank: qualified ranks, embedded builds, and encounter trinkets

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Feral Tank BiS](https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-tank) | L0uki, patch 1.60.1 | December 4, 2026: 57 pre-raid picks in 14 slots and 9 situational trinkets. December 31: 90 Phase 1 picks in 14 slots, 6 token references, 13 situational trinket placements and three 16-piece builds, including the unchanged pre-raid gear. |
| [WoWTBC.gg: Feral Tank BiS](https://wowtbc.gg/warcraftforever/bis-list/feral-tank-druid/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/feral-tank-druid/page-data.json) | Captured 2027-01-01; no published revision | 154 Pre-Raid, 155 Realistic and 153 T1 placements across 260 distinct items. |

[You Are Rakh'likh, Demon](https://www.wowhead.com/forever/quest=3628/you-are-rakhlikh-demon)
and [Darkmoon Warlords Deck](https://www.wowhead.com/forever/quest=7928/darkmoon-warlords-deck)
confirm the trinket hand-ins. The [staff](https://www.wowhead.com/forever/item=19566/advisors-gnarled-staff)
and [signet](https://www.wowhead.com/forever/item=271908/theramore-signet) records name the faction vendors.

Keep the December 4 rankings and Niche table for pre-raid. The new **Pre-Raid BIS**
tab uses the same gear as the former **Overall BiS** build. **Defensive BIS 5pc**
and **Hybrid Offensive BIS 5pc** are experimental raid builds. Read each Gear
pane for exact placements, including four hybrid picks missing from the ranked
tables. Exclude enchants, talents and legacy choices. Keep the weapon and
trinket qualifiers. The Phase 1 Niche table has 12 rows but 13 picks: the
Grasslands and Forest row has separate Alliance and Horde quest rewards.
Raw fallback HTML loses line breaks and some bonus IDs. Use the rendered page.

- **Random rolls:** the [Atal'ai](https://phylactery.io/item/10783) and
  [Slaghide](https://phylactery.io/item/13258) indexes confirm the six exact
  suffix strings. Both ranked item links use bonus 13026 as the Champion
  example. The embedded set specifies only Champion on Slaghide.
- **Drops and tribute:** [Dinosaur Hide Belt's loot table](https://www.wowhead.com/forever/item=287040/dinosaur-hide-belt)
  places it on several Shaper's Terrace mobs. WoWTBC.gg also lists non-boss
  drops in Alcaz Prison for Defias Enforcer's Mask and Mark of Captivity.
  [Gordok Tribute](https://www.wowhead.com/forever/object=179564/gordok-tribute)
  is the Unyielding Maul chest, not Mizzle's loot. [Urok's quest](https://questing.wiki/wow-forever/quests/4867/)
  describes the Slaghide summon, not a glove turn-in reward. The [9-60 Battery Pack](https://nether.wowhead.com/tooltip/item/274048?dataEnv=16&locale=0)
  recharges Manual Crowd Pummeler.
- **Crafts:** use [Forever's Sewing Machine recipes](https://www.wow-professions.com/forever/sewing-machine)
  and the [Warbear Helm](https://www.wowhead.com/forever/item=252894/pattern-warbear-helm)
  and [Timbermaw Tunic](https://www.wowhead.com/forever/item=252893/pattern-timbermaw-tunic)
  pattern records. The Warden items bind on pickup. [Vendor patterns](https://www.wow-professions.com/forever/npc/daniel-stitchsong)
  cost Merchant's Favor; the [gauntlet pattern](https://www.wowhead.com/forever/item=252869/pattern-wardens-leather-gauntlets)
  is a drop, distinct from the Gloves pattern. The [Cloak of Warding recipe](https://www.wowhead.com/forever/spell=22870/cloak-of-warding)
  uses a Spinning Wheel, not a Sewing Machine.
- **Quests and vendors:** follow the [Darrowshire chain](https://warcraftmaps.com/quests/chain/little-pamela)
  through Hidden Treasures and the [Blackmaw chain](https://www.warcrafttavern.com/forever/guides/blackmaw-hold-quests/#ftoc-blackmaw-reclamation)
  through Blackmaw Counter-Offensive before the dungeon. [Did You Lose This?](https://warcraftmaps.com/quest/3321/did-you-lose-this)
  is the smithing trinket reward. [Arathi talismans](https://www.wowhead.com/forever/item=20071/talisman-of-arathor)
  use Friendly reputation; the [Warsong pants](https://conquestcapped.com/guides/wow-forever/warsong-gulch-reputation/)
  use Exalted. [Pix's stock](https://www.method.gg/wow-forever/tarnished-undermine-reals-in-wow-forever-how-to-farm-them-and-all-items)
  confirms eight Reals prices, including 100 for Shifter's Belt. Only three
  prices appear in the Phase 1 ranking. [PvP rank rewards](https://warcraftmaps.com/pvp/rank-rewards)
  distinguish the blue pieces, rank upgrades, and Rank 14 weapon.
- **Phase 1 raid loot:** [Method's raid tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair)
  place Destructive Bindings on Umbrinoth, Band of Fallen Ambition on The Wild
  King, The Uncertain Circle on Del'lynar Songwood and The Hanging Thread on
  Khalith. Method lists Talons of the Iron Raven on Sonya Darkhallow, but
  Wowhead marks that drop unconfirmed. Use the raid tables for the six Warden
  tokens and [Loren Ravenlock's quests](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests)
  for the finished Grovekeeper pieces.
- **Other Phase 1 picks:** [The Watchers](https://www.zockify.com/forever/reputation/the-watchers/)
  offer separate Vigilance and Ferocity signets. Choose at Friendly and upgrade
  through Exalted. [Breastplate of Bloodthirst](https://warcraftmaps.com/quest/5068/breastplate-of-bloodthirst)
  follows Finkle Einhorn's quest. The [Idol of the Ursine Twins recipe](https://warcraftmaps.com/spell/1306525/idol-of-the-ursine-twins)
  and [spell tooltip](https://nether.wowhead.com/tooltip/spell/1306525?dataEnv=16&locale=0)
  identify the craft and materials, but not the formula source. The price of
  Highlander's Leather Shoulders is unconfirmed.
- **Decks and disputed rewards:** [Blizzard announced Phase 1 deck turn-ins](https://us.forums.blizzard.com/en/wow/t/darkmoon-decks-still-cant-be-used/2443604/16).
  [Darkmoon Elementals Deck](https://warcraftmaps.com/quest/7929/darkmoon-elementals-deck)
  rewards Maelstrom, not the Darkmoon ticket amulet. The sources disagree
  on [the Essence Font reward](https://playermanual.com/games/world-of-warcraft/forever/dungeons-raids/chained-essence-of-eranikus-font-itharius/)
  and [The Active Agent reward](https://warcraftmaps.com/quest/5213/the-active-agent);
  verify the in-game reward preview. WoWTBC.gg supplies no acquisition for
  Feral Staff. The current lists no longer include Pirate's Eye Patch.

For `--tank-guide`, open each of the three build tabs in a browser and wait
for its Gear pane to load. In Chromium DevTools, run
`copy(document.querySelector('.gear-planner-markup').closest('.guide-styles').outerHTML)`
and save the clipboard as HTML outside the addon. For `--tank-wowtbc`, use
the page-data JSON linked above. The rendered snapshot includes the Phase 1
rankings, all three Gear panes and the current situational table in one file.

### Retribution Paladin: pre-raid, Unsealed Wrath and Shockadin

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Retribution Paladin BiS](https://www.wowhead.com/forever/guide/classes/paladin/retribution/bis-gear) | Surveillant, updated 2026-12-21, patch 1.60.1 | 151 pre-raid picks and 131 picks each for Phase 1 Unsealed Wrath and Shockadin, across 14 slots. Three pre-raid sets (48 placements), two raid sets (32 placements), and nine distinct Reals prices. |
| [WoWTBC.gg: Retribution Paladin](https://wowtbc.gg/warcraftforever/bis-list/retribution-paladin/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/retribution-paladin/page-data.json) | Captured 2027-01-01; no published revision | 154 placements each in Pre-Raid, Realistic and T1, across 292 distinct IDs. All nine Reals prices agree with Wowhead. |

Wowhead still publishes a Pre-Raid tab in each slot. Use those rankings, not
an older snapshot or a filtered raid list. Append the five `Pre-Raid: Fast
(Shockadin)` weapons after the regular pre-raid weapons. The Shin Blade link
uses the base ID; `of Healing` appears outside it. The two Phase 1 tabs rank
gear separately. Keep `Near BiS - Type` and `Near BiS - Hyjal` distinct. The
Rank 14 weapon pair shares a single source. The two pre-raid pairs of
Hinterlands trinkets have a different quest for each item.

The embedded Gear panes publish ring and trinket positions but no acquisition
cells. Use the ranked routes. Map Wowhead Librams and WoWTBC `ranged` to
Relics. WoWTBC's introduction excludes ranked PvP and epic BoE world drops,
but its alternatives include both. Keep the published order and actual gates.

- **Soulforge:** use the [Paladin upgrade chain](https://www.foreverwiki.net/tier-0-5/paladin/),
  [Alliance bracer record](https://zephras.com/forever/enUS/quest/84150/), and
  [Horde bracer record](https://www.wowhead.com/forever/quest=97411/an-earnest-proposition).
  [Gloves/belt](https://zephras.com/forever/enUS/item/227344/),
  [boots/legs/shoulders](https://zephras.com/forever/enUS/item/227369/), and
  [helm/chest](https://zephras.com/forever/enUS/item/227391/) come from Radiant
  reward boxes on both factions. Some source labels link older Alliance
  quest records or say Alliance only; retain the published text and show the
  actual turn-ins in How to Get It. The addon tracks the recommended gear IDs,
  not the unopened quest reward boxes. The [Lightforge Spaulders record](https://forever.warcraftdb.com/data/item/16729)
  and [Upper Blackrock Spire guide](https://www.stillsixty.com/dungeons/upper-blackrock-spire)
  put The Beast in Upper, not Lower.
- **Quest rewards:** [In Dreams](https://www.wowhead.com/forever/quest=5944/in-dreams),
  [Work Well Done](https://zephras.com/forever/enUS/quest/93848/), and
  [Blackmaw Counter-Offensive](https://www.wowhead.com/forever/quest=86814/blackmaw-counter-offensive)
  are turn-ins, not boss drops. The [Revantusk quest record](https://forever.warcraftdb.com/data/quest/7862)
  grants both trinkets. WoWTBC's Helm of Latent Power is a BoP reward from
  [a Shaman-only quest](https://questing.wiki/wow-forever/quests/7668/), not
  a Paladin farm. The [Shen'dralar quest record](https://everfor.gg/quests/7462/the-treasure-of-the-shendralar/)
  contradicts itself about Backwood Helm; check the reward preview.
- **Crafts:** [Stalwart plans](https://db.icy-veins.com/wow-forever/items/251451)
  are BoP drops; [Stormcarver plans](https://foreverchanges.pro/item/251469/plans-stormcarver)
  are BoP vendor stock at Timbermaw Revered. Both use a
  [Master Forge](https://www.wow-professions.com/forever/master-forge).
  The [Pristine Scorpid pattern](https://forever-hub.com/en/database/items/252940)
  and [Ironfeather pattern](https://db.icy-veins.com/wow-forever/items/252895)
  drop in different dungeons and use a
  [Sewing Machine](https://www.wow-professions.com/forever/sewing-machine).
  Outlaw's Collar has an unverified pattern source and a
  [raid-sourced reagent](https://foreverdb.net/item/274030-malleable-essence-of-nature).
  [Champion's Legplates](https://warcraftmaps.com/recipe/1252347/champions-legplates)
  still lack a confirmed plans source. The [Libram of Infusion formula](https://www.wowhead.com/forever/item=279297)
  and [Depleted Thorium Sabatons recipe](https://theforeverera.com/en/items/279263)
  also need raid materials. The finished items are tradable, but the recipe
  sources remain uncertain. [Frozen Heart of the Mountain](https://www.wowhead.com/forever/item=249469)
  binds on pickup and requires [the Black Forge](https://wowforever.ninja/professions/enchanting/1249107-frozen-heart-of-the-mountain).
  Check the Engineering requirements for the [chicken](https://www.wowhead.com/forever/item=10725)
  and [dragonling](https://www.wowhead.com/forever/item=16022) separately.
- **Drops and vendors:** [Shaper's Terrace](https://foreverdb.net/guide/shapers-terrace)
  distinguishes the Cinder/Vitrix summons from the roaming Titanosaur. The
  [Heliotrope loot table](https://www.wowhead.com/forever/item=18496/heliotrope-cloak)
  names two Dire Maul North guards, not general trash. Ogre Forged Hauberk's
  [Forever item record](https://www.wowhead.com/forever/item=18530/ogre-forged-hauberk)
  names Mizzle, supporting the tribute route over WoWTBC's mastiff claim.
  [Pix Xizzix's stock](https://www.method.gg/wow-forever/tarnished-undermine-reals-in-wow-forever-how-to-farm-them-and-all-items)
  verifies the prices. [Rank reward records](https://warcraftmaps.com/pvp/rank-rewards)
  distinguish the Premier Honor upgrades from Alterac Valley reputation.
  The [Rank 14 weapon table](https://foreverbattlegrounds.com/gearing/ranks)
  gives the cost for both factions. [Scales of the Devourer](https://nether.wowhead.com/tooltip/item/282027?dataEnv=16&locale=0)
  now lists Teremus despite the guide's `Unknown` cell. Balzaphon loot is not
  confirmed on the [Chains of the Lich record](https://www.wowhead.com/forever/item=23125/chains-of-the-lich).
- **New rewards and summons:** [Blizzard unlocked deck turn-ins with Phase 1](https://us.forums.blizzard.com/en/wow/t/darkmoon-decks-still-cant-be-used/2443604/16).
  [Darkmoon Elementals Deck](https://www.wowhead.com/forever/quest=7929) awards Maelstrom.
  Check the [Sunken Temple class restrictions](https://www.wowhead.com/forever/guide/sunken-temple-level-50-class-quest-walkthrough)
  for Sanctified Orb and the [Alterac Valley follow-up](https://www.wowhead.com/forever/quest=8271)
  for Ice Barbed Spear. The Korrak routes are unconfirmed. [Breastplate of Bloodthirst](https://www.wowhead.com/forever/quest=5068)
  needs materials and 50 gold. [Kormok](https://wow-forever.gg/dungeons/scholomance/)
  and [Kirtonos](https://www.wowhead.com/forever/quest=5384) require summons.
  [Sul'thraze](https://wowforeverguides.com/dungeons/zul-farrak) needs two separate sword drops.
- **Phase 1:** [Method's loot tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair)
  list Umbrinoth for all four unknown raid drops. Method and WoWTBC also
  agree on Umbrinoth for Hood of Fractured Halls, Nythus for Dreamless Sky
  Epaulets and Hyjal Summit for Band of Fallen Ambition. Keep the class
  guide's original cells separate. [Sentinel tokens](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests)
  start Loren Ravenlock's quests, including [The Eyes of the Spire](https://nether.wowhead.com/tooltip/quest/98974?dataEnv=16&locale=0)
  and [The Weight of the World](https://nether.wowhead.com/tooltip/quest/98979?dataEnv=16&locale=0).
  The [crafted Justice Greaves](https://www.wowhead.com/forever/item=273979)
  are a separate ID. [A Ring of Gems](https://www.wowhead.com/forever/quest=97235)
  starts the [Watchers signet upgrades](https://www.wowhead.com/forever/item=277519).
  The Onyxia pendant comes from [Celebrating Good Times](https://www.wowhead.com/forever/quest=7496)
  or [For All To See](https://www.wowhead.com/forever/quest=7491).

Audit with `--ret-guide <rendered-wowhead-html>` and
`--ret-wowtbc <page-data-json>`. Open each of the five Best in Slot Sets tabs
and wait for its Gear pane to load before saving the rendered HTML.

### Protection Paladin: pre-raid and Phase 1

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Protection Paladin BiS](https://www.wowhead.com/forever/guide/classes/paladin/protection/bis-gear) | Riyani, updated 2026-12-30, patch 1.60.1 | 180 Phase 1 picks across 15 slots, nine Reals prices, 68 Phase 1 and 34 pre-raid set placements. The 2026-11-29 revision supplies the 102 pre-raid picks. |
| [WoWTBC.gg: Protection Paladin](https://wowtbc.gg/warcraftforever/bis-list/protection-paladin/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/protection-paladin/page-data.json) | Captured 2027-01-01; no published revision | 167 Pre-Raid, 167 Realistic and 166 T1 placements, 317 distinct IDs and 12 Reals prices. Both guides together list 13 prices. |

The current Wowhead tables rank Phase 1 gear. Keep the earlier pre-raid ranks
separate. Append Defensive Trinkets after Offensive Trinkets in the same slot.
Keep the published rank text and both quest sources for the Onyxia rewards.
The raid builds are Defensive/Balanced, Standard Offensive, SoC Offensive and
Shockprot Offensive. SoC Offensive equips Band of Fallen Ambition even though
the ring has no slot rank. Pre-Raid BIS and Budget Pre-Raid both use
[Drakeclaw Band of the Defender](https://www.wowhead.com/forever/item=10795/drakeclaw-band).
Keep the Defender roll on [Hyperion Helm](https://foreverchanges.pro/item/10388/hyperion-helm)
and the Sorcerer roll on Dimensional Blade in the older tables. The budget
build still equips Talisman of Arathor despite its note about excluding PvP.

- **Justice armor:** the [Paladin token quests](https://mobalytics.gg/wow-forever/classes/paladin-tier-1-set)
  pair each [raid token](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests)
  with a dungeon objective for [Loren Ravenlock](https://distillnote.com/guides/sets/tier-1-paladin).
  Keep [crafted Justice](https://www.wowhead.com/forever/item=273917/justice-handguards)
  and raid rewards separate even when they share a name. Only one Artisan's
  Tier item can be equipped. The [crafted handguards](https://warcraftmaps.com/recipe/1292954/justice-handguards),
  [Evergreen Shield](https://www.wowhead.com/forever/item=279311) and
  [Depleted Thorium Sabatons](https://www.wowhead.com/forever/spell=1306537)
  use Malleable Essence of Nature.
- **Raids:** [Onyxia's head](https://wowforeverraid.com/onyxias-lair/head-of-onyxia)
  leads to competing rewards. [Quel'Serrar](https://www.wowhead.com/forever/quest=7509)
  requires a separate [blade quest](https://conquestcapped.com/guides/wow-forever/quel-serrar).
  [Sonya Darkhallow](https://www.icy-veins.com/wow-forever/sonya-darkhallow-boss-guide)
  drops Talons of the Iron Raven. For [The Watchers](https://www.icy-veins.com/wow-forever/the-watchers-reputation-guide),
  earn reputation in Barrow Deeps and visit [Nelanna Keeneye](https://www.wowhead.com/forever/guide/reputation/the-watchers-quests-quartermaster-rewards)
  in Winterspring. The [Burrow Barricade](https://wow-forever.gg/db/items/274418-burrow-barricade)
  instead requires Barkskin Burrow reputation.
- **Pre-raid:** [Deathbone Chestplate](https://www.wowhead.com/forever/item=14624)
  lists six Scholomance bosses despite WoWTBC's trash label. The Guardian
  Talisman quests differ for [Alliance](https://www.wowhead.com/forever/quest=1475)
  and [Horde](https://www.wowhead.com/forever/quest=1445). For library donations,
  [quest 84394](https://www.wowhead.com/forever/quest=84394) offers the pendant;
  [earlier rewards](https://wofwforever.com/en/guides/wow-forever-library-books) do not.
  [Abyssal Signets](https://www.wowhead.com/forever/quest=8363) awards a
  [Sack of Spoils](https://www.wowhead.com/forever/item=20601), not guaranteed beads.

- **Soulforge:** [Paladin upgrade chain and boxes](https://www.foreverwiki.net/tier-0-5/paladin/),
  [Alliance finale](https://zephras.com/forever/enUS/quest/84198/), and
  [Horde finale](https://zephras.com/forever/enUS/quest/97414/) establish
  Divine Will for the tank armor and the direct Wristguards choice. The old
  IDs 22088 and 22089 stay as published, without a verified current route;
  the same-name Radiant items have different IDs. WoWTBC's original Alliance
  source wording does not make the Soulforge pieces faction-locked.
- **Quest chains:** [Work Well Done](https://zephras.com/forever/enUS/quest/93848/)
  follows Ve'han's Fall, [A Thane's Gratitude](https://zephras.com/forever/enUS/quest/84332/)
  is a chest reward (Alliance route verified), and [Head Scratcher](https://zephras.com/forever/enUS/quest/92446/)
  is a Horde choice. [Forging the Mightstone](https://www.wowhead.com/forever/quest=8418)
  is Alliance-only. [Chromatic Flight](https://zephras.com/forever/enUS/quest/5166/),
  [Aurius' Reckoning](https://www.wowhead.com/forever/quest=5125), and
  [Return to Tinkee](https://everlookdb.com/quest/4810/return-to-tinkee) distinguish
  final hand-ins from prerequisites.
- **Crafts:** [Stondry](https://www.wow-professions.com/forever/npc/stondry-darkhammer)
  and [Gor'mak](https://www.wow-professions.com/forever/npc/gormak) sell the
  Enriched Thorium and most Warder's plans. The finished pieces bind on pickup.
  [Warder’s Gloves](https://warcraftmaps.com/item/251405/plans-warders-gloves)
  are a dropped plan with a disputed full loot pool. Finish Enriched Thorium
  and [Sageblade](https://www.wowhead.com/forever/spell=27832/sageblade) at a
  camp Master Forge, not the BRD Black Forge. [Shifting Cloak](https://www.wowhead.com/forever/item=18519/pattern-shifting-cloak)
  is from Knot's cache and needs a crafter's own Skin of Shadow.
  [Tenets](https://www.wowhead.com/forever/item=249477/formula-tenets-of-the-silver-hand)
  is self-crafted; [Steadfast Libram](https://www.wowhead.com/forever/spell=1306521/steadfast-libram)
  has an unverified formula source and needs the same raid reagent as Outlaw's
  Collar. The plan sources for Champion's Legplates and [Goregasher Grips](https://wow-forever.gg/db/spells/1297138-goregasher-grips)
  remain unverified, as does the invasion schedule for Avalanchion.
- **Vendors and events:** [Pix Xizzix's stock](https://www.method.gg/wow-forever/tarnished-undermine-reals-in-wow-forever-how-to-farm-them-and-all-items)
  supplies Reals prices, including both vendor librams. [Blue Honor costs](https://conquestcapped.com/guides/wow-forever/wow-forever-pvp-gear-costs/)
  are separate from [epic rank upgrades](https://warcraftmaps.com/pvp/rank-rewards).
  Wowhead swaps the head and shoulder ranks; keep the original source text
  but use the seal requirements in the route. [Brave Stonehide](https://www.wowhead.com/forever/item=272589)
  sells the Horde cape. [Darkmoon decks](https://theforeverguides.com/events/darkmoon-faire)
  now work. Bring [Elementals](https://www.wowhead.com/forever/quest=7929) for
  Maelstrom or [Warlords](https://www.wowhead.com/forever/quest=7928) for Heroism.

Audit with `--prot-guide <rendered-wowhead-html>` after all six Gear panes
load and `--prot-wowtbc <page-data-json>`. Ignore the duplicate `noscript`
tables. The current page cannot verify the earlier pre-raid ranks.

### Holy Paladin: pre-raid and Phase 1

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Holy BiS](https://www.wowhead.com/forever/guide/classes/paladin/holy/bis-gear) | Harreks, patch 1.60.1 | December 2, 2026: 71 pre-raid ranked picks and 16 Overall BiS placements. December 27: 137 Phase 1 ranked picks, 17 Gear placements, six token references and five Reals prices. Both revisions rank 15 slots. |
| [WoWTBC.gg: Holy BiS](https://wowtbc.gg/warcraftforever/bis-list/holy-paladin/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/holy-paladin/page-data.json) | Captured 2027-01-01; no published revision | 168 Pre-Raid, 167 Realistic and 168 T1 placements across 281 distinct items. Channeler's Ring adds a sixth Reals price. |

Wowhead still labels the navigation link Pre-Raid, but the heading, Gear table
and rankings now cover raids. Keep the December 2 pre-raid list separate.
Its two-handed build has no off-hand and uses Horde Lamellar shoulders and
gloves where the rankings use Alliance Luminous variants. Keep both pre-raid
ranks for Crownroar Chestplate. Both guides combine one- and two-handed weapons.

Use the December 27 Gear table for Phase 1, including Miststalker Leggings.
The embedded planner uses Kilt of Eternal Devotion, the top-ranked leg pick.
The other 16 placements agree. Keep token links in the Source column separate
from gear picks. The faction pairs share ranks, not reputation requirements.

- **Raid rewards:** [Method's raid tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair)
  list the Sentinel gloves token on Ravus and Darlissa in The Barrow Deeps,
  not Hyjal Summit as the Holy guide says. Sonya Darkhallow drops the legs token.
  Follow [Loren Ravenlock's quests](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests)
  for the Holy pieces. The Wild King drops Darkened Apotheosis Signet despite
  the Gear table's broader zone label. The [Watchers signets](https://www.zockify.com/forever/reputation/the-watchers/)
  start with A Ring of Gems at Friendly and upgrade through Exalted.
- **Raid crafts:** [Justice Legplates](https://everlookdb.com/item/273980/plans-justice-legplates),
  [Epaulets](https://everlookdb.com/item/273982/plans-justice-epaulets) and
  [Treads](https://everlookdb.com/item/273983/plans-justice-treads) use separate
  crafted IDs. Check [Friendly Advice](https://nether.wowhead.com/tooltip/item/273980?dataEnv=16&locale=0)
  and the [slot specialization](https://nether.wowhead.com/tooltip/item/273982?dataEnv=16&locale=0).
  Method lists Evergreen Shield plans on Barrow Deeps trash. The
  [Libram of Infusion formula](https://everlookdb.com/item/279297/formula-libram-of-infusion)
  drops from Elder Nightsaber; the [libram](https://everlookdb.com/item/279248/libram-of-infusion) is tradeable.
- **Quest rewards:** [Blizzard unlocked deck turn-ins with Phase 1](https://us.forums.blizzard.com/en/wow/t/darkmoon-decks-still-cant-be-used/2443604/16).
  [Darkmoon Beast Deck](https://everlookdb.com/quest/7907/darkmoon-beast-deck) awards Blue Dragon.
  Check the choices for [Saving Sharpbeak](https://everlookdb.com/quest/2994/saving-sharpbeak),
  [Job Opening](https://everlookdb.com/quest/7862/job-opening-guard-captain-of-revantusk-village),
  [The Love Potion](https://everlookdb.com/quest/4201/the-love-potion) and
  [Unfinished Gordok Business](https://everlookdb.com/quest/7703/unfinished-gordok-business).
  Choose the [Radiant box](https://everlookdb.com/item/226975/soulforge-gauntlets) for Soulforge Gauntlets.
- **Other routes:** [Black Dragonscale Helm](https://everlookdb.com/item/252939/pattern-black-dragonscale-helm)
  and [Blue Dragonscale Breastplate](https://everlookdb.com/item/15048/blue-dragonscale-breastplate)
  have different pattern sources. [Shaggy Leggings](https://everlookdb.com/item/18477/shaggy-leggings)
  and [Brightspark Gloves](https://everlookdb.com/item/18387/brightspark-gloves) have conflicting
  loot or wing records. Exact PvP costs for the [Barricade](https://everlookdb.com/item/278468/premier-grand-marshals-barricade)
  and [Champion's gloves](https://everlookdb.com/item/274250/premier-champions-lamellar-gloves) are unconfirmed.

- **Drops:** the [Crownroar item records](https://everlookdb.com/item/280027/crownroar-chestplate)
  and [Shaper's Terrace guide](https://foreverdb.net/guide/shapers-terrace)
  support Snowtalon and Vitrix; [Wowhead's loot record](https://www.wowhead.com/forever/item=280027/crownroar-chestplate)
  also lists King Op. Prefer the [Band of Mending Forever record](https://www.wowhead.com/forever/item=22334/band-of-mending)
  for Dathrohan/Balnazzar; older Tier 0.5 loot tables conflict.
- **Quests:** the [Paladin Tier 0.5 chain](https://www.foreverwiki.net/tier-0-5/paladin/)
  distinguishes the direct Soulforge Bindings choice from the three Merciful
  boxes. [The Dying Ancients](https://everlookdb.com/quest/92959/the-dying-ancients)
  awards Sunderbark Vigil; the [Dire Maul book quest](https://www.wowhead.com/forever/quest=7501/the-light-and-how-to-swing-it)
  verifies the Paladin Royal Seal for Alliance; the Horde route is unconfirmed.
  The Only Prescription needs [Onyxia](https://www.wowhead.com/forever/item=21108/draconic-for-dummies)
  and [Ragnaros](https://www.wowhead.com/forever/item=21110/draconic-for-dummies)
  chapters. Keep the listed turban but mark it raid-gated.
- **Crafts:** check the [Living Crown](https://www.wowhead.com/forever/spell=1255016/living-crown),
  [Martyr's Legplates](https://www.wowhead.com/forever/item=251452/plans-martyrs-legplates),
  and [Breastplate of Salvation](https://www.wowhead.com/forever/item=251453/plans-breastplate-of-salvation)
  recipes independently of the tradeable outputs. [Libram of Holy Alacrity](https://www.wowhead.com/forever/item=249530/formula-libram-of-holy-alacrity)
  has a non-raid self-craft; the [listed Pix Xizzix alternative](https://www.wowhead.com/forever/npc=227853/pix-xizzix)
  is absent from [player-observed vendor stock](https://foreverdb.net/npc/227853-pix-xizzix).
  Current Living Shoulders pattern stock is unconfirmed.

Scroll to the raid planner so it loads, then save the rendered page. Audit with
`--holy-guide <rendered-wowhead-html>` and `--holy-wowtbc <page-data-json>`.

### 4. Audit the result

From the addon directory, use Node.js and the existing Fengari installation
(check `pnpm root -g` for its absolute package path). Keep downloaded snapshots
outside the addon. The Balance audit in
[`Tests/BalanceDruidBiS.test.cjs`](Tests/BalanceDruidBiS.test.cjs) provides two
independent comparisons between the source and the Lua data:

```text
node Tests/BalanceDruidBiS.test.cjs <fengari-path> --guide <wowhead-page-source.html>
node Tests/BalanceDruidBiS.test.cjs <fengari-path> --wowtbc <wowtbc-page-data.json>
```

For a new spec, adapt or replace the Balance audit parser after inspecting the
guide. Extract the expected records independently from the published source,
not from the generated Lua or the importer's intermediate output. Compare
**ordered records**, not just ID counts, and account for every in-scope pick,
including expanded alternatives. Compare the fields the guide actually
publishes: row positions or placements, ranks, IDs, names, sources, suffixes,
factions, companion references, requirements, handedness, and Reals prices
where applicable. Report counts and differences by source. If a guide has
changed, identify the upstream revision before changing the pack. These parity
checks do not prove enriched routes are correct: record links supporting new
route details and review those separately.

After `/reload` in WoW, open `/fffbis`, choose the new class/spec, and check a
shared pick, a source-only alternative, an item link, and a detailed route. On
a matching class, confirm the header, bag/quest badges, tooltip warning, loot
and quest alerts, and vendor click protection follow the tracked spec. When
browsing another class, confirm those features still follow the last matching
spec, not the visible list. Reload again to verify the tracked spec persists.
