# FictiveFixesForever handoff

## Start here

The last development pass reorganized Harvest and cleaned up the other addon modules. The next priority is an in-game smoke test, not another rewrite. The previous agent did not commit the refactor. Check the current working tree before editing; the user may have committed or changed files since then. The Git repository is this addon folder, not the parent `AddOns` folder.

Keep the main `/fffharvest` frame's appearance unchanged. The user explicitly likes it as it is. Use the themed buttons, borders, opaque backgrounds and grouped controls in `Modules/Inventory/Harvest/UI/Windows.lua` for secondary windows.

Follow the workspace instructions. Never open files named `AGENTS.md` at any depth, including through bulk searches. Stay inside this addon. Do not install software or change bundled libraries without specific approval. Preserve saved data and user edits. Keep private player and account information out of logs, examples and commits.

## Where to work

Paths below are relative to this folder. `README.txt` describes user-facing behavior. `FictiveFixesForever.toc` and `Modules/Modules.xml` define the outer load order. The independent `Modules/Inventory/HerbPanel.lua` supplies craft targets and must load before Harvest.

`Modules/Inventory/Harvest/Harvest.xml` defines the exact order of the 39 Harvest scripts. Do not alphabetize it. The old flat `Herb*.lua` paths no longer apply to Harvest. Under that directory:

| Folder | Start here |
| --- | --- |
| `Core/` | `Session.lua` for shared state, `Log.lua` for pickup history, `Values.lua` for pricing, `Lifecycle.lua` for events and cleanup. `Options.lua` is Harvest-specific, unlike the addon's root `Core/Options.lua`. |
| `UI/` | `Tracker.lua` is the main frame. `Journal.lua`, `Playback.lua`, `Analysis.lua` and `Insights.lua` display reports. `RouteManager.lua`, `RouteCreate.lua`, `RoutePreview.lua`, `Planning.lua` and `Calibration.lua` handle route workflows. |
| `Routes/` | `Route.lua` records movement. `Loop.lua` and `Coverage.lua` plan paths. `Library.lua` owns saved routes and Trash. `RouteLayers.lua`, `MiniTrail.lua` and `Guide.lua` handle overlays and pace comparisons. |
| `Insights/` | `Observations.lua` samples activity. `Encounters.lua` and `Background.lua` manage player detection. `Availability.lua` tracks site visits. `Intelligence.lua`, `History.lua` and `Reports.lua` prepare results for display. |
| `Storage/` | `Storage.lua` manages archives, `Codec.lua` packs records, `Rollup.lua` aggregates older data and `StorageStats.lua` estimates usage. |
| `Visuals/` | Fairy, seasonal artwork, detection shading and the three `.tga` textures. |

The wider refactor also touched BiS, Alchemy, the herb bag panel, Gear Deals, Bag Value, tooltip comparisons, leveling reminders, interface helpers and core options. It aimed to preserve behavior while reducing repeated scans, allocations and duplicated callbacks.

## Behavior to preserve

- **Sessions:** Herbs and All loot are filters on one recording. Switching filters must not reset the clock, pickups or pause state. Reloads and logout preserve the session without adding offline time. Reset finishes a session. Deleting the active session also resets tracking.
- **History and playback:** Older sessions may lack positions. Show their pickup timeline without inventing coordinates or drawing across gaps. Deleting a recording is distinct from deleting a session or a saved library route.
- **Routes:** Saved routes survive session deletion. Trash persists until explicit permanent deletion. Several routes can appear at once, independently of the single pace comparison. Keep world-map trails on the pin layer; the user confirmed this fixed trails disappearing on reopen.
- **Planning:** Original herb locations are separate from editable waypoints. Applying a recommended radius need not move the path. Recalculate proposes a new path; Save commits it. Detection estimates are not confirmed spawn or terrain data.
- **Privacy:** Anonymous encounter counting defaults on. Background friendly-nameplate detection and chat alerts default off. Never persist other players' names or IDs. Restore only settings the tracker changed and respect combat lockdown. No observation is not the same as zero sightings.
- **Storage:** Active sessions stay editable. Validate compressed pages before replacing source data. Preserve lazy loading, favorites, saved routes and Trash. The size budget is soft. The earlier permission to discard one day's data was not standing permission to wipe future history.

## Verification and next steps

The last pass ran all 13 `Tests/*.test.cjs` files successfully with Fengari, including Core Options. The Harvest harness initially missed `HerbPanel.lua`; it now loads that dependency before the nested manifest. Nested module paths and all three moved textures passed file checks. These checks do not verify actual WoW rendering, combat behavior or runtime performance.

Run only the tests relevant to the next change. `Tests/HerbSession.test.cjs` loads the focused `Tests/Herb*.lua` scenarios. From this addon folder in PowerShell, use the existing global Fengari installation:

```powershell
$root = pnpm root -g
$fengari = Get-ChildItem -LiteralPath $root -Directory -Recurse -Filter fengari |
  Where-Object { $_.Parent.Name -eq 'node_modules' -and (Test-Path (Join-Path $_.FullName 'package.json')) } |
  Select-Object -First 1 -ExpandProperty FullName
if (-not $fengari) { throw 'Global Fengari not found. Do not install without approval.' }
node .\Tests\HerbSession.test.cjs $fengari
```

For the first in-game check after the moves, restart WoW and watch for Lua errors:

1. Open `/fffharvest`. Check the artwork, gather a herb, switch filters while paused, resume and reload. Check the session clock and totals.
2. Open History and Playback. Check window layering, map zoom, pickup markers and a saved session. Open `/fffroutes`, edit a duplicate, cancel, then save. Reopen the world map twice and check both map overlays.
3. Open `/fffinsights` and inspect both Data pages. Try background detection outside combat, then pause and verify the original plate settings return. Check deferred restoration after combat.
4. Check BiS quest badges and vendor protection, Alchemy and Gear Deals, Shift-based bag counts, repeated tooltip comparisons and reminder updates after disabling and re-enabling modules.

No post-refactor in-game results were available when this handoff was written. Record specific failures and reproduction steps before making further changes.
