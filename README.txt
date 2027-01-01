FictiveFixesForever
==================

A personal collection of small fixes and useful features.
Interface versions match the local Baganator manifest used during setup.

Usage
-----
Enable FictiveFixesForever in the character-selection addon list, then log in
or reload the UI. Open Settings > AddOns > FictiveFixesForever, or use /fff
or /fictivefixesforever. Left-click the FictiveFixesForever gear button on
the minimap to open the same settings panel. MiniMapButtonBag Reborn can
collect the button automatically; look for FictiveFixesForeverMinimapButton
in its button manager if it does not appear in the bar.

Expand FictiveFixesForever in Settings > AddOns to see each module's page.
AceDB stores settings in FictiveFixesForeverDB. The Default profile is shared
initially; additional profiles can be managed from the Profiles tab.

Libraries are bundled: no other addon or separate Ace3 installation is required.
Individual features can integrate with other addons, as described below.
The bundled libraries were copied from the local Questie installation.
Their original license notices are retained alongside each library.

Startup report
--------------
After logging in or running /reload, open /fffstartup. The report sorts each
section by time. Use /fffstartup memory to sort by Lua heap change. Press
Ctrl+C to copy the full report. It shows file groups, the gap before core
initialization (including saved variables), and each startup callback.
Disabled modules still load their files but do not run OnEnable.

Memory values show changes in the shared Lua heap, not memory held by each
module after startup. Garbage collection can make a value negative. The
report does not change garbage collection or measure later timers and events.
Keep Warmup's GC setting the same when comparing reloads.

To check what takes up space in the saved file, run this from the addon folder:
  node Tools\analyze-saved-variables.cjs
Pass a path to FictiveFixesForever.lua if the tool cannot find a single copy.
It reads the last saved copy without running Lua or changing the file. The
report groups serialized bytes across all characters and profiles. It does
not print their names or item data. Changes since the last save are not shown.

Saved data and recovery
-----------------------
Open /fffdata or /fff > Manage saved data. Overview estimates the main data
stored for this character and active profile, not the size of the entire file.
Validate checks Harvest archives and saved Herb Panel lists without changing
them. Use Retention to open Harvest options. The soft storage budget can
summarize older detail. Lowering the route limit removes older non-favorite
recordings. Keep backups before changing either setting.

Rebuild indexes recreates derived information from readable sessions. Review
the explanation and click Rebuild now to confirm. It cannot restore missing
or unreadable original records. Let it finish before changing your history.
At login, Harvest checks resumable sessions and restores archived entries to
writable records. A damaged active session stops Harvest rather than starting
over. An unsupported addon database version keeps features off. Do not delete
your history to clear an error. With WoW closed, copy both the SavedVariables
file and its backup before changing versions or restoring a known good copy.

Export Harvest after finishing the session and waiting for maintenance to end.
This private transfer includes sessions, paths, pickups, observations, visits,
price history, discoveries, recovered sites, routes, linked copies, Trash, revisions, route
performance and exclusions. It includes your labels and timestamps. It omits
return reminders, temporary map choices and active session state. Normal
retention still applies after import. It is not a byte-for-byte backup.
To share one route without your history, use Share
one route, then select the route and choose Tools > Export. Export lists copies
Herb Panel lists. Export settings copies portable module preferences, tracker
and goal options, lists, and Alchemy sorting and favorites. It omits character
identifiers, chat cleanup consent, window positions, local retention limits,
merchant quotes and other character-specific history. Imported yields do not
teach the local client to classify new loot as a gathering material. Harvest
learns those items only when you gather them here.

Copy each selected chunk with Ctrl+C. Use Next to save every chunk in order,
one per line. To restore, choose Import, paste one chunk, click Add chunk and
repeat. Preview verifies the complete set before enabling Apply import. Use
only trusted backups. Transfers are limited to 32 MiB of encoded text. Close
the window before applying to discard a preview. Existing records stay intact:

  Harvest skips duplicates and retains conflicting records separately.
  Lists skips matches by name or ID. Rename a list first to avoid conflicts.
  Settings creates a new Imported profile. Choose it in /fff > Profiles.

Background jobs share a 1.5 ms target per frame and pause during combat.
Individual operations such as decoding a legacy block can take longer.

Runtime performance
-------------------
Use /fffperf on to start a fresh recording. Open /fffperf to copy the current
report. Use /fffperf off to stop and show the results, or /fffperf reset to
clear samples without changing the recording state. Recording starts off on
each login or /reload. The report stores totals, not a history of your actions.

Compare the same activity for the same time. Calls, total, average and peak
show how often work ran and how long it took in milliseconds. Some operations
include others, so don't add the times together. Counts show work such as bag
scans, auction lookups and Alchemy row updates. These are not FPS readings.

WhisperMessenger cleanup
------------------------
Off by default. Use Preview cleanup to count affected conversations without
deleting them. When enabled, at each logout or /reload the module permanently deletes
WhisperMessenger conversations below the message minimum, including pinned and
unread chats. Change "Minimum messages to keep a chat" under /fff >
WhisperMessenger cleanup. The default is 5: chats with exactly 5 messages stay.
Set the minimum to 0 or turn off Enable to keep all chats. Separate channel
history is not affected.

Tooltip price difference
------------------------
Enabled by default. Requires Auctionator, which adds the yellow Vendor/Auction
tooltip lines. This module securely hooks Auctionator without modifying it.
Enable Auctionator's Auction tooltip option to see the comparison.

An "Auction - vendor" line appears immediately after Auction, using Auctionator's
coin textures, padding, and stack-count suffix. It uses the exact prices passed
to Auctionator's tooltip functions, including its Shift/stack-price setting.
Positive differences are green with a plus sign; negative differences are red;
equal prices show a yellow zero. Values are gross, before auction cuts or
deposits, and use Auctionator's cached price rather than a live auction query.

For example, a 1s 40c auction price and a 6c vendor price produce +1s 34c per
item, or +24s 12c for a stack of 18. Unknown auction prices, missing vendor
prices, and items for which Auctionator suppresses its Auction line are skipped.

Disable it under /fff > Tooltip price difference. Changes take effect
the next time the tooltip is built. Without Auctionator, the rest of the addon
still works and the module reports that its integration is inactive.

Combat notifications
--------------------
Enabled by default. Entering combat shows red "+Combat" text; leaving combat
shows green "-Combat" text. The outlined text starts 140 UI units above screen
center and scrolls downward 110 UI units over 3 seconds, staying above center
throughout. It stays fully visible for 1.5 seconds, then fades out over the
remaining 1.5 seconds. It does not intercept clicks.
Rapid transitions replace the current message and restart the animation, rather
than stacking overlapping messages. Enabling the module does not emit a message
until the next combat transition.

Disable it under /fff > Combat notifications. Disabling immediately
hides the text and stops its animation. No other addon is required.

Reminders
---------
Under /fff > Reminders, choose Find Herbs, Find Minerals (Mining),
or Off. The gathering reminder appears when your selected tracker is available
but turned off. Below level 60, a separate reminder appears outside combat
if you carry a Cozy Sleeping Bag and its Well Rested buff is missing. A bag
stored in the bank does not count. The bonus XP food reminder appears below
level 60 if you carry usable food and lack an XP-granting Well Fed buff. It
reads English tooltips and shows the food's kill XP bonus and duration.
At level 60, both buff reminders stop; gathering tracking is unaffected.
Bags are checked as their contents change below level 60, even while closed.
Buff reminders pause while the client restricts aura data and resume when it
becomes readable. Gathering tracking reminders stay active.
Reminders can appear together and are hidden while dead or a ghost.

The settings are saved per character. Find Herbs, Well Rested, and bonus XP
food reminders are on by default. The module keeps your previous Gather
Tracking enable setting.

Well Rested quest turn-ins
--------------------------
Off by default. On WoW Forever, enable this per profile under /fff >
Well Rested quest turn-ins. Below level 60, Continue and Complete Quest at
quest givers are disabled while the sleeping bag's Well Rested aura is
missing or cannot be read. Level 60 characters can turn in quests without
the buff. A translucent black panel below the quest dialog explains the Well
Rested requirement and shows how to unlock the turn-in with Shift. Gaining
or losing the buff updates an open dialog. This does not change quest
acceptance, reward selection, or Blizzard's own quest requirements.

For a one-time exception, press and hold either Shift key for two seconds
with the blocked quest dialog open. A message confirms the unlock. This does
not turn the quest in by itself, but quest automation can proceed while it is
unlocked. Releasing Shift after the unlock does not re-lock the dialog. The
guard resumes when you turn the quest in, close the dialog, or switch quests.
Releasing Shift early cancels the hold. Your profile setting stays enabled.

Zygor, RestedXP, and Leatrix Plus can claim rewards without clicking the
button. The module also wraps GetQuestReward while enabled to block those
direct calls at NPCs. It does not guard remote turn-ins, quests completed by
the server without a reward claim, or callers that cached the original API.
If the client reports a blocked UI action involving the guard, disable the
module and reload the UI.

To check in-game, reload and open a completed quest at an NPC without Well
Rested. Verify that Continue and Complete Quest are disabled as applicable,
with a warning panel below the dialog. If you use auto-turn-in, confirm
that it leaves the quest in your log.
Gain Well Rested and verify that the quest can be turned in. Try disabling the
module while an eligible turn-in is blocked; the button should unlock.
With the guard enabled and Well Rested missing, try a short Shift hold first;
the buttons should stay disabled. Hold Shift for two seconds, then release it
and verify the quest is still unlocked. Close and reopen it to check that the
guard is back on.

Questie tracker: show on hover
-----------------------------
Off by default. Requires Questie. Enable it under /fff >
Questie tracker: show on hover. The entire tracker, including quest text and
item buttons, is transparent until the cursor enters its normal screen area,
even if the tracker is locked. The option
does not change click-through, locking, or when Questie shows the tracker.
Disabling it restores normal visibility immediately. No Questie files are
modified.

MiniMapButtonBag Reborn button size
----------------------------------
Off by default. Requires MiniMapButtonBag Reborn. Under /fff >
MiniMapButtonBag Reborn button size, enable the override and set Button size
from 10% to 150%. It scales both the launcher and the expanded buttons,
preserving each button's original scale relative to the others.
While enabled, use this slider instead of MMBB's own size slider. Disabling
the override restores MMBB's current size without changing its saved settings.
Changes that would resize buttons during combat are applied after combat.

Market prices
-------------
Harvest, Farming Insights, Bag + bank value and Alchemy use the lower of
Auctionator's last quote and a known unlimited vendor purchase price for
materials. Black Lotus has a 50g ceiling on Forever: a 5g auction quote values
it at 5g, while a 65g quote values it at 50g. Without an auction quote the
vendor purchase price is a replacement estimate, not a guaranteed sale.
Vendor sell is different: it's the amount an NPC pays you.

Visit merchants to learn prices for unbound trade goods and reagents. Only
unlimited offers available to this character for money alone qualify. Prices
are per item, rounded up to whole copper for bundles. A later visit updates
listed offers. Other prices can be stale until you revisit the merchant.
No merchant or player names are saved. Refresh the panels after shopping.
Crafting costs also consider Auctionator's vendor list. A vendor listing alone
doesn't establish unlimited supply and won't cap inventory valuations.

