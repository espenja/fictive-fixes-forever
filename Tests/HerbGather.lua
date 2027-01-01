local H, m, ns, options = ...
local db, catalog = ns.Addon.db, ns.Resources
local oldChar, oldProfile = db.char, db.profile
local clock, position, spells, items, auction, bags = GetTime, H.PlayerPosition, C_Spell, C_Item, Auctionator, C_Container
local now, x, slots, source, requested, loaded = 100, 0.2, {}, nil, nil, false
local ore, stone, crystal, herb, unknown = 10620, 12365, 12363, 13463, 900001
local prices = {[ore]=100000, [stone]=50000, [crystal]=300000, [herb]=400000, [unknown]=1234}
GetTime = function() return now end
H.PlayerPosition = function() if x then return x,0.3,17 end end
C_Spell = {GetSpellName=function(id)
  if id == 2575 or id == 900 then return 'Bergbau' end
  if id == 2366 or id == 901 then return 'Kräuterkunde' end
end}
C_Item = setmetatable({
  GetItemInfoInstant=function(id)
    if id == unknown and not loaded then return end
    return id,nil,nil,nil,1,7,id == herb and 9 or 7
  end,
  RequestLoadItemDataByID=function(id) requested=id end,
  GetItemInfo=function(id) if id ~= unknown or loaded then return 'Material',nil,1,nil,nil,nil,nil,nil,nil,nil,0,7 end end,
}, {__index=items})
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) if id~=unknown or loaded then return prices[id] end end}}}
C_Container={GetContainerNumSlots=function() return 0 end, GetContainerNumFreeSlots=function() return 5,0 end}
GetNumLootItems=function() return #slots end
GetLootSlotLink=function(i) if not slots[i].uncached then return '|Hitem:'..slots[i][1]..'|h[Material]|h' end end
GetLootSlotInfo=function(i) return nil,nil,slots[i].shown or slots[i][2] end
GetLootSourceInfo=function(i) return source,slots[i][2] end
local function loot(id, n)
  m:OnLoot(nil,'You receive loot: |Hitem:'..id..'|h[Material]|h'..(n and 'x'..n or '')..'.')
end
local function window(guid, rows)
  source, slots = guid, rows
  m:OnLootOpened('LOOT_READY')
  m:OnLootOpened('LOOT_OPENED')
end
local function cast(spell, guid, rows)
  now = now + 4
  m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','gather',spell)
  window(guid, rows)
