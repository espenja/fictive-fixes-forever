-- One gathered Dreamfoil, two pieces of ordinary cloth, and gold share this session.
local H, m, options = ...
local panel, goals = m.panel, options.goals.args
local before, log = m:Seconds(), m.log
local goal, count, target = goals.goal.get(), goals.goalCount.get(), goals.goalHerb.get()
local function Set(key, value) goals[key].set({key}, value) end
panel.mode.scripts.OnClick(panel.mode, "RightButton")
local quick = panel.quickSettings
local picker = quick.modePicker
assert(quick.shown and picker.shown and picker.choices.herbs.text == "[x] Herbalism")
picker.back.scripts.OnClick()
local edge = 0
for _, key in ipairs({"trackerHeading", "mode", "summary", "summaryByValue", "encounters", "stats", "goal",
    "appearanceHeading", "calm", "greyscale", "lights", "notices", "theme",
    "mapsHeading", "minimap", "world", "facing", "lockGuide", "drawingTools", "paint", "clearPaint", "breakdown", "options"}) do
  local row = quick[key]
  assert(-row.y >= edge, key .. " overlaps the preceding row")
  edge = row.height - row.y
end
assert(edge <= quick.height)
quick.mode.scripts.OnClick()
picker.choices.mining.scripts.OnClick()
assert(not picker.shown and options.mode.get() == "mining" and panel.bagLabel.text == "Minerals in bags")
assert(panel.empty.shown and panel.total.text:find("0 materials"))
panel.mode.scripts.OnClick(panel.mode)
assert(options.mode.get() == "all" and panel.mode.text == "Show mining")
panel.mode.scripts.OnClick(panel.mode)
assert(options.mode.get() == "mining" and panel.bagLabel.text == "Minerals in bags")
Set("goalCount", "2")
quick.goal.scripts.OnClick()
quick.goalPicker.choices.nodes.scripts.OnClick()
assert(panel.goal.amount.text == "0 / 2" and not goals.goalCount.hidden())
quick.mode.scripts.OnClick()
options.mode.set(nil, "both")
assert(picker.choices.both.text == "[x] Herbalism + Mining" and picker.choices.mining.text == "Mining")
assert(panel.goal.amount.text == "1 / 2" and panel.bagLabel.text == "Materials in bags")
picker.choices.all.scripts.OnClick()
assert(panel.mode.text == "Show both")
panel.mode.scripts.OnClick(panel.mode)
assert(options.mode.get() == "both" and panel.bagLabel.text == "Materials in bags")
panel.mode.scripts.OnClick(panel.mode)
quick.goal.scripts.OnClick()
quick.goalPicker.choices.materials.scripts.OnClick()
assert(m.quantity == 3 and panel.goal.amount.text == "1 / 2" and not goals.goalCount.hidden())
Set("goal", "herb")
local names = goals.goalHerb.values()
assert(names[13463] and names[2770] and names[2835] and names[12363] and not names[4338])
Set("goalHerb", 12363)
assert(panel.goal.amount.text == "0 / 2")
Set("goalHerb", 13463)
assert(panel.goal.amount.text == "1 / 2")
quick.mode.scripts.OnClick()
picker.choices.herbs.scripts.OnClick()
assert(m.log == log and m:Seconds() == before and panel.bagLabel.text == "Herbs in bags")
Set("goal", goal)
Set("goalCount", count)
Set("goalHerb", target)
quick:Hide()

-- Only the active session's time and rate change each second.
m:ShowJournal("Sessions")
local j = m.journal
local summary, seconds = H.Storage.Summary, m.Seconds
local reads = 0
H.Storage.Summary = function(...)
  reads = reads + 1
  return summary(...)
end
m.Seconds = function() return before + 1 end
m:Tick()
assert(j.rows[1].detail.text:find(H.Clock(before + 1), 1, true) and reads == 0)
m.Seconds, H.Storage.Summary = seconds, summary

local free = C_Container.GetContainerNumFreeSlots
local slotReads = 0
C_Container.GetContainerNumFreeSlots = function()
  slotReads = slotReads + 1
  return 17, 0
end
panel:Hide()
m:QueueBagRefresh()
m:QueuePriceRefresh()
m:Refresh()
assert(slotReads == 0 and not j.shown)
panel:Show()
assert(panel.space.text == "17 free")
C_Container.GetContainerNumFreeSlots = free
m:ShowJournal("Pickups")