Harvest
-------
### How Harvest works

Open `/fffroutes` to browse discoveries or plan a route. Use `/fffharvest`
to record a run. A gather can add a site to your map and count toward a
session, but you don't need a session to discover sites.

```text
HARVEST
|
+-- Gather herbs or ore
|   |
|   +-- Saving coordinates and have a map position?
|   |   +-- Yes --> New site? --> Yes: add the location to its zone
|   |   |                     `-> No:  update the visit and yield totals
|   |   |           Both appear in Zone discoveries below.
|   |   `-- No  --> No map location saved for this gather
|   |
|   `-- Recording a session?  /fffharvest
|       +-- No or paused --> Zone discoveries still work
|       `-- Yes --> Tracker: loot, value, time and progress toward goals
|                   |
|                   +-- Pause / Resume --> Keep the same run
|                   `-- Stop --> History
|                                +-- Reports: yields, gold/hour and activity
|                                `-- Playback (if you recorded a trail)
|                                    +-- Replay the path you actually took
|                                    `-- Plan a loop for a zone you visited
|                                        using the whole zone, not one run
|
`-- Routes  /fffroutes
    |
    +-- Zone discoveries: one shared list of sites per zone
    |   |
    |   +-- Browse --> Pick a zone, profession or resource
    |   |              See sites on the map, quantities and visits
    |   +-- Routes > Import --> Optionally merge shared discoveries here
    |   `-- Recover route sites --> Check saved routes, Trash and versions
    |                               Keep missing sites without inventing loot
    |
    +-- Create route --> Start with the zone's discoveries
    |   |
    |   +-- Filter --> Profession, resources, minimum visits or value rules
    |   +-- Skip sites inside zone blocks and this route's blocks
    |   |
    |   `-- Preview --> How close do you want to get to each site?
    |       |
    |       +-- Exact --------> Visit each required location
    |       +-- Conservative -> Use 50% of the detection range
    |       +-- Balanced -----> Use 75% of the detection range
    |       +-- Aggressive ---> Use 95% of the detection range
    |       `-- Custom -------> Use the full range you enter
    |
    |       Check coverage along the entire path, including the return leg.
    |       Adjust points or blocks, then save the route.
    |
    `-- Saved routes
        |
        +-- Show --> World map and minimap, including during combat
        +-- Edit --> Appearance, filters, waypoints or blocked areas
        +-- Copy --> Independent route or linked family member
        +-- Update when you discover new sites
        |   +-- Review update --> Preview changes before applying them
        |   `-- Auto-add sites --> Update eligible unfiltered loops
        `-- Trash --> Restore or permanently delete the route
                      Zone discoveries stay intact.
```

Before deleting older routes, use **Zone discoveries > Recover route sites**
to keep locations that exist only in those routes.

### Tracker and sessions

Press Escape to close the front Harvest dialog. In a text field, Escape may
first cancel the edit or release focus. The tracker stays visible.

Open /fffharvest and click Start to record a session. Drag the tracker to move
it. Close it with x to keep tracking in the background. Stop ends the session
and keeps it in History. Deleting the active session ends it without saving it.
Loot, gold rewards and dungeon visits never start a session on their own.

Harvest remembers successful herb and mining gathers by zone even without
an active session. This includes paused sessions and gathers where you choose
Not now. Turn off "Keep resource coordinates and map cells" to stop saving
these locations. A session records your run for reports and playback.
You don't need to convert old data. Routes read existing mapped pickups,
archived records and saved discoveries. Updating a route no longer limits
it to the sessions you selected when you created it.

A gather that matches your view can offer to start a session. Click Start to
include the pending yields once. Not now discards the offer and pauses new
start prompts for 10 minutes by default. Change "Wait after Not now (minutes)"
in Options > Tracker and appearance. Set it to 0 for no wait. You can still
start by hand. Letting the offer expire after 30 seconds doesn't start the
wait. Harvest doesn't record a trail or player sightings before you accept.
Turn off "Ask to start when gathering" to start only by hand.

Harvest uses the quantity in your personal loot message, including bonus
items, even when auto-loot closes the window before the message arrives.
A Marefoil node can give both Dreamfoil and Marefoil. A Demonsage node can
also give Mountain Silversage. If a second loot window shows another stack
from the same node, Harvest counts that stack without adding a visit.
If a pickup fills one bag stack and starts another, Harvest counts both loot
messages as part of the same gather. When both messages report the same size,
Harvest needs the loot window to confirm the extra quantity.
Herbalism includes Death Lotus, Frilled Lichen, Stranglevine,
Rosecap and herb seeds. Mining includes Heavy Thorium Ore, Pyrite, Bauxite
and Pitchblende. Smelted bars don't count as mining yields.

If a material is missing, type /fffharvest miss just after looting it. Chat
shows the most recent unmatched material since reload. An ordinary creature
drop can also appear here. The command doesn't change your session.

Open Options and choose a Harvest tab: Tracker and appearance, Automatic
pauses, Route recording and detection, Map rings, Fairy and harvest effects,
Farming goals, Data & Privacy, or Harvest storage.

Tracker and appearance has two independent switches, both off by default.
Greyscale keeps your theme's artwork but removes color from the tracker,
pickup effects and theme accents. Custom map colors stay as chosen.
Calm mode hides animations, floating pickups, reward sounds, performance
suggestions, discovery messages and automatic session and route prompts.
Click Start yourself. City pauses, recording, prices and goals still work.
You can review discoveries in Routes. Turn Calm off to restore your choices.
Automatic pauses are optional and off by default. Choose AFK status, taxi
flights, resting areas outside cities (inns), or inactivity for 1 to 60 minutes
(default 5). Moving, casting successfully, fighting or looting resets the idle
timer. The tracker shows why it paused. Enable Resume automatically to continue
when all active conditions clear. Otherwise click Resume when you're ready.
Manual pauses never resume automatically. City-only pauses still end on exit.

Click Pause beside Stop in the header to freeze the clock and ignore pickups
until you click Resume. Options is at the bottom left of the tracker. Major
cities such as Thunder Bluff pause tracking, routes and player observations.
When you enter a city or reload there with an open session, Harvest asks
whether to stop or keep it. Stop session saves it in History. Keep session
resumes tracking when you leave, unless you paused manually. The tracker
shows Paused (city). Use Finish to end a paused session later. Start and
Resume are available only outside cities. Reloads and logins retain
sessions you started, without counting offline time. An active session from
an older version waits for you to click Resume or Stop.
When you end a session, a recap window opens with the tracker's themed crest,
fairy, twinkling stars, and seasonal effects. It respects Calm mode and the
fairy and stars toggle. It shows icons, quantities, and estimated values for
the items in your current tracking view. Use the page buttons or mouse wheel
for longer lists. The recap shows
active time, nodes gathered, zones visited, recorded player encounters, and
progress toward your selected goal. It uses current prices and marks missing
prices. Paused and offline time do not count toward the hourly rate.

Right-click the crest and choose Tracking, or right-click the top-left
shortcut. You can also use Options > Tracker and appearance. Left-click
Show all to see all loot. Click again to return to the last gathering view.
One session records all personal loot, even when your view hides it.
Switching never starts a session.

  Herbalism (default) shows your gathered herbs and their byproducts.
  Mining shows your mined ore, stone, gems and other vein yields.
  Herbalism + Mining shows both professions without other loot or cash.
  All loot includes personal drops, gathered materials, coins and quest gold.

A gem from a creature is loot, not a Mining result. Harvest matches your
successful gathering spell with personal loot from the node. If the
source is unclear, check All loot. All views use the same active time, even
when you gathered nothing for one profession. A two-hour run worth 120g in
herbs and 85g in minerals shows 60g/hr, 42g 50s/hr and 102g 50s/hr combined.
History and playback follow your view. Older sessions show only what they
recorded. Old gathered pickups count as Herbalism, not Mining.
In All loot, Session value and Gold per hour include the estimated value of
both gathered items and other drops, plus coins and quest gold. Cash beside
the item count shows just coins and quest gold. Gathering views count only
your selected gathers. Harvest ignores spending, trades, mail and vendor payments so
selling a drop won't count it twice. It uses vendor prices for grey items,
bind-on-pickup items and quest items. Other items use market prices or a
vendor price if no quote is available. Items shows the breakdown. Items per
hour replaces nodes per hour.

"48 free" means 48 empty slots, not space in partial stacks. Gathering views
include regular bags and compatible specialty bags, counting each bag once.
All loot counts only regular bags. The
label turns red at three free slots or fewer and says "Bags full" at zero.

During a session the expanded tracker shows player encounters and encounters
per hour. These are sightings, not unique players. A player who leaves sight
for a minute can count again. The rate uses only observed time, excluding
pauses, cities and gaps in recording. Off means outdoor recording or anonymous
player encounters are disabled. Compact mode hides this row.

Hover over the crest to see its tooltip above the tracker, or below it if
there isn't enough room above. Click the crest to refresh prices. The
crest pulses as Harvest recalculates values and hourly rates using current
market estimates. This doesn't run an auction scan, reset the session or
change historical pickup prices. It also works while paused or stopped.

Right-click the crest for Quick settings beside the tracker. Under Tracker,
show or hide player encounters and the 15m/hr, nodes or items per hour and
bag space row independently. Hiding a row doesn't stop recording. Compact
keeps its clock. Under Appearance, toggle Calm mode, Greyscale, fairy effects
or floating pickups. Under Maps, toggle the facing line or manage map paint,
rings and reminder circles.
Each theme button previews its colors and crest before you select it.
Theme changes apply immediately. Try several, then click Back to return to Quick settings.
Choose a session goal or turn it off. Use Farming goals to set amounts,
the material or the list. Switching goals keeps those choices. Click either
map ring button to cycle through Off, Visible when farming and Always visible.
Click Map paint to cycle through Off, In session and Always. Click Clear paint in
current area to erase coverage where your character is. Clear all reminder
circles appears just below the paint controls when you have pending reminders.
It removes them from every zone. Choose All settings for the full Harvest
options. Right-click again to close.

Under Quick settings > Maps, turn on Quick drawing tools. Select Brush or
Eraser below the minimap and left-drag on the minimap. Use - and + to change
the brush size. Red marks are Zone blocks, shared by all routes in the zone.
Size 1 marks one cell, 1/384 of the zone width. Hover to preview the selected
brush or eraser footprint. Drag the Size label to move the panel; its
position is saved. Release to save a stroke.
Click the selected tool again to restore normal minimap
clicks. The tools pause in combat and when your map position is unavailable.

Choose Bag value breakdown or Shift-right-click the crest to inspect carried
materials by ID. The report follows your profession view. All loot shows both
professions in the inspector. Left-click the crest to refresh prices.

