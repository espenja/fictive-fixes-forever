const fs = require('node:fs');
const path = require('node:path');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = require(process.argv[2] || 'fengari');
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
const modules = path.join(__dirname, '../Modules');
const files = fs.readFileSync(path.join(modules, 'Modules.xml'), 'utf8');
const loadHerbs = Array.from(files.matchAll(/Inventory\\(Herb\w+\.lua)/g), ([, file]) => {
  const source = fs.readFileSync(path.join(modules, 'Inventory', file), 'utf8');
  return `assert(load(${JSON.stringify(source)}, '@${file}'))('FictiveFixesForever', ns)`;
}).join('\n');
const status = lauxlib.luaL_dostring(state, to_luastring(`
  unpack = table.unpack
  local function noop() end
  local now = 100
  function GetTime() return now end
  math.randomseed(123)
  local zone = 'Felwood'
  function GetRealZoneText() return zone end
  function time() return 1700000000 + math.floor(now) end
  date = os.date
  local methods = {}
  for name in ('SetDrawLayer SetAllPoints SetMovable SetClampedToScreen EnableMouse RegisterForDrag StartMoving StopMovingOrSizing SetNormalFontObject SetHighlightFontObject SetHeight SetTexture SetTexCoord SetJustifyH SetWordWrap SetFrameStrata ClearAllPoints'):gmatch('%S+') do methods[name] = noop end
  methods.EnableMouseWheel = noop
  function methods:SetWidth(width) self.width=width end
  function methods:GetWidth() return self.width end
  function methods:IsMouseOver() return false end
  function methods:GetEffectiveScale() return 1 end
  function methods:GetLeft() return 0 end
  function methods:GetTop() return 500 end
  function GetCursorPosition() return 0,0 end
  function methods:GetCenter() return 161,250 end
  local sounds=0
  function PlaySound() sounds=sounds+1 end
  function CreateFrame() return setmetatable({shown=true, scripts={}}, {__index=methods}) end
  UIParent = CreateFrame()
  UIParent.height = 1080
  methods.SetBlendMode = noop
  methods.SetVertexColor = noop
  function methods:SetTexCoord(_,_,top) self.top=top end
  methods.CreateTexture, methods.CreateFontString = CreateFrame, CreateFrame
  function methods:SetSize(w,h) self.width,self.height=w,h end
  function methods:GetHeight() return self.height end
  function methods:SetText(value) self.text=value:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','') end
  function methods:SetColorTexture(r) self.red=r end
  function methods:SetTextColor(r) self.red=r end
  function methods:SetAlpha(a) self.alpha=a end
  function methods:SetPoint(...) self.y=select(-1,...) end
  function methods:SetScript(key,fn) self.scripts[key]=fn end
  function methods:SetShown(show)
    if self.shown == show then return end
    self.shown=show
    local fn=self.scripts[show and 'OnShow' or 'OnHide']
    if fn then fn(self) end
  end
  function methods:Show() self:SetShown(true) end
  function methods:Hide() self:SetShown(false) end
  function methods:IsShown() return self.shown end
  local m={RegisterEvent=noop,UnregisterAllEvents=noop,ScheduleRepeatingTimer=function() return 1 end,CancelTimer=noop}
  local herbPanel={}
  local addon={db={char={},profile={herbPanel={lists={}}},RegisterCallback=noop,UnregisterCallback=noop},
    NewModule=function(_,name) return name=='HerbPanel' and herbPanel or m end,
    RegisterChatCommand=noop,UnregisterChatCommand=noop}
  local ns={Addon=addon}
  NUM_BAG_SLOTS=0
  local items={13463,13463,4338}
  C_Container={GetContainerNumSlots=function() return #items end,GetContainerItemID=function(_,i) return items[i] end}
  C_Container.GetContainerNumFreeSlots=function() return 3,0 end
  C_Item={GetItemInfoInstant=function(id) return nil,nil,nil,nil,1,7,id==4338 and 5 or 9 end,
    GetItemCount=function(id) return id==13463 and 12 or 1 end}
  local names={[13463]='Dreamfoil',[13467]='Icecap',[13465]='Mountain Silversage'}
  C_Item.GetItemInfo=function(id) return names[id] end
  local prices={[13463]=10000,[13468]=5025}
  Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
  LOOT_ITEM_SELF='You receive loot: %s.'
  LOOT_ITEM_SELF_MULTIPLE='You receive loot: %sx%d.'
  LOOT_ITEM_PUSHED_SELF_MULTIPLE='%2$d herbs: %1$s.'
  ${loadHerbs}
  local H=ns.Harvest
  local options=m.options.args
  local goals=options.goals.args
  local function set(key,value) goals[key].set({key},value) end
  m:OnEnable()
  local panel=m.panel
  local herb='|cff00ff00|Hitem:13463:0|h[Dreamfoil]|h|r'
  local function loot(text) m:OnLoot(nil,'You receive loot: '..text..'.') end
  loot(herb)
  assert(not panel.shown and m.quantity==0)
  m:OnCast(nil,'player',nil,11993)
  m:OnLootOpened()
  now=110
  loot('|Hitem:4338|h[Cloth]|h')
  m:OnLoot(nil,'Other receives loot: '..herb..'.')
  loot(herb..'x3')
  loot('|Hitem:13468|h[Black Lotus]|h')
  m:OnLoot(nil,'2 herbs: '..herb..'.')
  assert(panel.shown and m.quantity==6 and m.value==55025 and panel.bags.text=='12g 0c')
  assert(m.session.nodes==1 and panel.space.text=='Low: 3 free')
  assert(m.session.pickups[1].at==time() and m.session.pickups[1].zone=='Felwood')
  assert(panel.lights.mode=='lotus' and panel.lights.burstAge==0)
  set('goalCount','10')
  set('goal','herb')
  assert(panel.goal.shown and panel.goal.amount.text=='5 / 10' and panel.goal.title.text=='Dreamfoil')
  panel.goal.scripts.OnUpdate(panel.goal,0.2)
  assert(panel.goal.fill.width==149)
  assert(panel.rows[1].amount.text=='+2' and panel.rows[2].value.text=='50s 25c' and panel.rows[3].value.text=='3g 0c')
  local a,b,c=table.unpack(m.notices)
  assert(a.y < b.y and b.y < c.y and c.name.text=='Dreamfoil' and c.value.text=='2g 0c')
  assert(c.y == -270 and c.icon and not c.bg, 'Start one quarter down with an icon and no background')
  assert(panel.glow.shown and panel.crest.top == 0)
  panel.scripts.OnUpdate(panel,0.4)
  assert(panel.glow.alpha > 0.95)
  panel.scripts.OnUpdate(panel,0.5)
  assert(not panel.glow.shown and not panel.scripts.OnUpdate)
  local lights = panel.lights
  local spark = lights.dust[1]
  local brightness, startY = spark.alpha, spark.y
  local star, y, wing = lights.stars[1].alpha, lights.seed.y, lights.wings.width
  lights.scripts.OnUpdate(lights,0.5)
  assert(lights.stars[1].alpha ~= star and lights.seed.y ~= y and lights.seed.y < 0 and lights.seed.y > -26)
  assert(lights.wings.width ~= wing)
  assert(spark.alpha < brightness and spark.y < startY, 'Dust should fall and fade behind the fairy')
  for i=1,9 do lights.scripts.OnUpdate(lights,0.1) end
  assert(not spark.shown, 'Old dust should disappear')
  for i=1,300 do
    lights.scripts.OnUpdate(lights,0.05)
    assert(lights.seed.y >= -27 and lights.seed.y <= -5, 'Keep flight inside the header')
  end
  assert(lights.dust[1] == spark and spark.shown, 'Reuse the spark on later flights')
  m.options.args.lights.set(nil,false)
  assert(not lights.shown and not lights.scripts.OnUpdate)
  m.options.args.lights.set(nil,true)
  assert(lights.shown and lights.scripts.OnUpdate)
  c.scripts.OnUpdate(c,1.9)
  assert(c.y < -370 and c.alpha > 0 and c.alpha < 1)
  c.scripts.OnUpdate(c,0.6)
  assert(not c.shown)
  m:OnLootClosed()
  now=230
  m:Tick()
  assert(panel.goal.eta.text=='~2 min')
  now=710
  zone='Winterspring'
  m:OnZone()
  assert(m.session.zones.Felwood.seconds==600)
  m:Pause()
  for i=1,9 do lights.scripts.OnUpdate(lights,0.1) end
  assert(lights.seed.y==-43 and panel.goal.eta.text=='Paused')
  now=1010
  m:OnCast(nil,'player',nil,2366)
  loot(herb)
  assert(m:Seconds()==600 and m.session.count==6 and panel.clock.text=='Paused')
  m:Pause()
  assert(not m.paused and m:Seconds()==600)
  lights.IsMouseOver=function() return true end
  GetCursorPosition=function() return 161+lights.x,500+lights.y end
  for i=1,3 do lights.scripts.OnUpdate(lights,0.1) end
  assert(lights.mode=='dart')
  lights.IsMouseOver=nil
  now=2210
  loot(herb)
  items={}
  m:Refresh()
  assert(panel.rate.text=='11g 50c' and panel.bags.text=='0c' and panel.clock.text=='00:30:00')
  assert(panel.recent.text=='15m/hr: 0c' and panel.nodes.text=='2.0 nodes/hr')
  m.options.args.notices.set(nil,false)
  m:OnCast(nil,'player',nil,2366)
  for i=1,10 do loot(herb) end
  assert(#m.history==10 and m.quantity==16 and m.value==155025 and panel.rows[10].amount.text=='+1')
  assert(panel.recent.text=='15m/hr: 40g 0c' and m.session.nodes==2)
  assert(panel.goal.eta.text=='Complete' and panel.goal.target==panel.goal.width)
  set('goalGold','20')
  set('goal','gold')
  assert(panel.goal.remaining.text=='4g 49s 75c left' and not panel.goal.complete)
  m:ShowJournal('Sessions')
  local j=m.journal
  assert(j.rows[1].right.text=='15g 50s 25c')
  j.rows[1].scripts.OnClick(j.rows[1])
  assert(j.pages==2 and j.rows[1].detail.text:find('Winterspring') and j.context.text:find('Dreamfoil x3'))
  j.scripts.OnMouseWheel(j,-1)
  assert(j.rows[5].left.text=='Dreamfoil  x3' and j.rows[5].detail.text:find('Felwood'))
  m:ShowJournal('Herbs')
  assert(j.rows[1].detail.text:find('15 gathered') and j.rows[2].left.text=='Black Lotus')
  m:ShowJournal('Zones')
  assert(j.rows[1].left.text=='Winterspring' and j.rows[1].detail.text:find('00:20:00'))
  assert(j.rows[2].detail.text:find('00:10:00'))
  j.sort.scripts.OnClick()
  assert(j.sort.text=='By quantity' and j.rows[1].detail.text:find('10 herbs'))
  local lists=addon.db.profile.herbPanel.lists
  lists[#lists+1]={id='raid',name='Raid',craftQuantities={[13444]=3,[13454]=2}}
  set('goalList','raid')
  set('goal','plan')
  m:ShowJournal('Plan')
  assert(panel.goal.amount.text=='12 / 15' and j.rows[1].detail.text:find('No price'))
  assert(j.rows[2].left.text=='Dreamfoil' and j.rows[2].right.text=='12 / 10')
  prices[13467],prices[13465]=5000,10000
  m:Refresh()
  assert(j.rows[1].detail.text:find('2g 0c') and j.rows[3].right.text=='1 / 3')
  set('goalRealm',true)
  assert(not panel.goal.shown and j.rows[1].right.text=='No realm counts')
  function GetNormalizedRealmName() return 'Here' end
  Syndicator={API={GetInventoryInfoByItemID=function(id) return {characters={
    {realmNormalized='Here',bags=1},{realmNormalized='Here',bank=id==13463 and 9 or 2},
    {realmNormalized='Other',bags=100}}} end}}
  m:Refresh()
  assert(panel.goal.complete and j.rows[1].right.text=='3 / 3 complete' and j.rows[2].right.text=='10 / 10')
  ns.HerbTargets.Find('raid').craftQuantities={[13444]=6}
  ns.HerbTargets.Changed('raid')
  assert(not panel.goal.complete and j.rows[2].right.text=='10 / 12')
  set('goal','none')
  set('goalList','none')
  local fairy=options.fairy.args
  assert(fairy.sparkleCopper.validate(nil,'0.25')~=true and fairy.sparkleCopper.validate(nil,'3')==true)
  for _,personality in ipairs({'calm','curious','playful','energetic'}) do fairy.personality.set(nil,personality) end
  fairy.automatic.set(nil,false)
  fairy.color.set(nil,0.2,0.4,0.6)
  assert(lights.color[1]==0.2)
  fairy.sound.set(nil,true)
  local normal={id=13463,count=2}
  for _,price in ipairs({2500,10000,25000,50000}) do
    H.StyleNotice(c,normal,price)
    H.AnimateNotice(c,0.3)
    assert(c.effect.minimum==price*2 and c.aura.shown)
    H.Reward(normal,price)
  end
  H.Reward({id=13468,count=1},false)
  assert(sounds==2 and lights.mode=='lotus')
  H.StyleNotice(c,normal,false)
  assert(not c.aura.shown and not c.sparks[1].shown)
  local themes=0
  for key in pairs(options.theme.values) do
    options.theme.set(nil,key)
    for i=1,25 do lights.scripts.OnUpdate(lights,0.05) end
    themes=themes+1
  end
  assert(themes==10)
  options.theme.set(nil,'moonwell')
  assert(lights.motes[6].shown)
  options.theme.set(nil,'celestial')
  assert(not lights.motes[3].shown and not lights.motes[6].shown)
  options.theme.set(nil,'forest')
  for _,sprite in ipairs(lights.motes) do assert(not sprite.shown) end
  prices[13468]=nil
  m:Refresh()
  assert(panel.total.text:find(' + ?',1,true))
  Auctionator=nil
  m:Refresh()
  assert(panel.rate.text=='No price' and panel.rows[1].value.text=='No price')
  local red=panel.bg.red
  m.options.args.theme.set(nil,'ember')
  assert(panel.bg.red~=red)
  m:Reset()
  assert(panel.empty.shown and not panel.rows[1].shown and m.quantity==0 and not m.timer)
  m:OnCast(nil,'player',nil,2366)
  loot(herb)
  m:OnDisable()
  m:OnEnable()
  m:Open()
  m:ShowJournal('Pickups')
  assert(j.rows[1].right.text=='No price' and j.rows[2].right.text=='1g 0c')
  assert(j.rows[1].detail.text:find(date('%Y-%m-%d  %H:%M:%S',time()),1,true))
  j.scripts.OnMouseWheel(j,-1)
  assert(j.rows[6].left.text=='Dreamfoil  x3' and not j.rows[7].shown)
  m:ShowJournal('Sessions')
  assert(j.rows[2].right.text=='15g 50s 25c' and not j.rows[3].shown)
  Auctionator={API={v1={GetAuctionPriceByItemID=function() return 250000 end}}}
  m:OnCast(nil,'player',nil,2366)
  loot(herb..'x2')
  assert(m.session.value==500000 and lights.burstAge==0)
  for i=1,10 do lights.scripts.OnUpdate(lights,0.1) end
  assert(not lights.burst[1].shown)
  m:OnDisable()
  assert(not panel.shown and not a.shown)
`));
if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
console.log('Herb session: loot, quantities, prices, history, hourly rate, themes and animation passed in Fengari.');
