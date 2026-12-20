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
plan.name, plan.encounters, plan.points[1].zone, plan.points[2].t = 'Changed', nil, 'Changed', 777
log.start, log.name, log.pickups[1].count, log.pickups[1].name = 9999, 'Changed', 7, 'Changed'
assert(R.ExportRoute(plan) == text, 'Names, encounters, session details and yield must not affect the export')
local draft, rows = R.DecodeRoute(text)
assert(draft and draft.name=='Area 17 (imported)' and not draft.enabled and not draft.sources)
assert(draft.mode=='Balanced' and draft.radius==80 and draft.points[2].x==0.21 and draft.spawns[2].x==0.2)
assert(#rows==1 and rows[1].x==0.1 and rows[1].id==13463 and rows[1].visits==1 and rows[1].count==1)
assert(not R.DecodeRoute(text:sub(1,-2)) and not R.DecodeRoute(text..':') and not R.DecodeRoute('FFFR2:'..text))
assert(not R.DecodeRoute(string.rep('a', R.shareLimit+1)))
local lib = H.Storage.deflate
local function wrap(raw)
  return ('FFFR1:%.0f:'):format(lib:Adler32(raw))..lib:EncodeForPrint(lib:CompressZlib(raw))
end
local body = lib:DecompressZlib(lib:DecodeForPrint(text:match('([^:]+)$')))
assert(not R.DecodeRoute(wrap(body:sub(1,18)..string.char(255,255,255)..body:sub(22))), 'Invalid coordinate')
assert(not R.DecodeRoute(wrap(body:sub(1,-4)..string.char(0,16,242))), 'Reject non-herb item 4338')
assert(not R.DecodeRoute(wrap(body..'extra')) and not R.DecodeRoute(wrap(string.rep('x',1025))))
local trail = {map=17, recorded=true, points={}}
for i=1,200 do trail.points[i]=point(i/300) end
trail.points[20].gap=true
local encoded = assert(R.ExportRoute(trail))
local decoded = assert(R.DecodeRoute(encoded))
assert(decoded.recorded and not decoded.spawns and decoded.points[20].gap and #decoded.points==200)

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
frame:Hide()
if not busy then H.Storage.Stop() end
R.db, R.items, m.sessions = db, items, sessions