The tracker normally shows the last ten pickups, newest first. Right-click the
crest and turn on Session summary to show one row per item with its total
quantity and estimated value for the session. Turn on Sort summary by total
value to put the highest totals first. Otherwise, the summary sorts by item
name. Both options are also in Options > Tracker and appearance.
Scroll over the tracker to see more items. The summary follows the current
tracking mode and uses current prices. In All loot, coins and quest gold
appear in Cash and Session value, not in the item list.
The bag total includes materials you already owned, bought or looted from
creatures. It counts shared materials only once. The hourly rate includes all
matching pickups this session, even if you sold them. The 15m rate uses the last 15 active minutes,
or the session so far if shorter. Both use current market prices before fees.
Harvest and Herb Panel include the backpack, regular bags and the equipped
reagent bag. Harvest excludes the bank. Its debug report shows the bag IDs scanned.
It retries items when the client finishes loading their item type. No price
means no known value. A total marked + ? omits unpriced or unidentified items.
Nodes count visits, actions count successful gathers with loot, and materials
count individual items. Three casts on one vein that give five ore, one stone
and one crystal count as one visit, three actions and seven items. Harvest uses
the loot source when available. Without it, repeat casts must be within one
yard and 20 seconds, without starting to move. Close deposits can look alike;
movement, missing coordinates or a long wait can split one visit. The planner's
15-yard grouping is separate. The bag warning turns red at three free slots.

Compact mode
  Click Compact at the bottom right to hide pickup rows and the goal bar.
  The small frame shows session value, gold per hour, the 15-minute rate,
  active time and free slots. Click Expand to return to your previous list view.
  Your profile remembers the layout. Tracking continues in all three views.

Dungeon runs
  When you enter a party dungeon without a session, Harvest offers to start
  one. Click Start to switch to All loot or Not now to skip this visit.
  Starting by hand inside a dungeon also switches to All loot. On exit,
  choose Stop session to see the recap or Keep session to continue tracking.
  If you already had a running or paused session on entry, Harvest keeps
  your view and skips both dungeon prompts. Calm mode hides these prompts.
  You can also turn off "Ask to start and stop dungeon sessions" under
  Options > Tracker and appearance.

  Open History > Runs. To inspect an older session, select it first.
  Entering a party dungeon during a session starts a visit. Leaving or pressing
  Stop ends it. Clicking Start inside a dungeon also starts a visit.
  Returning counts as another visit, even if you didn't reset the dungeon.
  A visit isn't proof of a full clear. Raids don't count. Paused and offline
  time don't count.
  Each dungeon shows average earnings and duration, fastest and slowest times,
  and gold per hour for finished visits. Below that, compare each visit with
  the previous one. Switch to Show all for coins and non-herb drops.

History and pickups
  Click a session to highlight it. Playback, Rename and Delete above the
  list apply to that session. Double-click a row or choose Pickups to see
  its best find and pickups. Totals and hourly rates use prices at pickup.
  Click Delete, then check the name and date above the list.
  Click Delete again to permanently remove the session, its pickups and runs
  from all views and reports. Cancel keeps it. Deleting the active session
  also resets the tracker. Deleting a past session leaves active tracking alone.
  Pickups on the tracker shows every pickup across this character's sessions.
  Each line shows local date and time, zone, quantity and value at pickup.
  A later auction scan won't change these saved prices. Scroll with the mouse
  wheel or use Previous and Next. Herbs (Items for all loot) and Zones sort by
  value or quantity.
  Zones includes travel time unless you pause. The log grows with each pickup.

Session playback
  In History, select a session and click Playback. Play or pause, drag the timeline,
  click a pickup or use Previous and Next. Click Speed to cycle through 1x,
  5x, 10x, 30x and 60x. The totals use prices at pickup and the selected
  tracker filter. Reopen playback to include new pickups from a live session.
  The marker follows your recorded position and switches maps automatically.
  Scroll over the map to zoom in or out around the pointer, up to 8x. Use
  + and - to zoom around the center. Drag to pan. Fit or a zone change shows
  the whole map again. Drag the bottom-right grip to resize the playback
  window. Your profile remembers the size. Right-click the grip to reset it.
  Show full route reveals all pickups on the displayed map. Hover over an icon
  for coordinates, timing and prices. Click it to jump to that pickup.
  Distance is approximate and excludes gaps. Older sessions still have a
  timeline, but no map trail. Some zones don't provide player positions.

  Record farming routes is on by default in Options. It saves positions during
  active sessions, even with the tracker closed. Pauses, loading screens and
  large jumps break the trail. Routes to keep defaults to 20 per character.
  Lowering the limit removes older recordings, not pickup history or saved
  routes. Trash trail moves the recorded path for each zone to Routes > Trash.
  Restoring it creates a saved trail, not a replay. Trashing a live recording
  stops new position samples for that session. Your pickups are still tracked.

Plan a gathering loop
  Choose History > Playback > Plan gathering loop. H marks herbs, M marks
  minerals, and + marks mixed sites. A ! marks a site outside estimated
  coverage. The gold line suggests a shorter trip between sites. The planner
  merges spots within about 15 yards, skips other loot and makes a separate
  trail for each zone. Two spots make a single leg. Three or more make a loop.
  The lines don't account for cliffs, water or other obstacles.

  Playback uses the zones you visited, but plans from all known resources
  in those zones. Rebuild loop includes new discoveries. Click Save to Routes
  to keep a separate copy for each zone.

Zone discoveries
  Harvest prepares the zone list in the background after login or /reload.
  Zone discoveries and Create route share this work. If you open either window
  immediately, it waits for the scan to finish. Scanning pauses during combat.
  Open /fffroutes and click Zone discoveries. Use < and > to switch zones.
  Search by resource name or switch between all resources, herbs and minerals.
  Each row shows distinct sites, quantity gathered and visits. Gathering at a
  known site adds a visit without adding a new site. Click a row to show just
  that resource on the map and see the time and coordinates of its last gather.
  Show all sites clears the selection. No route or active session is needed.
  Route filters, exclusions and painted blocks never delete these discoveries.

  Before deleting old routes, click Recover route sites and wait for the result.
  Harvest checks all zones, including routes in Trash and saved versions.
  It saves missing herb and mining locations separately from the routes. Sites
  within 15 yards of a known site of the same profession count as duplicates.
  You can run recovery again. Closing the window cancels an unfinished scan.
  Recovery skips unverified waypoints. Keep those routes if you need their paths.

  Click Recovered herb sites or Recovered mining sites to see these locations.
  They count toward routes with minimum visits set to 1 and no yield filters.
  A location alone cannot tell you what dropped or how often you gathered there.
  Recovery does not add visits, quantities or prices.

Saved routes
  Click Routes on the tracker or type /fffroutes. The library belongs to this
  character. Previously saved loops appear here automatically. Saved routes
  survive session deletion, recording cleanup and changes to the tracker view.
  Search by name or zone. View previews the path without changing either map.
  Edit changes the name, color, opacity and thickness. Pick a preset or enter
  a six-digit RGB color such as #39B8FF. Duplicate makes an
  independent copy with Manual visibility switched off.

  Every new loop uses Zone discoveries. Other routes do not supply sites.
  To include sites found only in older routes, use Recover route sites first.
  Existing routes keep their paths. Review update keeps an independent route's
  old qualifying stops when no resource rule is active.

  Auto-add sites replaces Base route. In Create route or Edit filters, choose
  All resources, leave filters empty and set minimum visits to 1. Turn on
  Auto-add sites to add new discoveries automatically, even in Calm mode.
  Existing Base routes keep this setting. It doesn't change the planning mode.
  Leave it off to review changes yourself. Filtered, adaptive and linked routes
  use manual review.

  Automatic updates wait for point edits, filter edits and tracked runs to
  finish. They keep manual bends and respect blocks. If no path is available,
  the saved path stays unchanged. Use Review update after fixing the blocks.

  To make a specialized loop, click Duplicate. On the copy choose Edit > Edit
  filters. Select resources and set minimum visits. Use Preview to change
  the planning mode and detection range beside the map.
  Preview the result and click Save filters to rebuild the copy in place.
  Cancel leaves the route unchanged. The copy starts with Manual visibility
  off. Turn it on when you're ready to follow it.

  Rebuilding a standard route replaces its generated waypoints. Manually placed
  anchors stay fixed while Recalculate and Review update remove unused bends
  only when every required location remains covered.
  Harvest inserts a waypoint only when needed to cover a known location at the
  selected detection range. If a clear path cannot cover every location, the
  update is rejected and the existing route remains unchanged.
  It needs at least two distinct matching spots. Harvest now keeps mapped
  discoveries when you delete a session or lose a trail to retention. Saved
  discoveries retain professions, item IDs, names, locations, quantities and gathering times,
  not the deleted trail, player observations or the session name. Locations
  lost before this change can't be recovered from unlabelled waypoints.


  In Create route, choose a zone and click Zone blocks. You can also open
  Edit zone blocks or Edit route blocks on the preview map. Red marks apply
  to every route in the zone. Pink marks apply to this route only.
  The planner skips locations inside either color, even within detection range.
  They don't count as covered or missed. Erase the blocks to include them again.
  Ignore unreachable also skips disconnected areas outside the painted cells.
  Left-drag to paint, right-drag to erase. Release to stop. Use - or + to
  change the brush radius by one map cell at a time. Click Save blocks.
  Scroll to zoom and Shift-drag to pan. Saving zone blocks here or on the
  minimap automatically reroutes crossing paths without hand-edited points.
  For hand-edited paths, preview each detour and click Recalculate this route
  to accept it. Close to decide later in Routes > Review update.
  Blocked routes stay off both maps until you accept a clear path or erase
  the obstruction. If no detour is possible, edit the blocks or waypoints.
  Saving route-only blocks reroutes that path immediately. Recalculate after
  erasing to rebuild a loop from its original sites. Session recordings stay unchanged.

  Route previews overlay discovered map tiles on the zone artwork; unexplored
  areas remain fogged.

  Choose View > Edit points to change the path. Drag a waypoint to move
  it. Shift-click a line to insert a point, then drag it to make a bend.
  Right-click a point to remove it. Scroll to zoom and drag empty space to
  pan. Undo reverses the last edit. Save points updates the saved route and
  both maps. Cancel or Close discards unsaved moves. Editing a preview in
  Create route changes the draft only. Click Save route to keep it.

  Click Create route and choose a zone. Choose All resources, Herbalism or
  Mining independently of the tracker. Older routes stay Herbalism-only until
  you change them. Pick yields to narrow the list. A yield marks
  where you found it: Arcane Crystal isn't a separate deposit or a guaranteed
  drop. Minimum visits counts visits, not casts or stacks.
  Preview, then Save route. Review update includes matching discoveries from
  the whole zone, keeps earlier stops and reorders the loop.
  Review the preview before applying. It keeps the original profession,
  resource and visit filters. Recorded paths do not change.

Route families and discoveries
  Open Routes > Tools beside a saved route. Check the source, resource selection,
  discovery dates, point count, estimated coverage and travel time. Travel
  assumes 14 yards per second without gathering, terrain or loading delays.

  Use Create linked copy to share family exclusions and review updates together.
  A linked copy has its own profession, filters, planning settings, waypoints
  and appearance. Duplicate makes an independent copy.
  Deleting the master permanently makes its linked copies independent.

  A new mapped location can flag a route for review. Harvest checks saved
  sites in the background, so a discovery notice may arrive after the pickup.
  Stop your session to see
  new spots, revisits and affected routes. Choose Later to keep farming without
  changing any paths. Tools > Review rebuild previews just that route. Review
  linked updates previews the linked copies. Review whole family includes
  the master too. Browse the proposed changes and preview their maps. Apply
  all proposed updates saves valid plans and skips unavailable ones. If the
  master update fails, the family update skips its linked copies. Unreadable
  saved discoveries block rebuilds and exports instead of silently dropping
  sites. Closing the review discards all drafts. Rebuilding a trail turns it
  into a loop.

  Tools > Version history keeps the previous five versions per route within
  256 KiB. Preview before restoring. Restore saves the current plan first and
  keeps map visibility, links and measured runs. Shared exclusions aren't
  affected by restoring one route.

