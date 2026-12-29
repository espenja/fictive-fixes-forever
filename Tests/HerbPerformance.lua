do
  local oldDB, oldItems = R.db, R.items
  local oldMode, oldAll = m.mode, m.allLoot
  m.mode, m.allLoot = 'herbs', false
  local log, started, paused, pausedAt = m.log, m.started, m.paused, m.pausedAt
  local position, yards = H.PlayerPosition, H.MapYards
  local settings = H.settings()
  local recording = settings.recordRoute
  settings.recordRoute = true
  H.PlayerPosition = function() return 0.2, 0.2, 17 end
  H.MapYards = function() return 1000, 1000 end
  local function route(id, map, visibility)
    return {id=id, revision=1, name='Path '..id, map=map, visibility=visibility, world=true, mini=true,
      closed=true, points={{x=0.2,y=0.2,map=map},{x=0.28,y=0.2,map=map},
        {x=0.28,y=0.28,map=map},{x=0.2,y=0.28,map=map}}}
  end
  local a, b, other, trash = route(1,17,'always'), route(2,17,'manual'), route(3,18,'always'), route(4,17,'always')
  b.enabled, trash.trashed = false, true
  R.items = {a,b,other,trash}
  R.db = {items=R.items, world=false, mini=false}
  m.log, m.started, m.paused, m.pausedAt = nil, GetTime(), false, nil
  local button = m.panel.routes
  local function open() button.scripts.OnClick(button, 'RightButton') end
  open()
  local w = R.quick
  assert(w:IsShown() and w.rows[2].route == b and not w.rows[3]:IsShown())
  w.rows[2].select.scripts.OnClick()
  assert(not R.LayerEnabled(a,17) and R.LayerEnabled(b,17) and R.LayerEnabled(other,17))
  assert(not R.StartRunTracking(b) and not R.ActiveRun())
  open(); w.all.scripts.OnClick()
  assert(R.LayerEnabled(a,17) and R.LayerEnabled(b,17))
  open(); w.none.scripts.OnClick()
  assert(not R.LayerEnabled(a,17) and not R.LayerEnabled(b,17) and R.LayerEnabled(other,17))
  open(); w.restore.scripts.OnClick()
  assert(R.LayerEnabled(a,17) and not R.LayerEnabled(b,17) and b.visibility=='manual' and not b.enabled)
  assert(not R.db.world and not R.db.mini and a.visibility=='always')

  m.log = {}
  R.TrackPosition(0.2,0.2,17,0)
  assert(not R.ActiveRun() and not R.db.performance, 'One visible route must not start a run')
  open(); w.rows[2].run.scripts.OnClick()
  assert(R.ActiveRun().route == b and R.QuickChoice(17) == b)
  for i=2,5 do
    local p = b.points[i] or b.points[1]
    R.TrackPosition(p.x,p.y,17,i-1)
  end
  R.TrackPickup({elapsed=4,gathered=true,point=1,node=true,price=10000,count=2})
  R.TrackPickup({elapsed=4,gathered=true,point=1,price=5000,count=2})
  R.TrackPickup({elapsed=4,point=1,price=90000,count=1})
  R.TrackPickup({elapsed=4,gathered=true,node=true,price=90000,count=1})
  R.PauseTracking()
  for t=204,304,5 do R.TrackPosition(0.2,0.2,17,t) end
  w.all.scripts.OnClick()
  local s = R.db.performance[b.id][1]
  assert(s.runs==1 and s.seconds==104 and s.nodes==1 and s.value==30000 and s.dry==10)
  assert(s.laps==1 and s.lapSeconds==4 and not R.ActiveRun())
  a.base,a.profession,a.spawns=true,'both',a.points
  assert(R.StartRunTracking(a))
  R.QueueSiteUpdate(a,{map=17,x=0.6,y=0.6},'herbs','new')
  drainWork(a,'siteUpdates')
  assert(R.ActiveRun().route==a and #a.spawns==4)
  R.EndRunTracking(a)
  drainWork(a,'siteUpdates')
  assert(#a.spawns==5 and a.revision==2,'Apply discoveries after the run finishes')
  R.SetQuickChoice(17,'all')
  b.revision = 2
  assert(R.StartRunTracking(b))
  R.TrackPosition(0.2,0.2,17,2)
  R.TrackPickup({elapsed=2,gathered=true,point=1,node=true,price=20000,vendorOnly=true,count=1})
  R.TrackPosition(0.2,0.2,18,3)
  assert(not R.ActiveRun() and R.db.performance[b.id][2].seconds==2 and s.runs==1)
  R.ShowPerformance(b)
  local rows = R.performance.rows
  assert(rows[1].gold.text=='Missing prices' and rows[2].gold.text=='103.85g')
  assert(rows[2].lap.text=='00:00:04' and rows[2].dry.text=='9.6%' and rows[3].sample.text=='Not measured')
  b.revision = 3
  assert(R.StartRunTracking(b))
  R.TrackPosition(0.2,0.2,17,4)
  R.TrackPickup({elapsed=4,point=1,gathered=true,profession='herbs',node=true,firstAction=true,price=1200000,count=1})
  local function mine(count, price, action, node)
    R.TrackPickup({elapsed=4,point=1,gathered=true,profession='mining',node=node,firstAction=action,price=price,count=count})
  end
  mine(2,10000,true,true); mine(1,10000,true); mine(1,5000); mine(2,10000,true); mine(1,795000)
  R.EndRunTracking()
  local mixed = R.db.performance[b.id][3]
  local mining, herbs = R.PerformanceView(mixed,'mining'), R.PerformanceView(mixed,'herbs')
  assert(mixed.nodes == 2 and mixed.actions == 4 and mixed.count == 8 and mixed.value == 2050000)
  assert(mining.nodes == 1 and mining.actions == 3 and mining.count == 7 and mining.value == 850000)
  assert(herbs.seconds == mining.seconds and herbs.value == 1200000 and herbs.nodes == 1)
  R.ShowPerformance(b)
  R.performance.mode.scripts.OnClick()
  assert(rows[1].sample.text:find('3 actions') and rows[1].perNode.text:find('7.00 materials/node', 1, true))
  assert(rows[2].gold.text == '0.00g', 'Missing herb prices do not affect the Mining sample')
  local legacy = {runs=1, seconds=60, nodes=1, value=2500, missing=0, dry=0, laps=0, lapSeconds=0}
  assert(not R.PerformanceView(legacy, 'mining'))
  R.db.performance[b.id][3] = legacy
  assert(R.StartRunTracking(b))
  R.TrackPosition(0.2,0.2,17,4)
  mine(2,10000,true,true)
  R.EndRunTracking()
  assert(legacy.byProfession.mining.seconds == 4 and legacy.byProfession.herbs.seconds == 64)
  assert(legacy.value == 22500 and not legacy.count and not legacy.byProfession.herbs.count)
  R.ForgetPerformance(b)
  assert(not R.db.performance[b.id])
  R.CloseQuickRoutes()
  m.mode, m.allLoot = oldMode, oldAll
  R.db, R.items = oldDB, oldItems
  H.PlayerPosition, H.MapYards = position, yards
  settings.recordRoute = recording
  m.log, m.started, m.paused, m.pausedAt = log, started, paused, pausedAt
end
