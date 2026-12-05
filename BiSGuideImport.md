# Importing a WoW Forever BiS guide

Use this procedure when given a guide URL for another spec, such as Feral Druid
or Retribution Paladin. The input is one or more **WoW Forever pre-raid gear**
guides for the same class and spec. A second source is optional. Do not mix in
raid phases, lower-level lists, enchants, or gear from another WoW client.

For an omp-assisted import, start omp in `FictiveFixesForever` (or launch it
from `AddOns` with `omp --cwd FictiveFixesForever`), then invoke
`/skill:import-bis-spec <Wowhead URL> <WoWTBC.gg URL>`. Either URL can be
omitted if you only have one guide. The [skill](.omp/skills/import-bis-spec/SKILL.md)
uses this playbook for extraction, acquisition research, and source audits.

## Balance Druid: sources and provenance

| Source | Snapshot | What was captured |
| --- | --- | --- |
| [Wowhead: Balance Druid BiS](https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear) | DrWonder, updated 2026-12-03, patch 1.60.1 | 78 item picks across 16 gear slots; four Undermine Reals prices. Original slot and row order, rank labels, source cells, faction variants, and paired-item references. |
| [WoWTBC.gg: Balance Druid](https://wowtbc.gg/warcraftforever/bis-list/balance-druid/) and its [published page-data JSON](https://wowtbc.gg/page-data/warcraftforever/bis-list/balance-druid/page-data.json) | Pre-Raid and Pre-Raid Realistic | 335 placements across both lists, representing 186 distinct items. Included all expanded alternatives, item/source metadata, and the order for each placement. |

Wowhead is the primary list in **All guides**. A Wowhead row has its own tier
(`BiS`, `Great`, `Good`, or `Option`); items sharing a row share its position.
WoWTBC.gg publishes separate Pre-Raid and Realistic lists. Realistic is intended
to omit epics and BoE world drops; it was imported as published, not derived by
filtering Pre-Raid. A WoWTBC.gg number is a position in one list, not a measured
DPS rank. Ring 1/2 and Trinket 1/2 are independent placements; a combined weapon
list retains its original numbers even when displayed in 1H and 2H slots.

### 1. Capture the original data

**Wowhead.** Read the page to identify the relevant pre-raid section and its
scope, then save the original HTML (browser **View Page Source**, not copied
rendered text). The initial reader view did not expose all the gear tables. The
HTML identified gear tables by slot heading and `Rank | Item | Source` columns,
and the vendor table by `Item | Slot | Reals`. For Balance the scope included
pre-raid dungeons (including UBRS), quests, crafting, vendors, world drops, and
PvE/PvP reputation, but not Rank 14 rewards. Check scope anew for each guide.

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

**WoWTBC.gg.** Inspect the visible tabs/toggles and alternatives, then save the
published Gatsby payload at `/page-data/<page-path>/page-data.json`. For Balance
this was the JSON linked above. Verify `result.pageContext.spec` and the class
and spec in `bisList`. Read `bisList["pre-raid"].gear` and
`bisList["pre-raid-realistic"].gear` separately; include every pick marked
`alternative`. Join each placement to `gearData` by ID and compare the names.
Keep the source name/type, any distinct requirement (`other_stats.requirement`),
weapon handedness, and any verified faction restriction. Do not renumber after
splitting placements or reorder alternatives by guessed power. If the payload
shape or flags change, reconcile them against the visible list before importing.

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

Use [the Balance Wowhead data](Modules/BalanceDruidBiSData.lua) and
[the WoWTBC.gg data](Modules/BalanceDruidBiSWoWTBC.lua) as examples. Register a
stable `class-spec` key in `addonTable.BiSGuides`, such as `paladin-retribution`.
Set `class` to the `UnitClass` token (`PALADIN`), `className` to the displayed
class, and `spec` to the displayed spec. Use `rangedSlot = "Idols"` or
`"Relics"` when that spec's WoWTBC.gg `ranged` placement is not a ranged weapon;
the default label is `Ranged`. Add the data file(s) in
[`Modules.xml`](Modules/Modules.xml) after `BiSGuides.lua` and before `BiS.lua`.
Load the file that creates the pack before a second file that adds to it.

- **`wowhead`:** `guide`, optional `author`, `updated`, `patch`, and ordered
  `slots`. Each slot has a `label`, optional `note`, and `rows`; each row is
  `{rank, originalSource, items, companion = {id, name}}` (omit `companion`
  if absent). Each item is `{id, name, faction = ..., source = ..., suffix = ...}`
  with optional named fields. Use the supported slot labels in `INVENTORY_SLOTS`
  in [`BiS.lua`](Modules/BiS.lua), not raw page headings. Optional `reals[id]`
  is a number. Optional `acquisition[id]` is `{title, instructions, detail}`
  using named fields: short type/location, plain card summary, and full route.
  Use `addonTable.BiSHighlight("quest" | "item" | "key", text)` for gold
  quests, green referenced items, and blue names/costs/requirements in the
  route. Without an enriched route, the original source is shown.
- **`wowtbc`:** `guide`, `items[id] = {name, source, sourceType, ...}` with
  optional named `twoHanded`, `requirement`, `faction`, and `suffix`; and
  `lists[1]` for Pre-Raid, `lists[2]` for Realistic. Each list contains ordered
  arrays `{publishedPlacement, firstID, alternativeID, ...}`. Omit a list if
  it isn't published. Check that the first entry really is the primary pick
  before encoding a placement and that the placement is mapped by `BiS.lua`.
- Match by slot and item ID when comparing sources. Check overlaps for differing
  factions, rolls, or conflicting sources before merging. The UI lists an
  overlapping pick once per slot and keeps each guide's own badge and order.
  A pick can appear in separate main- and off-hand slots; its bag warning uses
  the first listed placement. Protect all listed alternatives as well as BiS.
  Do not add a new module, command, or bag/quest hook for the new spec.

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

For a new spec, adapt the audit's spec/heading and placement mappings to the
provided sources. Flatten the original HTML/JSON independently of the import;
compare **ordered records**, not just ID counts. Check row position, ranks, item
IDs and names, faction, paired references, per-item sources, and prices for
Wowhead; check every placement/alternative, rank, source, handedness, and
requirement for WoWTBC.gg. Report counts and differences by source. If the
current pages have changed, identify the upstream revision before changing the
pack. These parity checks do not prove the enriched routes are correct: record
links supporting new route details and review those separately.

After `/reload` in WoW, open `/fffbis`, choose the new class/spec, and check a
shared pick, a source-only alternative, an item link, and a detailed route. On
a matching class, confirm the header, bag/quest badges, tooltip warning, loot
and quest alerts, and vendor click protection follow the tracked spec. When
browsing another class, confirm those features still follow the last matching
spec, not the visible list. Reload again to verify the tracked spec persists.
