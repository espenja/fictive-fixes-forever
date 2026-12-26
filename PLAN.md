# FictiveFixesForever plan

Focus on Herbalism and Mining for Harvest, and Alchemy for crafting. Keep one addon and one repository. Do not build a general professions addon or add other professions. Keep existing lists, commands, pricing rules and saved data compatible.

## Batches 1–5 — implemented

The affected Fengari suites passed. In-game validation is still open. Collect feedback during normal play rather than scheduling a separate performance test.

1. Protect active and resumable sessions. Keep confirmed gathers tied to the original time, position and session. Keep the tracker, Insights and route discoveries consistent, even when item data arrives late. Never report a new site from incomplete history.
2. Fix lifecycle and memory issues. Release unused reports and auction snapshots. Stop inactive callbacks and avoid repeated bag and tooltip work. Keep BiS history, badges and visible results in sync.
3. Share background processing and item requests. Give long jobs one frame budget and pause them in combat. Cancel work when its owner closes or becomes inactive. Keep normal gathering independent of archive size.
4. Protect saved data. Version changes, validate before writing, recover writable session data and rebuild derived indexes from original history. Never replace unreadable data with an empty record.
5. Add database management and Harvest transfer. Show storage use, validation results, repair choices and retention settings. Preview imports before applying them. Keep route sharing separate from backups. Never silently replace existing records.

## Batches 6–11 — planned, not started

Resume at batch 6. Keep each batch usable on its own. Address any reports of lost data or incorrect gathering counts before adding features. Do not commit changes unless explicitly asked.

### 6. Shared UI components

Start with the recipe and herb views in `Modules/Inventory/AlchemyProfits.lua`. Extract only the controls the planner will also use. Keep pricing and recipe logic outside the controls.

- Share window movement, resizing, saved positions and close behavior. Reuse the native scrollbar and the existing pool of visible rows.
- Support wrapped material text, sortable headings, search, favorites, item tooltips and money formatting. Keep each view's sort order separate.
- Invalidate row heights when the available width changes. Scrolling and resizing must not fetch new prices. Cancel pending UI updates when the window closes.

**Done when:** `/fffalchemy` still reaches the last row by wheel and scrollbar after resizing or filtering. Market sorts both ways, missing prices stay last within each group, and hidden windows do not update rows.

### 7. Alchemy crafting planner

Add a Planner view to `/fffalchemy`. Use `AlchemyCatalog.lua` as the recipe source and existing Herb Panel lists as the starting point for saved targets. Do not create a second list that players must keep in sync.

- Let players add several recipes, change quantities, remove entries and save or reopen named plans. Identify recipes by spell ID when multiple recipes make the same item.
- Label desired item quantities and craft counts separately. Round up to whole crafts, show surplus output and combine shared reagents across recipes. Show tools and stations separately from consumed materials.
- Preserve existing list IDs and quantities. Old targets count crafts, not items. If the saved format changes, update migrations, `/fffdata` validation and list transfer in the same batch.

**Done when:** requesting three Shadow Oils schedules two crafts and shows one surplus oil. An existing target of three crafts still means six oils. A multi-recipe plan survives reload and export/import without changing quantities.

### 8. Inventory-aware material requirements

Add a materials view for the selected plan. Use `Modules/Economy/Inventory.lua` and the existing Syndicator integration instead of scanning separately for each recipe.

- Show required, owned, allocated and missing quantities per material. Default to bags. Let players include the current character's bank and supported realm inventory explicitly.
- Label live counts and cached snapshots. Never add the same bags or bank twice. Distinguish an unavailable source from a confirmed count of zero.
- Allocate stock once across the whole plan. Combine bag notifications and refresh visible results only. Keep the plan usable without Syndicator.

**Done when:** two recipes needing ten of the same herb in total, with six in bags and two in a known bank, show four missing with bags alone and two with the bank included. An unavailable bank does not appear empty.

### 9. Alchemy craft-versus-buy calculations

Use `Modules/Economy/Pricing.lua` for auction quotes, vendor prices and sale proceeds. Add a shopping list for the shortfall from batch 8. Never buy, sell or craft automatically.

- Compare buying an intermediate with making it from available Alchemy recipes. Account for batch sizes, shared inputs, surplus and already allocated materials. Stop circular conversions and explain when no reliable comparison is possible.
- Show cash required separately from the replacement value of all consumed materials. Owned herbs reduce cash needed, not economic cost. Show net sale proceeds after the auction fee, economic profit and return on cost. State whether surplus is included in proceeds.
- Show the quantity, price source and estimated spend for each purchase. Keep unknown prices visible and mark incomplete totals. Do not treat missing quotes as free materials or guaranteed sales.

**Done when:** changing an intermediate's price can change the recommendation. A fully stocked plan can require zero cash and still show a loss. Missing quotes, shared ingredients and circular conversions cannot generate false profits.

### 10. Herbalism and Mining target integration

Add **Farm missing materials** to the planner. Feed eligible shortages into Harvest's existing plan goals rather than copying quantities into independent targets.

- Use `Modules/Economy/Resources.lua` to separate gathered herbs and minerals from vendor goods, processed materials and other purchases. Respect the selected inventory sources and craft-versus-buy choices.
- Match shortages to known sites and saved routes for Herbalism, Mining or both. Explain which materials a route covers and which have no known sites. Never present an unverified site as confirmed.
- Update remaining targets as inventory changes. Do not start a session, switch routes or overwrite an existing goal without an explicit action. Leave the shopping list usable when Harvest is disabled.

**Done when:** gathering a required material reduces the same shortage in Harvest and the planner without counting loot twice. Vials never become gathering targets. Editing, completing or deleting a linked plan leaves no stale goal.

### 11. UI consistency and final integration

Apply the proven batch 6 controls where they simplify Herb Panel, Harvest and Gear Deals. Migrate one window at a time. Preserve each window's shortcuts, saved placement and specialized behavior.

- Align search, sorting indicators, scrollbars, item links, tooltips, money formatting, missing-data labels and refresh status. Keep layouts readable at small sizes and different UI scales.
- Reuse `Core/Items.lua` and `Core/Work.lua` for delayed item data and long jobs. Cancel obsolete work on close, profile change or disable. Keep profiling opt-in.
- Update `README.txt` with the finished workflow. Use normal-play reports to decide whether minimap rendering or other hot paths warrant further changes.

**Done when:** a player can reopen a saved plan, check stock, compare costs, choose a route and return to updated shortages without re-entering targets. Verify profile switching, reload, missing dependencies and disabled modules across that workflow.

## Release checks

Use the affected Fengari regressions, including reload, archive damage, metadata delays, disabled settings, cancellation, duplicate imports and rollback. In WoW, check an active session through a reload, switch profiles, and compare both harvest modes with Insights. Check exports on a separate test character before relying on them for recovery. Keep a separate copy of SavedVariables with the game closed. Live frame time and memory checks happen during normal play.
