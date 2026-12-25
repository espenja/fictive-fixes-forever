local m, addon, options = ...
local panel, pages = m.panel, m.options.args
local lastMessage = addon.lastMessage
panel.session.scripts.OnClick()
local w = m.recapWindow
assert(w.shown and w.subtitle.text=='Herbalism' and addon.lastMessage==lastMessage)
assert(w.active.text=='00:30:00' and w.total.text=='16' and w.value.text=='50g 0c + ?' and w.rate.text=='100g 0c + ?')
assert(w.goal.text=='Goal: Session value 50g 0c + ? / 20g' and w.activity.text:find('2 zones visited',1,true))
assert(w.rows[1].name.text=='Dreamfoil' and w.rows[1].amount.text=='15' and w.rows[1].icon.texture==1
  and w.rows[1].value.text=='No price')
assert(w.rows[2].name.text=='Black Lotus' and w.rows[2].amount.text=='1' and w.rows[2].value.text=='50g 0c')
assert(not w.rows[3].shown and not w.next.shown and not w.previous.shown)
local recapLights = w.lights
assert(w.crest.texture == panel.crest.texture and recapLights.shown)
assert(w.crest.width == panel.crest.width / 2 and w.crest.height == panel.crest.height
  and panel.crest.u0 == 0 and panel.crest.u1 == 1,
  'Keep the center at its original scale and leave the tracker crest unchanged')
assert(w.crestLeft.u0 == 0 and w.crestLeft.u1 == w.crest.u0
  and w.crest.u1 == w.crestRight.u0 and w.crestRight.u1 == 1,
  'The slices must span the atlas row without gaps or overlaps')
local starAlpha, fairyY = recapLights.stars[1].alpha, recapLights.seed.y
recapLights.scripts.OnUpdate(recapLights,0.1)
assert(recapLights.stars[1].alpha ~= starAlpha and recapLights.seed.y ~= fairyY,
  'Stars and fairy animate while the recap is open')
options.theme.set(nil,'moonwell')
local ripple = recapLights.motes[1]
local width = ripple.width
recapLights.scripts.OnUpdate(recapLights,0.1)
assert(w.crest.texture == panel.crest.texture and w.crestLeft.texture == w.crest.texture
  and w.crestRight.texture == w.crest.texture and w.crestLeft.top == w.crest.top
  and w.crestRight.uvBottom == w.crest.uvBottom and ripple.shown and ripple.width ~= width,
  'Changing the theme updates the crest and animates the seasonal art')
options.theme.set(nil,'forest')
assert(not ripple.shown)
pages.tracker.args.lights.set(nil,false)
assert(not recapLights.shown and not recapLights.scripts.OnUpdate)
pages.tracker.args.lights.set(nil,true)
options.calm.set(nil,true)
assert(not recapLights.shown and not recapLights.scripts.OnUpdate and w.shown)
options.calm.set(nil,false)
assert(recapLights.shown and recapLights.scripts.OnUpdate)
options.greyscale.set(nil,true)
assert(w.rows[1].icon.desaturated and w.strip.red==w.strip.blue and w.crest.desaturated
  and w.crestLeft.desaturated and w.crestRight.desaturated
  and recapLights.wings.desaturated and recapLights.stars[1].desaturated)
options.greyscale.set(nil,false)
w.close.scripts.OnClick()
assert(not w.shown and not w.recap and not recapLights.scripts.OnUpdate and not m.log)
