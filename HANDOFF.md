# FictiveFixesForever handoff

## Start here

**Next task: extend Harvest into a gathering module for Herbalism and Mining.** The user approved the plan below on 2026-12-21. This session ended with planning and this handoff. The Mining expansion has **not** been implemented. Start with the resource and event model, not another general refactor. Keep the name Harvest, the existing module identity, saved-variable names, commands, artwork and workflows. Do not create a second Mining addon.

The Git repository is this addon folder, not the parent `AddOns` folder. Check the working tree before editing. The previous session made extensive changes but did not commit them. Treat the current files as the baseline. Never roll them back to match an older commit or this document.

Keep the main `/fffharvest` frame's appearance unchanged. The user explicitly likes it as it is. Use the themed buttons, borders, opaque backgrounds and grouped controls in `Modules/Inventory/Harvest/UI/Windows.lua` for secondary windows.

Follow the workspace instructions. Never open files named `AGENTS.md` at any depth, including through bulk searches. Stay inside this addon. Do not install software or change bundled libraries without specific approval. Preserve saved data and user edits. Keep private player and account information out of logs, examples and commits.

## Where to work

Paths below are relative to this folder. `README.txt` describes user-facing behavior. `FictiveFixesForever.toc` and `Modules/Modules.xml` define the outer load order. The independent `Modules/Inventory/HerbPanel.lua` supplies craft targets and must load before Harvest.

`Modules/Inventory/Harvest/Harvest.xml` defines the exact script order. Do not alphabetize it. The old flat `Herb*.lua` paths no longer apply to Harvest. Under that directory:

| Folder | Start here |
| --- | --- |
| `Core/` | `Session.lua` holds shared state. `SessionState.lua` manages active time, zones, runs and pauses. `Log.lua` keeps pickup history, filtered views and statistics. `Values.lua` handles pricing. `Lifecycle.lua` handles events and cleanup. `Options.lua` is Harvest-specific, unlike the addon's root `Core/Options.lua`. |
| `UI/` | `Tracker.lua` builds the frame and handles controls. `TrackerDisplay.lua` updates its appearance, layout, values and rows. `Journal.lua`, `Playback.lua`, `Analysis.lua` and `Insights.lua` display reports. `RouteManager.lua`, `RouteCreate.lua`, `RoutePreview.lua`, `Planning.lua` and `Calibration.lua` handle route workflows. |
| `Routes/` | `Route.lua` records movement. `Loop.lua` and `Coverage.lua` plan paths. `Library.lua` owns saved routes and Trash. `RouteLayers.lua`, `MiniTrail.lua` and `Guide.lua` handle overlays and pace comparisons. |
| `Insights/` | `Observations.lua` samples activity. `Encounters.lua` and `Background.lua` manage player detection. `Availability.lua` tracks site visits. `Intelligence.lua`, `History.lua` and `Reports.lua` prepare results for display. |
| `Storage/` | `Storage.lua` manages archives, `Codec.lua` packs records, `Rollup.lua` aggregates older data and `StorageStats.lua` estimates usage. |
| `Visuals/` | `MapPaint.lua` records coverage and draws both maps. `WorldPaint.lua` plans the world map rectangles. This folder also contains the fairy, seasonal artwork, detection shading, reminder circles, guide pointer and textures. |

The wider refactor also touched BiS, Alchemy, the herb bag panel, Gear Deals, Bag Value, tooltip comparisons, leveling reminders, interface helpers and core options. It aimed to preserve behavior while reducing repeated scans, allocations and duplicated callbacks.

## Approved feature: one recording, four views

The user wants to spend an evening gathering everything, then compare professions, filter the same history, and build separate or combined routes. Choosing a view must never destroy the other profession's data. Use one set of events, one session clock, the shared pricing engine and one route library. Keep the design open to more professions later, but **do not add Skinning now**.

| View | Include in session statistics | Inventory and rate labels |
| --- | --- | --- |
| All loot | All existing eligible personal loot, gathered materials, cash and quest rewards. Never count a gathered pickup twice. | Preserve existing All loot display and items/hr. |
| Herbalism | Confirmed Herbalism yields, including supported byproducts. Default for existing herb-only profiles. | Herbs in bags; herbs; nodes/hr. |
| Mining | Confirmed mining yields, including ore, stone, gems and eligible byproducts. | Minerals in bags; materials; nodes/hr. |
| Herbalism + Mining | Union of the two gathering views, not all loot. Exclude unrelated drops, quest gold and cash. | Materials in bags; materials; nodes/hr. |