Selecting and excluding resources
  In Create route or Edit filters, search by name and click Sort to cycle
  through name, market price, frequency and location count. Each yield shows
  locations, quantity, visits and current unit value.
  Select All, None, Invert or high-value materials (50 silver or more). The live
  summary counts matching resources and sites. Preview compares distance,
  travel time and coverage against your saved route.

  Optional rules intersect: set a minimum unit price or average value per
  gathering cast in silver, choose the top N by price, set a stock threshold,
  or select missing ingredients from your Harvest goal's Alchemy list. The
  inventory scope follows Harvest goals. Check individual materials to include
  them even when they miss the thresholds. Checked materials don't use up
  any of the top N places. Rules run on rebuild, not while riding. Price
  filters skip missing quotes.

  In View, right-click a resource site outside point editing. Choose a reason
  and scope: Route, Family (master and linked copies), or Zone. Rebuilding
  ignores locations within 15 yards. Tools > Exclusions lets you cycle through
  reasons already saved for each scope and remove them. These are skipped
  destinations, not barriers. A connecting line can still cross dangerous terrain.

Quick switching and measured runs
  Right-click Routes on the tracker for the current zone. Select one route to
  show it alone, show or hide all, or restore your saved settings. These choices
  are temporary. Left-click still opens the library.

  Start a Harvest session with route recording enabled, then choose Start run
  for a saved route. Finish run saves the results. Switching routes, leaving
  the zone or changing the tracked revision ends the run. Compare or Tools >
  Performance separates measured results by route and version. Dry time counts
  seconds beyond 90 without a gathered node. Lap timing needs a continuous
  path and a known map scale. Ride through the first waypoint and follow the
  route in order. Travel estimates are not measured lap times.

Sharing routes
  Choose Tools > Export and copy the selected text. On another character,
  open /fffroutes > Import, paste the text and click Preview map. Save to keep
  the route inactive. Older herb shares still work. Mining and mixed shares
  need the updated addon. Merging sites is optional. An imported site is a
  discovery, not a measured yield. Repeating a merge doesn't add the same
  resource twice. Imports check Trash and active routes for duplicates.
  If a filter rule can't run, export shows the error instead of sharing only
  the materials you checked. Fix the rule and export again.
  Shares contain map geometry, planning settings, professions and resource
  IDs, not names, player sightings or session statistics.

  Trash hides a route immediately. Open Trash and click Restore to bring it
  back with its previous settings. Only Delete permanently in Trash erases a
  saved route, and you must confirm the name. Trash never empties itself.

Farming insights
  Open History > Insights or type /fffinsights. Click filters or scroll over
  them to change the selection. Times use the server clock. Click Refresh for
  a new snapshot. All retained history is the default. Use 7 or 30 days to
  compare recent results. Group by profession or observed yield to compare
  actions, visits and value. Both professions share observation time and
  sightings. Rates use observed time, not time spent paused or offline.

  Harvest removes old city observations, site visits and price snapshots from
  Farming insights. It keeps outdoor data from the same sessions, pickups,
  routes and session history. Archived data is cleaned in the background.
  Options > Data & Privacy controls outdoor recording. Recording starts with
  an active session and stops while paused, offline or inside an instance.
  Pause when doing something else: the reports count time without pickups.
  New gathering pickups retain coordinates separately from movement recordings.
  Where possible, the tracker recovers old pickup locations from retained
  trails once. It cannot reconstruct player encounters or old observation time.
  A pickup can also record server time, subzone, tracking state, profession
  skill when available, and the visible route and its revision. With several
  visible routes, the tracker does not guess which one you followed.

  Anonymous encounter recording is on by default. Chat alerts stay off.
  Turn off Record anonymous player encounters to stop counting visible
  nameplates, targets and mouseovers. Party and raid members don't count. A player who
  reappears within 60 seconds counts as a repeat, not a new encounter.
  The addon uses temporary IDs in memory only. It saves counts and your
  approximate location, never other players' names, IDs or coordinates.
  The client controls which units and casts you can see. Sightings aren't a
  census. Changing nameplate settings can affect comparisons. Gathering
  means an observed herbalism or mining cast, not a confirmed successful pick.

  Background player detection is optional and off by default. In Options >
  Data & Privacy, enable it alongside encounter recording to temporarily
  turn on friendly player plates during active outdoor sessions. If friendly
  players already have visible plates, the tracker leaves them alone.
  Otherwise it fades standard friendly player frames without removing the
  units from tracking. Custom or protected plates may remain visible. The
  friendly nameplate switch may also show friendly NPCs, depending on your
  game settings. Pausing, leaving outdoor tracking or disabling the option
  restores temporary settings. Nameplate setting changes wait for combat to end.

  Best zones ranks historical yields at current market prices for
  similar server hours (one hour either side) on weekdays or weekends. Set
  Day and Server hour to override this. The current session is excluded.
  Ranking needs an hour of observations, harvests in at least two sessions
  on two dates, 20 minutes within 30 days, and prices for all matching materials.
  Confidence describes your sample, not guaranteed future earnings.
  Schedule and Competition group by zone, subzone, weekday, hour, route or
  yield. Individual rates include time spent looking without a pickup.
  Live compares the active zone against previous sessions. Optional alerts
  warn once per session after at least 20 minutes of slow gathering.
  Activity shows movement, dry travel, combat, deaths and gathering attempts.
  Prices lists periodic material quotes, not actual sales. Sites shows sampled
  success, time between visits and gathers, and peak nearby player counts.

  In Playback, open Player maps for encounters, gathering casts, factions,
  quiet gathers, competition impact and missed visits. Hover for rates.
  Impact compares gathering rates during busier and quieter observations.
  It cannot prove that other players caused a difference. Unobserved areas
  are not treated as quiet. A pass without a gather doesn't prove the node
  was absent or reveal its respawn timer.

  Use Find Herbs or Find Minerals and set your range to record passes near known
  locations. Older routes with Adaptive enabled still weigh the
  chance of gathering and estimated value per pass. After five sampled passes
  it can skip low-value stops with at most 25% success. Direct gathers without
  a sampled approach don't raise that rate. At least two stops are kept.

  Clear observations requires a second click. It removes Insights data for
  this character, not learned materials, pickups, recordings or saved routes.
  Data & Privacy > Forget learned materials clears extra item associations
  without changing the profession saved on any pickup or removing sites.
  Deleting a session also removes its observations. Turning off a recording
  switch stops new observations of that type; it doesn't erase previous ones.

Harvest storage
  Open /fffinsights > Data. Page one shows estimated saved size, the budget,
  the last successful optimization, addon memory, archive sizes and growth.
  Page two breaks down estimated storage by feature. Memory covers the entire
  addon, not just Harvest. Monthly growth assumes one farming hour per day.
  WoW adds its own formatting to the saved file, so the sizes are estimates.

  Optimize storage runs in small steps outside combat. It also runs after
  loading, ending a session and saving a route. Active sessions stay editable.
  Completed sessions keep a small index for History and compressed details
  that open when needed. Saved routes and Trash also use compact coordinates.
  Path coordinates round to a millionth of the map and times to a millisecond.
  Individual pickups, personal records and known sites remain available.

  Harvest options > Harvest storage sets how long to keep detailed records.
  After 30 days, compatible activity and player observations combine into
  hourly location summaries. Shared records use the longer setting. After
  90 days, site visits combine into location statistics and price quotes into
  daily averages. Older pickup records use stronger compression. These
  summaries cannot be expanded back into the original individual observations.
  Set a period to 0 to skip its age limit. The separate Routes to keep setting
  still controls how many non-favorite movement recordings you keep.

  The default soft budget is 16 MiB per character. At 90% of the target,
  optimization can summarize detail early, even when an age limit is off.
  Set the budget to 0 to disable this. The tracker reports an overage rather
  than deleting favorites, saved routes or Trash. The addon bundles LibDeflate
  by Haoqian He under the zlib license.

Calibrate gathering detection
  Open /fffroutes > Calibrate range. The tracker analyzes recorded turns on
  the way to successful gathers. It also checks new gathers while you farm.
  A turn can mean terrain or a familiar spawn, not necessarily a sighting.
  The addon cannot read the exact moment a new resource dot appears.

  Assign Mark gathering sighting in Key Bindings > AddOns > Fictive Fixes
  Forever. Zoom out and enable Find Herbs or Find Minerals. Press the key when
  a new dot appears, then gather that node within 45 seconds. The next matching
  gather counts. A new mark replaces the old one. Pausing,
  resetting or changing zones cancels it. No need to keep the window open.
  The key works without movement recording if the zone has map coordinates.

  Analyze history refreshes the results. The tracker looks at up to 50 recent
  marked sightings and 200 inferred turns. It rejects isolated outliers and
  prefers at least three consistent marks over estimates from eight or more
  turns. Confidence describes sample agreement, not confirmed game mechanics.
  The recommendation uses the lower quarter of those distances with a small
  margin, capped by the current minimap radius when available. A ~ means
  the visible radius comes from zoom settings. Apply to new routes sets the
  default without changing saved routes.

  For an existing gathering route, zoom out and choose Routes > View > Use
  recommended. This checks the latest measurements and minimap range. Exact
  switches to Balanced. Other modes keep their safety margin. Check coverage,
  then click Save points to keep your path with the new radius. To optimize
  the path again from its resource sites, click Recalculate before saving.
  Cancel discards the preview. Neither choice changes other routes or the
  default. Recorded paths don't have a detection radius.

