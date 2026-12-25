local panel, options = ...
local quick=panel.quickSettings
local height=panel.height
local slots,free=C_Container.GetContainerNumSlots,C_Container.GetContainerNumFreeSlots
local reads=0
local function Count(fn)
  return function(...)
    reads=reads+1
    return fn(...)
  end
end
C_Container.GetContainerNumSlots,C_Container.GetContainerNumFreeSlots=Count(slots),Count(free)
quick.encounters.scripts.OnClick()
assert(not panel.encounters.shown and panel.height==height-19 and panel.recent.shown)
quick.stats.scripts.OnClick()
assert(not panel.recent.shown and not panel.space.shown and not panel.nodes.shown and not panel.bagIcon.shown)
assert(panel.height==height-38 and not panel.statsDivider.shown)
quick.encounters.scripts.OnClick()
assert(panel.encounters.shown and panel.height==height-19 and panel.statsDivider.shown)
quick.stats.scripts.OnClick(); assert(panel.height==height and panel.bagIcon.shown)
quick.goal.scripts.OnClick(); quick.goalPicker.choices.none.scripts.OnClick()
assert(not panel.goal.shown and panel.height==height-44)
quick.goal.scripts.OnClick(); quick.goalPicker.choices.herb.scripts.OnClick()
assert(panel.goal.shown and panel.goal.amount.text=='5 / 10' and panel.height==height)
local previous=options.theme.get()
quick.theme.scripts.OnClick()
assert(options.theme.get()==previous and quick.themePicker.choices.autumn and quick.themePicker.choices.frost)
quick.themePicker.choices.ember.scripts.OnClick()
assert(panel.crestKey=='ember' and options.theme.get()=='ember')
local picker=quick.themePicker
assert(picker.shown and picker.choices.ember.text=='[x] '..options.theme.values.ember)
picker.choices.frost.scripts.OnClick()
assert(picker.shown and panel.crestKey=='frost' and picker.choices.ember.text==options.theme.values.ember)
picker.choices[previous].scripts.OnClick()
picker.back.scripts.OnClick()
assert(not picker.shown and quick.title.text=='Quick settings' and quick.theme.text=='Theme: '..options.theme.values[previous])
quick.summary.scripts.OnClick(); quick.summary.scripts.OnClick()
panel.compact.scripts.OnClick(); panel.compact.scripts.OnClick()
C_Container.GetContainerNumSlots,C_Container.GetContainerNumFreeSlots=slots,free
assert(reads==0,'Changing layout, goals, or appearance must not scan bags or recount free slots')