Keep recording valid personal loot and both professions during an active session, even if the current view hides them. Rebuild the visible counts, recent rows, rolling window, goal, reports and breakdown when the mode changes. Do not start a session on a mode change. A two-hour mixed run worth 120g in herbs and 85g in minerals should show 60g/hr, 42g 50s/hr and 102g 50s/hr respectively, all using the same two active hours. Loot from a mob is not a mining yield merely because it is a gem. Inventory categories describe what is carried, not how it was acquired.

## Implementation order and acceptance criteria

Work through these in order. The suggested data fields below are design guidance, not a claim that they exist. Reuse existing abstractions and keep the whole feature usable before calling it complete.

### 1. Shared resource catalog

- Start in `Core/Values.lua` (`H.IsHerb`, `H.Price`, `H.LootPrice`), `Core/Session.lua` and `Modules/Economy/BagValue.lua`. Harvest currently checks trade goods class 7, subclass 9 for herbs. Bag Value has a separate herb check. Move shared classification to a small common layer loaded before its consumers. Do not broaden `IsHerb` to mean every material; Alchemy still needs a real herb predicate.
- Distinguish herb, herb byproduct, ore, stone, mining gem, other byproduct and processed material. Include Forever-specific herbs such as Stranglevine and Rosecap. Use item IDs and reliable client metadata rather than English names. Do not treat all metal, bars, crafted goods or all gems as mined. Shared items can belong to both catalogs but count only once in combined inventory.
- Learn new resource associations only from reliably attributed gather loot. Keep learned metadata small and separate from location history. Never let a later catalog update rewrite how an older pickup was obtained. Unknown or uncached item data needs a retry, not a silent zero. Keep the setting for clearing observations distinct from clearing knowledge.

### 2. Detect casts and associate loot reliably

- Inspect `Core/Session.lua` (`OnCast`, `OnLootOpened`, `OnLoot`, `OfferStart`, `Pickup`) and `Core/Lifecycle.lua`. Current gathering IDs include 2366, 2368, 3570 and 11993; the fallback uses the localized Herbalism spell name. Confirm actual Mining ranks, spell IDs, localized names and event order on **Forever**, not just another WoW client. `Modules/Leveling/GatherTracking.lua` already knows Find Herbs and Find Minerals, but a tracking aura is not a successful gather.
- Tie personal loot to a successful player gather and its loot window. Handle multiple stacks/messages, auto-loot, rapid consecutive casts, failed or interrupted casts, delayed item info, closing a loot window, and a mob looted just after gathering. Clear stale attribution on pause, stop, disable, zoning and reload. A short time window alone is weak evidence. Never learn a resource from unrelated loot.
- Generalize the optional idle herb prompt to relevant gathering modes. Include all pending yields once on acceptance. Rejection, timeout, Calm, city or disabled prompt must not start tracking. No pre-consent player observations or guessed later coordinates. Keep All loot from auto-starting on unrelated loot, cash or dungeon entry.

### 3. Four view modes and compatible switching

- Replace the two-way UI and boolean branches in `Core/Session.lua` (`H.SetMode`, `ProfileChanged`), `Core/Lifecycle.lua`, `Core/Log.lua` (`H.View`, `H.Filter`, `H.Record`, `H.UpdateStats`), `Core/Values.lua`, `UI/Tracker.lua` and all callers. Consider stable keys `all`, `herbs`, `mining`, `both` and one shared inclusion predicate. Distinguish profile view, stored log format and per-entry origin; they are not interchangeable.
- Preserve old profile behavior: `allLoot=true` maps to All loot; false or absent maps to Herbalism. Respect an already migrated selection. The log's `allLoot` and `filtered` flags describe historical recording capability, not the selected view. Existing gathered entries without a profession are Herbalism. Ordinary old ore/gem loot stays ordinary. Never infer mining from an old item ID alone.
- Update both full settings and quick settings; keep the tracker header shortcut useful for four choices. Check journal, playback, route guide, history comparisons, recent pickups, rolling counts and manual refresh. Switching while paused, stopped or reloading must preserve totals and state. Cache only where invalidation is clear.

