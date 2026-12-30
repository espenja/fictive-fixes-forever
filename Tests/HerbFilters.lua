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
assert(rows[1].id==dream and rows[1].locations==2)
assert(rows[1].count==9 and rows[1].visits==3, 'Extra stacks add quantity, not visits')
local subset = R.HerbStats(17,{exclusions={{map=17,x=0.1,y=0.5}}})
assert(subset[1].locations==1 and subset[1].count==1 and subset[2].locations==2,
  'Exclude the shared Dreamfoil site across the zone and retain both Icecap sites')

-- The higher unit price and the higher yield per gathering cast can favor different herbs.
rows[1].price, rows[2].price = 4000, 9000
local function resolve(rule,pins)
  return R.ResolveRule(17,pins,rule,nil,rows)
end
local chosen = resolve({minNode=12000})
assert(chosen[dream] and not chosen[ice])
chosen = resolve({minUnit=5000})
assert(not chosen[dream] and chosen[ice])
local pins = {[dream]=true}
chosen = resolve({top=1},pins)
assert(chosen[dream] and chosen[ice] and not pins[ice])
chosen = resolve({top=1},{[ice]=true})
assert(chosen[dream] and chosen[ice], 'The highest-priced pin must leave a place for the top unpinned resource')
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

do
  R.Open()
  R.manager.discoveries.scripts.OnClick()
  local view=R.discoveries
  drainWork(view,'sites')
  assert(view:IsShown() and not R.manager:IsShown() and view.zone.id==17 and view.markers.used==4)
  local row=view.herbs.rows[1]
  local originalInfo=C_Item.GetItemInfoInstant
  C_Item.GetItemInfoInstant=function(id) return id,nil,nil,nil,id+1000,7,9 end
  view.iconButton.scripts.OnClick()
  assert(view.markers[1].icon.texture==dream+1000 and view.markers[3].icon.texture==ice+1000)
  view.iconButton.scripts.OnClick()
  assert(not view.markers[1].icon.shown and view.markers[1].shown)
  assert(not view.markers[1].icon.rim.shown and not view.markers[1].icon.outline.shown,
    'Switching back to letters must not leave empty rings')
  C_Item.GetItemInfoInstant=originalInfo
  assert(row.detail.text:find('9 gathered') and row.detail.text:find('3 visits'))
  row.scripts.OnClick()
  assert(view.markers.used==2 and view.summary.text:find('Dreamfoil'))
  local added=pickup(dream,0.3,2)
  added.at=500
  second.pickups[3]=added
  R.Discover(second,added)
  drainWork(view,'sites')
  assert(row.detail.text:find('11 gathered') and row.detail.text:find('4 visits') and view.markers.used==2)
  assert(view.latest.text:find('30.0, 50.0',1,true),'Show the latest gather even at an existing node')
  second.pickups[3]=nil
  local single=pickup(dream,0.25,1)
  single.location.map=18
  second.pickups[3]=single
  R.Discover(second,single)
  drainWork(view,'sites')
  view.nextZone.scripts.OnClick(); drainWork(view,'sites')
  assert(view.zone.id==18 and view.markers.used==1 and row.detail.text:find('1 site'))
  view.professionButton.scripts.OnClick(); drainWork(view,'sites')
  view.professionButton.scripts.OnClick(); drainWork(view,'sites')
  assert(view.markers.used==0 and view.herbs.empty:IsShown())
  view.close.scripts.OnClick()
  assert(not view:IsShown() and R.manager:IsShown() and #R.items==0)
  R.Close()
  second.pickups[3]=nil
  R.ResetDiscoveryIndex()
end
local instant=C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant=function(id) return id,nil,nil,nil,id+100,7,9 end
R.CreateWindow()
local b = R.builder
local herbRow=b.herbs.rows[1]
function herbRow.icon:SetTexture(value) self.texture=value end
b.search:SetText('Icecap'); b.search.scripts.OnTextChanged()
assert(herbRow.icon.texture==ice+100 and herbRow.detail.text:find('2 visits',1,true))
b.search:SetText(''); b.search.scripts.OnTextChanged()
assert(herbRow.icon.texture==dream+100 and herbRow.detail.text:find('9 gathered',1,true))
C_Item.GetItemInfoInstant=instant
b.herbs.none.scripts.OnClick()
assert(b.summary.text:find('Locations: 0/4') and b.summary.text:find('Resources: 0/2'))
b.herbs.invert.scripts.OnClick()
assert(b.summary.text:find('Locations: 4/4'))
b.search:SetText('ICE'); b.search.scripts.OnTextChanged()
b.herbs.rows[1].scripts.OnClick()
assert(b.herbs.selected[dream] and not b.herbs.selected[ice] and b.summary.text:find('Locations: 2/4'))
local schedule, cancel = m.ScheduleTimer, m.CancelTimer
local pending
function m:ScheduleTimer(fn)
  assert(not pending, 'Cancel the previous summary before scheduling another one')
  pending=fn
  return fn
end
function m:CancelTimer(fn)
  assert(fn==pending)
  pending=nil
end
local function flush()
  local fn=pending
  pending=nil
  fn()
end
local each, count = R.EachHerb, R.CountStops
local walks, counts = 0, 0
function R.EachHerb(...) walks=walks+1; return each(...) end
function R.CountStops(...) counts=counts+1; return count(...) end
b.minUnit:SetText('1'); b.minUnit.scripts.OnTextChanged()
b.minUnit:SetText(''); b.minUnit.scripts.OnTextChanged()
b.visits:SetText('1'); b.visits.scripts.OnTextChanged()
b.visits:SetText('2'); b.visits.scripts.OnTextChanged()
assert(counts==0 and walks==0)
flush()
assert(counts==1 and walks==0, 'A burst of edits should recount once without walking history')
assert(b.summary.text:find('Locations: 1/4') and b.summary.text:find('Resources: 1/2'))
b.herbs.all.scripts.OnClick()
assert(walks==0 and b.summary.text:find('Locations: 1/4'))
R.EachHerb, R.CountStops = each, count
assert(b.herbs.stats[1].count==9 and b.summary.text:find('Resources: 2/2'))
local parent = R.Generate(17,nil,1,'Exact',0)
parent.id, R.items[1] = 3, parent
local linked = R.Generate(17,pins,1,'Exact',0,nil,{minUnit=5050})
linked.parentID = 3
R.CreateWindow(linked,{box=b.name})
assert(b.herbs.stats[2].locations==2, 'Include the whole zone even when the master used a single recording')
assert(tonumber(b.minUnit:GetText())==50.5 and b.herbs.selected[dream])
b.herbs.rows[2].scripts.OnClick()
assert(b.herbs.selected[ice] and not linked.herbs[ice], 'Editing pins must not mutate the saved route')
b.visits:SetText('1'); b.visits.scripts.OnTextChanged()
b.preview.scripts.OnClick()
assert(not pending and b.draft and b.draft.minVisits==1 and #b.draft.spawns==4)
R.ClosePreview()
b.visits:SetText('2'); b.visits.scripts.OnTextChanged()
b.save.scripts.OnClick()
assert(not pending and not b.draft and linked.minVisits==1, 'Never apply a preview from before the last edit')
R.CloseBuilder()

-- Family review skips dependent copies if the master cannot be rebuilt.
linked.id, R.items[2] = 4, linked
parent.minVisits=99
local plans = R.ReviewPlans(parent,true,true)
assert(not plans[1].draft and not plans[2].draft and R.Propose(linked))
local changed, skipped = R.ApplyProposals(plans)
assert(changed==0 and skipped==2 and not linked.versions)
parent.minVisits=1
plans=R.ReviewPlans(parent,true,true)
R.Touch(parent)
assert(R.ApplyProposals(plans)==0 and not linked.versions, 'Stale master must block dependent drafts')
local refresh, optimize = R.Changed, H.Storage.Optimize
local redraws, optimizations = 0, 0
function R.Changed() redraws=redraws+1 end
function H.Storage.Optimize() optimizations=optimizations+1 end
plans=R.ReviewPlans(parent,true,true)
local remember=R.Remember
function R.Remember(route,...)
  if route==parent then return nil,'History unavailable' end
  return remember(route,...)
end
assert(R.ApplyProposals(plans)==0 and not linked.versions and redraws==0 and optimizations==0)
R.Remember=remember
assert(R.ApplyProposals(R.ReviewPlans(parent,true,true))==2)
assert(redraws==1 and optimizations==1 and #parent.points==4 and not linked.pendingUpdate)
R.Changed, H.Storage.Optimize = refresh, optimize

local function ore(x, action, visit, first)
  local e=pickup(10620,x,2)
  e.name,e.profession,e.action,e.visit,e.node='Thorium Ore','mining',action,visit,first
  return e
end
local mixed={start=300,filtered=true,allLoot=true,pickups={pickup(dream,0.2,2),
  ore(0.2,2,2,true),ore(0.21,3,2),ore(0.2,4,2),ore(0.4,5,3,true),ore(0.2,6,4,true)}}
m.sessions={mixed}
R.CreateWindow()
assert(b.profession=='both' and #b.herbs.stats==2 and b.summary.text:find('Locations: 2/2'))
b.professionButton.scripts.OnClick()
assert(b.profession=='herbs' and #b.herbs.stats==1 and b.herbs.stats[1].id==dream)
b.herbs.rows[1].scripts.OnClick()
b.professionButton.scripts.OnClick()
local row=b.herbs.stats[1]
assert(b.profession=='mining' and #b.herbs.stats==1 and row.id==10620 and not b.herbs.selected)
assert(row.count==10 and row.visits==3 and row.locations==2)
b.visits:SetText('2'); b.visits.scripts.OnTextChanged()
flush()
assert(b.summary.text:find('Locations: 1/2'))
b.professionButton.scripts.OnClick(); b.professionButton.scripts.OnClick()
assert(b.herbs.selected[dream] and b.summary.text:find('Locations: 0/2'))
local imports={{site=1,x=0.75,y=0.4,id=10620,profession='mining'},
  {site=1,x=0.75,y=0.4,id=12363,profession='mining'}}
assert(R.MergeKnowledge(18,imports) and not R.MergeKnowledge(18,imports))
local imported=R.Sources()[1]
assert(imported.imported and imported.pickups[1].node and not imported.pickups[2].node)
local importedRows=R.HerbStats(18,nil,'mining')
assert(#importedRows==2 and importedRows[1].locations==1 and importedRows[1].visits==0 and importedRows[1].count==0)
importedRows[1].price=10000
assert(not next(R.ResolveRule(18,nil,{minNode=1},nil,importedRows)))
b.visits:SetText('3'); b.visits.scripts.OnTextChanged()
R.CloseBuilder()
assert(not pending)
m.ScheduleTimer, m.CancelTimer = schedule, cancel

do
  local function site(x,kind,map) return {map=map or 17,x=x,y=0.5,profession=kind or 'herbs'} end
  local stored={site(0.9,'mining'),site(0.5)}
  m.sessions, R.db = {first,second}, {serial=10,sourceSerial=2}
  R.items={
    {map=17,enabled=false,spawns={site(0.10001,'mining'),site(0.5)},points={site(0.55)}},
    {map=17,recorded=true,trailSites={site(0.6)},points={site(0.65)}},
    {map=17,archive={spawns={count=2,data=assert(H.Storage.Pack('spawns',stored))}}},
    {map=17,trashed=true,spawns={site(0.45)}},
    {map=18,spawns={site(0.2,'herbs',18),site(0.4,'herbs',18)}}}
  R.CreateWindow()
  assert(#b.zones==1 and b.summary.text:find('Locations: 4/4'), 'Saved paths are not a second catalog')
  b.herbs.rows[1].scripts.OnClick()
  assert(not b.autoAdd.shown, 'Item filters require manual review')
  b.herbs.all.scripts.OnClick()
  b.autoAdd.scripts.OnClick()
  assert(b.summary.text:find('Locations: 4/4') and b.autoAdd.shown, 'Auto-add must not change route sources')
  R.CloseBuilder()
  R.OpenDiscoveries()
  R.discoveries.recover.scripts.OnClick(); drainWork(R.discoveries,'recover'); drainWork(R.discoveries,'sites')
  R.discoveries:Hide()
  R.CreateWindow()
  if b.zone.id~=17 then b.nextZone.scripts.OnClick() end
  b.autoAdd.scripts.OnClick()
  assert(b.summary.text:find('Locations: 8/8') and b.summary.text:find('Resources: 2/2'))
  b.preview.scripts.OnClick()
  local base=assert(b.draft)
  assert(base.base and #base.spawns==8 and base.mode==R.DefaultPlan(17),'Auto-add should use the normal default planning mode')
  local known=R.SpawnLookup(17,base.spawns)
  assert(known(site(0.1),'mining') and known(site(0.1),'herbs') and known(site(0.9),'mining'))
  assert(known(site(0.6)) and not known(site(0.55)) and not known(site(0.65)) and known(site(0.45)))
  R.ClosePreview()
  b.nextZone.scripts.OnClick()
  assert(b.zone.id==18 and b.summary.text:find('Locations: 2/2'))
  b.preview.scripts.OnClick()
  assert(b.draft.base and #b.draft.spawns==2 and b.draft.map==18)
  R.ClosePreview(); R.CloseBuilder()
  R.Save(base)
  local copy=R.Duplicate(base)
  R.CreateWindow(copy,{box=b.name})
  b.professionButton.scripts.OnClick(); b.professionButton.scripts.OnClick()
  b.preview.scripts.OnClick()
  assert(b.draft.profession=='mining' and #b.draft.spawns==2 and #base.spawns==8 and not b.draft.base)
  R.ClosePreview(); R.CloseBuilder()
  copy.ignoreUnreachable = true
  local filtered=assert(R.Generate(17,{[dream]=true},1,'Exact',0,copy))
  assert(#filtered.spawns==2 and #base.spawns==8 and filtered.ignoreUnreachable,
    'Carry the saved Ignore unreachable setting into filter-edit drafts')
  assert(R.CountStops(17,nil,2,base)==1, 'Copies must not add visits')
  R.CreateWindow(base,{box=b.name})
  assert(b.autoAdd.shown and b.autoEnabled, 'Legacy base routes retain automatic additions')
  b.autoAdd.scripts.OnClick(); b.preview.scripts.OnClick()
  assert(not b.draft.base and base.base,'Changing automatic updates must wait for Save filters')
  R.ClosePreview(); R.CloseBuilder()
  base.mode,base.radius='Exact',0
  local anchor={map=17,x=0.2,y=0.3}
  table.insert(base.points,2,anchor)
  base.manualPoints=true
  table.insert(R.items[1].spawns,site(0.25))
  local updated=assert(R.UpdateDraft(base))
  assert(#updated.spawns==8 and #base.spawns==8,'A different route cannot add a site to the zone')
  assert(R.MergeKnowledge(17,{{site=1,x=0.25,y=0.5,id=13463,profession='herbs'}}))
  updated=assert(R.UpdateDraft(base))
  assert(#updated.spawns==9 and #base.spawns==8)
  local kept=false
  for _,p in ipairs(updated.points) do if p.x==anchor.x and p.y==anchor.y then kept=true end end
  assert(kept and updated.manualPoints,'Keep saved manual bends in Review update')
  assert(R.MeasureCoverage(updated.spawns,updated.points,3000,2000,0)==#updated.spawns,
    'Cover all new stops without losing the manual bends')
end

do
  local S, unpackPage = H.Storage, H.Storage.Unpack
  local delayed = pickup(ice,0.5,1)
  delayed.gathered = nil
  local live = {start=501, filtered=true, pickups={pickup(dream,0.2,1),delayed}}
  local archived = {start=500,archive={pickups={count=1,data=assert(S.Pack('pickups',{pickup(dream,0.8,1)}))}}}
  local reads, current = 0, m.log
  m.sessions, m.log, R.db, R.items = {archived,live}, live, {}, {}
  S.Unpack = function(...) reads=reads+1; return unpackPage(...) end
  R.CreateWindow(nil,nil,true)
  assert(reads==0 and not b.save:IsShown(), 'Opening the builder must not decode archived history')
  R.CloseBuilder()
  drainWork(R,'builder')
  assert(reads==0 and not b:IsShown(), 'Cancel the scan when the builder closes')
  R.CreateWindow()
  assert(reads>0 and #b.herbs.stats==1 and b.summary.text:find('Locations: 2/2'))
  R.CloseBuilder()
  S.Release()
  reads=0
  R.OpenDiscoveries()
  local view=R.discoveries
  drainWork(view,'sites')
  assert(view.markers.used==2 and view.herbs.stats[1].count==2)
  view.professionButton.scripts.OnClick(); drainWork(view,'sites')
  assert(view.markers.used==2 and view.herbs.stats[1].visits==2)
  view:Hide()
  R.CreateWindow()
  assert(reads==0 and b.summary.text:find('Locations: 2/2'), 'Browsing and reopening must not decompress unchanged sessions')
  b.herbs.rows[1].scripts.OnClick()
  b.name:SetText('Dreamfoil loop')
  delayed.gathered = true
  R.Discover(live, delayed)
  drainWork(R,'builder')
  assert(b.herbs.selected[dream] and not b.herbs.selected[ice] and b.name:GetText()=='Dreamfoil loop')
  assert(#b.herbs.stats==2 and b.summary.text:find('Locations: 2/3'), 'Refresh a promoted pickup without adding a row')
  R.CloseBuilder()
  R.ResetDiscoveryIndex()
  S.Unpack, m.log = unpackPage, current
end
do
  local function site(x, kind, map) return {map=map or 17, x=x, y=0.5, profession=kind} end
  local old = {id=1, map=17, points={site(0.2),site(0.8)}, spawns={site(0.9,'herbs')}, profession='both'}
  assert(R.Remember(old,'Edit filters'))
  old.spawns={site(0.1001,'herbs'),site(0.1,'mining'),site(0.3,'herbs'),site(0.7,'both')}
  local archived={site(0.3001,'herbs'),site(0.4,'mining',18)}
  local trash={id=2, map=17, recorded=true, trashed=true, points={site(0.25),site(0.95)},
    archive={trailSites={count=1,data=assert(H.Storage.Pack('trailSites',{archived[1]}))}}}
  local other={id=3, map=18, recorded=true, trashed=true, trailSites={archived[2]}}
  local legacy={id=4, map=17, legacy=true, trashed=true, spawns={site(0.55)}}
  R.items={old,trash,other,legacy}
  R.db={serial=4,items=R.items}
  m.sessions={{start=20,pickups={pickup(dream,0.1,2)}}}
  R.OpenDiscoveries()
  local view=R.discoveries
  drainWork(view,'sites')
  local function recover()
    view.recover.scripts.OnClick()
    drainWork(view,'recover'); drainWork(view,'sites')
  end
  local valid=trash.archive.trailSites.data
  trash.archive.trailSites.data='broken'
  local prior=H.Storage.db.problem
  recover()
  assert(not R.db.recoveredSites and view.recovery.text:find('failed'), 'Never commit a partial recovery')
  H.Storage.db.problem=prior
  trash.archive.trailSites.data=valid
  recover()
  assert(view.recovery.text:find('Recovered 6 sites') and view.recovery.text:find('Skipped 1'))
  assert(#R.db.recoveredSites[17]==5 and #R.db.recoveredSites[18]==1)
  assert(view.markers.used==4 and #view.herbs.stats==3 and view.herbs.stats[1].count==2)
  assert(view.herbs.stats[2].visits==0 and not view.herbs.stats[2].price)
  recover()
  assert(view.recovery.text:find('No missing sites') and #R.db.recoveredSites[17]==5)
  view:Hide()
  R.Trash(old); R.Delete(old); R.Delete(trash); R.Delete(other); R.Delete(legacy)
  R.ResetDiscoveryIndex()
  R.CreateWindow()
  if b.zone.id~=17 then b.nextZone.scripts.OnClick() end
  assert(b.summary.text:find('Locations: 4/4'))
  b.nextZone.scripts.OnClick()
  assert(b.zone.id==18 and b.summary.text:find('Locations: 1/1'))
  R.CloseBuilder()
  local plan=assert(R.Generate(17,nil,1,'Exact',0))
  local lookup=R.SpawnLookup(17,plan.spawns)
  assert(#plan.spawns==4 and lookup(site(0.9)) and lookup(site(0.1),'mining') and not lookup(site(0.55)))
  local draftView=R.Preview(plan)
  draftView.iconButton.scripts.OnClick(); drainWork(draftView,'pendingSites')
  assert(draftView.map.corridor.markers[lookup(site(0.9))].shown,'No inferred icons for recovered sites')
  draftView.iconButton.scripts.OnClick(); R.ClosePreview()
  assert(#R.Generate(17,nil,1,'Exact',0,nil,nil,'mining').spawns==2)
  assert(not R.Generate(17,{[dream]=true},1,'Exact',0) and not R.Generate(17,nil,2,'Exact',0),
    'Location-only records must not supply item identity or extra visits')
end
-- The preview compares only eligible discoveries against the saved locations.
do
  local function site(x) return {map=17,x=x,y=0.5,profession='herbs'} end
  local log={start=100,pickups={}}
  local saved=assert(R.Plan({map=17,id=1,revision=1,name='Preview',profession='herbs',minVisits=2,
    color={1,1,1},opacity=1,thickness=2,visibility='manual',
    herbs={[dream]=true},exclusions={site(0.7)}},{site(0.1),site(0.3)},'Exact',0))
  R.items={saved}; R.db={serial=1,items=R.items}; m.sessions={log}
  for _,x in ipairs({0.1,0.1001,0.3,0.3,0.4,0.4,0.5,0.7,0.7,0.8,0.8,0.9,0.9}) do
    local p=pickup(x==0.8 and ice or dream,x,1)
    if x==0.9 then p.profession='mining' end
    log.pickups[#log.pickups+1]=p
  end
  local view=R.Preview(saved)
  local ui=view.planning
  drainWork(view,'pendingSites')
  assert(#view.pending==1 and view.pending[1].x==0.4 and view.extraMarkers[1].blue==1)
  local info=C_Item.GetItemInfoInstant
  C_Item.GetItemInfoInstant=function(id) return id,nil,nil,nil,id+100,7,9 end
  view.iconButton.scripts.OnClick(); drainWork(view,'pendingSites')
  local icons,dots=view.sites,view.map.corridor.markers
  assert(icons[1].icon.texture==dream+100 and icons[1].icon.shown and not dots[1].shown)
  assert(view.extraMarkers[1].shown and view.extraMarkers[1].blue==1 and not icons[3].icon,
    'Pending marks stay blue, not item icons')
  local original=view.points
  view.points={site(0.1),site(0.2)}; R.DrawCoverage(view)
  assert(not icons[2].icon.shown and dots[2].shown and not dots[2].covered and icons[2].text=='H!')
  assert(icons[1].icon.rim.shown and not icons[2].icon.rim.shown and not icons[2].icon.outline.shown,
    'Only covered sites should retain their icon border')
  view.points=original; view.iconButton.scripts.OnClick()
  assert(not icons[1].icon.shown and icons[1].shown and dots[1].shown)
  C_Item.GetItemInfoInstant=info
  assert(ui.count.text:find('2 known') and ui.discoveries.text:find('1 new') and #saved.spawns==2)
  ui.newToggle.scripts.OnClick()
  assert(not view.extraMarkers[1].shown and view.sites.used==2 and ui.discoveries.text:find('1 new'))
  ui.newToggle.scripts.OnClick()
  local p=pickup(dream,0.5,1)
  log.pickups[#log.pickups+1]=p
  R.Discover(log,p); drainWork(view,'pendingSites')
  assert(#view.pending==2 and view.sites.used==4 and #saved.spawns==2)
  ui.rebuild.scripts.OnClick(); ui.review.scripts.OnClick()
  assert(view.shown and ui.note.text:find('Save or cancel') and #view.points==2)
  view.cancel.scripts.OnClick(); ui.review.scripts.OnClick()
  assert(R.review.shown and not view.shown and #R.review.proposals[1].draft.spawns==4)
  R.review.preview.scripts.OnClick()
  assert(view.readOnly and view.sites.used==4 and not ui.review.shown)
  view:Hide(); R.review.close.scripts.OnClick(); drainWork(view,'pendingSites')
  assert(view.shown and view.route==saved and #saved.spawns==2 and #view.pending==2)
  ui.review.scripts.OnClick(); R.review.apply.scripts.OnClick(); drainWork(view,'pendingSites')
  assert(view.shown and view.route==saved and #saved.spawns==4 and #view.pending==0)
  view:Hide()
end
m.sessions, R.db, R.items = sessions, db, items