Gathering detection and coverage
  Use Options > Route recording and detection to set the shared detection
  distance. Minimap zoom doesn't measure it. Herbalism + Mining records both
  professions. It doesn't change your tracking spell or let you use Find Herbs
  and Find Minerals at the same time.

  Under Options > Map rings, set Minimap ring and World map ring independently.
  Off hides the ring. Visible when farming shows it only during a running
  session, not while paused or in a city. Always visible works even when
  stopped. The world map ring follows you on the current zone map
  when your position and the zone scale are available, including in combat.
  Both rings default to 185 yards and use your theme's accent. Set Ring radius
  from 1 to 300 yards. Uncheck Use theme color to pick a custom Ring color.
  Set Minimap ring transparency and World map ring transparency separately,
  from 0% (solid) to 100% (invisible). Both start at your previous ring
  setting, or 15% for new profiles.
  The rings scale with zoom and don't need a route. Zoom out if the boundary
  is outside the map.
  Turn on Show facing line on minimap to aim at a node. Turn your character
  until the line crosses its icon. The line points straight up on a rotating
  minimap. It follows the ring's visibility, color and transparency, stopping
  at the map edge if you zoom in past the ring. It never selects a target.
  Paint explored areas defaults to In session. Choose Always under Options >
  Map rings to also paint while no session is running. In session hides paint and
  stops adding it when you pause or stop the session. Either mode can paint
  with the world map closed. Hidden paint can reappear when painting resumes.
  The brush uses the Ring radius in yards, even when the ring is hidden.
  Change Paint color to set the color and opacity. The default is translucent
  green. Each pass leaves one continuous coat. Paint gets darker only after
  the brush leaves an area and comes back. Standing still adds nothing.
  Paint fade sets how many minutes each coat takes to fade away. With a
  timer, paint expires by age and keeps up to 65,536 cells across all maps.
  Setting Paint fade to zero stops fading and keeps the newest 32,768 cells.
  Large brushes on small maps use larger cells to keep the full brush visible.
  Clear paint in current area clears your character's map, not the map you're
  browsing. Turning the mode off hides the paint and stops recording. Paint
  pauses in combat and needs working map coordinates. Paint does not survive
  /reload.

  World map paint detail defaults to Automatic. It uses Normal (256) on a
  typical map, Performance (128) on small maps and Detailed (512) when
  zoomed in. You can also select a fixed starting detail under Map rings.
  Harvest combines nearby cells using the strongest coat, so thin paths
  stay visible but may look wider. It simplifies crowded parts of the map
  first to stay within 640 world paint textures. Fading uses 32 shades.
  Movement updates world paint up to five times a second. Stored coverage,
  minimap paint, reminders and guidance keep their own detail and timing.

  Use /fffharvest paintstats with the world map open to see stored cells,
  visible and allocated world paint textures, display resolution and whether
  the budget reduced detail. Check cell allocations, evictions and peak brush
  time while moving. Times cover paint work, not the game's total frame time.
  The last world update includes
  its age, time spent planning and updating textures, and how many map
  sections Harvest rebuilt. Large updates run over several frames, aiming
  for 1.5 ms of work per frame. Check the frame count and peak time to see
  the longest slice. Closing the map keeps the last completed measurement.

  Show paint on minimap shows the same trail on the minimap. Turn it off to
  keep paint on the world map only. Paint color applies to both maps, but its
  opacity sets the strength of one world map coat. World map paint opacity
  dims the whole trail after blending overlaps. 100% keeps the original
  strength and 0% hides it without stopping recording or changing the
  minimap. Minimap paint opacity limit caps how
  strong overlapping paint can get on the minimap. It defaults to 12% so
  gathering nodes stay visible. A single pass uses half the limit.

  Shift-right-click the minimap to mark a high-priority spot (red by default).
  Alt-right-click to mark a normal spot. Existing reminders count as normal.
  Use either shortcut inside a circle to remove it. If circles overlap,
  the click removes the one with the closest center.

  The gold pointer above your character has a gem that matches your Harvest
  theme, including Greyscale. Its label shows priority and distance in yards.
  Left-drag the arrow or its text to move both. Harvest saves the position
  separately from the tracker. Turn on Lock arrow under Quick settings > Maps
  or Options > Map rings to let clicks pass through. It starts unlocked.
  It points to the nearest high-priority circle in your zone, then the
  nearest normal one. Turn until the arrow points up to face the target.
  Each circle clears within 25 yards of its center. The arrow switches to
  the next target and disappears when none remain in your zone. If you mark
  a spot underfoot, leave the circle before returning to clear it.

  Both maps show the circles even with Map paint off. Minimap edge arrows
  point to circles outside its range. Set each priority's color under
  Options > Map rings. Harvest saves your character's last 24 reminders
  across reloads. Placement and guidance pause in combat and require map
  coordinates. The screen arrow also needs your character's facing.

  The circle is a distance guide, not a guarantee that tracking will
  reveal every node inside it. It doesn't change route detection settings.
  Try approaching a visible node from outside tracking range. Note how far
  away it is when its icon appears. Repeat and pick a conservative distance.
  A value of 0 keeps new routes Exact. Once you set a range, new loops
  default to Balanced on maps with a known scale. Saved paths don't change.

  In Preview or View, click the mode name to cycle through the choices. Set the
  range in yards by typing, dragging the slider or clicking + and -. Preview
  shows how far the route can pass from each location.
    Exact          Visit every known location. No shortcuts.
    Conservative   Allow half the entered distance.
    Balanced       Allow 75% of the distance.
    Aggressive     Allow 95% of the distance.
    Custom         Use the full number of yards entered.
  The preview uses that allowance to estimate coverage along the whole path,
  including the last leg back to the start. Two points make a one-way trip.
  Exact still shows the entered detection range while editing. Yellow marks
  waypoints. Green marks covered sites. Red marks missed sites. Hide coverage
  hides these dots and the shaded detection band.

  Grey marks saved sites inside blocks. Orange marks unreachable sites in
  disconnected areas. Show ignored toggles both. Blue marks new locations
  that match this route's filters but aren't saved in it yet. Show new toggles
  those markers. Neither switch affects planning or the coverage percentage.

  Turn on Resource icons in the preview or Zone discoveries to see the item
  icons for known herbs and ores. Unknown sites keep their usual markers.
  On routes, icons replace only covered dots. Missed, blocked, unreachable
  and new sites keep their status colors. Both views share the setting.

  A live arrow and the You coordinates show your current location on Harvest
  maps of your zone. The arrow follows your facing when available. It is
  separate from the recorded playback position. Find me centers the route,
  discoveries or block map on you. It zooms in from Fit or keeps your current
  zoom. The marker hides when your position is unavailable or you leave.

  Click Review update in the preview to compare the proposed path with your
  saved route. Save or cancel point edits first. Close the review to keep the
  old route, or apply the update to include new sites. Recalculate path and
  Reset points use only the current route's locations.
  Travel time assumes a 100% speed mount at 14 yards per second without stops.
  Terrain, tracking delays and whether a herb has spawned can affect results.

  For an existing loop, choose View, change the mode or radius, and click
  Recalculate path. In Playback > Plan gathering loop, click Optimize zone instead.
  Check the figures before clicking Save points. Undo or Cancel keeps the
  previous path. Reset points discards manual bends and builds a fresh route
  from saved resource locations. Use measured range uses your calibration.
  Set default range affects future routes only. Outside Exact mode the planner
  checks the entire loop, including the return leg. A resource only needs to
  come within range once, even halfway between waypoints. The planner removes
  redundant bends and straightens turns when that shortens the loop without
  losing coverage or crossing blocks. Manual points stay in place until you
  reset them. Zone-wide and route-only
  blocked areas constrain new stops and detours. Coverage is checked after
  detours; if blocks prevent full coverage, recalculation keeps the old route.
  Older saved routes use their last waypoints as a starting point.
  Review update adds locations and rebuilds the path using its saved
  mode and radius. Duplicate first if you want to keep manual detours.
  Recorded paths aren't recalculated.

Map visibility
  Several trails can appear together. Click World and Minimap separately on
  each row. Click the visibility setting to cycle through these rules:
    Always           Show on the matching map, even when browsing from afar.
    In zone          Only show while your character is in that zone.
    While gathering  Require Find Herbs or Find Minerals to be active.
    Manual           Click the On/Off control below Manual to show or hide it.
    Disabled         Keep the route without showing it.
  Hide all routes temporarily hides the overlays. Settings lets you switch
  either map off for all routes without changing individual choices.
  The minimap shows nearby sections only. It needs your position and the zone's
  size in yards. Routes and optional site letters stay visible during combat.
  Drawing and saving blocks pause until you leave combat.
  Route site letters are off by default on the minimap and world map. In
  Options > Map rings, turn on "Show route site letters on maps" to see H for
  herbs, M for minerals, and + for both. Route lines and route previews stay
  unchanged.

Route analysis and guidance
  In Playback, click Overlay to cycle between the route, nodes, gold, travel
  time, gold per minute, dry stretches, a specific material and route comparison.
  Drag the timeline to a different zone to see its map. Heatmaps use a whole
  session or all retained sessions on that map. Red means higher values.
  Hover for details. Travel time includes recorded stops. Gold per minute
  uses known pickup values and time in each cell, not the whole session.
  Dry stretches turn red after 90 seconds without a pickup in your filter.
  Click the material name to cycle through recorded yields. Compare draws a second
  route in blue. Click its name to switch routes. The stats cover both whole
  sessions, not just the displayed zone.

  Favorite keeps a route outside the retention limit. Removing a favorite
  applies the limit immediately. Follow route on a finished session marks it
  as a favorite and draws its trail on the matching zone of the world map.
  Pace only compares nodes and gold at pickup against the same elapsed time
  without adding the recorded path. You can compare against one session and
  show multiple saved routes. Stop ends that comparison and its temporary
  trail without changing your saved route selections.

Compare farms
  In History, select a past or ongoing session and click Rename. Edit the name above
  the list. Press Enter or click Save. Escape or Cancel discards the change.
  Save an empty name to restore the automatic name. You can also use
  /fffharvest name East route for the current session. Reuse the same name
  for later sessions on that route. Unnamed sessions use the first
  pickup's zone or the dungeon where the session started.
  In History > Compare, choose two sessions. The left column shows A and the
  right shows B. Compare saved values with estimates at today's prices. Cash
  stays unchanged. Choose again to select another pair or refresh prices.
  History > Farms ranks zones by total value divided by total active time.
  Click By farm name to group whole sessions instead. Click Records for today,
  the last seven days, lifetime totals, best fully priced hourly rate, best
  stack and best gathering rate. Click By zone to return to the zone ranking.
  These reports use saved prices. Click Farms again to refresh the snapshot.

Farming goals
  Choose session gold, one gathered material, resource visits, total gathered
  materials or a saved Herb Panel craft list. Material goals exclude ordinary
  loot, even in All loot. The bar estimates time left at your gathering rate.
  It waits for a pickup of each missing herb before estimating a whole list.
  Save craft amounts in /fffherbs, then select the list in Herb session options.
  Open Plan to see your stock, session pickups and what the missing herbs cost.
  Turn on Realm counts for Syndicator's bags and banks on this realm.
  Visit each character's bank to refresh its saved inventory.

Fairy and harvest effects
  Choose a personality, match the theme or pick a color. The fairy investigates
  the cursor, rests on the foliage, and sleeps when you pause. It celebrates
  Black Lotus, completed targets and each 25g of recorded harvest value.
  Floating effects use the whole stack value. Change the gold thresholds for
  the green glow, blue sparkles, purple trail and golden burst in Options.
  Sound for golden bursts and Black Lotus is optional. Turn off Twinkling stars
  and fairy to stop ambient movement. Floating harvests have a separate toggle.
  The seasonal themes are Moonwell, Enchanted Garden, Emerald Dream, Autumn,
  Black Lotus and Celestial. Forest, Frost, Dusk and Ember are still available.

Herb panel and Alchemy profits
------------------------------
Use /fffherbs to track herbs or set craft targets under /fff > Herb panel.
Switch to crafts to compare how many you can make with how many you want.
The count is in crafts, not items. For example, one Shadow Oil craft sells
two oils. The count ignores vials, but the cost includes them. Use Syndicator's realm
counts to include materials stored on your other characters.