### 4. Inventory and valuation

- Reuse `Modules/Economy/Inventory.lua` (`P.ScanBags`, `P.LastBag`) and `Pricing.lua` (`P.Quote`), `MerchantPrices.lua`, Harvest `Core/Values.lua` and `UI/ValueDebug.lua`. Never revert to `NUM_BAG_SLOTS` alone. Scan backpack through `NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS`, using the same slot's ID and stack count. Read bags only in Harvest. Keep Bag Value's separate personal bank and combined totals.
- Count regular free slots plus eligible specialty bags for the selected profession; combined counts each eligible bag once. All loot still counts regular slots. Verify family masks on this client rather than guessing. Keep bound items out of tradeable market values, preserve missing-price indicators, vendor purchase ceilings, separate vendor sell prices and gear-link variants. The Forever Black Lotus ceiling is 500000 copper. Do not cap other resources without reliable evidence.
- Extend the itemized, copyable inspectors so users can reconcile each profession and the union between Harvest and Bag Value. Keep quantities, exact copper, source, raw AH, vendor ceiling and missing values visible. Preserve the manual refresh behavior. Keep Herb Panel and Alchemy Profits specialized for herbs and their existing craft targets.

### 5. Count physical visits, actions and materials separately

- Verify whether Forever veins permit repeated successful mining casts. Design for it regardless. Example: three casts on one vein yield 2 ore, then 1 ore + 1 stone, then 2 ore + 1 Arcane Crystal. Expect **1 node visit, 3 successful actions, 7 items** (5 ore, 1 stone, 1 crystal), not three nodes or seven visits. Multiple drops from one cast must not inflate locations or visit counts.
- Prefer reliable node identifiers if exposed. Otherwise use conservative profession, map, position, timing and departure/revisit evidence. Keep nearby distinct deposits separate. Do not merge herbs and ore just because they share coordinates. Handle unavailable coordinates without fabricating precision. Document limitations. Do not conflate the existing 15-yard route clustering rule with confirmed physical node identity.
- Audit `entry.node`, `entry.gathered`, `newNode`, rolling counts, `Routes/Knowledge.lua` cast grouping, `Routes/Loop.lua`, `Routes/Filters.lua`, `Insights/Availability.lua`, `Observations.lua`, `Routes/Performance.lua` and goal celebrations. Today's code often treats a cast, gathering visit and first item as the same event.

### 6. Sessions, archives and migration

- Store enough per-pickup provenance to distinguish profession, action and node visit after reload. Retain quantities, prices at pickup, timestamps and optional coordinates. Inspect `Storage/Codec.lua`, `Storage/Storage.lua`, `Rollup.lua`, `StorageStats.lua`, archived summaries and `Routes/Knowledge.lua` detached discoveries. Do not assume added fields survive custom packing or aggregation. Test active, archived, optimized and reloaded records, plus legacy data and damaged-page recovery.
- Preserve favorites, Trash, revisions, saved filters, routes, goals, observations, timestamps and historical price snapshots. Old herb-only sessions may lack other loot; show what was recorded without inventing missing data. Avoid bulk unpacking archives on login. Migrate lazily or use backward-compatible readers. Do not wipe or require a reset.

### 7–8. Gathering routes, filters and route families

- Generalize `Routes/Knowledge.lua` (`R.Sources`, `R.EachHerb`, `R.KeepKnowledge`, `R.MergeKnowledge`), `Loop.lua`, `Coverage.lua`, `Library.lua`, `Families.lua`, `Filters.lua` and `UI/RouteCreate.lua`. Store provenance when preserving discoveries after deleting history. Keep geometry separate from resource knowledge.
- Add All resources / Herbalism / Mining selection to route creation and editing, with item icons, search, sorting, per-resource statistics and live matching counts. Allow herb-only, mineral-only and mixed paths. An old saved herb route with **no explicit herb set** must remain herb-only when regenerated. Do not let the current tracker view silently change saved routes.
- Prefer actual deposit types (e.g. Rich Thorium Vein) if the client can reliably identify them. Otherwise label results as observed yields. Arcane Crystal is a yield, not its own spawn. Selecting it should find relevant observed mining sites, not claim a guaranteed crystal. Distinguish confirmed resource locations from inferred yields.
- Preserve source selection, independent duplicates, linked copies, revisions, exclusions at route/family/zone scope, adaptive paths, detection coverage, minimum visits and dynamic price/stock/Alchemy rules. Linked copies share source sessions but own their profession filters. Rebuild only after preview and confirmation. Keep retained discoveries, update reviews, quick switching, map layers and manual edits working. Include new fields in `Routes/Revisions.lua` snapshots and restore.