end
local vein, other, mob = 'GameObject-0-1-2-3-175404-1', 'GameObject-0-1-2-3-175404-2', 'Creature-0-1-2-3-1-1'
-- This fixture starts a new clock and tests gather matching, not prompt timing.
db.char,db.profile={}, {herbSession={allLoot=true,startPromptDelayMinutes=0}}
m:OnEnable()
assert(m.mode=='all' and not m.log)
for _, id in ipairs({2575,2576,3564,10248,900}) do assert(H.GatherSpell(id)=='mining') end
assert(H.GatherSpell(901)=='herbs' and not H.GatherSpell(2580) and not H.GatherSpell(2383))
assert(catalog.IsHerb(249274) and catalog.IsHerb(249424) and not catalog.IsHerb(ore))
assert(not catalog.Matches(12359,'both') and not catalog.Matches(900002,'mining',3,0))
assert(catalog.Kind(2452,'herbs')=='herbByproduct' and catalog.Kind(crystal,'mining')=='gem')
loot(crystal); m:OnMoney(nil,'You loot 1 Gold.')
assert(not m.pendingHerbs and not m.log)
H.SetMode('herbs')
local plant = 'GameObject-0-1-2-3-176584-1'
do
  local R, settings, oldX = H.Routes, H.settings(), x
  local function discoveries(map)
    local yields, visits, last = {}, 0
    assert(R.EachHerb(map, function(e, point, log, visit)
      assert(point.map==map and log.knowledge)
      if last~=visit then visits, last = visits+1, visit end
      yields[e.id] = (yields[e.id] or 0) + e.count
    end))
    return yields, visits
  end
  settings.askToStart = false
  cast(11993,plant,{{herb,3}}); loot(herb); loot(herb,2); loot(herb,2); m:OnLootClosed()
  cast(11993,mob,{{herb,1}}); loot(herb); m:OnLootClosed()
  m:OnCast('UNIT_SPELLCAST_START','player','failed',11993)
  window(plant,{{herb,1}}); loot(herb); m:OnCast('UNIT_SPELLCAST_INTERRUPTED','player','failed',11993)
  settings.askToStart, settings.calm = nil, true
  x=0.4
  cast(2575,vein,{{ore,2}}); loot(ore,2); m:OnLootClosed()
  cast(2575,vein,{{ore,1},{stone,1}}); loot(ore); loot(stone); m:OnLootClosed()
  settings.calm = nil
  x=nil
  cast(2575,other,{{ore,1}}); loot(ore); m:OnLootClosed()
  settings.insights = {positions=false}
  x=0.6
  cast(2575,other,{{ore,1}}); loot(ore); m:OnLootClosed()
  settings.insights = nil
  assert(not m.pendingHerbs and not m.log and #m.sessions==0 and not db.char.herbSessionActive)
  local yields, visits = discoveries(17)
  assert(visits==2 and yields[herb]==3 and yields[ore]==3 and yields[stone]==1,
    'Learn confirmed gathers without prompts, merging split stacks and repeat strikes into visits')
  local otherMap = discoveries(18)
  assert(not next(otherMap), 'Other maps must not inherit these locations')
  m:StartSession(); m:Pause()
  cast(2575,other,{{ore,1}}); loot(ore); m:OnLootClosed()
  assert(m.log.count==0 and #m.log.pickups==0 and discoveries(17)[ore]==4,
    'Paused discoveries must not add playback events')
  m:Pause()
  cast(2575,other,{{ore,1}}); loot(ore); m:OnLootClosed()
  assert(m.log.nodes==1 and m.log.actions==1 and m.log.count==1,
    'The first strike after Resume belongs to the running session')
  m:Reset()
  x=oldX
end
local function autoLoot(spell, guid, rows)
  m:OnCast('UNIT_SPELLCAST_START','player','gather',spell)
  now = now + 4.9
  m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','gather',spell)
  source, slots = guid, rows
  m:OnLootOpened('LOOT_READY')
  now = now + 0.14
  m:OnLootClosed(); m:OnLootClosed()
end
do
  local mare, demon, lotus, heavy, pitch = 248823, 248821, 248822, 248815, 249426
  local plants, ores = catalog.IDs('herbs'), catalog.IDs('mining')
  for _,id in ipairs({mare,demon,lotus,249274,249399,249424,268415,268416,268417,268418}) do
    assert(plants[id] and not ores[id] and catalog.Matches(id,'herbs',7,7) and not catalog.Matches(id,'mining'))
  end
  for _,id in ipairs({2770,2771,2772,2775,2776,3858,7911,10620,11370,heavy,249391,249425,pitch,3340,4278,5833,22202,22203}) do
    assert(ores[id] and not plants[id] and catalog.Matches(id,'mining') and not catalog.Matches(id,'herbs',7,9))
  end
  for _,id in ipairs({249726,251290,251291}) do assert(not catalog.Matches(id,'both')) end
  local rare = 'GameObject-0-1-2-3-566788-1'
  local deposit = 'GameObject-0-1-2-3-566779-2'
  prices[mare],prices[heavy],prices[pitch]=1000,200,300
  autoLoot(11993,rare,{{herb,2},{mare,2}}); loot(herb,2); loot(mare,2)
  assert(m.startPrompt.shown and #m.pendingHerbs==2)
  m:StartSession()
  autoLoot(11993,rare,{{herb,2,uncached=true},{mare,1,uncached=true}}); loot(herb,6); loot(mare,3)
  assert(m.counts[mare]==5)
  assert(m.quantity==13 and m.value==3205000 and m.session.nodes==2 and m.session.actions==2)
  assert(m.counts[herb]==8 and m.history[1].id==mare and m.panel.rows[1].amount.text=='+3')
  autoLoot(11993,'GameObject-0-1-2-3-566786-1',{{demon,1},{13465,2},{lotus,1}})
  loot(lotus); loot(demon); loot(13465,2)
  assert(m.quantity==17 and m.session.nodes==3 and m.gatheredCounts[lotus]==1)
  autoLoot(10248,deposit,{{heavy,2},{pitch,1,uncached=true}}); loot(pitch); loot(heavy,4)
  H.SetMode('mining')
  assert(m.quantity==5 and m.value==1100 and m.session.nodes==1 and m.counts[heavy]==4)
  autoLoot(10248,rare,{{heavy,1}}); loot(heavy)
  autoLoot(11993,mob,{{mare,1}}); loot(mare)
  H.SetMode('both'); assert(m.quantity==22 and m.session.nodes==4 and m.counts[mare]==5)
  H.SetMode('all'); assert(m.quantity==24)
  H.SetMode('herbs'); assert(m.quantity==17 and m.counts[mare]==5)
  m:Reset()
end
do
  local sage, silver, demon = 'GameObject-0-1-2-3-566786-1', 13465, 248821
  prices[silver],prices[demon]=445,10000
  m:StartSession()
  autoLoot(11993,sage,{{silver,3}}); loot(silver,3); loot(demon,2)
  m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','gather',11993)
  source,slots=sage,{{demon,1}}
  m:OnLootOpened('LOOT_READY'); m:OnLootOpened('LOOT_READY')
  m:OnLootClosed(); m:OnLootClosed(); loot(silver,5); loot(demon)
  assert(m.session.nodes==2 and m.session.actions==2 and m.quantity==11 and m.value==33560)
  assert(m.history[1].id==demon and m.history[2].count==5 and m.history[3].count==2 and m.history[4].count==3)
  loot(demon); assert(m.quantity==11)
  ns.Addon.fffharvest('miss'); assert(ns.Addon.lastMessage:find('248821 x1: slot already consumed',1,true))
  autoLoot(11993,plant,{{silver,3}}); loot(silver,3); loot(demon)
  autoLoot(11993,mob,{{demon,2}}); loot(demon,2)
  ns.Addon.fffharvest('miss'); assert(ns.Addon.lastMessage:find('invalid or mixed loot source',1,true))
  H.SetMode('all'); assert(m.quantity==18)
  H.SetMode('herbs'); assert(m.quantity==14 and m.counts[demon]==3 and m.counts[silver]==11)
  autoLoot(11993,'GameObject-0-1-2-3-566788-1',{{herb,3}}); loot(248823,2); loot(herb,3)
  assert(m.quantity==19 and m.counts[248823]==2 and m.session.nodes==4)
  m:Reset()
  m:StartSession()
  autoLoot(11993,sage,{{demon,1},{silver,3}}); loot(demon); loot(silver,3)
  window(sage,{{demon,3}}); m:OnLootClosed(); loot(demon,3)
  assert(m.quantity==7 and m.counts[demon]==4 and m.counts[silver]==3 and m.value==41335)
  assert(m.session.nodes==1 and m.session.actions==1 and m.history[1].count==3 and m.history[1].id==demon)
  loot(demon,3); loot(silver,3)
  assert(m.quantity==7, 'A second window must not reset consumed slots or paired yields')
  window('GameObject-0-1-2-3-566786-2',{{demon,3}}); loot(demon,3)
  assert(m.quantity==7, 'A different plant of the same type needs its own cast')
  autoLoot(11993,sage,{{demon,1}}); loot(demon); now=now+1.1
  window(sage,{{demon,3}}); loot(demon,3)
  assert(m.quantity==8, 'A late window cannot revive a closed gather')
  m:Reset()
  m:StartSession()
  autoLoot(11993,sage,{{demon,5},{silver,3}}); loot(demon,5); loot(silver,3); loot(silver,2)
  assert(m.quantity==10 and m.counts[demon]==5 and m.counts[silver]==5 and m.value==52225)
  assert(m.session.nodes==1 and m.session.actions==1 and m.history[1].id==silver and m.history[1].count==2)
  loot(silver,3); loot(silver,2); loot(demon,5)
  assert(m.quantity==10, 'Repeated stack sizes need another slot')
  autoLoot(11993,sage,{{silver,3}}); loot(demon); loot(silver,3); loot(demon,3)
  assert(m.quantity==17 and m.counts[demon]==9 and m.counts[silver]==8 and m.session.nodes==2)
  autoLoot(11993,sage,{{silver,4}}); loot(silver,2); loot(silver,2); loot(silver,2)
  assert(m.quantity==21 and m.counts[silver]==12, 'Explicit quantity allows two equal stacks, not three')
  m:Reset()
end
do
  local firebloom, icecap = 4625, 13467
  local bloom = 'GameObject-0-1-2-3-2866-1'
  prices[firebloom], prices[icecap] = 779, 1022
  m:StartSession()
  ns.Addon.fffharvest('miss')
  local lastMiss = ns.Addon.lastMessage
  autoLoot(11993,bloom,{{firebloom,3}}); loot(firebloom,3); loot(firebloom)
  assert(m.quantity==4 and m.counts[firebloom]==4 and m.value==3116, 'Count both parts of a bag stack split')
  assert(m.session.nodes==1 and m.session.actions==1 and m.history[1].action==m.history[2].action)
  ns.Addon.fffharvest('miss'); assert(ns.Addon.lastMessage==lastMiss, 'Do not report a matching split as missed loot')
  loot(firebloom); loot(firebloom,3); loot(icecap)
  assert(m.quantity==4, 'Reject repeats and unrelated herbs even during the split window')

  cast(11993,plant,{{icecap,1}}); loot(icecap); m:OnLootClosed(); loot(icecap,3)
  assert(m.quantity==8 and m.counts[icecap]==4 and m.session.nodes==2,
    'Allow the larger part to arrive after the last slot is consumed and the window closes')

  autoLoot(11993,plant,{{icecap,1,shown=2}}); loot(icecap); loot(icecap); loot(icecap)
  assert(m.quantity==10 and m.session.nodes==3, 'Count equal stacks only up to the quantity shown by the loot window')
  cast(11993,nil,{{icecap,1}}); loot(icecap); loot(icecap,3); m:OnLootClosed()
  assert(m.quantity==11 and m.session.nodes==4, 'Do not infer splits beyond the slot count without a source')
  m:Reset()
end
-- Forever closes twice without LOOT_OPENED. Chat can award more than the source count.
local silver, ice, vine = 13465, 13467, 249274
prices[silver], prices[ice], prices[vine] = 500, 1022, 253
autoLoot(11993,plant,{{silver,2}}); loot(silver,4)
assert(m.pendingHerbs and m.pendingHerbs[1].count==4 and m.startPrompt.shown and not m.log)
m:StartSession()
assert(m.quantity==4 and m.value==2000 and m.session.nodes==1)
m:Reset(); m:StartSession()
m:OnCast('UNIT_SPELLCAST_FAILED','player','combat',9835)
autoLoot(11993,plant,{{ice,2},{vine,1}})
now=now+0.01
loot(vine); loot(ice,5)
for _,mode in ipairs({'herbs','all','herbs','both','herbs'}) do
  H.SetMode(mode)
  assert(m.quantity==6 and m.value==5363 and m.session.nodes==1 and m.session.actions==1)
  assert(m.history[1].id==ice and m.history[2].id==vine and #m.history==2)
  assert(m.panel.rows[1].amount.text=='+5' and m.panel.rows[2].amount.text=='+1' and not m.panel.empty.shown)
end
now=now+1.01
loot(ice); loot(herb)
assert(m.quantity==6 and m.log.count==8, 'Expired and unrelated loot must remain ordinary loot')
autoLoot(11993,plant,{{ice,2}})
now=now+0.8; m:OnLootClosed(); now=now+0.3; loot(ice,5)
assert(m.quantity==6, 'Another close must not extend the deadline')
autoLoot(11993,plant,{{ice,2}}); window(mob,{{ice,2}}); loot(ice,2); m:OnLootClosed()
assert(m.quantity==6, 'A new loot window ends the previous gather')
m:Reset()
cast(2575,vein,{{ore,1}}); loot(ore); m:OnLootClosed()
assert(not m.pendingHerbs and not m.log)
H.SetMode('mining')
autoLoot(2575,vein,{{ore,1},{stone,1}}); loot(ore,2); loot(stone)
assert(#m.pendingHerbs==2 and not m.log)
m:StartSession()
assert(m.quantity==3 and m.session.nodes==1 and m.session.actions==1)
for _,e in ipairs(m.log.pickups) do assert(not e.point and not e.location and not e.serverAt) end
cast(2575,vein,{{ore,1}}); loot(ore); m:OnLootClosed()
assert(m.session.nodes==1 and m.session.actions==2 and m.history[1].visit==m.history[3].visit,
  'Accepting Start between strikes must not split a verified mining visit')
m:Reset(); H.SetMode('herbs'); m:StartSession()
local start=now
cast(2575,vein,{{ore,2}}); loot(ore); loot(ore); m:OnLootClosed()
cast(2576,vein,{{ore,1},{stone,1}}); loot(ore); m:OnLootClosed(); loot(stone)
cast(3564,vein,{{ore,2},{crystal,1}}); loot(ore,2); loot(crystal); m:OnLootClosed()
assert(m.quantity==0 and m.log.nodes==1 and m.log.actions==3 and m.log.count==7)
assert(m.log.pickups[1].visit==m.log.pickups[6].visit and m.log.pickups[5].action==m.log.pickups[6].action)
cast(2366,'GameObject-0-1-2-3-176584-1',{{herb,3}}); loot(herb,3); m:OnLootClosed()
window(mob,{{crystal,1}}); loot(crystal); m:OnLootClosed()
m:OnQuest(nil,99,0,10000); m:OnMoney(nil,'You loot 1 Gold.')
now=start+7200; m:Pause(); now=now+7200
local function views()
  for _, row in ipairs({{'herbs',3,1,1,1200000},{'mining',7,1,3,850000},{'both',10,2,4,2050000},{'all',11,2,4,2370000}}) do
    H.SetMode(row[1])
    assert(m.paused and m:Seconds()==7200 and m.quantity==row[2] and m.session.nodes==row[3] and m.session.actions==row[4])
    assert(m.session.value==row[5] and m.value==row[5] and m.panel.rate.text==H.Rate(row[5],7200):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''))
    assert(not next(m.rollingCounts) and m.recentCash==0)
    if m.mode=='mining' then assert(m.counts[ore]==5 and m.counts[stone]==1 and m.counts[crystal]==1 and #m.history==6) end
  end
end
views()
db.profile={herbSession={allLoot=false}}; m:ProfileChanged(); assert(m.mode=='herbs' and m.quantity==3)
db.profile={herbSession={allLoot=true,mode='mining'}}; m:ProfileChanged(); assert(m.mode=='mining' and m.quantity==7)
m:OnDisable(); now=now+300; m:OnEnable(); views(); m:Pause()
H.SetMode('mining')
cast(10248,vein,{{ore,1}}); loot(ore); m:OnLootClosed()
cast(10248,other,{{ore,1}}); loot(ore); m:OnLootClosed()
H.GatherMoved(); cast(10248,other,{{ore,1}}); loot(ore); m:OnLootClosed()
assert(m.session.nodes==4,'Distinct adjacent deposits and returning to the same vein count separately')
cast(10248,nil,{{ore,1}}); loot(ore); m:OnLootClosed()
x=0.201; cast(10248,nil,{{ore,1}}); loot(ore); m:OnLootClosed()
cast(10248,nil,{{ore,1}}); loot(ore); m:OnLootClosed()
assert(m.session.nodes==5,'Use one yard, not the route clustering radius, when no source ID is available')
x=nil; cast(10248,nil,{{ore,1}}); loot(ore); m:OnLootClosed()
assert(m.session.nodes==6 and not m.history[1].point and not m.history[1].location)
local before=m.quantity
for _, event in ipairs({'UNIT_SPELLCAST_FAILED','UNIT_SPELLCAST_INTERRUPTED'}) do
  m:OnCast('UNIT_SPELLCAST_START','player','failed',2575)
  m:OnCast(event,'player','failed',2575); window(vein,{{ore,1}}); loot(ore); m:OnLootClosed()
end
cast(2575,mob,{{crystal,1},{unknown,1}}); loot(crystal); loot(unknown); m:OnLootClosed()
cast(2575,vein,{{ore,1}}); m:OnLootClosed(); now=now+5; loot(ore)
cast(2575,vein,{{ore,1}}); m:Pause(); m:Pause(); loot(ore)
cast(2575,vein,{{ore,1}}); m:OnWorld(); loot(ore)
assert(m.quantity==before and not db.char.harvestResources)
m:OnCast('UNIT_SPELLCAST_START','player','closed',2575)
window(vein,{{ore,2}}); loot(ore); m:OnLootClosed()
now=now+0.5
m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','closed',2575)
assert(m.quantity==before+1, 'Keep early loot when the cast succeeds after the window closes')
now=now+0.6; loot(ore)
assert(m.quantity==before+1, 'Cast success must not restart the one-second window for late loot')
do
  local schedule, cancel, expire = m.ScheduleTimer, m.CancelTimer
  function m:ScheduleTimer(fn, delay, a) expire=function() fn(a) end; return expire end
  function m:CancelTimer(timer) if timer==expire then expire=nil end end
  local function early()
    m:OnCast('UNIT_SPELLCAST_START','player','blind',2575)
    window(nil,{{ore,3}}); loot(ore); m:OnLootClosed(); m:OnLootClosed()
  end
  local total, gathered = m.log.count, m.quantity
  early(); loot(ore); window(nil,{{ore,3}}); loot(ore)
  m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','blind',2575)
  assert(m.quantity==gathered+1 and m.log.count==total+3 and not expire,
    'Only stacks matched before a source-less window closes can count as gathering')
  early(); m:OnCast('UNIT_SPELLCAST_FAILED','player','blind',2575)
  early(); now=now+1.1; expire()
  m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','blind',2575)
  assert(m.quantity==gathered+1 and m.log.count==total+5, 'Failed and expired casts keep only ordinary loot')
  m.ScheduleTimer, m.CancelTimer = schedule, cancel
end
before=m.quantity
m:OnCast('UNIT_SPELLCAST_START','player','early',2575)
window(vein,{{ore,1},{unknown,2}}); loot(ore)
assert(m.quantity==before)
m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player','early',2575); loot(unknown,2); m:OnLootClosed()
assert(m.quantity==before+1 and requested==unknown and not m.log.pickups[#m.log.pickups].gathered)
local total, actions = m.log.count, m.log.actions
loaded=true; m:OnItemInfo(nil,unknown,true)
assert(catalog.Matches(unknown,'mining') and not m.missing and not m.history[1].price)
assert(m.quantity==before+3 and m.log.count==total and m.log.actions==actions and m.history[1].action==m.history[2].action,
  'Learning a second item from a known action must not duplicate loot or actions')
local log=m.log
options.forgetResources.func()
assert(not catalog.Matches(unknown,'mining') and m.log==log and H.View(log,'mining').count==before+3)
do
  local instant = C_Item.GetItemInfoInstant
  local nodes = m.log.nodes
  loaded=false
  cast(2575,other,{{unknown,1}}); loot(unknown); m:OnLootClosed()
  H.SetMode('all'); assert(m.quantity==total+1 and not m.history[1].gathered)
  H.SetMode('mining')
  C_Item.GetItemInfoInstant=function(id) if id==unknown then return id,nil,nil,nil,1,4,0 end return instant(id) end
  loaded=true; m:OnItemInfo(nil,unknown,true)
  assert(m.log.nodes==nodes and m.log.actions==actions and m.quantity==before+3 and m.log.count==total+1,
    'An uncached piece of gear stays ordinary loot')
  C_Item.GetItemInfoInstant=instant
  loaded=false
  cast(2575,other,{{unknown,1}}); loot(unknown); m:OnLootClosed()
  m:OnItemInfo(nil,unknown,false); loaded=true; m:OnItemInfo(nil,unknown,true)
  assert(m.quantity==before+3 and m.log.count==total+2 and not catalog.Matches(unknown,'mining'))
  loaded=false
  H.GatherMoved()
  cast(2575,other,{{unknown,2}}); loot(unknown); loot(unknown); m:OnLootClosed()
  m:OnItemInfo(nil,unknown,true)
  assert(m.quantity==before+3, 'A cache event without class data cannot confirm a material')
  local first = m.log.pickups[#m.log.pickups-1]
  local at, elapsed, zone = first.at, first.elapsed, first.zone
  cast(2575,vein,{{ore,1}}); loot(ore); m:OnLootClosed()
  loaded=true; m:OnItemInfo(nil,unknown,true); m:OnItemInfo(nil,unknown,true)
  assert(first.at==at and first.elapsed==elapsed and first.zone==zone and m.history[3]==first and m.history[1].id==ore)
  assert(m.history[2].action==first.action and m.history[1].action~=first.action and m.log.actions==actions+2
    and m.log.nodes==nodes+2 and m.log.count==total+5 and m.quantity==before+6,
    'Delayed stacks keep their original action and pickup order even after another cast')
  options.forgetResources.func()
  loaded=false
  cast(2575,other,{{unknown,1}}); loot(unknown); m:OnLootClosed()
  m:Reset(); m:StartSession(); loaded=true; m:OnItemInfo(nil,unknown,true)
  assert(m.quantity==0 and m.log.count==0 and not log.pickups[#log.pickups].gathered and not catalog.Matches(unknown,'mining'))
  m:Reset(); loaded=false
  cast(2575,vein,{{unknown,1}}); loot(unknown); m:OnLootClosed()
  assert(not m.pendingHerbs, 'Do not offer Start before learning the material')
  loaded=true; m:OnItemInfo(nil,unknown,true)
  assert(m.pendingHerbs and #m.pendingHerbs==1 and m.pendingHerbs[1].id==unknown)
  m:StartSession(); assert(m.quantity==1 and m.log.nodes==1 and not m.history[1].point)
  options.forgetResources.func()
end
do
  m:Reset()
  local settings, I, R = H.settings(), H.Insights, H.Routes
  local calendar, server, afk, oldX = C_DateAndTime, GetServerTime, UnitIsAFK, x
  local flags, pause, resume = settings.insights, settings.pauseAFK, settings.autoResume
  local hour, away, base = 10, false, now
  C_DateAndTime = {GetCurrentCalendarTime=function() return {year=2026,month=12,monthDay=20,weekday=1,hour=hour} end}
  GetServerTime = function() return 1800000000 + math.floor(now-base) end
  UnitIsAFK = function() return away end
  settings.insights, settings.pauseAFK, settings.autoResume = {players=false}, true, true
  local function pendingStacks()
    loaded=false
    cast(2575,vein,{{unknown,3}}); loot(unknown); loot(unknown,2); m:OnLootClosed()
  end
  local function confirm()
    loaded=true
    m:OnItemInfo(nil,unknown,true); m:OnItemInfo(nil,unknown,true)
  end
  for _, transition in ipairs({'world','manual','automatic'}) do
    x, hour = 0.25, 10
    m:StartSession()
    pendingStacks()
    local active, original, stamp = m.log, I.Bucket(), GetServerTime()
    local first, second = active.pickups[1], active.pickups[2]
    assert(not first.location and not first.serverAt and not original.herbs and original.nodes==0)
    local revision = R.knowledgeRevision
    x, hour, now = 0.85, 11, now+30
    if transition=='world' then
      m:OnWorld()
      cast(2575,other,{{ore,1}}); loot(ore); m:OnLootClosed()
    elseif transition=='manual' then m:Pause(); assert(m.paused)
    else away=true; m:CheckPause(); assert(m.paused) end
    confirm()
    assert(m.log==active and first.node and first.firstAction and first.action==second.action and not second.node)
    assert(first.location.x==0.25 and second.location.x==0.25 and first.serverAt==stamp and first.serverHour==10)
    local mining = I.Metrics(original,'mining')
    assert(original.nodes==1 and original.actions==1 and original.herbs[unknown]==3 and mining.nodes==1
      and mining.actions==1 and mining.attempts==1 and mining.herbs[unknown]==3 and mining.missing)
    local visit = active.sites[#active.sites]
    assert(visit.hit==stamp and visit.x==0.25 and visit.id==unknown)
    assert(R.knowledgeRevision>revision and m.session==H.View(active) and m.gatheredCounts[unknown]==3)
    if transition=='world' then
      assert(m.history[1].id==ore and m.quantity==4 and I.Bucket().herbs[ore]==1 and not I.Bucket().herbs[unknown])
    else
      assert(m.paused and m.quantity==3 and m.log.count==3 and not I.Bucket())
      if away then away=false; m:CheckPause() else m:Pause() end
      assert(not m.paused and I.Bucket().nodes==0)
    end
    m:Reset(); options.forgetResources.func()
  end
  m:StartSession()
  m:OnCast('UNIT_SPELLCAST_START','player','gather',2575)
  pendingStacks(); pendingStacks()
  local veinBucket = I.Bucket()
  m:OnWorld(); confirm()
  assert(m.log.nodes==1 and m.log.actions==2 and m.quantity==6 and veinBucket.nodes==1 and veinBucket.actions==2
    and veinBucket.attempts==2 and veinBucket.herbs[unknown]==6 and m.history[1].visit==m.history[4].visit,
    'Strikes awaiting the same material share a vein, not an action')
  m:Reset(); options.forgetResources.func()
  settings.insights.record=false
  m:StartSession(); pendingStacks()
  settings.insights.record=true
  m:OnWorld(); confirm()
  local pickup = m.history[1]
  local anchor = pickup.location or pickup.point and m.log.route[pickup.point]
  assert(m.quantity==3 and not pickup.serverAt and not I.Bucket().herbs and anchor and anchor.x==x,
    'A gather without Insights still has a route location, not a later Insights sample')
  m:Reset(); options.forgetResources.func()
  m:StartSession(); pendingStacks()
  local rejected, original = m.log.pickups[1], I.Bucket()
  m:OnWorld(); m:OnItemInfo(nil,unknown,false); confirm()
  assert(not rejected.gathered and not rejected.location and not original.herbs and original.actions==0 and not m.log.sites)
  pendingStacks(); m:OnDisable(); m:OnEnable(); confirm()
  assert(m.log.count==6 and m.quantity==0 and not catalog.Matches(unknown,'mining'), 'Disable discards unconfirmed items')
  m:Reset()
  loaded, x = false, 0.67
  cast(2575,vein,{{ore,1},{unknown,1}}); loot(ore); loot(unknown); m:OnLootClosed()
  local originalX = x
  m:StartSession(); x=0.76; confirm()
  assert(m.log.count==1 and not m.history[2], 'Do not move unresolved pre-start items into a session')
  local found, total = nil, 0
  assert(R.EachHerb(17,function(e,p,source,visit)
    if p.x==originalX then
      assert(source.knowledge and (not found or found==visit))
      total, found = total + e.count, visit
    end
  end))
  assert(total==2, 'Learn pre-start materials once at their original coordinates after accepting Start')
  options.forgetResources.func()
  m:Reset()
  settings.insights, settings.pauseAFK, settings.autoResume = flags, pause, resume
  C_DateAndTime, GetServerTime, UnitIsAFK, x = calendar, server, afk, oldX
end
local old = {pickups={{id=crystal,count=1,zone='Field'},{id=herb,count=2,zone='Field',gathered=true,node=true}},
  zones={Field={seconds=90}},seconds=90,allLoot=true,filtered=true}
assert(H.View(old,'mining').count==0 and H.View(old,'both').count==2)
m:Reset(); H.SetMode('both'); assert(not m.started and not m.log)
do
  local panel = m.panel
  local firebloom, icecap = 4625, 13467
  local bloom = 'GameObject-0-1-2-3-2866-1'
  local function take(id, name, count, variant)
    m:OnLoot(nil, 'You receive loot: |Hitem:'..id..(variant or '')..'|h['..name..']|hx'..count..'.')
  end
  m:StartSession()
  local active = m.log
  for _, stack in ipairs({3, 6, 1}) do
    autoLoot(11993, bloom, {{firebloom, stack}}); take(firebloom, 'Firebloom', stack)
  end
  for _, stack in ipairs({1, 3, 2}) do
    autoLoot(11993, plant, {{icecap, stack}}); take(icecap, 'Icecap', stack)
  end
  assert(not panel.mouseWheel and panel.rows[6].shown and panel.rows[1].amount.text=='+2')
  local tooltip, shift = GameTooltip, IsShiftKeyDown
  GameTooltip = {Hide = function() end}
  IsShiftKeyDown = function() return false end
  panel.refreshPrices.scripts.OnClick(panel.refreshPrices, 'RightButton')
  GameTooltip, IsShiftKeyDown = tooltip, shift
  local quick = panel.quickSettings
  assert(quick.shown)
  quick.summary.scripts.OnClick()
  assert(panel.rows[1].name.text=='Firebloom'
    and panel.rows[1].amount.text=='10' and panel.rows[1].value.text=='77s 90c', 'Combine Firebloom stacks into one row')
  assert(panel.rows[2].name.text=='Icecap' and panel.rows[2].amount.text=='6' and panel.rows[2].value.text=='61s 32c'
    and not panel.rows[3].shown, 'Keep separate totals for different items')
  prices[firebloom] = 500
  m:Refresh()
  quick.summaryByValue.scripts.OnClick()
  assert(panel.rows[1].name.text=='Icecap' and panel.rows[2].name.text=='Firebloom', 'Sort by total value, not by name')
  prices[firebloom] = 1000
  m:Refresh()
  assert(panel.rows[1].name.text=='Firebloom' and panel.rows[1].value.text=='1g 0c' and panel.rows[1].amount.text=='10',
    'Sort by current total value, not unit price')
  options.summaryByValue.set(nil, false)
  assert(quick.summaryByValue.text=='Sort summary by total value: Off')
  quick:Hide()
  H.SetMode('mining')
  assert(panel.empty.shown and not panel.rows[1].shown, 'Respect the tracker profession filter')
  m:OnMoney(nil, 'You loot 1 Gold.')
  H.SetMode('all')
  assert(panel.bagLabel.text=='Session value' and panel.bags.text=='2g 61s 32c', 'Include item prices and cash')
  assert(panel.total.text:find('Cash: 1g 0c') and not panel.rows[3].shown, 'Keep cash outside the item summary')

  for i = 1, 10 do take(900100 + i, ('Extra %02d'):format(i), 1) end
  local info, api, gear = C_Item.GetItemInfo, Auctionator.API.v1, 900120
  function C_Item.GetItemInfo(id)
    if id == gear then return 'Gear',nil,2,nil,nil,nil,nil,nil,nil,nil,0,4 end
    return info(id)
  end
  function api.GetAuctionPriceByItemLink(_, link)
    if link == 'item:900120:1' then return 2000 end
    if link == 'item:900120:2' then return 3000 end
  end
  take(gear, 'Gear', 2, ':1'); take(gear, 'Gear', 1, ':2')
  assert(panel.mouseWheel and panel.rows[1].value.text=='No price' and panel.rows[10].name.text=='Extra 10')
  local function Scroll(delta) panel.scripts.OnMouseWheel(panel, delta) end
  local height = panel.height
  -- Scrolling should keep the displayed quotes until the next price refresh.
  prices[firebloom] = 2000
  Scroll(-1)
  assert(panel.rows[1].name.text=='Extra 02' and panel.rows[10].name.text=='Firebloom'
    and panel.rows[10].amount.text=='10', 'Scroll to session items older than the ten latest pickups')
  assert(panel.rows[10].value.text=='1g 0c', 'Scrolling must not reprice the session')
  prices[firebloom] = 1000
  for i = 1, 3 do Scroll(-1) end
  assert(panel.rows[1].name.text=='Extra 04' and panel.rows[10].name.text=='Icecap' and panel.height==height,
    'Keep ten rows visible at the end of the list')
  assert(panel.rows[9].name.text=='Gear' and panel.rows[9].amount.text=='3' and panel.rows[9].value.text=='70s 0c',
    'Group one item ID while using separate quotes for its variants')
  panel.compact.scripts.OnClick()
  assert(not panel.mouseWheel and not panel.rows[1].shown and panel.compact.text=='Expand')
  panel.compact.scripts.OnClick()
  assert(panel.mouseWheel and panel.rows[10].name.text=='Icecap')
  Scroll(1)
  assert(panel.rows[1].name.text=='Extra 03')
  options.summaryByValue.set(nil, true)
  assert(panel.rows[1].name.text=='Firebloom' and panel.rows[2].name.text=='Gear' and panel.rows[3].name.text=='Icecap'
    and panel.rows[4].name.text=='Extra 01' and panel.rows[5].name.text=='Extra 02',
    'Return to the top when sorting changes and order equal values by name')
  options.summary.set(nil, false)
  options.summaryByValue.set(nil, false)
  assert(not panel.mouseWheel and panel.rows[1].amount.text=='+1' and panel.rows[2].amount.text=='+2'
    and m.log==active, 'Switch back without resetting the session')
  C_Item.GetItemInfo, api.GetAuctionPriceByItemLink = info, nil
  m:Reset()
  H.SetMode('both')
end
m:OnDisable()
db.char,db.profile=oldChar,oldProfile
GetTime,H.PlayerPosition,C_Spell,C_Item,Auctionator,C_Container=clock,position,spells,items,auction,bags
GetNumLootItems,GetLootSlotLink,GetLootSlotInfo,GetLootSourceInfo=nil,nil,nil,nil
