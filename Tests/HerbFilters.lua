local sessions, db, items = m.sessions, R.db, R.items
local settings = H.settings()
local list, realm = settings.goalList, settings.goalRealm
local lists = addon.db.profile.herbPanel.lists
local dream, ice = 13463, 13467
local function pickup(id, x, count, extra)
  return {id=id, name=id==dream and 'Dreamfoil' or 'Icecap', count=count, gathered=true,
    node=not extra, location={map=17,x=x,y=0.5}}
end
local first = {start=100, knowledge=true, routeSourceID=1, pickups={
  pickup(dream,0.1,2),pickup(dream,0.1,3,true),pickup(dream,0.3,1),pickup(ice,0.7,1)}}
local second = {start=200, knowledge=true, routeSourceID=2, pickups={pickup(dream,0.10001,3),pickup(ice,0.8,1)}}
m.sessions, R.db, R.items = {first,second}, {sourceSerial=2}, {}
local rows = R.HerbStats(17)
assert(rows[1].id==dream and rows[1].locations==2 and rows[1].sessions==2)
assert(rows[1].count==9 and rows[1].visits==3, 'Extra stacks add quantity, not visits')
local selected = {[first]=true}
local subset = R.HerbStats(17,selected,{exclusions={{map=17,x=0.1,y=0.5}}})
assert(subset[1].locations==1 and subset[1].count==1 and subset[2].sessions==1)

-- The higher unit price and the higher yield per gathering cast can favor different herbs.
rows[1].price, rows[2].price = 4000, 9000
local function resolve(rule,pins)
  return R.ResolveRule(17,nil,pins,rule,nil,rows)
end
local chosen = resolve({minNode=12000})
assert(chosen[dream] and not chosen[ice])
chosen = resolve({minUnit=5000})
assert(not chosen[dream] and chosen[ice])
local pins = {[dream]=true}
chosen = resolve({top=1},pins)
assert(chosen[dream] and chosen[ice] and not pins[ice])
rows[2].price = false
chosen = resolve({top=2})
assert(chosen[dream] and not chosen[ice], 'Do not rank herbs with missing prices')
settings.goalList, settings.goalRealm = 'route-test', false
lists[#lists+1] = {id='route-test',name='Route test',craftQuantities={[13444]=3}}
chosen = resolve({plan=true})
assert(not chosen[dream] and chosen[ice], 'Only missing ingredients should match the current plan')
chosen = resolve({low=12})
assert(not chosen[dream] and chosen[ice], 'Inventory at the threshold is not low')
table.remove(lists)
settings.goalList, settings.goalRealm = list, realm

local instant=C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant=function(id) return id,nil,nil,nil,id+100,7,9 end
R.CreateWindow()
local b = R.builder
local herbRow=b.herbs.rows[1]
function herbRow.icon:SetTexture(value) self.texture=value end
b.search:SetText('Icecap'); b.search.scripts.OnTextChanged()
assert(herbRow.icon.texture==ice+100 and herbRow.detail.text:find('2 sessions',1,true))
b.search:SetText(''); b.search.scripts.OnTextChanged()
assert(herbRow.icon.texture==dream+100 and not b.sessions.rows[1].icon)
C_Item.GetItemInfoInstant=instant
b.herbs.none.scripts.OnClick()
assert(b.summary.text:find('Locations: 0/4') and b.summary.text:find('Matching sessions: 0/2'))
b.herbs.invert.scripts.OnClick()
assert(b.summary.text:find('Locations: 4/4'))
b.search:SetText('ICE'); b.search.scripts.OnTextChanged()
b.herbs.rows[1].scripts.OnClick()
assert(b.herbs.selected[dream] and not b.herbs.selected[ice] and b.summary.text:find('Locations: 2/4'))
b.visits:SetText('2'); b.visits.scripts.OnTextChanged()
assert(b.summary.text:find('Locations: 1/4') and b.summary.text:find('Matching sessions: 2/2'))
b.sessions.rows[1].scripts.OnClick()
assert(b.summary.text:find('Locations: 0/4') and b.herbs.stats[1].count==3)
local parent = R.Generate(17,selected,nil,1,false,'Exact',0)
parent.id, R.items[1] = 3, parent
local linked = R.Generate(17,selected,pins,1,false,'Exact',0,false,nil,{minUnit=5050})
linked.parentID = 3
R.CreateWindow(linked,{box=b.name})
b.sessions.rows[2].scripts.OnClick(); b.sessions.all.scripts.OnClick()
assert(b.sessions.count==1 and b.sessions.selected[first] and not b.sessions.selected[second])
assert(tonumber(b.minUnit:GetText())==50.5 and b.herbs.selected[dream])
b.herbs.rows[2].scripts.OnClick()
assert(b.herbs.selected[ice] and not linked.herbs[ice], 'Editing pins must not mutate the saved route')
R.CloseBuilder()
m.sessions, R.db, R.items = sessions, db, items