Use /fffalchemy to compare Alchemy recipes at every skill level, even recipes
unknown to your character. For recipes that make several items, the sale price
is per item and net profit covers the full batch.
Refresh reads Auctionator's saved prices. Each ingredient uses the cheaper
available price from the auction house or a vendor. Herbs shows market prices
and their source. Click Market for highest prices first, then click again for
lowest first. Herb and Source also sort both ways. Herbs and Crafts remember
separate sort orders. Crafted outputs use auction quotes, never replacement costs.
Net profit includes the 5% auction cut, but not listing deposits.
If a price is missing, check the tooltip for the costs that are known.

Both windows have minimap buttons. If a module is disabled, its button opens
its settings instead. Each profile remembers the window's position and size.

Bag + bank value
----------------
Enabled by default. Requires Baganator and Syndicator. Without Auctionator,
only known merchant and vendor sell prices are available.
A compact control bar attaches above the top center of the backpack window,
leaving room for Baganator's visible bag-slot attachment. It follows bag
layout/skin changes and attachment visibility/height changes. It starts
collapsed; click Expand to show the values above the control bar, or Collapse
to hide them. The choice and any calculated results survive closing/reopening
bags during the current UI session. Expanding never triggers a calculation.
It always values the currently logged-in character, even when Baganator is
showing another character's inventory.

Expand the panel and click Refresh to read live bags and the open personal
bank where supported. Otherwise the bank uses Syndicator's last snapshot.
Opening bags, inventory changes, bank visits and auction scans never recalculate the totals.
The last result remains until Refresh is clicked again (or the UI is reloaded).

Bags, Bank and Combined show item counts and vendor, market and best values.
Without a bank snapshot, Bank and Combined show -- instead of assuming zero.
Compare the bag herb, mineral or material totals with the matching Harvest
view, not the entire Bags row. Materials counts shared items only once.
Click Refresh here and the crest on Harvest to compare current quotes.
Both panels scan live bags and price tradeable materials by item ID. Gear
variants use their item links. Bound stacks don't count toward market value.

Click Debug on the expanded panel to inspect the last successful Refresh.
It opens on Bag herbs and Market. Click those buttons to cycle through
Bag herbs, Bag minerals, Bag materials, Bags, Bank and Combined, or through
Market, Vendor sell and Best. Switching
views never changes the snapshot. Refresh updates it while Debug is open.

Open both debug panels to compare item IDs, counts, unit prices and totals.
Hover over an item to compare its raw auction quote with any vendor ceiling.
Capped means the merchant undercuts the auction. Vendor only means there's
no auction quote. Filter by price source or item category and sort by item ID,
count, unit price or total. Refresh updates the snapshot. Filtering doesn't
change the full total or restrict the copied report.
Stacks with the same ID and price share a row. Different prices stay separate.
Use the mouse wheel or Previous and Next to browse. The bottom totals include
all pages. Items without a price show -- and don't add to the known value.
Drag either panel to move it. Click x or repeat the toggle to close it.

Click Copy text in either panel, then press Ctrl+C. The selected report covers
all pages and lists exact prices in copper without character or realm names.
The text stays fixed while you copy it. Click Back or press Escape to return.

Rows separate items sellable to both vendors and auction buyers, vendor-only
items (including soulbound equipment), and auction-only items with no vendor
value. Counts are individual items, not occupied slots. Auction eligibility
uses each cached stack's bound flag plus Auctionator's static binding checks.
Each row shows vendor and market totals for that category. The Best column
chooses the higher known price for each stack and adds vendor-only value,
without double-counting or assuming that auctioning always beats vendoring.

Market values are estimates before fees and deposits, not guaranteed sales.
Unknown market prices are marked with
an asterisk and counted in the notes; known vendor value is retained. Missing
item or binding data is explicitly excluded and reported. Refresh can request
missing item data, but does not automatically retry; click again after it loads.

Visit the bank to update the cached snapshot, then click Refresh. A missing
bank snapshot is reported rather than silently presented as a complete total.
Both newer personal bank tabs and older bank bags are supported; they are not
counted together. Equipped bags, equipped gear, mail, auctions already posted,
guild banks, warband/account banks, and other characters are excluded.
Disable the panel under /fff > Bag + bank value.

Gear Deals
----------
After /reload, run an Auctionator full scan with Gear Deals enabled, then
type /fffgear or open it under /fff > Gear Deals. Press Escape to
close the window, even while editing a filter. Scan results stay in memory
for 10 minutes after the last full scan, or until you disable Gear Deals,
reload or log out.
Shopping lists still persist. Opening Gear Deals never runs a scan. Both the
default summary scan and listing scans are supported. If a scan completed
before Gear Deals could capture it, run another one; older price history
cannot reconstruct its results.

Gear Deals uses an opaque, textured background and a scrollable layout.
Use Gear results to compare the auction price, vendor value, and net cost
side by side, or Shopping list to review saved leads. Hover over an item
name for its tooltip. Auctionator's default full scan groups auctions, so it
can show the suffix name but not the exact stats rolled on a listing. For
exact tooltips, enable "Use alternate slower scan mode by default" under
Auctionator > Advanced and run a new full scan. Re-add any saved items from
the listing results if you want their exact tooltips in the shopping list.
A negative cost means the vendor value exceeds the
captured price; scan prices are not live listings.
Item names use their WoW quality colors, including named auction variants.
Use Item rarity to select one or more qualities, such as Rare (blue).
Leave them all unchecked to show gear of any rarity.
Resize the window vertically to fit more or fewer results per page. The
range next to Previous and Next shows which results are visible.

Search by name, required character level, gear type, and maximum loss in gold
(0.25 = 25s). Check multiple options under Weapon types, Gear slots and
groups, or Other gear types. For example, check Axes and Swords to see
either type. Gear matches any checked option across the three menus, then
must pass the other filters. Clear gear removes these selections without
resetting the other filters.
Use Items in BiS list to show only gear recommended for a selected class/spec.
It uses all installed sources and alternatives for that spec and combines with
the other filters. It does not change which spec Best in Slot tracks. Choose
All gear to turn this filter off. If the guide specifies a random suffix, the
auction's roll must match; if the summary scan cannot confirm the name, retry
Search with the Auction House open or use a listing scan.
Name search is case-insensitive and accepts partial names, including suffixes
such as "monkey" from the client's auction item-key metadata or item link.
If the client hasn't loaded the variant's name yet, retry Search while the
Auction House is open. Gear Deals doesn't send live auction searches.

The available gear options and stats come from the scan. Select multiple
stats and choose whether gear must have any or all of them. Stats that the
client does not expose as item stats (such as some tooltip effects) cannot
be filtered.
The level fields filter the character level needed to equip the gear, not its
item level. For gear you can equip at level 30, leave the minimum blank and
set the maximum to 30. A minimum and maximum of 0 finds gear with no level
requirement. Gear Deals retains resolved item details for the current scan
until you reload the UI or capture a new scan. If some details are still
missing, searching again can pick up items or variants the client has since
loaded.
Results are ordered by auction price minus vendor sell value, lowest first.
Listing scans show total buyouts and vendor values for the whole listing,
keeping the cheapest buyout for each exact item link and quantity.
Summary scans show a minimum per-item price, not a specific listing. If a
variant cannot be resolved, its required level comes from the base item and
its vendor estimate is labeled "Base vendor"; base stats are not used to
filter an unresolved suffix or item-level variant.
Repeated summary rows for the same resolved variant show only the lowest
matching price. Unresolved rows are grouped separately by item and item level.

Use Add to list to save leads and Shopping list to review or remove them.
The list persists per character across reloads and scans. A saved lead keeps
its original prices and scan time; always verify the current listing before
shopping. Purchases happen manually in another addon: Gear Deals does not
send auction searches, place bids, buy items, or push items to other addons.

Best in Slot (WoW Forever)
--------------------------
Use /fffbis, right-click the FictiveFixesForever minimap gear, or open it from
/fff > Best in Slot. Use Class / Spec beside the guide links in the
header to choose among installed guides. The picker groups specs by class
and highlights the guide you are browsing. Choosing a guide for your own
class saves that spec for this character and tracks its gear. Browsing another
class leaves your tracked gear unchanged. The header shows what is tracked.
Drag the bottom-right corner to resize the Best in Slot window. Its size is
saved per character.
Use − and + beside Content scale in the footer to adjust the contents from
80% to 120% without resizing either window.
Click the percentage to reset to 100%. The setting also applies to How to Get
It and is saved per character.

Search by item name, ID, item link, boss, instance, quest or vendor. Both
/fffbis and /fffloot search guide sources. Try /fffloot Chillhowl or
/fffloot Hyjal Summit. Use at least three letters for a source, or a shortcut
such as UBRS, LBRS, BRD, BD, Scholo or Strat. Matches include quest rewards
and other sources, not just direct drops. Search includes every slot across all
classes and specs, regardless of the guide you are browsing. Each card shows
the spec, class, and gear slot. Items recommended by multiple specs appear
separately with their own ranks and sources. Use Previous and Next above the
list for broad searches. Click a result for How to Get It. Clear the search
with Escape in the field or the Clear button, or click a gear slot to return
to browsing. Searching does not change which spec you track.
For a quick lookup from chat, type /fffbis followed by a name or ID, or type
/fffbis and a space, then Shift-click the drop into chat before pressing Enter.
Item links respect the guide's listed random rolls; an item ID finds all
listed rolls for that item.

Quick find, Recent loot, Instances, Wishlist and Progress replace the gear list.
Click Close to return to your previous slot. With the guide closed, /fffloot
opens a separate search window. Type part of a name or
Shift-click a link. If no item or source matches, it checks item names for a single typo.
IDs and links always use exact matches. Use Up/Down to select, Enter to
inspect, Tab to cycle all classes, your class and your tracked spec, or Esc
to close. An empty query shows recent loot. Under Key Bindings > AddOns >
Fictive Fixes Forever, bind Toggle loot search and Look up the hovered item.
Hover lookup needs a readable item link in the game tooltip.

Recent loot keeps the latest 100 observations per character. Filter by class,
tracked spec, guide matches, received items or items you don't own. Available
means the game exposed the drop, not that it can still be claimed. You may
see a later record when someone receives it. The journal does not save names
of players or chat messages.
Viewed keeps the last 30 items you inspected until you reload or log out.

Open Instances to browse by dungeon, raid and boss or change the source to
quests, crafting, reputation or vendors. Recognized instances are selected
when you enter. Select a location manually if the client uses another name.
The lists reflect published guide sources, not complete boss loot tables.
BiS cards color their source line by category: raids are pink, dungeon drops blue,
quests gold, PvP vendors rose, reputation green, vendors orange, crafts teal and
world drops light gray. Raid-token items with a dungeon quest use amber. Unverified
sources stay gray, so a guess does not look like a confirmed drop.

