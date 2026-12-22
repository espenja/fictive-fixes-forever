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
| [Wowhead: Balance Druid BiS](https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear) | DrWonder, updated 2026-12-17, patch 1.60.1 | 105 ranked picks across 16 gear slots, 34 picks in Active BiS and Pre-Raid BiS (including faction variants), and four Undermine Reals prices. |
| [WoWTBC.gg: Balance Druid](https://wowtbc.gg/warcraftforever/bis-list/balance-druid/) and its [published page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/balance-druid/page-data.json) | Pre-Raid, Realistic, and T1 | 168 Pre-Raid, 167 Realistic, and 157 T1 placements, representing 269 distinct items. Includes expanded alternatives and the published source for each item. |

Wowhead is the primary list in **All guides**. A Wowhead row has its own tier
(`BiS`, `Great`, `Good`, or `Option`); items sharing a row share its position.
WoWTBC.gg publishes separate Pre-Raid and Realistic lists. Realistic is intended
to omit epics and BoE world drops; it was imported as published, not derived by
filtering Pre-Raid. A WoWTBC.gg number is a position in one list, not a measured
DPS rank. Ring 1/2 and Trinket 1/2 are independent placements; a combined weapon
list retains its original numbers even when displayed in 1H and 2H slots.

The December 17 Wowhead update keeps the full sets separate from its ranked
slot tables. T1 has no offhand list because its main pick is a two-handed staff.
For raid routes, [Method’s loot tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair)
fill in several sources marked `TBC`. [Warcraft Maps](https://warcraftmaps.com/raids/hyjal-summit/the-wild-king)
confirms that Valdrus Blackthorne and The Wild King are the same encounter.
Destructive Bindings has no confirmed boss source.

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
  `lists[1]` for Pre-Raid, `lists[2]` for Realistic. Each list contains ordered
  arrays `{publishedPlacement, firstID, alternativeID, ...}`. Omit a list if
  it isn't published. Check that the first entry really is the primary pick
  before encoding a placement and that it is mapped by [`Catalog.lua`](Modules/BiS/Catalog.lua).
- Match by slot and item ID when comparing sources. Check overlaps for differing
  factions, rolls, or conflicting sources before merging. The UI lists an
  overlapping pick once per slot and keeps each guide's own badge and order.
  A pick can appear in separate main- and off-hand slots; its bag warning uses
  the first listed placement. Protect all listed alternatives as well as BiS.
  Do not add a new module, command, or bag/quest hook for the new spec.

### Feral DPS: ranked slots and gear sets

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Feral DPS BiS](https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-dps) | Lexol, updated 2026-12-04, patch 1.60.1 | 85 ranked picks across 14 slots, plus 64 placements in four 16-slot gear sets. Preserved `Alternative BiS`, faction pairs, and the 11 linked `of the Tiger` examples. |
| [WoWTBC.gg: Feral DPS BiS](https://wowtbc.gg/warcraftforever/bis-list/feral-dps-druid/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/feral-dps-druid/page-data.json) | Captured 2026-12-05; no published revision in the payload | 155 Pre-Raid and 156 Realistic placements, 181 distinct items, and five Tarnished Undermine Reals prices. |

Wowhead puts four complete sets before the per-slot rankings. Import the Gear
table from each set, not its separate Enchants table. They are builds with
different tradeoffs, not four rankings of the same item. Eight picks are only
in the sets on Wowhead; those show as `Set pick` in **All guides** rather than
receiving a made-up ranking. The `True BiS` set specifies the same `of the
Tiger` roll on Supreme Shoes as the slot table. The other Tiger rows use a
generic link label: keep the label in `publishedName`, the linked base item as
the display name plus `suffix`, and the URL's `bonus` for the item link.

Optional `wowhead.sets` contains ordered `{name, note, picks}` records. A pick
is `{publishedPosition, slotLabel, item, originalSource}`: separate Ring 1/2 and
Trinket 1/2 positions, grouped under one slot label in the addon. A set pick
shares the ranked card, when present, without replacing its source or rank.
`wowhead.acquisition[id]` can also enrich a WoWTBC.gg-only pick in the same pack.

Feral route evidence, kept separate from published recommendations:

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
  trash record](https://forever-hub.com/en/database/items/287020) over WoWTBC's
  generic world drop. The Magma Forged Band's two source claims are shown
  as a disagreement, not two confirmed routes.

Audit this pack with `--feral-guide <wowhead-html>` and
`--feral-wowtbc <page-data-json>` using the same BiS Fengari test below.

### Restoration: pre-raid and Phase 1

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Restoration BiS](https://www.wowhead.com/forever/guide/classes/druid/restoration/bis-gear) | Frankensteak, patch 1.60.1 | December 1: 94 pre-raid ranked picks across 16 slots. December 10: 137 Phase 1 ranked picks across the same slots, 17 experimental set placements, and 34 pre-raid set placements. Six Tier 1 token references and six Reals prices. |
| [WoWTBC.gg: Restoration BiS](https://wowtbc.gg/warcraftforever/bis-list/restoration-druid/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/restoration-druid/page-data.json) | Captured 2026-12-05; no published revision in the payload | 163 Pre-Raid and 164 Realistic placements, 185 distinct items. Preserves main-hand and off-hand placements, alternates, and Honor Vendor entries as published. |

The December 10 page publishes three 17-piece Gear tables alongside separate
Enchants tables. Import only Gear. The new ranked tables mix raid, PvP, and old
dungeon gear, so they replace neither the December 1 pre-raid slot rankings nor
the WoWTBC.gg lists. The two pre-raid sets remain identifiable by their tab
names. Best Options now uses Blue Dragon; Low Effort now uses Burst of Knowledge.
Keep `BiS - HP` and `BiS- MP5` as published. The Alliance/Horde cloaks are two
item links with different vendors; the link in parentheses beside a Grovekeeper
piece is its token, not another gear pick. Archivist Cape's `of Healing` is
outside the item link and has no bonus ID, so use the base ID and exact suffix.

Restoration route evidence and caveats:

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
  confirms the two Upper Blackrock Spire eyes. Gloves and legs still have no
  verified token drop. [Method's raid tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair)
  supply the routes for three items the class guide marks unknown: Moonmist
  Mask, Echoesworn Brigandine, and Footwraps of Serenity. Keep the published
  ranked source intact and distinguish the researched route from it.
- **Other Phase 1 routes:** [The Watchers reputation guide](https://www.zockify.com/forever/reputation/the-watchers/)
  maps the four Resolve signet upgrades. The Forever spells for [Idol of Swiftness](https://www.wowhead.com/forever/spell=1306524),
  [Elderwild Waistcord](https://www.wowhead.com/forever/spell=1306526), and [Elderwild Pants](https://www.wowhead.com/forever/spell=1306528)
  verify the reagents and profession stations. Method reports the Waistcord
  pattern from Well of Sorrow; the Pants pattern, Idol formula, and exact
  Rank 14 item costs are unconfirmed. [Leggings of Arcana](https://www.wowhead.com/forever/quest=5067)
  are a Winterspring quest reward, not a crafted pattern.

Audit with `--resto-guide <december-10-wowhead-html>` and
`--resto-wowtbc <page-data-json>`. The December 10 page no longer exposes the
original December 1 pre-raid slot rankings.

### Feral Tank: qualified ranks, embedded build, and encounter trinkets

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Feral Tank BiS](https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-tank) | L0uki, updated 2026-12-04, patch 1.60.1 | 57 ranked picks in 14 slots, 16 placements in the embedded **Overall BiS** build, and 9 **Situational Trinkets** placements. |
| [WoWTBC.gg: Feral Tank BiS](https://wowtbc.gg/warcraftforever/bis-list/feral-tank-druid/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/feral-tank-druid/page-data.json) | Captured 2026-12-05; no published revision in the payload | 155 Pre-Raid and 153 Realistic placements, 187 distinct items. Expanded alternatives, Honor gear, and both ring/trinket positions stay in their published modes. |

Wowhead calls the section Phase 1 and ranks the gear for use in raids, not
as raid drops. Keep weapon and trinket purposes separate from rank numbering:
**BiS – Defensive** and **BiS – Offensive** are not the same
recommendation. Raw fallback HTML drops breaks and some variant parameters;
use the rendered tables or the guide's embedded markup to verify them. The
embedded Gear Planner is the only source of exact ring/trinket placements for
the overall build. Read its Gear pane; exclude enchants, talents, and legacy
choices. The Niche table is a separate list, not a second general-purpose
rank. Shared picks appear once in All guides.

- **Random rolls:** the [Atal'ai](https://phylactery.io/item/10783) and
  [Slaghide](https://phylactery.io/item/13258) indexes confirm the six exact
  suffix strings. Both ranked item links use bonus 13026 as the Champion
  example. The embedded set specifies only Champion on Slaghide.
- **Drops and tribute:** [Dinosaur Hide Belt's loot table](https://www.wowhead.com/forever/item=287040/dinosaur-hide-belt)
  places it on several Shaper's Terrace mobs; WoWTBC.gg labels it World drop.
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
  confirms the seven Reals prices. [PvP rank rewards](https://warcraftmaps.com/pvp/rank-rewards)
  distinguish the blue pieces, rank upgrades, and Rank 14 weapon.
- **Unavailable, disputed, or unsourced:** [Blizzard's deck restriction](https://eu.forums.blizzard.com/en/wow/t/title-darkmoon-faire-%E2%80%93-beasts-deck-quest-cannot-be-started/642379/2)
  applies to Maelstrom, not the Darkmoon ticket amulet. The sources disagree
  on [the Essence Font reward](https://playermanual.com/games/world-of-warcraft/forever/dungeons-raids/chained-essence-of-eranikus-font-itharius/)
  and [The Active Agent reward](https://warcraftmaps.com/quest/5213/the-active-agent);
  verify the in-game reward preview. WoWTBC.gg supplies no acquisition for
  Pirate's Eye Patch or Feral Staff; neither card invents a route.

For `--tank-guide`, open Wowhead in a browser and wait for the embedded gear
list to load. In Chromium DevTools, run
`copy(document.querySelector('.gear-planner-markup').closest('.guide-styles').outerHTML)`
and save the clipboard as HTML outside the addon. For `--tank-wowtbc`, use
the page-data JSON linked above. The rendered snapshot includes ranked rows,
the actual Gear pane, and the situational table in one file.

### Retribution Paladin: ranked slots and both Soulforge builds

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Retribution Paladin BiS](https://www.wowhead.com/forever/guide/classes/paladin/retribution/bis-gear) | Surveillant, updated 2026-11-24, patch 1.60.1 | 141 ranked picks across 14 slots, 32 placements across 6-set and 4-set Soulforge, and eight Reals prices in the slot tables. |
| [WoWTBC.gg: Retribution Paladin](https://wowtbc.gg/warcraftforever/bis-list/retribution-paladin/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/retribution-paladin/page-data.json) | Captured 2026-12-05; no published revision | 156 Pre-Raid and 155 Realistic placements, 196 distinct IDs, and nine Reals prices, including Weakness Analyzer. |

Wowhead's Phase 1 heading covers the current pre-raid gear, not future raid
targets named in the prose. The embedded Gear panes publish exact ring and
trinket positions but no separate acquisition cells; the cards use the ranked
item routes. Preserve terms such as `Near BiS`, `BiS - Set`, and `BiS - Type`.
Map Wowhead Librams and WoWTBC `ranged` to Relics. WoWTBC's introduction says it
excludes Premier PvP gear and epic BoE world drops, but its Pre-Raid data lists
both. Keep those published alternatives in order and show the actual gates.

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
  Scales of the Devourer and Champion's Legplates lack a confirmed pre-raid route.
- **Drops and vendors:** [Shaper's Terrace](https://foreverdb.net/guide/shapers-terrace)
  distinguishes the Cinder/Vitrix summons from the roaming Titanosaur. The
  [Heliotrope loot table](https://www.wowhead.com/forever/item=18496/heliotrope-cloak)
  names two Dire Maul North guards, not general trash. Ogre Forged Hauberk's
  [Forever item record](https://www.wowhead.com/forever/item=18530/ogre-forged-hauberk)
  names Mizzle, supporting the tribute route over WoWTBC's mastiff claim.
  [Pix Xizzix's stock](https://www.method.gg/wow-forever/tarnished-undermine-reals-in-wow-forever-how-to-farm-them-and-all-items)
  verifies the prices. [Rank reward records](https://warcraftmaps.com/pvp/rank-rewards)
  distinguish the Premier Honor upgrades from Alterac Valley reputation.
  Maelstrom's turn-in is disabled as above; Balzaphon loot is not confirmed
  on the [Forever Chains of the Lich record](https://www.wowhead.com/forever/item=23125/chains-of-the-lich).

Audit with `--ret-guide <rendered-wowhead-html>` and
`--ret-wowtbc <page-data-json>`. Use the same rendered HTML capture as Feral
Tank after both Soulforge Gear panes have loaded.

### Protection Paladin: ranked slots and four tank builds

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Protection Paladin BiS](https://www.wowhead.com/forever/guide/classes/paladin/protection/bis-gear) | Riyani, updated 2026-11-29, patch 1.60.1 | 102 ranked picks across 15 slots, eight Reals prices, and 68 placements across Defensive, Balanced, Offensive, and Budget. |
| [WoWTBC.gg: Protection Paladin](https://wowtbc.gg/warcraftforever/bis-list/protection-paladin/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/protection-paladin/page-data.json) | Captured 2026-12-05; no published revision | 166 Pre-Raid and 167 Realistic placements, 219 distinct IDs, and 11 Reals prices. |

Import the pre-raid gear and alternatives, not enchants or raid loot from the
guide's description. Preserve rank text and order. The four gear panes have
separate main-hand, shield, ring and trinket placements. Keep the Defender
roll on [Hyperion Helm](https://foreverchanges.pro/item/10388/hyperion-helm)
and [Drakeclaw Band](https://www.wowhead.com/forever/item=10795/drakeclaw-band),
and the Sorcerer roll on Dimensional Blade. The Budget prose says it excludes
PvP gear, but its actual build includes the Arathi Basin Talisman of Arathor.
Keep that placement. Keep WoWTBC's Honor picks despite its introductory copy.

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
  Collar. Champion's Legplates plans and repeatable Balzaphon loot remain unverified.
- **Vendors and events:** [Pix Xizzix's stock](https://www.method.gg/wow-forever/tarnished-undermine-reals-in-wow-forever-how-to-farm-them-and-all-items)
  supplies Reals prices, including both vendor librams. [Blue Honor costs](https://conquestcapped.com/guides/wow-forever/wow-forever-pvp-gear-costs/)
  are separate from [epic rank upgrades](https://warcraftmaps.com/pvp/rank-rewards).
  The Maelstrom and Heroism deck quests share Blizzard's current turn-in restriction.

Audit with `--prot-guide <rendered-wowhead-html>` after all four Gear panes
have loaded and `--prot-wowtbc <page-data-json>`.

### Holy Paladin: ranked slots and one pre-raid build

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Holy BiS](https://www.wowhead.com/forever/guide/classes/paladin/holy/bis-gear) | Harreks, updated 2026-12-02, patch 1.60.1 | 71 ranked picks across 15 slots, 16 Overall BiS placements, and four Reals prices. |
| [WoWTBC.gg: Holy BiS](https://wowtbc.gg/warcraftforever/bis-list/holy-paladin/) and [page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/holy-paladin/page-data.json) | Captured 2026-12-05; no published revision in the payload | 165 Pre-Raid and 164 Realistic placements, 190 distinct items. |

The Gear table supplies the exact placement names and original source text;
the embedded planner agrees on the equipped IDs and leaves the off-hand
empty. The build uses the Horde Lamellar shoulders and gloves; the ranked
tables use the Alliance Luminous variants. Keep both as published. Keep
the two ranks for Crownroar Chestplate in the Wowhead view, but use its
first rank in All guides and keep both source claims in How to Get It.
The combined Weapons slot retains the published order in both guides.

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
  Current Living Shoulders pattern stock and a live purchase of the
  [Broodwatcher's pattern](https://www.wowhead.com/forever/npc=15293/aendel-windspear) are unconfirmed.

Audit with `--holy-guide <rendered-wowhead-html>` after the Gear pane has
loaded and `--holy-wowtbc <page-data-json>`.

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
