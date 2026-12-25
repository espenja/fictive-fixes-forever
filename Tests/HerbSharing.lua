local db, items, sessions, busy = R.db, R.items, m.sessions, H.Storage.busy
local function point(x)
  return {map=17, x=x, y=0.35, t=81, zone='Private area'}
end
local function pickup(x, id)
  return {location=point(x), id=id, name='Private pickup', count=91, gathered=true, node=true}
end
local log = {routeSourceID=11, start=1234, name='Private source', pickups={
  pickup(0.1,13463), pickup(0.101,13463), pickup(0.2,13467), pickup(0.8,13463)}}
R.db = {serial=0, items={}}
R.items = R.db.items
m.sessions = {log, {routeSourceID=12, start=1240, pickups={pickup(0.2,13463)}}}
local plan = {name='Private name', encounters={{name='Private encounter'}}, map=17, mode='Balanced', radius=80,
  points={point(0.11),point(0.21)}, spawns={point(0.1),point(0.2)}, sources={[11]=true}, herbs={[13463]=true}}
local text, sites = R.ExportRoute(plan)
assert(text, sites)
assert(sites == 1, 'Only selected herbs and sources near a spawn count, once per site')
local problem = H.Storage.db and H.Storage.db.problem
R.db.knowledge = {[13]={start=1230,data='broken'}}
assert(R.ExportRoute(plan)==text, 'Unselected discoveries must not block export')
plan.sources[13]=true
local failed, why=R.ExportRoute(plan)
assert(not failed and why:find('#13',1,true))
assert(not R.Propose(plan) and not R.Generate(17,nil,nil,1,false,'Exact',0), 'Never rebuild from incomplete discoveries')
plan.sources=nil
failed, why=R.ExportRoute(plan)
assert(not failed and why:find('#13',1,true))
plan.sources, R.db.knowledge = {[11]=true}, nil
if H.Storage.db then H.Storage.db.problem=problem end
local settings = H.settings()
local goalList = settings.goalList
settings.goalList, plan.rule = nil, {plan=true}
local incomplete, reason = R.ExportRoute(plan)
settings.goalList, plan.rule = goalList, nil
assert(not incomplete and reason:find('craft list',1,true), 'Do not silently export only the pins when a rule fails')
plan.name, plan.encounters, plan.points[1].zone, plan.points[2].t = 'Changed', nil, 'Changed', 777
log.start, log.name, log.pickups[1].count, log.pickups[1].name = 9999, 'Changed', 7, 'Changed'
assert(R.ExportRoute(plan) == text, 'Names, encounters, session details and yield must not affect the export')
local draft, rows = R.DecodeRoute(text)
assert(draft and draft.name=='Area 17 (imported)' and not draft.enabled and not draft.sources)
assert(draft.mode=='Balanced' and draft.radius==80 and draft.points[2].x==0.21 and draft.spawns[2].x==0.2)
assert(text:match('^FFFR1:') and draft.profession=='herbs' and draft.spawns[1].profession=='herbs')
assert(#rows==1 and rows[1].x==0.1 and rows[1].id==13463 and rows[1].profession=='herbs')
assert(not rows[1].visits and not rows[1].count, 'A shared site is not a measured visit or yield')
assert(not R.DecodeRoute(text:sub(1,-2)) and not R.DecodeRoute(text..':') and not R.DecodeRoute('FFFR2:'..text))
assert(not R.DecodeRoute(string.rep('a', R.shareLimit+1)))
local lib = H.Storage.deflate
local function wrap(raw, version)
  return ('FFFR%d:%.0f:'):format(version or 1,lib:Adler32(raw))..lib:EncodeForPrint(lib:CompressZlib(raw))
end
local body = lib:DecompressZlib(lib:DecodeForPrint(text:match('([^:]+)$')))
assert(not R.DecodeRoute(wrap(body,2)), 'Reject a changed version prefix even with a valid checksum')
assert(not R.DecodeRoute(wrap(body:sub(1,18)..string.char(255,255,255)..body:sub(22))), 'Invalid coordinate')
assert(not R.DecodeRoute(wrap(body:sub(1,-4)..string.char(0,16,242))), 'Reject non-herb item 4338')
assert(not R.DecodeRoute(wrap(body..'extra')) and not R.DecodeRoute(wrap(string.rep('x',1025))))
local trail = {map=17, recorded=true, points={}}
for i=1,200 do trail.points[i]=point(i/300) end
trail.points[20].gap=true
local encoded = assert(R.ExportRoute(trail))
local decoded = assert(R.DecodeRoute(encoded))
assert(decoded.recorded and not decoded.spawns and decoded.points[20].gap and #decoded.points==200)

local ore, stone = pickup(0.1,2770), pickup(0.1,2835)
ore.profession, stone.profession, stone.node = 'mining', 'mining', nil
ore.visit, stone.visit, ore.action, stone.action = 22, 22, 24, 24
log.pickups[5], log.pickups[6] = ore, stone
local mixed = {profession='both', map=17, mode='Exact', points={point(0.13),point(0.23)},
  spawns={point(0.1),point(0.2)}, sources={[11]=true}}
mixed.spawns[1].profession, mixed.spawns[2].profession = 'both', 'herbs'
local shared, reports = R.ExportRoute(mixed)
assert(shared and shared:match('^FFFR2:') and reports==4, 'Include both professions and split yields')
ore.count, ore.price, ore.action, ore.visit, ore.at = 77, 999, 92, 54, 25000
mixed.results, mixed.name, mixed.spawns[1].visits = {{nodes=123}}, 'Private route', 70
assert(R.ExportRoute(mixed)==shared, 'Private measurements and visit IDs must not affect a share')
local combined, discoveries = R.DecodeRoute(shared)
assert(combined and combined.profession=='both' and not combined.enabled and #discoveries==4)
assert(combined.spawns[1].profession=='both' and combined.spawns[2].profession=='herbs')
assert(combined.herbs[13463] and combined.herbs[13467] and combined.herbs[2770] and combined.herbs[2835])
for _, row in ipairs(discoveries) do
  assert(not row.count and not row.visits and not row.price and not row.action and not row.visit)
  if row.id==2770 or row.id==2835 then assert(row.profession=='mining' and row.site==1) end
end
mixed.profession = 'mining'
mixed.spawns[1].profession, mixed.spawns[2].profession = 'mining', 'mining'
local minerals = assert(R.ExportRoute(mixed))
local mine, mineralRows = R.DecodeRoute(minerals)
assert(mine and mine.profession=='mining' and mine.spawns[2].profession=='mining' and #mineralRows==2)
assert(mine.herbs[2770] and mine.herbs[2835] and not mine.herbs[13463])
local raw = lib:DecompressZlib(lib:DecodeForPrint(minerals:match('([^:]+)$')))
assert(not R.DecodeRoute(wrap(raw)), 'A legacy reader must not treat a mining share as herbs')
assert(not R.DecodeRoute(wrap(raw:sub(1,3)..string.char(0,0,25)..raw:sub(7),2)), 'Unknown profession')
assert(not R.DecodeRoute(wrap(raw:sub(1,3)..string.char(0,0,1)..raw:sub(7),2)), 'Mining spawn on herb route')
assert(not R.DecodeRoute(wrap(raw:sub(1,-7)..string.char(0,0,1)..raw:sub(-3),2)), 'Herb on a mining site')
assert(not R.DecodeRoute(wrap(raw:sub(1,-4)..string.char(0,52,151),2)), 'Reject herb 13463 claimed as mined')
assert(not R.DecodeRoute(wrap(raw:sub(1,-4)..string.char(0,11,28),2)), 'Reject processed copper bar 2844')
assert(not R.DecodeRoute(wrap(raw:sub(1,-7)..raw:sub(-12,-7),2)), 'Reject duplicate resource reports')

-- A receiving character has no access to the sender's sessions.
m.sessions = {{start=500, pickups={pickup(0.4,13467)}}}
local frame = R.Share(nil)
frame.box:SetText(text)
frame.check.scripts.OnClick()
assert(frame.preview:IsShown() and #R.items==0 and not R.db.knowledge)
frame.preview:Hide()
frame.box:SetText('changed')
frame.box.scripts.OnTextChanged(frame.box,true)
assert(not frame.save:IsShown() and not frame.draft, 'Changing the text must invalidate the preview')
frame.box:SetText(text)
frame.check.scripts.OnClick()
frame.preview:Hide()
frame.save.scripts.OnClick()
assert(#R.items==1 and not R.db.knowledge, 'Saving must not merge by default')
R.items[1].name = 'Renamed'
frame.check.scripts.OnClick()
frame.preview:Hide()
assert(not frame.save:IsShown(), 'A renamed route still has the same path')
frame.sites.scripts.OnClick()
frame.save.scripts.OnClick()
assert(#R.items==1 and #R.Sources()==2 and #m.sessions[1].pickups==1)
assert(not R.ImportRoute(draft,rows,true) and #R.Sources()==2, 'Repeat merge must not inflate discovery counts')
R.items[1].trashed=true
assert(not R.ImportRoute(draft,rows,false) and #R.items==1, 'Detect duplicates in Trash')
frame.box:SetText(shared)
frame.check.scripts.OnClick()
assert(frame.preview:IsShown() and frame.draft.profession=='both' and #R.items==1)
frame.preview:Hide()
frame.sites.scripts.OnClick()
frame.save.scripts.OnClick()
assert(#R.items==2 and not R.items[2].enabled and R.items[2].profession=='both')
assert(not R.ImportRoute(combined,discoveries,true), 'Repeated mixed imports must not duplicate discoveries')
local first, found = nil, {}
R.EachHerb(17, nil, function(e, p, source, visit)
  assert(source.imported and p.x==0.1 and not found[e.id])
  assert(not first or first==visit, 'Two materials at one mining site describe one discovery')
  first, found[e.id] = visit, true
end, 'mining')
assert(found[2770] and found[2835] and not found[13463])
frame:Hide()
if not busy then H.Storage.Stop() end
R.db, R.items, m.sessions = db, items, sessions