Click Wishlist in the item details to save a target. Hide excludes that item
for the spec from normal lists and alerts. Use Excluded to restore it. Search,
quest and bag warnings and vendor protection still include hidden items.
Hover over a gear slot check to see the color legend. Green means BiS,
purple means #2, blue means #3, amber means #4, and red means another listed
pick. Unlisted or empty
slots get no check. All guides uses the best listed rank. Select a guide to
see only its ranks. Both equipped rings or trinkets must be listed to show
a check, and the weaker placement sets its color. Only BiS counts as complete.
Progress counts equipped BiS picks, including Wowhead's "BiS / Pre-BiS"
rank. Situational picks don't count as BiS. Rings and trinkets need both
positions filled. Weapon slots follow the equipped weapon type.
Gear cards have an orange border for equipped items and a blue border for
items you own but aren't wearing. Bags uses your current inventory. Bank uses
Syndicator's cached data for this character. Visit the bank to refresh it.
Compare with equipped shows positions in the same guide and slot, not a
predicted DPS or healing change.

Your character's Equipment tab shows ranks for your active talent tree.
Each star sits above its rank. Weapon and relic tags omit the space before
the number to fit above the slot.
Raid ranks take priority over pre-raid ranks. Within each tier, Wowhead takes
priority over WoWTBC.gg. A better Realistic number never replaces a raid rank.

  BiS      Gold star: current raid BiS.
  T1 #3    Purple star: third in the Tier 1 list.
  PRE      Green star: pre-raid BiS.
  PRE #3   Silver star: third in the pre-raid list.
  R #3     No star: third in the Realistic list only.
  SIT      No star: situational pick only.

Numbers show guide order, not DPS differences. Listed means the guide has no
rank for that position. Unlisted means no matching pick. Empty slots have no
tag. For Feral, track Feral Tank in BiS to use the tank guide; otherwise the
tags use Feral DPS. Browsing a different guide does not change these tags.

Click Export IDs in the header to get one comma-separated line for the
class/spec you are browsing, including alternatives from all its guides.
The full list is selected: press Ctrl+C. In Baganator's category editor,
paste beside Add IDs and click Add IDs. Baganator moves matching IDs that
were manually assigned to another category into the selected category.

The All guides view keeps Wowhead's order and ranks first. It then adds
WoWTBC.gg's Pre-Raid, Realistic, and T1 picks. Choose one guide above the cards
to see its published order. WoWTBC views have Ring 1/2 and Trinket 1/2 switches.
Split weapon lists keep their positions from WoWTBC's combined list. Shared
picks appear once in All guides. Rows show one primary rank. Click a row to see
red Wowhead and blue WoWTBC rankings in How to Get It. Wowhead items
on the same guide row share its number and keep its rank.
For Balance, choose Wowhead, then use Slot rankings to switch to Active BiS,
Pre-Raid BiS, or Situational Items. WoWTBC.gg keeps separate T1, Pre-Raid, and
Realistic lists. In WoWTBC T1, pick Offhands to see alternatives for a
one-handed weapon. The main T1 build uses a two-handed staff.
For Feral DPS, Feral Tank, Restoration and all Paladin specs, use T1
for Wowhead's raid builds. Pre-raid switches back. Choose WoWTBC T1 from
the main view for WoWTBC.gg's raid list. Class badges and alerts include
raid picks. Export IDs uses the current view. Search lists shared picks
only once per spec and slot.

