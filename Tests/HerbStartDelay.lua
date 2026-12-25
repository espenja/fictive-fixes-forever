local m, options, openHerb, loot, herb = ...
local originalTime, elapsed = GetTime, 599
function GetTime() return originalTime() + elapsed end
local delay = options.startPromptDelayMinutes
openHerb(); loot(herb)
assert(not m.startPrompt.shown and not m.pendingHerbs, 'Not now should suppress fresh gathers for 10 minutes')
elapsed=600
openHerb(); loot(herb)
assert(m.startPrompt.shown and #m.pendingHerbs==1, 'The next gather should prompt at the 10-minute boundary')
delay.set(nil,2)
m.startPrompt.cancel.scripts.OnClick()
elapsed=719
openHerb(); loot(herb)
assert(not m.startPrompt.shown and not m.pendingHerbs)
elapsed=720
openHerb(); loot(herb)
assert(m.startPrompt.shown and #m.pendingHerbs==1, 'Use the configured two-minute delay')
m.startPrompt.cancel.scripts.OnClick()
delay.set(nil,0)
openHerb(); loot(herb)
assert(m.startPrompt.shown and #m.pendingHerbs==1, 'Zero minutes removes the wait')
delay.set(nil,10)
GetTime=originalTime