### 9. Insights and performance

- Extend `Insights/Observations.lua`, `Availability.lua`, `History.lua`, `Intelligence.lua`, `Reports.lua`, `UI/Insights.lua`, `Routes/Performance.lua` and `UI/QuickRoutes.lua`. Keep per-profession yields and action/visit counts available after rollup. Compare gold/hr, nodes/hr, value/node, materials/node, rare yields, zone/time availability and measured route results. Use observed time for encounter rates. Do not duplicate a shared encounter across professions or label passersby as confirmed competitors.
- Keep measured route revision results separate from travel estimates. Historical runs use prices at pickup; current market comparisons use the shared engine. Report sparse or unavailable samples honestly. Expand capture only as needed; do not increase background scanning just because both professions are selected.

### 10. Goals, quick settings and labels

- Add a Tracking picker at the top of right-click crest Quick settings, with all four modes and a current-selection mark. Keep the full settings tabs in sync. `Core/Goals.lua` and `UI/Tracker.lua` should support session gold, a chosen gathered material (herb, ore, stone, rare gem), resource visits, total gathered materials and existing Alchemy plan goals. Retain old herb target IDs, counts and plan selections. Make the debug title, prompt, session totals, filters and user-facing descriptions fit the selected view. Keep long names readable without enlarging the main tracker unnecessarily.
- Preserve Quick settings' theme previews, Back behavior, right-edge fallback and compact layout. Adding controls may require a subview rather than a taller off-screen menu. Keep the two optional statistics rows independent. Retain `/fffharvest`, `/fffroutes` and `/fffinsights`.

### 11. Profession-aware map markers

- Reuse `Routes/RouteLayers.lua`, `MiniTrail.lua`, `UI/RouteMap.lua`, `RoutePreview.lua` and `Planning.lua`. Distinguish herb and mineral sites on mixed previews/overlays (suggestion: green and gold with distinct shapes or labels). Keep route color independent; do not rely on color alone for Greyscale users. Preserve missed/covered indications. Reuse current shared 185-yard default at first. Only add separate profession calibration overrides if actual testing shows different ranges.
- Combined mode records both professions; **it does not enable simultaneous Find Herbs and Find Minerals**. Respect the client's tracking restrictions. Preserve rotating minimap handling, square and round clipping, zoom, optional facing line, theme color and transparency. Do not silently change the player's tracking spell.

### 12. Import/export compatibility

- `Routes/Sharing.lua` currently validates imported resources with `H.IsHerb`. Extend the bounded, compressed, whitelisted format to carry gathering kinds and safe resource IDs. Support old herb shares and new mixed routes. Keep map preview before saving, inactive imports, duplicate checks including Trash, and optional deduplicated knowledge merging. Do not import fabricated yield statistics. Never share player names, raw session identifiers, encounter data, private measurements or character-specific details. Reject malformed input safely.

## Behavior to preserve

- **Sessions:** Start is explicit. First gathered herb can offer to start. Stop/Finish saves history; deleting the active session ends tracking. Manual pauses never auto-resume. Cities block recording and pause automatically. Optional AFK/taxi/inn/idle pauses and opt-in automatic resume overlap. Exclude paused and offline time from clocks, recent rates and observation time. Closing the tracker does not stop recording.
- **Appearance:** Keep ten themes, greyscale, Calm mode, fairy rewards, seasonal crests, independent footer rows, bag icon and goal bar. Calm suppresses optional effects and prompts, not tracking. Left-click crest refreshes prices, right-click opens Quick settings, Shift-right-click opens the valuation inspector. The theme picker stays open until Back. Use shared `H.UI.Dialog` stacking, opaque themed windows and existing spacing, including in new subviews.
- **History and playback:** Older sessions may lack positions. Show their pickup timeline without inventing coordinates or drawing across gaps. Deleting a recording is distinct from deleting a session or a saved library route.
- **Routes:** Saved routes survive session deletion. Trash persists until explicit permanent deletion. Several routes can appear at once, independently of the single pace comparison. Keep world-map trails on the pin layer; the user confirmed this fixed trails disappearing on reopen.
- **Planning:** Original herb locations are separate from editable waypoints. Applying a recommended radius need not move the path. Recalculate proposes a new path; Save commits it. Detection estimates are not confirmed spawn or terrain data.
- **Privacy:** Anonymous encounter counting defaults on. Background friendly-nameplate detection and chat alerts default off. Never persist other players' names or IDs. Restore only settings the tracker changed and respect combat lockdown. No observation is not the same as zero sightings.
- **Storage:** Active sessions stay editable. Validate compressed pages before replacing source data. Preserve lazy loading, favorites, saved routes and Trash. The size budget is soft. The earlier permission to discard one day's data was not standing permission to wipe future history.