For Feral DPS, T1 opens True BiS. Click the build name to switch to
Alternative BiS. Wowhead publishes no separate raid slot rankings for DPS.
In the pre-raid view, choose Wowhead > Slot rankings > Recommended Pre-BiS.
The earlier T0.5 BiS, True BiS and Hybrid BiS pre-raid builds are still available.
For Restoration, T1 > Slot rankings > Phase 1 BiS uses Taldramir, a
staff, so Offhands is empty. The pre-raid view keeps Best Options, Low Effort
and the December 1 rankings. HP means healing power; MP5 means mana per 5 sec.
For Feral Tank, T1 includes Defensive BIS 5pc, Hybrid Offensive BIS 5pc
and Situational Trinkets. Use Wowhead > Pre-Raid BIS for the pre-raid build.
The ranked Slaghide and Atal'ai cards accept any of the six listed rolls;
the pre-raid build specifically shows Slaghide Gauntlets of the Champion.
For Retribution, T1 opens Unsealed Wrath. Click Shockadin to see its
separate rankings and build. Click Unsealed Wrath to switch back. Pre-raid
has two Unsealed Wrath builds (six or four Soulforge pieces) and a Shockadin
build. Look under Relics for librams.
For Protection, T1 has four raid builds: Defensive/Balanced, Standard
Offensive, SoC Offensive and Shockprot Offensive. The pre-raid view has
Pre-Raid BIS and Budget Pre-Raid. Shields are under Offhands. Defender and
Sorcerer recommendations only mark items with the required suffix.
For Holy, choose Overall BiS in the pre-raid view or Phase 1 BiS in the raid
view. Weapons keeps one- and two-handed weapons in the same list. Shields and
frills are under Offhands. The T1 build pairs Felbrand with Evergreen Shield.
WoWTBC numbers show source order, not a DPS rank. For rings and trinkets,
#2/3 means second for slot 1 and third for slot 2; a dash means not listed.
Alt means a backup pick for that list. The Realistic list is intended to leave
out epics and BoE world drops. A pick can be Alt in one list and BiS in another.
WoWTBC.gg-only items show BiS or Alt on the right. Faction variants are labeled.
Item IDs aren't shown on the cards; click an item to get its Wowhead URL.
Scroll the cards to see more picks. The source sits below each item name.
The two Blackrock Depths ring quests also name each faction's chain starter.
Hover over a card to see its tooltip at the left edge of the BiS window.
Equipped comparisons appear to its left when there is room. In tighter space,
they can stack or shrink temporarily. If the left margin is too narrow to keep
text readable, comparisons appear to the right of the hovered tooltip.
Tooltips outside the BiS window are unchanged.
Click a card to fill the Wowhead URL field and open a separate How to Get It
panel. Its title uses the item's WoW quality color. Instructions highlight
quests in gold, referenced items in green, and NPCs, costs and requirements in
blue. Scroll long routes, or close the panel with ×.
It usually opens to the right, switches to the left near a screen edge, and
opens over the item list on narrow screens.
Drag its header to move it. The next item you open after /reload uses the saved
position for that character. Click Pin to keep the panel open when closing BiS;
click Unpin or × to dismiss it while BiS is closed. Click Dock to return it to
BiS and forget the dragged position. Dock reopens BiS if it was closed.
Click the URL field and press Ctrl+A, Ctrl+C to copy the link.
Shift-click inserts the WoW item link into an open chat input when cached.
For random-roll gear, the hover and chat link show the base item unless you
have the recommended roll equipped. The copied URL includes the published
bonus ID when available (for example, Feral DPS's of the Tiger picks).
Blizzard bags, Baganator (including the bank) and quest reward icons show
a short label for items recommended for any spec of your current class:

  T1 (purple)   A Tier 1 guide recommends this item, even as an alternative.
  PRE (green)   Only pre-raid or Realistic lists recommend this item.

T1 takes priority when an item appears in both. The label tells you which
lists include the item, not where it drops or whether it ranks first.
Look for the cyan FictiveFixesForever heading above the rankings in item tooltips.
Wowhead appears first. A T1 row marked Pre-BiS means the raid guide recommends
that item as a pre-raid option. The number is its position in the T1 list.
Choose Tooltip rankings under Window and item badges:
  Current tier only: Show the newest tier for each spec.
  Current tier + PRE summary (default): Also show the best listed pre-raid
  position and its rating. This can come from just one guide.
  All tiers: Always show every source for both tiers.
Hold Shift for full rankings in either compact mode. If a spec has only PRE
recommendations, all three modes show them.

Rank colors follow the number, not the guide's wording: #1 green, #2 purple,
#3 blue, #4 orange, #5 and lower red. Unranked picks are grey. Rings and
trinkets show both slots separately. Quest reward badge borders use the best
position for the displayed tier. Loot and roll alerts use the same colors.
Loot alerts use the newest tier for each spec, so a PRE #1 cannot turn a T1
alternative into a BiS alert. Both labels keep the same vendor protection.
Druid and Paladin item icons also show a matching
spec icon: Cat Form (Feral DPS), Bear Form (Feral Tank), Moonfire (Balance), or
Healing Touch (Restoration) for Druids, or a spell icon for each matching
Paladin spec. Choose its corner and size (6–14 pixels) under
/fff > Best in Slot. Lower-corner layouts hide the class icon to avoid
overlap. Choose Center, Upper-left, or Lower-left to move the tier label.
Hover an item for every matching spec, guide, rank, and warning.
The map's quest list, Blizzard's objective tracker, and Questie's tracker also
mark a quest when one of its rewards appears in any guide for your class.
Quest titles show the highest tier among all choices and guaranteed rewards.
Each reward shows its own tier. You don't need to open the quest first.
Prerequisite quests are not marked unless they give a guide reward themselves.
On the map, the badge sits below the quest marker when there is room. On
compact rows, a smaller badge sits across the bottom of the marker without
changing row spacing. Questie shows `[T1]` or `[PRE]` at the start of the
title so it stays visible on narrow trackers.

Loot alerts work with the browser closed. The game must expose the loot slot
or a group roll to warn you before someone receives an item. Master loot and
unopened corpses may not expose drops. Compatible Blizzard group roll frames
also show a spec and rank. Alerts include accepted quests and personal loot.
WH means Wowhead. PR, R and T1 mean WoWTBC Pre-Raid, Realistic and Tier 1.
Click to inspect, right-click to dismiss or drag to move the stack.

Under /fff > Best in Slot > Loot and quest alerts, click Preview alert to try
it. Adjust size, duration, rank thresholds, sound and specs per character.
Zero seconds keeps the four newest alerts until dismissed. Other players'
awards and item links in chat are optional alerts. Sound uses the SFX channel.
Random-roll badges require one of the suffixes listed by a guide. A guide entry
without a suffix matches any roll. The badge does not use a corner slot.
While a vendor is open, mouse clicks on tagged items in your live bags are
blocked so you can't right-click to sell or pick them up to drag to the vendor.
Close the vendor to move the item; use Repair All instead of clicking the item.
This does not intercept macros, auto-sell addons, or items already on the cursor.
On any class, run /fffbis test to try the badge, warning, and vendor click guard
with Mageweave Cloth, Gothic Shield of Strength, or Heart of Fire. These are not
guide items. Run the same command again or reload to turn the preview off.

Use an available source link button to fill the URL field. Enchants and
separate lower-level gear lists are not included. See
BiSGuideImport.md for the source evidence, audits, and import procedure.

Adding a feature
----------------
Put new feature files in the matching folder under Modules: Economy (prices,
bags, and shopping), Inventory (herbs and alchemy), Interface (display tweaks),
or Leveling (tracking, reminders, and quest turn-ins). Add a Script entry in
Modules\Modules.xml.
Best in Slot owns Modules\BiS; new guides go under its Guides folder by class
and are registered in BiS.xml. Paths are relative to the XML file declaring them.
Module files load before AceAddon initialization; create modules at file scope.
Use a unique, stable name for each module.

Example module structure (not loaded or installed as a feature):

  local _, addonTable = ...
  local Addon = addonTable.Addon
  local Module = Addon:NewModule("Example")
  Module.displayName = "Example feature"
  Module.description = "Describe what this feature does."

  function Module:OnInitialize()
    self.db = Addon.db:RegisterNamespace("Example", {
      profile = {
        -- Feature-specific defaults go here.
      },
    })
  end

  function Module:OnEnable()
    -- Register events or apply the feature here.
  end

  function Module:OnDisable()
    -- Undo the feature's effects, cancel timers, and clean up owned UI here.
    -- AceEvent automatically unregisters events when the module is disabled.
  end

Modules receive AceEvent and AceTimer methods automatically. The core controls
their enabled state using the active profile; do not enable a module manually
from OnInitialize. Feature modules should implement reversible OnEnable and
OnDisable behavior, including combat-safe handling of protected UI.

Optionally assign an AceConfig group table to Module.options at file scope.
It appears below the module's Enable toggle. Option callbacks should access
Module.db.profile dynamically so that switching profiles uses current values.
Handle profile changes/copies/resets in a module when its live behavior needs
to be refreshed beyond simply enabling or disabling it.

Manual validation
-----------------
1. Enable Lua error reporting with /console scriptErrors 1, then /reload.
2. With only this addon and Auctionator enabled, verify there are no Lua errors.
3. Use /fff and the full slash command; both should open its Settings category.
4. Check General and Profiles, then open the Tooltip price difference page.
5. Create or switch profiles, reload, and confirm the selected profile persists.
6. Hover an item with known vendor and auction prices. Verify the difference is
   directly below Auction and matches subtraction of the two displayed values.
7. Hold/release Shift over a stack. All three prices should switch units together.
8. Check an item with no auction data, plus a bound or unvendorable item: no
   misleading difference should appear.
9. Toggle the module and switch/copy/reset profiles. Re-hover the item to verify
   that the module follows the saved enabled state without duplicate lines.
10. Disable Auctionator and reload: the addon should still load without errors.
11. Enter and leave combat: verify red "+Combat" and green "-Combat" each scroll
    downward and fade away. Quick transitions should restart cleanly.
12. Disable Combat notifications while its text is visible: it should disappear
    immediately and stay inactive until re-enabled.
13. Enable Baganator, Syndicator, and Auctionator, and open bags. The compact bar
    should appear above them without calculating anything. Expand, then Refresh.
14. Check stack counts and arithmetic with one unbound item and one soulbound
    vendorable item. The latter must contribute only to the vendor-only row.
15. Visit the bank once, close it, and Refresh while away. Cached personal bank
    items should be included. Opening/closing bags or looting must not refresh.
16. Move the bags, switch bag layouts/skins, and toggle this module: the panel
    should follow the active backpack and disappear when hidden/disabled.
17. Show/hide Baganator's attached bag slots: the bar should leave room for them.
    Collapse/expand and reopen bags: results should remain without recalculation.
18. On a druid, open Winterfall Activity in the quest log and at the quest NPC.
    Earth Warder's Gloves should show PRE with a Druid icon in both places.
    Select rewards normally. Then switch to an unrelated quest and check that
    its reward icons aren't tagged.
19. Before opening the quest details, check that Winterfall Activity has PRE
    below its question mark in the map quest list. Hide quest objectives in
    the log and check that a smaller badge fits on the marker without moving
    the next row. Open quest details and close the map with Esc, including
    during combat. Check that no protected action is blocked. Track
    the quest in Blizzard's tracker, then in Questie, where `[PRE]` should
    appear before the title. Track an unrelated quest; it should not be tagged.
20. After /reload, accept a quest with a guide reward on a druid. Check that
    the quest notice names the tier, quest and reward. At turn-in, claim the
    tagged item and check for a single large notice and loot chime. On a different
    quest, choose a non-guide reward; there should be no claim notice. Check
    that guide items you loot still alert, but a party member's loot doesn't.
21. At 120% content scale, check that Wowhead link, WoWTBC.gg link, and
    Class / Spec share one row. Open Class / Spec and check that Druid and
    Paladin headings and the highlighted spec are visible. Click outside to
    dismiss it, then reopen it. Choose Feral DPS, open Wowhead > Slot rankings >
    Recommended Pre-BiS, and check that Eye of
    Rend is the head pick and Cutthroat's Signet and Don Julio's Band are in
    Ring 1 and Ring 2. On a non-druid, check that the guides can be browsed
    without enabling their bag badges, quest notices, or vendor protection.
    For Restoration, compare Wowhead > Low Effort (Bad Hat) with WoWTBC
    Pre-Raid (Living Crown) and Realistic (Devout Crown). Check the HP and MP5
    trinket ranks and the Offhands slot.
    For Feral Tank, check Wowhead > Pre-Raid BIS > Hands for the Champion roll,
    then switch to Situational Trinkets. Compare WoWTBC Pre-Raid and Realistic
    on Shoulders: Feralheart Pauldrons vs. Premier Dragonhide Spaulders.
    In Feral Tank > 2H Weapons, verify Defensive and Offensive are shown in
    full. Drag the bottom-right corner in both directions at 120% content
    scale; check that the list reflows without changing the text size. Reload
    and check that the window keeps the new size.
    Click Export IDs for two specs. Copy a list, paste it next to Add IDs
    in a Baganator category, and confirm that matching gear appears there.
    From Balance Druid, search for Spellweaver's Turban. Check for cards
    labeled Balance Druid and Retribution Paladin, and open each route.
    Clear it and confirm the previous slot and source filter are restored.
    In Feral Tank, Shift-click Ebonhold Leggings into /fffbis and confirm
    that the old cards disappear and the search reports no matches.
    For Retribution, compare the Soulforge Breastplate in the 6-set build
    with Timbermaw Tunic in the 4-set build. In Relics, compare WoWTBC Pre-Raid
    (Libram of Fervor) with Realistic (Libram of Law for 50 Reals).
    For Protection, compare The Immovable Object in Wowhead > Pre-Raid BIS
    with Draconian Deflector in Budget Pre-Raid. Switch to T1 and
    check that Bulwark of Lost Seasons is the first shield.
    For Holy, compare Overall BiS > Shoulders (Horde Lamellar) with Slot
    rankings > Shoulders (Alliance Luminous). Check Weapons, then compare
    the WoWTBC Pre-Raid and Realistic picks for Offhands.

Runtime checks:
Start /fffperf on and gather in a zone with a saved route. Compare the first
pickup with later ones. Historical work should run in the background, not in
the pickup handler. Aim for less than 1 ms per ordinary pickup or paint sample
and 1.5 ms for shared background work. These are targets, not guaranteed frame times.
Use /fffperf reset before changing the tracker theme. A theme change alone
should not scan bags. Close Alchemy and check that hidden rows stop updating.
Try one session, several sessions and a long history. Use /fffperf off when
finished. Check for Lua errors after switching profiles and after /reload.

Alchemy profits validation:
Enable the module and Auctionator. Check that crafts show their sale price, cost,
net profit, and compact material rows. Search for a craft and ingredient using a
partial name or a small spelling error. Click the craft-name header to switch
between A-Z and Z-A. Click the net-profit header to switch between highest and
lowest profit. Toggle Favorites on top and confirm favorite crafts move first.
Switch to Herbs and back. Favorite a craft and herb, reload, and confirm both
favorites and the checkbox setting persist. Resize the window and check that
both the mouse wheel and the scrollbar reach the last row in Crafts and Herbs.
Switch between profiles with different window positions and sizes. Check both
windows after copying or resetting a profile and after disabling and re-enabling.
Hover a recipe near each screen edge and confirm its detailed tooltip appears
outside the panel on the side with room, staying on-screen when neither side fits.

Window launcher validation:
Click the Herb panel and Alchemy profits minimap buttons. `/fffherbs` opens the
Herb panel, and `/fffalchemy` opens Alchemy profits. Close each window with `x`
and reopen it from its minimap button or slash command. Collapse the Herb panel,
close it, reopen it, and confirm it remains collapsed.

Settings rendering and client-specific behavior require verification in WoW.

Automated validation
--------------------
With Node.js, the local Auctionator addon, and an existing Fengari installation:
  node Tests\CoreOptions.test.cjs <path-to-installed-fengari-package>
  node Tests\Startup.test.cjs <path-to-installed-fengari-package>
  node Tests\Database.test.cjs <path-to-installed-fengari-package>
  node Tests\Items.test.cjs <path-to-installed-fengari-package>
  node Tests\HerbPanel.test.cjs <path-to-installed-fengari-package>
  node Tests\HerbSession.test.cjs <path-to-installed-fengari-package>
  node Tests\AlchemyProfits.test.cjs <path-to-installed-fengari-package>
  node Tests\MBBButtonScale.test.cjs <path-to-installed-fengari-package>
  node Tests\QuestieTrackerHover.test.cjs <path-to-installed-fengari-package>
  node Tests\TooltipPriceDifference.test.cjs <path-to-installed-fengari-package>
  node Tests\CombatNotifications.test.cjs <path-to-installed-fengari-package>
  node Tests\GatherTracking.test.cjs <path-to-installed-fengari-package>
  node Tests\WellRestedQuestGuard.test.cjs <path-to-installed-fengari-package>
  node Tests\BagValue.test.cjs <path-to-installed-fengari-package>
  node Tests\GearDeals.test.cjs <path-to-installed-fengari-package>
  node Tests\BalanceDruidBiS.test.cjs <path-to-installed-fengari-package>

To audit the Wowhead snapshot, save the guide's page source (HTML) and run the
BiS test with `--guide <path-to-html>` after the Fengari path. It checks every
ranked row, source, ID, name, faction, paired reference, and Reals price.
The Balance audit also checks Active BiS, Pre-Raid BiS, and Situational Items.
Run the test without an audit option to check addon behavior separately.
For WoWTBC.gg, save the published data from
https://wowtbc.gg/page-data/warcraftforever/bis-list/balance-druid/page-data.json
and use `--wowtbc <path-to-json>` instead. It checks Pre-Raid and Realistic
placements, plus T1 where published, with their alternatives and sources.
For Feral DPS, use --feral-guide with the Wowhead Feral guide HTML and
--feral-wowtbc with the Feral page-data JSON linked in BiSGuideImport.md.
For Restoration, use --resto-guide with the December 30 Wowhead snapshot and
--resto-wowtbc with its own snapshot. The Wowhead audit includes the Phase 1 slot
rankings, all three gear sets, token references, the faction pair, and Reals prices.
For Feral Tank, use --tank-guide with all three Wowhead Gear panes loaded and
--tank-wowtbc with the page-data JSON. See BiSGuideImport.md for snapshot steps.
For Retribution, use --ret-guide with all five Wowhead Gear panes loaded and
--ret-wowtbc with the page-data JSON linked in BiSGuideImport.md.
For Protection, use --prot-guide with all six Wowhead Gear panes loaded and
--prot-wowtbc with the page-data JSON linked in BiSGuideImport.md.
For Holy, use --holy-guide with the rendered Wowhead guide and --holy-wowtbc
with the corresponding page-data JSON.

The package path can be omitted if Node can resolve "fengari" directly.
Tooltip tests execute Auctionator's actual tooltip functions and money/count
formatters. Combat tests check event-driven messages, animation setup/restarts,
and cleanup. Bag value tests cover cached inventories, binding classification,
stack totals, partial prices, manual-only refresh, and panel lifecycle.
These tests use mocked WoW APIs. Fengari uses Lua 5.3, so these checks do
not replace testing in WoW's Lua runtime.
