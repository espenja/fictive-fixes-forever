local H, m, loot = ...
local panel = m.panel
local prior, mode = #m.sessions, m.mode
H.SetMode('all')
m:StartSession()
for i=1,8 do loot('|Hitem:'..(20000+i)..'|h[Material '..i..']|hx'..i) end
panel.session.scripts.OnClick()
local w=m.recapWindow
assert(w.total.text=='36' and w.pageText.text=='1 / 2' and w.rows[1].name.text=='Material 8')
assert(w.lights.shown and w.lights.scripts.OnUpdate, 'The next recap restarts animation')
w.next.scripts.OnClick()
assert(w.pageText.text=='2 / 2' and w.rows[1].name.text=='Material 1' and not w.rows[2].shown and not w.next.shown)
w.scripts.OnMouseWheel(w,1)
assert(w.pageText.text=='1 / 2' and w.rows[7].name.text=='Material 2')
m:StartSession()
panel.session.scripts.OnClick()
assert(w.shown and w.empty.shown and w.total.text=='0' and not w.rows[1].shown and not w.pageText.shown)
w.close.scripts.OnClick()
for i=#m.sessions,prior+1,-1 do table.remove(m.sessions,i) end
H.SetMode(mode)