## Verification and next steps

The latest quick theme picker change passed `Tests/HerbSession.test.cjs` with Fengari. Earlier focused runs covered pricing, bags, merchant learning, routes, auto-pause and options. This is not a claim that every test ran on the latest tree. The user verified in-game that Harvest and Bag Value agreed on 1,632 herbs worth 4,410,616 copper at their recorded prices after including the fifth equipped reagent bag. Preserve that deterministic fixture. It is not a current market-price guarantee. Mining event behavior, UI layout, combat restrictions and real client performance require in-game checks.

Run only the tests relevant to the next change. `Tests/HerbSession.test.cjs` loads the focused `Tests/Herb*.lua` scenarios. From this addon folder in PowerShell, use the existing global Fengari installation:

```powershell
$root = pnpm root -g
$fengari = Get-ChildItem -LiteralPath $root -Directory -Recurse -Filter fengari |
  Where-Object { $_.Parent.Name -eq 'node_modules' -and (Test-Path (Join-Path $_.FullName 'package.json')) } |
  Select-Object -First 1 -ExpandProperty FullName
if (-not $fengari) { throw 'Global Fengari not found. Do not install without approval.' }
node .\Tests\HerbSession.test.cjs $fengari
```

### Automated checks for this expansion

- Start with `Tests/HerbSession.test.cjs`, which loads Harvest via XML and includes focused `Tests/Herb*.lua` cases. Add mixed scenarios to the harness. Test source attribution, a multi-cast vein, a split yield, two adjacent deposits, a real revisit, a herb alongside a vein, a non-gathered gem, a late loot event and an interrupted cast. Check all four views before/after pause, profile switch and reload, including a two-hour pause.
- Exercise `Tests/BagValue.test.cjs` for matching material valuations across stacks, bag sorting, specialty bags, bank transfers, vendor ceilings and unavailable quotes. Also run affected `HerbPanel`, `AlchemyProfits`, `CoreOptions`, `GatherTracking` and other caller suites when changing shared dependencies. Several harnesses load individual files rather than the full XML; adjust their load order as needed. Use `node .\Tests\<name>.test.cjs $fengari` from the addon root.
- Extend the codec, storage, route families, filters, revisions, performance and sharing cases. Load an old herb-only archive, verify it survives optimization and reload, and check that old routes never silently expand to Mining. Confirm no overlap in the new Quick settings and full settings controls.

### In-game checklist

1. Restart WoW after adding loaded files. Check for Lua errors. Confirm old sessions, goals, routes and preferences survived. Inspect settings and menus in normal, Compact, Calm and Greyscale modes.
2. Use a character with both professions. Gather a herb and mine a vein, including repeat casts and byproducts if supported. Loot a mob and a gold reward. Switch modes while running and paused. Check recent rows, value, clock, visits and goals. Verify prompts, city handling, logout/reload and manual pause protection.
3. Compare carried materials in both debug reports. Sort bags and move a stack to the bank. Confirm no quantity or price drift and no double-counting. Check map circles and map reopening, overlays, Find Herbs/Find Minerals and right-click Routes.
4. Create a mixed master and linked profession copies. Preview, cancel, save, edit, exclude a site, restore a version, remove a source session, and rebuild. Test legacy and mixed sharing between characters. Check Insights, route runs and both Data pages. Confirm background detection restores client settings after combat.
5. Update `README.txt` in player terms and report exactly which automated checks passed and which live checks remain. Do not claim WoW verification from Fengari. No software installation or unrelated addon changes are authorized.
