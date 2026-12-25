const fs = require('node:fs');
const path = require('node:path');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = require(process.argv[2] || 'fengari');
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
const modules = path.join(__dirname, '../Modules');
const inventory = path.join(modules, 'Inventory');
const files = fs.readFileSync(path.join(inventory, 'Harvest', 'Harvest.xml'), 'utf8');
// HerbPanel supplies the shared crafting targets used by Harvest goals.
const scripts = ['../Economy/Pricing.lua', '../Economy/Inventory.lua', '../Economy/Resources.lua', 'HerbPanel.lua', ...Array.from(files.matchAll(/<Script file="([^"]+\.lua)"/g),
  ([, relative]) => 'Harvest/' + relative.replaceAll('\\', '/'))];
const loadHerbs = scripts.map(file => {
  const source = fs.readFileSync(path.join(inventory, file), 'utf8');
  return `assert(load(${JSON.stringify(source)}, '@${file}'))('FictiveFixesForever', ns)`;
}).join('\n');
// Classic uses doubles. Avoid Fengari's signed 32-bit overflow in the vendor's bit buffers.
const deflate = fs.readFileSync(path.join(modules, '../Libs/LibDeflate/LibDeflate.lua'), 'utf8')
  .replace('local pow = 1', 'local pow = 1.0').replaceAll('*16777216', '*16777216.0');
const insightCases = ['Encounters', 'Background', 'Intelligence', 'Availability', 'Population', 'Observations',
  'Codec', 'Rollup', 'StorageStats', 'Storage', 'Families', 'Revisions', 'Filters', 'Performance', 'Sharing', 'Maps'].map(name => {
  const file = `Herb${name}.lua`;
  const source = fs.readFileSync(path.join(__dirname, file), 'utf8');
  return `assert(load(${JSON.stringify('local H,I,R,m,addon,options=...\n' + source)}, '@${file}'))(H,H.Insights,H.Routes,m,addon,options)`;
}).join('\n');
const status = lauxlib.luaL_dostring(state, to_luastring(`
  unpack = table.unpack
  local deflate=assert(load(${JSON.stringify(deflate)}, '@LibDeflate.lua'))()
  function LibStub(name) assert(name=='LibDeflate'); return deflate end
  local function noop() end
  local now = 100
  function GetTime() return now end
  math.randomseed(123)
  local zone = 'Felwood'
  local kind = 'none'
  function GetInstanceInfo() return zone,kind,1,nil,nil,nil,nil,42 end
  function GetRealZoneText() return zone end
  function time() return 1700000000 + math.floor(now) end
  date = os.date
  local methods = {}
  function wipe(t) for key in pairs(t) do t[key]=nil end; return t end
  methods.RegisterEvent,methods.UnregisterAllEvents=noop,noop
  methods.SetNumeric,methods.SetMaxLetters=noop,noop
  methods.SetVertexOffset,methods.AddMaskTexture=noop,noop
  for name in ('SetDrawLayer SetAllPoints SetMovable SetClampedToScreen EnableMouse RegisterForDrag StartMoving StopMovingOrSizing SetNormalFontObject SetHighlightFontObject SetHeight SetTexture SetTexCoord SetJustifyH SetWordWrap SetFrameStrata ClearAllPoints'):gmatch('%S+') do methods[name] = noop end
  function methods:EnableMouseWheel(enabled) self.mouseWheel=enabled end
  methods.RegisterForClicks = noop
  methods.SetFont,methods.SetTextInsets,methods.SetAutoFocus=noop,noop,noop
  methods.SetFocus,methods.ClearFocus,methods.HighlightText=noop,noop,noop
  methods.SetMultiLine,methods.SetFontObject,methods.SetScrollChild,methods.SetCursorPosition=noop,noop,noop,noop
  function methods:GetFrameLevel() return self.frameLevel or 1 end
  function methods:SetFrameLevel(level) self.frameLevel=level end
  function methods:GetText() return self.text end
  function methods:SetWidth(width) self.width=width end
  function methods:SetHeight(height) self.height=height end
  function methods:GetWidth() return self.width end
  function methods:IsMouseOver() return false end
  function methods:GetEffectiveScale() return 1 end
  function methods:GetLeft() return 0 end
  function methods:GetTop() return 500 end
  function GetCursorPosition() return 0,0 end
  function methods:GetCenter() return 161,250 end
  local sounds=0
  function PlaySound() sounds=sounds+1 end
  function CreateFrame(kind,_,parent)
    local frame=setmetatable({shown=true, scripts={},parent=parent}, {__index=methods})
    if kind=='EditBox' then function frame:SetText(value) self.text=value end end
    return frame
  end
  UIParent = CreateFrame()
  UIParent.height,UIParent.width = 1080,1920
  methods.SetBlendMode = noop
  methods.SetVertexColor = noop
  function methods:SetDesaturated(value) self.desaturated=value end
  function methods:SetTexCoord(left,right,top,bottom) self.u0,self.u1,self.top,self.uvBottom=left,right,top,bottom end
  methods.CreateTexture, methods.CreateFontString, methods.CreateMaskTexture = CreateFrame, CreateFrame, CreateFrame
  function methods:SetTexture(texture) self.texture=texture end
  function methods:SetSize(w,h) self.width,self.height=w,h end
  function methods:GetHeight() return self.height end
  function methods:SetText(value) self.text=value:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','') end
  function methods:SetColorTexture(r,g,b,a) self.red,self.green,self.blue,self.opacity=r,g,b,a end
  function methods:SetTextColor(r) self.red=r end
  function methods:SetAlpha(a) self.alpha=a end
  function methods:SetPoint(...)
    if select('#',...)>=2 then self.x,self.y=select(-2,...) end
  end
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
    RegisterChatCommand=function(self,cmd,fn) self[cmd]=fn end,UnregisterChatCommand=noop,
    Print=function(self,message) self.lastMessage=message end}
  local ns={Addon=addon}
  NUM_BAG_SLOTS=0
  local items={{isBound=false,itemID=13463,stackCount=5},{isBound=false,itemID=13463,stackCount=7},{isBound=false,itemID=4338,stackCount=20}}
  C_Container={GetContainerNumSlots=function() return #items end,GetContainerItemInfo=function(_,i) return items[i] end}
  C_Container.GetContainerNumFreeSlots=function() return 3,0 end
  C_Item={GetItemInfoInstant=function(id) return nil,nil,nil,nil,1,7,id==4338 and 5 or 9 end,
    GetItemFamily=function(id) return id==2447 and 32 or 1024 end,
    RequestLoadItemDataByID=noop,GetItemCount=function(id) return id==13463 and 12 or 1 end}
  local names={[13463]='Dreamfoil',[13467]='Icecap',[13465]='Mountain Silversage'}
  C_Item.GetItemInfo=function(id) return names[id],nil,1 end
  local prices={[13463]=10000,[13468]=5025}
  Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
  function m:IsEnabled() return true end
  GOLD_AMOUNT,SILVER_AMOUNT,COPPER_AMOUNT='%d Gold','%d Silver','%d Copper'
  LOOT_ITEM_SELF='You receive loot: %s.'
  LOOT_ITEM_SELF_MULTIPLE='You receive loot: %sx%d.'
  LOOT_ITEM_PUSHED_SELF_MULTIPLE='%2$d herbs: %1$s.'
  ${loadHerbs}
  local H=ns.Harvest
  do
    -- Backpack, four 12-slot bags, a 26-slot herb bag and an accessible bank bag.
    local original,quotes=C_Container,prices
    local slots={[0]={},{},{},{},{},{},{{isBound=false,itemID=13468,stackCount=20}}}
    local capacity={[0]=16,12,12,12,12,26,12}
    local function add(bag,id,n)
      while n>0 do
        if #slots[bag]==capacity[bag] then bag=bag+1 end
        table.insert(slots[bag],{isBound=false,itemID=id,stackCount=math.min(n,20)})
        n=n-20
      end
      return bag
    end
    local bag=0
    for _,stack in ipairs({{8838,40},{13463,307},{13464,140},{13465,162},{13466,533},{13468,6},{249274,40}}) do
      bag=add(bag,stack[1],stack[2])
    end
    add(5,2447,4); add(5,8836,265); add(5,8838,112); add(5,249424,23)
    prices={[2447]=17,[8836]=2455,[8838]=1300,[13463]=5589,[13464]=1711,[13465]=529,
      [13466]=1999,[13468]=70990,[249274]=279,[249424]=815}
    NUM_BAG_SLOTS,NUM_TOTAL_EQUIPPED_BAG_SLOTS=4,5
    C_Container={GetContainerNumSlots=function(b) return capacity[b] end,
      GetContainerNumFreeSlots=function(b) return capacity[b]-#slots[b],b==5 and 32 or 0 end,
      GetContainerItemInfo=function(b,s) return slots[b][s] end}
    local tracker={panel={},counts={},cash=0}
    local function check()
      local value,unknown,free=H.RefreshValues(tracker,false)
      local count=0
      for _,n in pairs(tracker.bagCounts) do count=count+n end
      assert(value==4410616 and not unknown and count==1632 and free==3,'Include the 404 herbs in bag 5 but not the bank')
      assert(tracker.bagCounts[8838]==152 and tracker.bagCounts[249424]==23 and tracker.bagCounts[13468]==6)
    end
    check()
    slots[0][1],slots[5][1]=slots[5][1],slots[0][1]
    check()
    C_Container,prices=original,quotes
    NUM_BAG_SLOTS,NUM_TOTAL_EQUIPPED_BAG_SLOTS=0,nil
  end
  local pages=m.options.args
  local options={fairy=pages.fairy, goals=pages.goals}
  for _,page in pairs(pages) do
    for key,control in pairs(page.args) do options[key]=control end
  end
  local goals=options.goals.args
  local function set(key,value) goals[key].set({key},value) end
  m:OnEnable()
  local panel=m.panel
  local herb='|cff00ff00|Hitem:13463:0|h[Dreamfoil]|h|r'
  local function loot(text) m:OnLoot(nil,'You receive loot: '..text..'.') end
  local function openHerb()
    m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player',nil,2366)
    m:OnLootOpened('LOOT_OPENED')
  end
  loot(herb)
  m:OnMoney(nil,'You loot 1 Gold.')
  m:OnQuest(nil,123,0,10000)
  assert(not panel.shown and not m.log and not m.startPrompt and #m.sessions==0)
  openHerb()
  loot(herb)
  assert(m.startPrompt.shown and not m.log and not m.timer)
  m.startPrompt.cancel.scripts.OnClick()
  loot(herb)
  assert(not m.startPrompt.shown and not m.log and #m.sessions==0)
  do
    local originalTime, elapsed = GetTime, 599
    function GetTime() return originalTime() + elapsed end
    local delay = options.startPromptDelayMinutes
    openHerb(); loot(herb)
    assert(not m.startPrompt.shown and not m.pendingHerbs, 'Not now should suppress fresh gathers for 10 minutes')
    elapsed=600
    openHerb(); loot(herb)
    assert(m.startPrompt.shown and #m.pendingHerbs==1, 'The next gather should prompt at the 10-minute boundary')
    delay.set(nil,2)
    m.startPrompt.cancel.scripts.OnClick()
    elapsed=719
    openHerb(); loot(herb)
    assert(not m.startPrompt.shown and not m.pendingHerbs)
    elapsed=720
    openHerb(); loot(herb)
    assert(m.startPrompt.shown and #m.pendingHerbs==1, 'Use the configured two-minute delay')
    m.startPrompt.cancel.scripts.OnClick()
    delay.set(nil,0)
    openHerb(); loot(herb)
    assert(m.startPrompt.shown and #m.pendingHerbs==1, 'Zero minutes removes the wait')
    delay.set(nil,10)
    GetTime=originalTime
  end
  options.calm.set(nil,true)
  openHerb(); loot(herb)
  assert(not m.pendingHerbs and not m.startPrompt.shown and not m.log)
  options.calm.set(nil,false)
  options.askToStart.set(nil,false)
  openHerb(); loot(herb)
  assert(not m.startPrompt.shown and not m.log)
  options.askToStart.set(nil,true)
  openHerb(); loot(herb)
  now=now+30
  m.startPrompt.scripts.OnUpdate(m.startPrompt)
  assert(not m.startPrompt.shown and not m.log and not m.pendingHerbs)
  now=140
  m:OnCast('UNIT_SPELLCAST_SUCCEEDED','player',nil,11993)
  m:OnLootOpened()
  loot('|Hitem:4338|h[Cloth]|h')
  m:OnLoot(nil,'Other receives loot: '..herb..'.')
  loot(herb..'x3')
  loot('|Hitem:13468|h[Black Lotus]|h')
  m:OnLoot(nil,'2 herbs: '..herb..'.')
  assert(m.startPrompt.shown and not m.log and #m.sessions==0)
  m.startPrompt.start.scripts.OnClick()
  assert(not m.startPrompt.shown and panel.session.text=='Stop' and #m.log.pickups==3)
  assert(panel.shown and m.quantity==6 and m.value==55025 and panel.bags.text=='12g 0c')
  do
    local instant,info=C_Item.GetItemInfoInstant,C_Item.GetItemInfo
    local requested
    C_Item.RequestLoadItemDataByID=function(id) requested=id end
    C_Item.GetItemInfoInstant=function(id) if id~=13468 then return instant(id) end end
    C_Item.GetItemInfo=function(id) if id~=13468 then return info(id) end end
    items[4]={isBound=false,itemID=13468,stackCount=2}
    prices[4338]=90000
    m:Refresh()
    assert(requested==13468 and panel.bags.text=='12g 0c + ?')
    local toggle=panel.refreshPrices.scripts.OnClick
    local oldTooltip,oldShift=GameTooltip,IsShiftKeyDown
    local shift=false
    GameTooltip={Hide=noop}
    IsShiftKeyDown=function() return shift end
    toggle(nil,'RightButton')
    local quick=panel.quickSettings
    assert(quick.shown and quick.x==6 and not panel.valueDebug)
    quick.facing.scripts.OnClick(); assert(options.showHerbFacing.get()); quick.facing.scripts.OnClick()
    quick.minimap.scripts.OnClick(); assert(options.showHerbRange.get()=='farming')
    quick.minimap.scripts.OnClick(); assert(options.showHerbRange.get()=='always')
    quick.minimap.scripts.OnClick(); assert(options.showHerbRange.get()=='off')
    local oldCombat=InCombatLockdown
    InCombatLockdown=function() return false end
    assert(quick.paint.text=='Map paint: Off')
    quick.paint.scripts.OnClick()
    assert(quick.paint.text=='Map paint: In session' and options.mapPaint.get()=='farming')
    quick.paint.scripts.OnClick()
    assert(quick.paint.text=='Map paint: Always' and options.mapPaint.get()=='always')
    quick.paint.scripts.OnClick()
    assert(quick.paint.text=='Map paint: Off' and options.mapPaint.get()=='off')
    InCombatLockdown=oldCombat
    toggle(nil,'RightButton'); assert(not quick.shown)
    panel.GetCenter=function() return 1750,250 end
    toggle(nil,'RightButton'); assert(quick.shown and quick.x==-6)
    panel.GetCenter=nil
    prices[13463]=20000
    quick.breakdown.scripts.OnClick(); assert(not quick.shown)
    shift=true
    local d=panel.valueDebug
    assert(d.shown and d.rows[1].name.text=='Dreamfoil' and d.rows[1].count.text=='12')
    assert(d.rows[1].price.text=='1g 0c' and d.total.text==panel.bags.text,'Inspect the original quote before refreshing')
    assert(d.rows[2].price.text=='Loading' and d.rows[2].count.text=='2' and d.rows[2].total.text=='--')
    prices[13463]=10000
    C_Item.GetItemInfoInstant,C_Item.GetItemInfo=instant,info
    m:OnItemInfo(nil,13468,true)
    assert(panel.bags.text=='13g 50c','Update newly identified herbs without a bag event')
    assert(d.count.text=='14' and d.total.text==panel.bags.text and not d.rows[3].shown)
    assert(d.rows[2].id.text=='13468' and d.rows[2].price.text=='50s 25c' and d.rows[2].total.text=='1g 50c')
    d.copy.scripts.OnClick()
    local report=d.copyView.box.text
    assert(report:find('13463\\tDreamfoil\\t12\\t10000\\t120000',1,true))
    assert(report:find('14 items | 130050 copper',1,true))
    items[1],items[2],items[3],items[4]=items[4],items[3],{isBound=false,itemID=13463,stackCount=12},nil
    m:Refresh()
    assert(panel.bags.text=='13g 50c','Sorting or merging stacks must not change bag value')
    items[3].stackCount=13
    m:Refresh()
    assert(panel.bags.text=='14g 50c','Count live stacks even if the aggregate item count is stale')
    assert(d.rows[1].count.text=='13' and d.total.text==panel.bags.text)
    assert(d.copyView.box.text==report,'Do not replace selected text during a bag update')
    d.copyView.box.scripts.OnEscapePressed(); assert(not d.copyView.shown)
    prices[13468]=nil
    toggle(nil,'LeftButton')
    assert(d.rows[2].source.text=='Vendor only' and d.total.text=='113g 0c')
    prices[13468]=650000
    d.refresh.scripts.OnClick()
    assert(d.rows[2].source.text=='Capped' and d.total.text=='113g 0c')
    d.filterButton.scripts.OnClick()
    assert(d.rows[1].id.text=='13468' and not d.rows[2].shown)
    d.copy.scripts.OnClick()
    assert(d.copyView.box.text:find('650000\\t500000\\t--\\tCapped',1,true))
    d.copyView.back.scripts.OnClick()
    prices[13468]=5025
    toggle(nil,'RightButton'); assert(not d.shown)
    toggle(nil,'RightButton'); d.close.scripts.OnClick(); assert(not d.shown)
    GameTooltip,IsShiftKeyDown=oldTooltip,oldShift
    items={{isBound=false,itemID=13463,stackCount=12}}
    prices[4338]=nil
    m:Refresh()
  end
  do
    local tooltip=CreateFrame()
    GameTooltip=tooltip
    tooltip.SetOwner,tooltip.AddLine=noop,noop
    tooltip.height=50
    function tooltip:GetEffectiveScale() return 1.5 end
    function tooltip:SetPoint(edge,parent,target,_,offset)
      assert(parent==panel)
      self.edge,self.target,self.offset=edge,target,offset
    end
    local function hover(top)
      panel.GetTop=function() return top end
      panel.refreshPrices.scripts.OnEnter(panel.refreshPrices)
    end
    hover(300)
    assert(tooltip.edge=='BOTTOM' and tooltip.target=='TOP' and tooltip.offset>0)
    hover(430)
    assert(tooltip.edge=='TOP' and tooltip.target=='BOTTOM' and tooltip.offset<0)
    panel.GetTop,GameTooltip=nil,nil
  end
  assert(m.session.nodes==1 and panel.space.text=='3 free')
  do
    local slots=C_Container.GetContainerNumFreeSlots
    C_Container.GetContainerNumFreeSlots=function() return 48,0 end
    m:Refresh(); assert(panel.space.text=='48 free')
    C_Container.GetContainerNumFreeSlots=function() return 0,0 end
    m:Refresh(); assert(panel.space.text=='Bags full')
    C_Container.GetContainerNumFreeSlots=slots
    m:Refresh()
  end
  assert(m.session.pickups[1].at==time() and m.session.pickups[1].zone=='Felwood')
  assert(panel.lights.mode=='lotus' and panel.lights.burstAge==0)
  set('goalCount','10')
  set('goal','herb')
  assert(panel.goal.shown and panel.goal.amount.text=='5 / 10' and panel.goal.title.text=='Dreamfoil')
  panel.goal.scripts.OnUpdate(panel.goal,0.2)
  assert(panel.goal.fill.width==149)
  do
    local quick=panel.quickSettings
    local height=panel.height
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
  end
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
  pages.tracker.args.lights.set(nil,false)
  assert(not lights.shown and not lights.scripts.OnUpdate)
  pages.tracker.args.lights.set(nil,true)
  assert(lights.shown and lights.scripts.OnUpdate)
  c.scripts.OnUpdate(c,1.9)
  assert(c.y < -370 and c.alpha > 0 and c.alpha < 1)
  c.scripts.OnUpdate(c,0.6)
  assert(not c.shown)
  m:OnLootClosed()
  now=260
  m:Tick()
  assert(panel.goal.eta.text=='~2 min')
  prices[13463]=20000
  panel.refreshPrices.scripts.OnClick()
  assert(panel.glow.shown and panel.bags.text=='24g 0c' and m.value==105025)
  assert(panel.rate.text=='315g 7s 50c' and panel.recent.text=='15m/hr: 315g 7s 50c')
  assert(panel.rows[1].value.text=='4g 0c' and m.session.value==55025 and m:Seconds()==120)
  panel.scripts.OnUpdate(panel,0.4)
  assert(panel.glow.alpha>0.95)
  panel.refreshPrices.scripts.OnClick()
  assert(panel.glow.alpha==0 and m.quantity==6 and #m.log.pickups==3)
  panel.scripts.OnUpdate(panel,0.9)
  assert(not panel.glow.shown and not panel.scripts.OnUpdate)
  prices[13463]=10000
  now=740
  zone='Winterspring'
  m:OnZone()
  assert(m.session.zones.Felwood.seconds==600)
  assert(panel.pause.shown and panel.pause.text=='Pause' and panel.pause.y==panel.session.y)
  panel.pause.scripts.OnClick()
  assert(panel.pause.text=='Resume' and panel.session.text=='Finish')
  for i=1,9 do lights.scripts.OnUpdate(lights,0.1) end
  assert(lights.seed.y==-43 and panel.goal.eta.text=='Paused')
  now=1040
  openHerb()
  loot(herb)
  prices[13463]=15000
  panel.refreshPrices.scripts.OnClick()
  assert(m.paused and not m.timer and m.value==80025 and m.session.value==55025)
  prices[13463]=10000
  assert(m:Seconds()==600 and m.session.count==6 and panel.clock.text=='Paused')
  m:Pause()
  assert(not m.paused and m:Seconds()==600)
  lights.IsMouseOver=function() return true end
  GetCursorPosition=function() return 161+lights.x,500+lights.y end
  for i=1,3 do lights.scripts.OnUpdate(lights,0.1) end
  assert(lights.mode=='dart')
  lights.IsMouseOver=nil
  now=2240
  loot(herb)
  items={}
  m:Refresh()
  assert(panel.rate.text=='11g 50c' and panel.bags.text=='0c' and panel.clock.text=='00:30:00')
  assert(panel.recent.text=='15m/hr: 0c' and panel.nodes.text=='2.0 nodes/hr')
  pages.tracker.args.notices.set(nil,false)
  openHerb()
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
  assert(j.actions.shown and j.rows[1].stripe.shown and j.rows[1].rate.text:find('/hr',1,true))
  j.rows[1].scripts.OnDoubleClick(j.rows[1])
  assert(not j.actions.shown and not j.rows[1].rate.shown and not j.rows[1].stripe.shown)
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
    options.greyscale.set(nil,true)
    assert(panel.crest.desaturated and panel.bagIcon.desaturated and panel.rows[1].icon.desaturated)
    assert(panel.bg.red==panel.bg.green and panel.bg.green==panel.bg.blue and panel.strip.red==panel.strip.blue)
    assert(lights.wings.desaturated and lights.tint[1]==lights.tint[2] and not H.Money(12345):find('|c',1,true))
    if lights.season then assert(lights.motes[1].desaturated) end
    options.greyscale.set(nil,false)
    assert(not panel.crest.desaturated and panel.bg.red==H.themes[key].base[1] and not lights.wings.desaturated)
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
  assert(m.value==650000 and not m.missing and m.session.value==155025)
  Auctionator=nil
  panel.refreshPrices.scripts.OnClick()
  assert(m.value==500000 and m.missing and panel.rows[1].value.text=='No price')
  local red=panel.bg.red
  pages.tracker.args.theme.set(nil,'ember')
  assert(panel.bg.red~=red)
  set('goalGold','20')
  set('goal','gold')
  m:Pause()
  now=now+120
  do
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
  end
  now=now-120
  set('goal','none')
  assert(panel.empty.shown and not panel.rows[1].shown and m.quantity==0 and not m.timer)
  assert(not panel.statsDivider.shown)
  assert(panel.session.text=='Start' and panel.clock.text=='Stopped' and not m.log)
  do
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
  end
  do
    local prior=#m.sessions
    local quick=panel.quickSettings
    quick.calm.scripts.OnClick(); assert(options.calm.get() and not panel.lights.shown)
    quick.greyscale.scripts.OnClick(); assert(panel.crest.desaturated)
    local sounds=0
    local oldSound=PlaySound
    PlaySound=function() sounds=sounds+1 end
    options.fairy.args.sound.set(nil,true)
    options.notices.set(nil,true)
    m:StartSession(); openHerb(); loot('|Hitem:13468|h[Black Lotus]|h')
    assert(m.log and not m.paused and m.quantity==1 and panel.crest.desaturated)
    assert(not lights.shown and not lights.scripts.OnUpdate and not panel.glow.shown and sounds==0)
    for _,notice in ipairs(m.notices) do assert(not notice.shown) end
    panel.refreshPrices.scripts.OnClick(); assert(not panel.glow.shown)
    local oldZone=zone
    zone='Thunder Bluff'; m:OnWorld(); assert(m.paused and not m.cityPromptOffered)
    zone=oldZone; m:OnWorld(); assert(not m.paused)
    options.calm.set(nil,false)
    assert(options.notices.get() and options.fairy.args.sound.get() and panel.crest.desaturated)
    options.fairy.args.sound.set(nil,false); options.greyscale.set(nil,false)
    PlaySound=oldSound
    m:Reset(); table.remove(m.sessions,prior+1)
  end
  assert(not panel.encounters.shown)
  panel.refreshPrices.scripts.OnClick()
  assert(not m.log and not m.timer and panel.clock.text=='Stopped' and panel.glow.shown)
  openHerb(); loot(herb)
  assert(m.startPrompt.shown)
  m.startPrompt.cancel.scripts.OnClick()
  openHerb(); loot(herb)
  assert(not m.startPrompt.shown and not m.pendingHerbs)
  panel.session.scripts.OnClick()
  assert(m.log and m.quantity==0, 'Manual Start works during the delay without counting declined loot')
  openHerb()
  loot(herb)
  do
    local lastMessage=addon.lastMessage
    m:OnDisable()
    m:OnEnable()
    assert(addon.lastMessage==lastMessage, 'Resuming after a reload does not announce a finish')
  end
  m:Open()
  m:ShowJournal('Pickups')
  assert(j.rows[1].right.text=='No price' and j.rows[2].right.text=='1g 0c')
  assert(j.rows[1].detail.text:find(date('%Y-%m-%d  %H:%M:%S',time()),1,true))
  j.scripts.OnMouseWheel(j,-1)
  assert(j.rows[6].left.text=='Dreamfoil  x3' and not j.rows[7].shown)
  m:ShowJournal('Sessions')
  assert(j.rows[2].right.text=='15g 50s 25c' and not j.rows[3].shown)
  m:Reset()
  Auctionator={API={v1={GetAuctionPriceByItemID=function() return 250000 end}}}
  m:StartSession()
  openHerb()
  loot(herb..'x2')
  assert(m.session.value==500000 and lights.burstAge==0)
  for i=1,10 do lights.scripts.OnUpdate(lights,0.1) end
  assert(not lights.burst[1].shown)
  m:OnDisable()
  assert(not panel.shown and not a.shown)
  m:OnEnable()
  m:Open()
  assert(m.quantity==2 and options.mode.get()=='herbs')
  m:Reset()
  local before=#m.sessions
  m:StartSession()
  m:OnMoney(nil,'You loot 1 Gold.')
  m:OnQuest(nil,123,0,10000)
  local start=m.started
  assert(start and m.quantity==0 and m.value==0 and panel.empty.shown)
  now=now+30
  openHerb()
  loot(herb)
  loot('|Hitem:4338|h[Cloth]|hx2')
  assert(m.quantity==1 and m.value==250000 and m.session.nodes==1)
  m:ShowJournal('Pickups')
  assert(load(${JSON.stringify(fs.readFileSync(path.join(__dirname,'HerbTracker.lua'),'utf8'))}, '@HerbTracker.lua'))(H,m,options)
  assert(panel.mode.text=='Show all')
  panel.mode.scripts.OnClick(panel.mode)
  assert(options.mode.get()=='all' and panel.mode.text=='Show herbs')
  assert(m.started==start and panel.title.text=='All loot' and m.quantity==3)
  assert(m.value==770000 and m.cash==20000 and j.rows[1].left.text=='Cloth  x2')
  openHerb()
  loot(herb..'x2')
  m:Pause()
  now=now+60
  panel.mode.scripts.OnClick(panel.mode)
  assert(options.mode.get()=='herbs' and panel.mode.text=='Show all')
  assert(m.paused and m:Seconds()==30 and m.quantity==3 and m.session.nodes==2)
  assert(m.value==750000 and j.rows[1].left.text=='Dreamfoil  x2' and #m.history==2)
  m:OnDisable()
  now=now+100
  m:OnEnable()
  assert(m.paused and m:Seconds()==30 and m.quantity==3)
  m:Pause()
  options.mode.set(nil,'all')
  assert(m.value==1270000 and m.quantity==5 and #m.sessions==before+1)
  assert(panel.mode.text=='Show herbs')
  m:Reset()
  options.mode.set(nil,'herbs')
  options.mode.set(nil,'all')
  assert(not m.started and m.value==0 and m.cash==0 and #m.history==0)
  local cached=false
  C_Item.GetItemInfo=function(id)
    if id==99 and not cached then return end
    local quality=id==98 and 0 or 2
    return 'Item',nil,quality,nil,nil,nil,nil,nil,nil,nil,100,nil,nil,id==97 and 1 or 0
  end
  Auctionator.API.v1.GetAuctionPriceByItemID=function(_,id) if id~=99 then return 5000 end end
  local cloth='|Hitem:4338|h[Cloth]|h'
  m:OnLoot(nil,'Other receives loot: '..cloth..'.')
  assert(not m.started)
  m:StartSession()
  m:OnMoney(nil,'Your share of the loot is 1 Gold, 2 Silver, 3 Copper.')
  assert(m.session.count==0 and panel.bags.text=='1g 2s 3c' and m.value==10203)
  now=now+60
  loot(cloth..'x2')
  loot('|Hitem:97|h[Bound gear]|h')
  loot('|Hitem:98|h[Junk]|h')
  loot('|Hitem:99|h[Unquoted]|h')
  assert(m.missing and m.value==20403)
  cached=true
  m:OnItemInfo(nil,99,true)
  assert(not m.missing and m.value==20503 and panel.rows[1].value.text=='1s 0c')
  m:OnQuest(nil,123,500,9497)
  assert(m.value==30000 and m.quantity==5 and panel.rate.text=='180g 0c')
  assert(panel.nodes.text=='300.0 items/hr' and panel.recent.text=='15m/hr: 180g 0c')
  assert(m.session.count==5 and m.session.value==29900 and m.session.missing)
  m:Pause()
  m:OnMoney(nil,'You loot 1 Gold.')
  m:OnQuest(nil,123,0,10000)
  loot(cloth)
  assert(m.cash==19700 and m.quantity==5)
  m:Pause()
  now=now+840
  m:Tick()
  assert(panel.recent.text=='15m/hr: 7g 91s 88c')
  m:ShowJournal('Sessions')
  assert(j.rows[1].detail.text:find('5 items') and j.rows[2].detail.text:find('5 items'))
  j.rows[1].scripts.OnDoubleClick(j.rows[1])
  assert(j.rows[1].left.text=='Quest gold' and j.context.text:find('Cloth x2'))
  panel.items.scripts.OnClick()
  if j.sortBy=='count' then j.sort.scripts.OnClick() end
  assert(j.items.text=='Items' and j.rows[1].left.text=='Looted coins' and j.rows[1].right.text=='1g 2s 3c')
  m:OnDisable()
  now=now+3600
  m:OnEnable()
  assert(m:Seconds()==900 and m.cash==19700 and m.quantity==5)
  options.mode.set(nil,'herbs')
  assert(panel.empty.shown and m.value==0 and panel.bagLabel.text=='Herbs in bags')
  m:ShowJournal('Sessions')
  assert(j.rows[1].detail.text:find('0 herbs') and j.rows[2].detail.text:find('3 herbs'))
  loot(cloth)
  loot(herb)
  m:OnMoney(nil,'You loot 3 Copper.')
  assert(m.quantity==0 and m.cash==0)
  options.mode.set(nil,'all')
  assert(m.quantity==7 and m.cash==19703 and m:Seconds()==900)
  assert(panel.recent.text=='15m/hr: 11g 92s 0c')
  m:Reset()
  m:OnDisable()
  m:OnEnable()
  assert(not m.started and m.quantity==0)
  m:StartSession()
  m:OnMoney(nil,'You loot 3 Copper.')
  assert(m.cash==3 and m.quantity==0 and m.session.value==3)
  m:OnDisable()

  -- Keep report totals independent of the earlier test sessions.
  addon.db.char={}
  m:OnEnable()
  m:Open()
  m:ShowJournal('Runs')
  assert(j.empty.shown)
  zone,kind='Dire Maul','party'
  m:OnWorld()
  assert(not m.log and #m.sessions==0,'Dungeon entry must not start recording')
  m:StartSession()
  m:OnWorld()
  addon.fffharvest('name East route')
  loot(cloth..'x2')
  m:OnMoney(nil,'You loot 1 Gold.')
  now=now+60
  m:ShowJournal('Runs')
  assert(j.rows[2].left.text:find('Active') and j.rows[2].right.text=='2g 0c')
  assert(j.rows[2].detail.text:find('00:01:00') and not j.rows[3].shown)
  panel.compact.scripts.OnClick()
  assert(panel.height==127 and not panel.rows[1].shown and panel.bags.text=='2g 0c')
  assert(not panel.statsDivider.shown)
  assert(not panel.encounters.shown)
  assert(panel.nodes.text=='00:01:00' and panel.rate.text=='120g 0c')
  m:Pause()
  now=now+300
  m:OnMoney(nil,'You loot 5 Gold.')
  assert(panel.nodes.text=='Paused')
  m:Pause()
  m:OnDisable()
  now=now+100
  m:OnEnable()
  m:OnWorld()
  assert(panel.compact.text=='Expand' and panel.height==127)
  openHerb()
  loot(herb..'x2')
  panel.mode.scripts.OnClick()
  m:ShowJournal('Runs')
  assert(j.rows[2].right.text=='1g 0c' and not j.rows[3].shown)
  panel.mode.scripts.OnClick()
  panel.compact.scripts.OnClick()
  assert(panel.height>127 and panel.rows[1].shown and panel.rows[1].name.text=='Dreamfoil')
  assert(panel.encounters.shown and panel.statsDivider.shown)
  assert(panel.recent.y>panel.encounters.y and panel.nodes.y==panel.recent.y and panel.space.y==panel.recent.y)
  H.Insights.LoadEncounterTotals({observations={{watched=1200,encounters=4},{watched=600,encounters=2}}})
  m:Tick()
  assert(panel.encounters.total.text=='Player encounters: 6' and panel.encounters.rate.text=='12.0 encounters/hr')
  H.Insights.LoadEncounterTotals(m.log)
  now=now+60
  zone,kind='Feralas','none'
  m:OnWorld()
  assert(j.rows[1].right.text=='3g 0c/run' and j.rows[1].detail.text:find('00:02:00'))
  now=now+30
  zone,kind='Dire Maul','party'
  m:OnWorld()
  now=now+60
  zone,kind='Feralas','none'
  m:OnWorld()
  assert(j.rows[1].right.text=='1g 50s 0c/run' and j.rows[1].detail.text:find('Avg 00:01:30'))
  assert(j.rows[1].detail.text:find('Fast 00:01:00') and j.rows[1].detail.text:find('Slow 00:02:00'))
  assert(j.rows[2].right.text=='0c' and j.rows[2].detail.text:find('Previous: 3g 0c'))
  m:Reset()
  zone,kind='Raid','raid'
  m:OnWorld()
  assert(not m.started)
  zone,kind='Dire Maul','party'
  m:OnWorld()
  m:StartSession()
  m:ShowJournal('Sessions')
  local editor=j.editor.box
  j.actions.rename.scripts.OnClick()
  assert(editor.text=='Dire Maul' and j.editor.shown)
  editor:SetText('  East route  ')
  m:Tick()
  editor.scripts.OnEnterPressed()
  assert(not j.editor.shown and j.rows[1].left.text=='Now  ·  East route')
  j.rows[2].scripts.OnClick(j.rows[2])
  assert(j.rows[2].stripe.shown and not j.rows[1].stripe.shown and j.actions.shown)
  j.actions.rename.scripts.OnClick()
  editor:SetText('Discard this')
  editor.scripts.OnEscapePressed()
  assert(j.rows[2].left.text=='East route' and not j.editor.shown)
  j.actions.rename.scripts.OnClick()
  editor:SetText('   ')
  editor.scripts.OnEnterPressed()
  assert(j.rows[2].left.text=='Dire Maul')
  j.actions.rename.scripts.OnClick()
  editor:SetText('East |route')
  m:OnMoney(nil,'You loot 2 Gold.')
  editor.scripts.OnEnterPressed()
  assert(j.rows[2].left.text=='East route' and j.rows[1].right.text=='2g 0c')
  now=now+90
  m:Reset()
  m:ShowJournal('Runs')
  assert(j.rows[1].right.text=='2g 0c/run' and j.rows[1].detail.text:find('00:01:30'))
  Auctionator.API.v1.GetAuctionPriceByItemID=function() return 10000 end
  m:ShowJournal('Compare')
  j.rows[1].scripts.OnClick(j.rows[1])
  j.rows[1].scripts.OnClick(j.rows[1])
  assert(j.rows[1].middle.text=='East route' and j.rows[2].right.text=='00:03:30')
  assert(j.rows[5].middle.text=='2g 0c' and j.rows[5].right.text=='3g 0c')
  assert(j.rows[7].middle.text=='2g 0c' and j.rows[7].right.text=='5g 0c')
  assert(j.rows[6].middle.text=='80g 0c' and j.rows[8].right.text=='85g 71s 43c')
  m:ShowJournal('Farms')
  assert(j.rows[1].left.text=='Dire Maul' and j.rows[1].right.text=='66g 66s 67c/hr')
  j.reportAction.scripts.OnClick()
  assert(j.rows[1].left.text=='East route' and j.rows[1].right.text=='60g 0c/hr' and not j.rows[2].shown)
  j.reportAction.scripts.OnClick()
  assert(j.rows[3].right.text=='5g 0c' and j.rows[4].right.text=='80g 0c/hr')
  panel.mode.scripts.OnClick()
  assert(j.rows[3].right.text=='1g 0c')
  panel.mode.scripts.OnClick()
  now=now+8*86400
  m:ShowJournal('Farms')
  assert(j.rows[1].right.text=='0c' and j.rows[2].right.text=='0c' and j.rows[3].right.text=='5g 0c')
  zone,kind='Feralas','none'
  m:StartSession()
  m:OnMoney(nil,'You loot 4 Gold.')
  now=now+60
  m:ShowJournal('Sessions')
  j.rows[2].scripts.OnClick(j.rows[2])
  j.actions.delete.scripts.OnClick()
  j.rows[1].scripts.OnClick(j.rows[1])
  assert(not j.editor.shown and j.actions.shown and #m.sessions==3)
  j.rows[2].scripts.OnClick(j.rows[2])
  j.actions.delete.scripts.OnClick()
  assert(j.editor.warning.text:find('East route') and not editor.shown and not j.actions.shown)
  j.editor.cancel.scripts.OnClick()
  assert(not j.editor.shown and #m.sessions==3)
  j.actions.delete.scripts.OnClick()
  m:Tick()
  j.editor.confirm.scripts.OnClick()
  assert(#m.sessions==2 and m:Seconds()==60 and m.cash==40000)
  assert(j.rows[2].right.text=='3g 0c' and not j.rows[3].shown)
  m:ShowJournal('Farms')
  assert(j.rows[3].right.text=='7g 0c')
  m:ShowJournal('Sessions')
  m:Pause()
  j.actions.delete.scripts.OnClick()
  assert(j.editor.warning.text:find('reset'))
  j.editor.confirm.scripts.OnClick()
  assert(not m.started and not m.paused and not m.timer and m.cash==0 and #m.sessions==1)
  m:OnDisable()
  m:OnEnable()
  assert(not m.started and #m.sessions==1)
  for i=1,8 do m:StartSession(); m:OnMoney(nil,'You loot 1 Gold.'); m:Reset() end
  m:ShowJournal('Sessions')
  j.scripts.OnMouseWheel(j,-1)
  assert(j.page==2 and j.rows[1].right.text=='3g 0c')
  assert(j.rows[1].stripe.shown and j.index==1)
  j.pickups.scripts.OnClick()
  assert(not j.all and j.rows[1].left.text=='Dreamfoil  x2' and j.rows[3].left.text=='Cloth  x2' and not j.actions.shown)
  m:ShowJournal('Sessions')
  j.scripts.OnMouseWheel(j,-1)
  j.actions.delete.scripts.OnClick()
  j.editor.confirm.scripts.OnClick()
  assert(j.page==1 and j.pages==1 and j.rows[8].right.text=='1g 0c')
  for i=1,8 do j.actions.delete.scripts.OnClick(); j.editor.confirm.scripts.OnClick() end
  assert(j.empty.shown and not j.rows[1].shown and not j.actions.shown and #m.sessions==0)
  m:OnDisable()

  do
    -- Playback works for old logs even on a client without player coordinates.
    function methods:SetParent(parent) self.parent=parent end
    UIParent.width=1920
    function methods:SetScale(scale) self.scale=scale end
    function methods:GetScale() return self.scale or 1 end
    function methods:SetClipsChildren(enabled) self.clipped=enabled end
    methods.SetThickness=noop
    methods.SetStartPoint,methods.SetEndPoint=noop,noop
    function methods:CreateLine() return CreateFrame() end
    function methods:GetParent() return self.parent end
    function methods:SetFormattedText(fmt,...) self:SetText(fmt:format(...)) end
    GameTooltip={IsOwned=function() return false end}
    m:OnEnable()
    m:Open()
    m:StartSession()
    m:OnMoney(nil,'You loot 1 Gold.')
    now=now+20
    loot(cloth..'x2')
    now=now+20
    m:Reset()
    m:ShowJournal('Sessions')
    j.actions.playback.scripts.OnClick()
    local w=m.playback
    assert(w.map.empty.shown and w.value.text=='1g 0c' and w.time==0)
    assert(not w.map.controls.shown)
    w.next.scripts.OnClick()
    assert(w.time==20 and w.value.text=='3g 0c' and w.rate.text=='540g 0c / hr')
    w.prev.scripts.OnClick()
    assert(w.time==0 and w.value.text=='1g 0c')
    for _,speed in ipairs({30,60,1,5,10}) do
      w.speed.scripts.OnClick(w.speed)
      w.seek(0)
      w.play.scripts.OnClick()
      w.scripts.OnUpdate(w,0.5)
      assert(w.time==speed/2)
      w.play.scripts.OnClick()
      w.scripts.OnUpdate(w,1)
      assert(w.time==speed/2)
    end
    GetCursorPosition=function() return 585,0 end
    w.track.scripts.OnMouseDown(w.track,'LeftButton')
    w.track.scripts.OnMouseUp()
    assert(w.time==30 and not w.playing)
    w.play.scripts.OnClick()
    w.scripts.OnUpdate(w,2)
    assert(w.time==40 and not w.playing)
    w:Hide()

    local x,y,map=0.1,0.2,17
    local function vector(a,b) return {GetXY=function() return a,b end} end
    CreateVector2D=vector
    C_Map={GetBestMapForUnit=function() return map end,
      GetPlayerMapPosition=function() if x then return vector(x,y) end end,
      GetMapInfo=function(id) return {name='Area '..id} end,
      GetWorldPosFromMapPos=function(_,v) local a,b=v:GetXY(); return 1,vector(b*2000,a*3000) end,
      GetMapArtLayers=function() return {{layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256}} end,
      GetMapArtLayerTextures=function() return {1,2,3,4,5,6,7,8,9,10,11,12} end}
    local sample
    function m:ScheduleRepeatingTimer(fn,interval)
      if type(fn)=='function' then sample=fn end
      return fn
    end
    function m:CancelTimer(fn) if fn==sample then sample=nil end end
    local function move(dt,a,b) now=now+dt; x,y=a,b; sample() end
    m:StartSession()
    openHerb()
    loot(herb)
    local log=m.log
    assert(log.route[log.pickups[1].point].x==0.1)
    move(2,0.1,0.2)
    assert(#log.route==1 and log.route[1].stop==2)
    move(2,0.12,0.2)
    move(2,0.14,0.2)
    assert(#log.route==2 and log.route[2].t==6)
    local _,px,py=H.RoutePosition(log.route,4)
    assert(math.abs(px-0.12)<0.00001 and py==0.2)
    move(0.5,0.15,0.2)
    move(0.5,0.15,0.21)
    loot(cloth)
    local anchor=log.pickups[2].point
    assert(log.route[anchor].y==0.21 and log.route[anchor-1].x==0.15)
    map=1456
    m:OnWorld()
    assert(not sample and panel.clock.text=='Paused (city)' and not panel.pause.shown)
    assert(panel.session.text=='Finish' and m.cityPrompt.shown)
    m.cityPrompt.keep.scripts.OnClick()
    m:OnWorld()
    assert(not m.cityPrompt.shown and not sample and m.paused)
    assert(log.route[#log.route].map==17,'Do not add a city point when closing the route segment')
    now=now+60
    x,map=0.18,17
    m:OnWorld()
    assert(log.route[#log.route].gap and m:Seconds()==7)
    m:Pause()
    assert(not sample)
    now=now+60
    m:Pause()
    assert(sample and m:Seconds()==7)
    move(2,0.85,0.88)
    assert(log.route[#log.route].gap)
    move(2,nil,nil)
    loot(cloth)
    assert(not log.pickups[3].point)
    move(2,0.86,0.89)
    assert(log.route[#log.route].gap and not select(2,H.RoutePosition(log.route,11)))
    map=18
    move(2,0.2,0.3)
    m:OnMoney(nil,'You loot 3 Gold.')
    assert(log.route[#log.route].map==18 and log.route[#log.route].gap)
    H.OpenPlayback(log)
    assert(w.map.mapID==17 and w.map.tiles[12].shown and w.map.pins[1].shown)
    assert(math.abs(w.map.tiles[12].width-510*234/1002)<0.001)
    w.seek(4)
    assert(w.map.coords.text=='12.0, 20.0' and w.value.text=='1g 0c')
    local view=w.map.view
    local mx,my=100,400
    GetCursorPosition=function() return mx,my end
    view.scripts.OnMouseWheel(view,1)
    assert(view.clipped and view.width==510 and w.map.width==765 and w.map.percent.text=='150%')
    assert(w.map.panX==50 and w.map.panY==50 and w.time==4)
    assert(w.map.marker.y==-102 and w.map.pins[1].y==-102 and w.map.pins[1].width==14)
    assert(math.abs(w.map.tiles[12].width-765*234/1002)<0.001)
    view.scripts.OnDragStart(view)
    mx,my=-500,900
    view.scripts.OnUpdate(view)
    assert(w.map.panX==255 and w.map.panY==170)
    mx,my=700,-100
    view.scripts.OnUpdate(view)
    view.scripts.OnDragStop(view)
    assert(w.map.panX==0 and w.map.panY==0 and not view.scripts.OnUpdate)
    mx,my=100,400
    for i=1,10 do view.scripts.OnMouseWheel(view,1) end
    assert(w.map.width==4080 and w.map.height==2720)
    w.map.fit.scripts.OnClick()
    view.scripts.OnMouseWheel(view,-1)
    assert(w.map.width==510 and w.map.panX==0 and w.map.panY==0)
    w.resize.scripts.OnMouseDown(w.resize,'LeftButton')
    mx=mx+204
    w.resize.scripts.OnUpdate(w.resize)
    w.resize.scripts.OnMouseUp(w.resize)
    assert(w:GetScale()==1.25 and not w.resize.scripts.OnUpdate)
    w.map.pins[1].scripts.OnMouseWheel(w.map.pins[1],1)
    w.route.scripts.OnClick()
    assert(w.map.pins[2].shown)
    w.map.pins[2].scripts.OnClick(w.map.pins[2])
    assert(w.time==7 and w.value.text=='2g 0c')
    w.seek(11)
    assert(not w.map.marker.shown and w.value.text=='3g 0c')
    w.seek(15)
    assert(w.map.mapID==18 and w.value.text=='6g 0c')
    assert(w.map.percent.text=='100%' and w.map.width==510 and w:GetScale()==1.25)
    loot(cloth)
    w.seek(15)
    assert(w.value.text=='6g 0c' and m.value==70000)
    w:Hide()
    m:Reset()
    assert(not sample)
    options.recordRoute.set(nil,false)
    m:StartSession()
    loot(cloth)
    assert(not m.log.route and not sample)
    options.recordRoute.set(nil,true)
    loot(cloth)
    local second=m.log
    assert(second.pickups[2].point)
    map=1456
    m:OnWorld()
    assert(m.cityPrompt.shown)
    m.cityPrompt.stop.scripts.OnClick()
    assert(not m.log and m.recapWindow.shown and m.recapWindow.subtitle.text=='All loot'
      and m.recapWindow.active.text=='00:00:00' and m.recapWindow.total.text=='2' and m.recapWindow.rate.text=='—'
      and m.recapWindow.rows[1].amount.text=='2' and not m.recapWindow.rows[2].shown,
      'Stopping from the city prompt reuses the recap without leaving old rows visible')
    m.recapWindow.close.scripts.OnClick()
    map=18
    m:OnWorld()
    H.OpenPlayback(log)
    assert(w:GetScale()==1.25)
    w.resize.scripts.OnMouseDown(w.resize,'RightButton')
    assert(w:GetScale()==1)
    local analysis=w.analysis
    local function overlay() analysis.toggle.scripts.OnClick() end
    overlay()
    assert(analysis.tiles[1].shown and analysis.tiles[1].detail=='1 nodes')
    local cell=analysis.tiles[1]
    local width=cell.width+1
    cell.scripts.OnMouseWheel(cell,1)
    assert(cell.width+1==width*1.5 and w.map.width==765)
    view.scripts.OnMouseWheel(view,-1)
    assert(cell.width+1==width and w.map.width==510)
    analysis.scope.scripts.OnClick()
    assert(analysis.tiles[1].detail=='1 nodes')
    overlay()
    assert(analysis.tiles[1].shown and analysis.tiles[1].detail:find('at pickup'))
    overlay()
    assert(analysis.tiles[1].detail:find('recorded'))
    overlay()
    assert(analysis.tiles[1].detail:find('/min'))
    overlay()
    assert(analysis.lines[1].shown and not analysis.tiles[1].shown)
    overlay()
    assert(analysis.select.text=='Dreamfoil' and analysis.tiles[1].detail=='1 gathered')
    overlay()
    assert(analysis.first.text:find('1 nodes') and analysis.second.text:find('2 items'))
    overlay()
    assert(w.map.marker.shown and not analysis.lines[1].shown)
    w.favorite.scripts.OnClick()
    assert(log.favorite)
    options.routeLimit.set(nil,1)
    assert(log.route and second.route)
    function InCombatLockdown() return false end
    local canvas=CreateFrame()
    canvas:SetSize(510,340)
    WorldMapFrame=CreateFrame()
    function WorldMapFrame:GetMapID() return 17 end
    function WorldMapFrame:GetCanvas() return canvas end
    local oldAll=methods.SetAllPoints
    local ghost
    function methods:SetAllPoints(parent)
      if parent==canvas then ghost=self; self:SetSize(parent.width,parent.height) end
    end
    w.follow.scripts.OnClick()
    assert(ghost.lines[1].shown and panel.stopGuide.shown and not ghost.sites[1])
    options.showRouteSiteLetters.set(nil,true)
    assert(ghost.lines[1].shown and ghost.sites[1].shown and ghost.sites[1].text=='H')
    options.showRouteSiteLetters.set(nil,false)
    assert(ghost.lines[1].shown and not ghost.sites[1].shown, 'Hide playback letters without hiding the guide line')
    H.OpenPlayback(second)
    w.remove.scripts.OnClick()
    w.cancel.scripts.OnClick()
    assert(second.route)
    w.remove.scripts.OnClick()
    w.remove.scripts.OnClick()
    assert(not second.route and not second.pickups[2].point and second.value==20000)
    local R=H.Routes
    local function update(route)
      local draft=R.UpdateDraft(route)
      return draft and R.ApplyFilters(route,draft)
    end
    assert(R.items[1].trashed and R.items[1].map==18 and R.items[1].recorded)
    R.Delete(R.items[1])
    m:StartSession()
    m:OnMoney(nil,'You loot 2 Gold.')
    now=now+4
    m:Tick()
    assert(panel.guidePace.text:find('+1g 0c',1,true) and panel.guidePace.text:find('-1 nodes',1,true))
    local third=m.log
    m:Reset()
    m:OnDisable()
    assert(not ghost.shown)
    m:OnEnable()
    assert(ghost.shown and panel.stopGuide.shown)
    panel.stopGuide.scripts.OnClick()
    assert(not ghost.shown and not panel.stopGuide.shown)
    m:StartSession()
    m:OnMoney(nil,'You loot 5 Gold.')
    assert(log.route and not third.route and third.value==20000 and not third.pickups[1].point)
    H.OpenPlayback(log)
    w.favorite.scripts.OnClick()
    assert(not log.route and not w.shown and log.value==70000)
    m:Reset()

    -- Collect the corners in crossing order, plus a repeat and a non-herb drop.
    local function gather(id,px,py)
      map,x,y=id,px,py
      now=now+3
      openHerb()
      loot(herb)
    end
    map,x,y=17,0.4,0.4
    m:StartSession()
    gather(17,0.4,0.4)
    local farm=m.log
    H.OpenPlayback(farm)
    analysis.plan.scripts.OnClick()
    assert(not analysis.useLoop.shown and analysis.first.text:find('at least two'))
    gather(17,0.6,0.6)
    gather(17,0.6,0.4)
    gather(17,0.4,0.6)
    gather(17,0.401,0.402)
    x,y=0.52,0.53
    loot(cloth)
    gather(18,0.25,0.35)
    gather(18,0.75,0.35)
    gather(19,0.4,0.2)
    analysis.rebuild.scripts.OnClick()
    assert(#analysis.drafts[17].spawns==4 and #analysis.drafts[18].spawns==2 and not analysis.drafts[19])
    local path=analysis.drafts[17].points
    local yards=0
    for i=1,#path do
      local a,b=path[i-1] or path[#path],path[i]
      yards=yards+math.sqrt(((a.x-b.x)*3000)^2+((a.y-b.y)*2000)^2)
    end
    assert(analysis.drafts[17].closed and math.abs(yards-2000)<0.01,'Remove crossed legs and return to the start')
    assert(analysis.lines[4].shown and analysis.stops[4].shown and analysis.useLoop.shown)
    assert(not farm.loops and farm.route[2].y==0.6,'Preview must preserve the original path')
    m:Reset()

    local timers={}
    function m:ScheduleRepeatingTimer(fn,interval) timers[interval]=fn; return interval end
    function m:CancelTimer(id) timers[id]=nil end
    local rotating,combat,square=false,false,false
    function InCombatLockdown() return combat end
    function GetCVar(key)
      if key=='rotateMinimap' then return rotating and '1' or '0' end
      return key=='minimapZoom' and '4' or '2'
    end
    function GetPlayerFacing() return math.pi/2 end
    function GetMinimapShape() return square and 'SQUARE' or 'ROUND' end
    Minimap=CreateFrame()
    Minimap:SetSize(200,200)
    function Minimap:GetZoom() return 4 end
    local mini
    function methods:SetAllPoints(parent)
      if parent==Minimap then mini=self; self:SetSize(200,200) end
    end
    function methods:CreateLine()
      local line=CreateFrame()
      self.segments=self.segments or {}
      table.insert(self.segments,line)
      return line
    end
    function methods:SetStartPoint(_,_,sx,sy) self.sx,self.sy=sx,sy end
    function methods:SetEndPoint(_,_,ex,ey) self.ex,self.ey=ex,ey end
    do
      local toggle=options.showHerbRange
      assert(toggle.get()=='off' and not m.log and not mini)
      H.settings().showHerbRange=true
      assert(toggle.get()=='always')
      toggle.set(nil,'always')
      local ring=mini
      assert(ring.shown and toggle.get() and ring.drawn==0)
      local radius=200
      C_Minimap={GetViewRadius=function() return radius end}
      local function zoom(r)
        radius=r
        ring.scripts.OnEvent(ring,'MINIMAP_UPDATE_ZOOM')
      end
      zoom(185)
      local first=ring.segments[1]
      assert(first.shown and first.sx==200 and first.sy==-100)
      zoom(200); assert(first.sx==192.5 and first.sy==-100 and ring.segments[1]==first)
      local range,theme,color=options.herbRangeRadius,options.herbRangeTheme,options.herbRangeColor
      assert(range.get()==185 and theme.get() and color.disabled())
      local transparency=options.herbRangeTransparency
      assert(transparency.get()==15 and first.opacity==0.85)
      transparency.set(nil,0); assert(first.opacity==1)
      transparency.set(nil,100); assert(first.opacity==0)
      transparency.set(nil,40)
      local original=options.theme.get()
      options.theme.set(nil,'frost')
      assert(first.red==0.43 and first.green==0.84 and first.blue==1)
      theme.set(nil,false); color.set(nil,0.2,0.4,0.6)
      options.theme.set(nil,'ember')
      assert(not color.disabled() and first.red==0.2 and first.green==0.4 and first.blue==0.6)
      range.set(nil,100); assert(first.sx==150)
      zoom(125); assert(first.sx==180 and first.opacity==0.6)
      range.set(nil,300); assert(not first.shown)
      range.set(nil,1); assert(math.abs(first.sx-100.8)<0.001)
      theme.set(nil,true); assert(first.red==1 and first.green==0.67 and first.opacity==0.6)
      transparency.set(nil,15)
      theme.set(nil,false); assert(first.red==0.2)
      theme.set(nil,true); options.theme.set(nil,original); range.set(nil,185)
      local heading=options.showHerbFacing
      local originalFacing=GetPlayerFacing
      local angle=0
      GetPlayerFacing=function() return angle end
      assert(not heading.get() and not ring.heading)
      heading.set(nil,true)
      local ray=ring.heading
      assert(ray.shown and ray.sx==0 and ray.sy==0 and ray.ex==0 and ray.ey==100)
      zoom(200); assert(ray.ey==92.5)
      angle=math.pi/2; ring.scripts.OnUpdate(ring,0.05)
      assert(math.abs(ray.ex+92.5)<0.001 and math.abs(ray.ey)<0.001)
      rotating=true; ring.scripts.OnUpdate(ring,0.05)
      assert(ray.ex==0 and ray.ey==92.5)
      rotating=false; angle=nil; ring.scripts.OnUpdate(ring,0.05); assert(not ray.shown)
      angle=math.pi; zoom(150); assert(not first.shown and ring.drawn==0 and ray.shown and ray.ey==-100)
      square=true; angle=math.pi/4; zoom(150)
      assert(math.abs(ray.ey-100*185/150/math.sqrt(2))<0.001)
      zoom(80); assert(math.abs(ray.ey-100)<0.001 and math.abs(ray.ex+100)<0.001)
      zoom(150)
      assert(ring.drawn>0 and ring.drawn<96)
      for i=1,ring.drawn do
        local l=ring.segments[i]
        assert(l.sx>=0 and l.sx<=200 and l.sy>=-200 and l.sy<=0)
      end
      square=false; zoom(nil); assert(ring.drawn==0 and not ray.shown and not ring.scripts.OnUpdate)
      zoom(200); ring:SetSize(300,300); ring.scripts.OnSizeChanged(ring)
      assert(first.sx==288.75 and first.sy==-150)
      assert(ray.shown and ray.red==first.red and ray.opacity==first.opacity)
      toggle.set(nil,'off'); assert(not ring.shown and toggle.get()=='off' and not ring.scripts.OnUpdate)
      toggle.set(nil,'always'); assert(ring.shown and ring.segments[1]==first and ray.shown)
      heading.set(nil,false); assert(not ray.shown and not ring.scripts.OnUpdate and first.shown)
      GetPlayerFacing=originalFacing
      H.ShowHerbRange(false); assert(not ring.shown)
      m:ProfileChanged(); assert(ring.shown)
      toggle.set(nil,'off')
      C_Minimap,mini=nil,nil
    end
    do
      local start=now
      local function paintMove(dt,a,b,id)
        now,x,y,map=now+dt,a,b,id
        if timers[0.1] then timers[0.1]() end
      end
      local paintCases=assert(load(${JSON.stringify(fs.readFileSync(path.join(__dirname,'HerbMapPaint.lua'),'utf8'))}, '@HerbMapPaint.lua'))
      local function setPaintView(heading, shape, viewRadius)
        rotating,square=heading,shape
        C_Minimap={GetViewRadius=function() return viewRadius end}
      end
      assert(xpcall(paintCases,debug.traceback,H,R,options,ghost,timers,paintMove,
        function(value) combat=value end,function() return mini end,setPaintView,panel))
      now,mini,C_Minimap=start,nil,nil
      rotating,square=false,false
    end
    do
      local function reminderMove(_,a,b,id)
        x,y,map=a,b,id
        local tick=timers[0.1] or timers[0.5]
        if tick then tick() end
      end
      local function setReminderView(heading, shape, viewRadius)
        rotating,square=heading,shape
        C_Minimap={GetViewRadius=function() return viewRadius end}
      end
      local reminderCases=assert(load(${JSON.stringify(fs.readFileSync(path.join(__dirname,'HerbMapReminders.lua'),'utf8'))}, '@HerbMapReminders.lua'))
      assert(xpcall(reminderCases,debug.traceback,H,R,addon,options,ghost,timers,reminderMove,
        function(value) combat=value end,function() return mini end,setReminderView,panel))
      mini,C_Minimap=nil,nil
      rotating,square=false,false
    end
    map,x,y=17,0.5,0.4
    analysis.useLoop.scripts.OnClick()
    assert(#R.items==2 and not farm.follow and ghost.shown)
    R.Close()
    local firstRoute=R.items[1].map==17 and R.items[1] or R.items[2]
    local otherRoute=R.items[1].map==18 and R.items[1] or R.items[2]
    assert(#firstRoute.points==4 and firstRoute.closed and #otherRoute.points==2 and not otherRoute.closed)
    assert(R.VisibleCount()==1 and not panel.stopGuide.shown)
    assert(ghost.lines[4].shown and ghost.lines[1].red==1)
    do
      -- Late map artwork, a hidden overlay, and a quick reopen without a timer tick.
      local levels={poi=2010}
      function levels:GetValidFrameLevel(kind) return kind=='PIN_FRAME_LEVEL_AREA_POI' and self.poi or 1 end
      function WorldMapFrame:GetPinFrameLevelsManager() return levels end
      ghost:Hide()
      timers[0.1]()
      assert(ghost.shown and ghost:GetFrameLevel()==2010 and ghost.lines[1].shown)
      WorldMapFrame:Hide(); WorldMapFrame:Show()
      ghost:SetFrameLevel(2)
      levels.poi=2020
      timers[0.1]()
      assert(ghost.shown and ghost:GetFrameLevel()==2020)
      WorldMapFrame:Hide(); timers[0.1]()
      assert(not ghost.shown)
      WorldMapFrame:Show(); timers[0.1]()
      assert(ghost.shown and ghost.lines[4].shown)
      local firstCanvas=canvas
      local restore=methods.SetAllPoints
      function methods:SetAllPoints(parent) self:SetSize(parent.width,parent.height) end
      canvas=CreateFrame(); canvas:SetSize(600,400)
      timers[0.1]()
      assert(ghost:GetParent()==canvas and ghost.lines[1].sx==240)
      canvas=firstCanvas; timers[0.1]()
      assert(ghost:GetParent()==canvas and ghost.lines[1].sx==204)
      methods.SetAllPoints=restore
    end
    for i=5,#ghost.lines do assert(not ghost.lines[i].shown) end
    local line=mini.segments[1]
    assert(line.shown and math.abs(line.sy+100)<0.01 and math.abs(math.abs(line.ex-line.sx)-196)<0.01)
    do
      local letters=options.showRouteSiteLetters
      x=0.4; timers[0.1]()
      assert(line.shown and ghost.lines[1].shown and not ghost.sites[1].shown and not mini.sites[1],
        'Hide letters on both maps by default without hiding route lines')
      letters.set(nil,true)
      assert(line.shown and mini.sites[1].shown and mini.sites[1].text=='H'
        and ghost.sites[1].shown and ghost.sites[1].text=='H',
        'Show letters on both maps immediately without waiting for the player to move')
      m:ProfileChanged()
      assert(mini.sites[1].shown and ghost.sites[1].shown, 'Keep the choice when reapplying profile settings')
      letters.set(nil,false)
      assert(line.shown and ghost.lines[1].shown and not mini.sites[1].shown and not ghost.sites[1].shown,
        'Turning off letters should hide existing labels on both maps, not route lines')
      x=0.5; timers[0.1]()
    end
    do
      local shift=false
      function IsShiftKeyDown() return shift end
      local editor=R.Preview(firstRoute)
      editor.edit.scripts.OnClick()
      local mapView=editor.map.view
      local function position(px,py)
        mx=px*editor.map.width-editor.map.panX
        my=500-(py*editor.map.height-editor.map.panY)
      end
      local function down(px,py,button)
        position(px,py)
        mapView.scripts.OnMouseDown(mapView,button or 'LeftButton')
      end
      position(0.5,0.5)
      mapView.scripts.OnMouseWheel(mapView,1)
      down(0.4,0.4)
      mapView.scripts.OnDragStart(mapView)
      position(0.5,0.5)
      editor.scripts.OnUpdate(editor)
      assert(editor.lines[1].ex==382.5 and editor.lines[2].sx==382.5)
      assert(firstRoute.points[1].x==0.4 and ghost.lines[1].sx==204 and line.shown)
      mapView.scripts.OnDragStop(mapView)
      assert(not editor.scripts.OnUpdate and not mapView.scripts.OnUpdate)
      editor.undo.scripts.OnClick()
      assert(editor.points[1].x==0.4 and not editor.undo.shown)
      down(0.4,0.4); position(0.5,0.5); mapView.scripts.OnMouseUp()
      editor.cancel.scripts.OnClick()
      assert(firstRoute.points[1].x==0.4 and editor.points[1].x==0.4)
      editor.edit.scripts.OnClick()
      shift=true
      down(0.4,0.5)
      shift=false
      assert(#editor.points==5 and #firstRoute.points==4)
      down(0.4,0.5,'RightButton')
      assert(#editor.points==4)
      editor.undo.scripts.OnClick(); editor.undo.scripts.OnClick()
      down(0.4,0.4); position(0.5,0.5); mapView.scripts.OnMouseUp()
      editor.save.scripts.OnClick()
      assert(firstRoute.points[1].x==0.5 and ghost.lines[1].sx==255 and not line.shown)
      assert(farm.route[1].x==0.4,'The recording must not change')
      assert(firstRoute.spawns[1].x==0.4 and editor.planning.count.text:find('1 missed'))
      assert(not editor.map.corridor.markers[1].covered and editor.map.corridor.markers[2].covered)
      editor.edit.scripts.OnClick()
      down(0.5,0.5); position(0.4,0.4); mapView.scripts.OnMouseUp()
      editor.save.scripts.OnClick()
      assert(ghost.lines[1].sx==204 and line.shown)
      R.ClosePreview()
      local trail={map=17,recorded=true,name='Trail',color={1,1,1},opacity=1,thickness=2,
        points={{x=0.2,y=0.2},{x=0.3,y=0.2},{x=0.6,y=0.2,gap=true},{x=0.7,y=0.2}}}
      R.Preview(trail,true)
      down(0.6,0.2,'RightButton')
      assert(editor.points[3].gap and not editor.lines[2].shown)
      editor.undo.scripts.OnClick()
      down(0.7,0.2); position(1.5,-0.5); mapView.scripts.OnMouseUp()
      assert(editor.points[4].x==1 and editor.points[4].y==0)
      R.ClosePreview()
      assert(trail.points[4].x==0.7 and trail.points[3].gap)
    end
    rotating=true
    timers[0.1]()
    assert(math.abs(line.sx-100)<0.01 and math.abs(line.ex-100)<0.01 and math.abs(line.ey-line.sy)>195)
    rotating=false
    C_Minimap={GetViewRadius=function() return 200 end}
    y=0.45
    timers[0.1]()
    assert(math.abs(line.sy+50)<0.01 and math.abs(line.ex-line.sx)<170)
    square=true
    timers[0.1]()
    assert(math.abs(math.abs(line.ex-line.sx)-196)<0.01)
    x=nil
    timers[0.1]()
    assert(not line.shown)
    x,y=0.5,0.4
    combat=true
    timers[0.1]()
    assert(not ghost.shown and not line.shown and not timers[0.1])
    combat=false
    R.RefreshMaps(nil,'PLAYER_REGEN_ENABLED')
    local worldZone=18
    function WorldMapFrame:GetMapID() return worldZone end
    do
      local worldToggle=options.showWorldHerbRange
      assert(worldToggle.get()=='off' and options.showHerbRange.get()=='off')
      R.db.hidden=true
      worldToggle.set(nil,'always')
      assert(not ghost.shown and not line.shown and R.VisibleCount()==0)
      worldZone=17; timers[0.1]()
      local circle=ghost.range
      local yardsWide,yardsHigh=H.MapYards(17)
      assert(ghost.shown and circle.shown and not line.shown and R.VisibleCount()==0)
      assert(circle.width==370*canvas.width/yardsWide and circle.height==370*canvas.height/yardsHigh)
      assert(circle.x==x*canvas.width and circle.y==-y*canvas.height)
      local originalWidth,originalHeight=canvas.width,canvas.height
      x=0.25; canvas:SetSize(originalWidth*2,originalHeight*2); timers[0.1]()
      assert(circle.width==740*originalWidth/yardsWide and circle.x==originalWidth/2)
      options.herbRangeRadius.set(nil,100); options.herbRangeTransparency.set(nil,50)
      assert(circle.width==400*originalWidth/yardsWide and circle.lines[1].opacity==0.5)
      options.herbRangeTheme.set(nil,false); assert(circle.lines[1].red==0.2)
      options.herbRangeTheme.set(nil,true); options.herbRangeTransparency.set(nil,15); options.herbRangeRadius.set(nil,185)
      x=nil; timers[0.1](); assert(not ghost.shown and not circle.shown)
      x=0.5; canvas:SetSize(originalWidth,originalHeight); timers[0.1]()
      assert(ghost.shown and circle.shown)
      worldToggle.set(nil,'off'); assert(not ghost.shown and not timers[0.1])
      local toggle=options.showHerbRange
      toggle.set(nil,'farming'); worldToggle.set(nil,'farming')
      assert(not ghost.shown and not timers[0.1])
      local previous=m.sessions
      m.sessions={}
      m:StartSession(); assert(ghost.shown and timers[0.1] and H.RangeVisible('showHerbRange'))
      m:Pause(); assert(not ghost.shown and not H.RangeVisible('showHerbRange'))
      toggle.set(nil,'always'); assert(H.RangeVisible('showHerbRange') and not ghost.shown)
      m:Pause(); assert(ghost.shown)
      local oldZone=zone
      zone='Thunder Bluff'; m:OnWorld(); assert(not ghost.shown and H.RangeVisible('showHerbRange'))
      zone=oldZone; m:OnWorld(); assert(ghost.shown)
      m:Reset(); assert(not ghost.shown and H.RangeVisible('showHerbRange'))
      m.sessions=previous
      toggle.set(nil,'off'); worldToggle.set(nil,'off')
      R.db.hidden=false; worldZone=18; R.RefreshMaps()
    end
    timers[0.1]()
    assert(ghost.shown and ghost.lines[1].shown and not ghost.lines[2].shown and R.VisibleCount()==2)
    otherRoute.visibility='zone'
    R.Changed()
    assert(not ghost.lines[1].shown and line.shown and R.VisibleCount()==1)
    worldZone,map=19,19
    timers[0.1]()
    assert(not line.shown and not ghost.lines[1].shown and R.VisibleCount()==0)
    m:OnDisable()
    worldZone,map=17,17
    m:OnEnable()
    assert(line.shown and ghost.shown and not panel.stopGuide.shown)
    H.OpenPlayback(farm)
    w.pace.scripts.OnClick()
    assert(panel.stopGuide.shown and line.shown and ghost.shown and not R.ghost)
    panel.stopGuide.scripts.OnClick()
    assert(line.shown and ghost.shown and not panel.stopGuide.shown)
    w:Hide()
    local duplicate=R.Duplicate(firstRoute)
    assert(duplicate.id~=firstRoute.id and not duplicate.enabled and R.VisibleCount()==1)
    duplicate.enabled=true
    duplicate.color[1]=0.4
    duplicate.thickness=4
    duplicate.opacity=0.5
    R.Changed()
    assert(firstRoute.color[1]==1 and ghost.lines[5].red==0.4 and ghost.lines[8].shown and R.VisibleCount()==2)
    assert(mini.segments[2].shown and mini.segments[2].red==0.4)
    duplicate.mini=false
    R.Changed()
    assert(not mini.segments[2].shown and ghost.lines[8].shown)
    duplicate.world=false
    duplicate.mini=true
    R.Changed()
    assert(mini.segments[2].shown and not ghost.lines[5].shown)
    R.db.hidden=true; R.Changed()
    assert(not ghost.shown and not line.shown and R.VisibleCount()==0)
    R.db.hidden=false; R.db.mini=false; R.Changed()
    assert(ghost.shown and not line.shown and R.VisibleCount()==1)
    R.db.mini=true; R.db.world=false; R.Changed()
    assert(not ghost.shown and line.shown and R.VisibleCount()==2)
    R.db.world=true
    duplicate.visibility='off'; R.Changed()
    assert(R.VisibleCount()==1)
    duplicate.visibility='gather'
    local tracking={active=false,spellID=2383}
    C_Minimap.GetNumTrackingTypes=function() return 1 end
    C_Minimap.GetTrackingInfo=function() return tracking end
    R.Changed()
    assert(R.VisibleCount()==1)
    tracking.active=true; R.RefreshMaps(nil,'MINIMAP_UPDATE_TRACKING')
    assert(R.VisibleCount()==2)
    tracking.spellID=2580; R.RefreshMaps(nil,'MINIMAP_UPDATE_TRACKING')
    assert(R.VisibleCount()==2)
    tracking.spellID=1234; R.RefreshMaps(nil,'MINIMAP_UPDATE_TRACKING')
    assert(R.VisibleCount()==1)
    R.Delete(firstRoute)
    assert(#R.items==3 and firstRoute.points[1].x==0.4)
    R.Trash(firstRoute)
    assert(R.VisibleCount()==0 and not line.shown and firstRoute.trashed)
    m:OnDisable(); m:OnEnable()
    assert(firstRoute.trashed and not line.shown)
    R.Restore(firstRoute)
    assert(firstRoute.visibility=='always' and firstRoute.world and firstRoute.mini and line.shown)
    R.Trash(duplicate); R.Delete(duplicate)
    assert(#R.items==2 and R.VisibleCount()==1)
    H.DropRoute(farm)
    assert(line.shown and ghost.shown and not farm.route)
    H.DeleteSession(#m.sessions)
    assert(line.shown and #firstRoute.points==4)
    assert(update(firstRoute) and #firstRoute.spawns==5, 'Update adds the earlier deleted session to the four saved spots')
    local lookup=R.SpawnLookup(17,firstRoute.spawns)
    assert(lookup({x=0.1,y=0.2}) and lookup({x=0.4,y=0.4}))
    R.Trash(firstRoute); R.Trash(otherRoute)
    assert(not line.shown and not ghost.shown)
    methods.SetAllPoints=oldAll
    m:OnDisable()

    local many={route={},pickups={}}
    for i=1,240 do
      many.route[i]={x=(i%20)/21,y=math.floor(i/20)/15,map=17}
      many.pickups[i]={gathered=true,point=i}
    end
    local long=H.BuildHerbLoops(many)[17]
    local seen={}
    for _,idx in ipairs(long) do assert(not seen[idx]); seen[idx]=true end
    assert(#long==240,'Long routes must keep each distinct stop')

    local function source(offset, name)
      local log={start=time()+offset,name=name,seconds=15,filtered=true,allLoot=true,value=0,count=4,nodes=3,zones={},
        route={{map=17,x=0.4+offset/1000,y=0.4,t=0},{map=17,x=0.6,y=0.4,t=5},
          {map=17,x=0.6,y=0.6,t=10,gap=true},{map=18,x=0.3,y=0.5,t=15,gap=true}},pickups={}}
      for i=1,4 do
        log.pickups[i]={point=i,id=i==3 and 13467 or 13463,name=i==3 and 'Icecap' or 'Dreamfoil',
          node=true,gathered=true,elapsed=log.route[i].t,count=1,zone='Farm',at=log.start+log.route[i].t}
      end
      return log
    end
    options.routeLimit.set(nil,20)
    local a,b=source(0,'First farm'),source(1,'Second farm')
    a.loops={[17]={1,2,3}}
    a.follow='loop'
    a.pickups[5]={id=13463,gathered=true,point=4,name='Dreamfoil',count=1,elapsed=15,at=a.start+15}
    addon.db.char={herbSessions={a,b}}
    m:OnEnable()
    assert(#R.items==1 and R.items[1].name=='First farm' and R.items[1].closed and a.follow=='pace')
    m:OnDisable(); m:OnEnable()
    assert(#R.items==1 and panel.stopGuide.shown,'Migrate each saved loop only once')
    panel.stopGuide.scripts.OnClick()
    local filters={[13463]=true}
    assert(not R.Generate(17,{[a]=true},filters,2))
    assert(not R.Generate(18,nil,nil,1))
    local combined=R.Generate(17,{[a]=true,[b]=true},filters,2)
    assert(#combined.points==2 and not combined.closed and combined.points[1].x==0.4)
    assert(#R.Generate(17,nil,nil,2).points==3)
    assert(not R.Generate(17,{[a]=true,[b]=true},nil,1,true))
    local raw=R.Generate(17,{[a]=true},nil,1,true)
    assert(#raw.points==3 and raw.points[3].gap and not raw.closed and not update(raw))
    filters[13467]=true
    assert(not combined.herbs[13467])
    combined.name='Dreamfoil only'
    R.Save(combined)
    H.DeleteSession(2); H.DeleteSession(1)
    assert(#combined.points==2 and update(combined) and #combined.points==2, 'Source knowledge outlives the sessions')
    for i=1,7 do
      local s=source(i,'Extra '..i)
      s.route[1].x=0.75
      s.route[2].x=0.85
      m.sessions[i]=s
    end
    panel.routes.scripts.OnClick()
    local manager=R.manager
    do
      local buttons={manager.saved,manager.trash,manager.import,manager.calibrate,manager.create}
      for i=2,#buttons do
        assert(buttons[i-1].x < buttons[i].x-buttons[i].width,'Overlapping route header buttons')
      end
      local row=manager.rows[1]
      assert(row.tools.x < row.world.x-row.world.width,'Tools overlaps the World toggle')
      assert(row.points.x+row.points.width/2==row.width+row.tools.x-row.tools.width/2)
      assert(row.edit.x==row.update.x and row.view.x-row.view.width==row.update.x-row.update.width)
      assert(row.duplicate.width==row.trash.width and row.duplicate.x==row.trash.x)
      assert(row.tools.y==row.manual.y and row.manual.y==row.trash.y)
      R.ShowTools(row.route).performance.scripts.OnClick()
      assert(manager.shown and R.performance.shown and R.performance:GetFrameLevel()>manager:GetFrameLevel()+4,
        'Performance must cover the manager, list, rows, actions and buttons')
      local perf=R.performance
      local tools=R.ShowTools(row.route)
      local highest=tools:GetFrameLevel()
      for i=1,3 do
        assert(tools:GetFrameLevel()>perf:GetFrameLevel()+6 and perf:GetFrameLevel()>manager:GetFrameLevel()+4)
        perf:Hide()
        R.ShowPerformance(row.route)
        assert(perf:GetFrameLevel()==highest and perf:GetFrameLevel()>tools:GetFrameLevel()+6)
        tools.scripts.OnDragStart(tools)
        assert(tools:GetFrameLevel()==highest,'Dragging an older dialog must raise it without growing the stack')
      end
      tools:Hide(); perf:Hide()
    end
    assert(manager:IsShown() and manager.rows[1].name.text=='Dreamfoil only')
    manager.rows[1].edit.scripts.OnClick()
    local edit=manager.editor
    edit.box:SetText('Dreamfoil north')
    edit.colors[4].scripts.OnClick(); edit.fade.scripts.OnClick(); edit.thicker.scripts.OnClick()
    R.RefreshManager()
    edit.save.scripts.OnClick()
    manager.rows[1].update.scripts.OnClick()
    R.review.apply.scripts.OnClick()
    assert(addon.lastMessage=='Routes updated: 1. Skipped: 0.')
    assert(combined.name=='Dreamfoil north' and combined.thickness==3 and combined.color[1]==0.8)
    assert(math.abs(combined.opacity-0.8)<0.001 and #combined.points==4 and combined.closed)
    manager.rows[1].view.scripts.OnClick()
    R.ClosePreview()
    manager.rows[1].duplicate.scripts.OnClick()
    local copy=manager.rows[1].route
    assert(copy.visibility=='manual' and not copy.enabled and copy.name=='Dreamfoil north (copy)')
    manager.rows[1].manual.scripts.OnClick()
    manager.rows[1].world.scripts.OnClick(); manager.rows[1].mini.scripts.OnClick()
    assert(copy.enabled and not copy.world and not copy.mini and combined.mini and combined.world)
    manager.rows[1].trash.scripts.OnClick(); manager.trash.scripts.OnClick()
    assert(manager.rows[1].route==copy and copy.trashed)
    manager.rows[1].restore.scripts.OnClick(); manager.saved.scripts.OnClick()
    assert(not copy.trashed and copy.enabled and not copy.world and not copy.mini)
    manager.rows[1].trash.scripts.OnClick(); manager.trash.scripts.OnClick()
    manager.rows[1].delete.scripts.OnClick()
    assert(manager.confirm.name.text==copy.name and #R.items==3)
    manager.confirm.cancel.scripts.OnClick()
    assert(#R.items==3 and copy.trashed)
    manager.rows[1].delete.scripts.OnClick(); manager.confirm.delete.scripts.OnClick()
    assert(#R.items==2 and manager.empty.shown)
    manager.saved.scripts.OnClick()
    manager.search:SetText('NORTH'); manager.search.scripts.OnTextChanged(manager.search,true)
    assert(manager.rows[1].route==combined and not manager.rows[2].shown)
    manager.zone:SetText('Area 18'); manager.zone.scripts.OnTextChanged(manager.zone,true)
    assert(manager.empty.shown)
    manager.clear.scripts.OnClick()
    manager.create.scripts.OnClick()
    local builder=R.builder
    assert(builder:IsShown() and not manager:IsShown() and builder.zone.id==17)
    builder.sessions.rows[1].scripts.OnClick()
    builder.sessions.next.scripts.OnClick(); builder.sessions.rows[1].scripts.OnClick()
    assert(builder.sessions.count==2 and builder.sessions.selected[m.sessions[7]] and builder.sessions.selected[m.sessions[1]])
    builder.herbs.rows[1].scripts.OnClick()
    builder.name:SetText('Selected route'); builder.visits:SetText('2')
    builder.preview.scripts.OnClick()
    assert(#builder.draft.points==2 and #R.items==2)
    R.ClosePreview()
    builder.save.scripts.OnClick()
    assert(manager:IsShown() and R.items[3].name=='Selected route' and R.items[3].minVisits==2)
    manager.create.scripts.OnClick(); builder.sessions.rows[1].scripts.OnClick(); builder.mode.scripts.OnClick()
    builder.save.scripts.OnClick()
    assert(R.items[4].recorded and not R.items[4].closed)
    do
      local trail=R.items[4]
      manager.rows[1].duplicate.scripts.OnClick()
      local branch=manager.rows[1].route
      local function filtersForCopy()
        manager.rows[1].edit.scripts.OnClick()
        edit.filters.scripts.OnClick()
        assert(builder.shown and not builder.mode.shown and not builder.nextZone.shown)
        assert(builder.sessions.count==1 and builder.sessions.selected[m.sessions[7]])
      end
      filtersForCopy()
      builder.herbs.rows[2].scripts.OnClick() -- Only one Icecap location.
      builder.save.scripts.OnClick()
      assert(builder.shown and branch.recorded and #branch.points==3 and not builder.draft)
      builder.herbs.all.scripts.OnClick(); builder.herbs.rows[1].scripts.OnClick()
      builder.preview.scripts.OnClick()
      assert(#builder.draft.points==2 and branch.recorded)
      R.ClosePreview(); builder.cancel.scripts.OnClick()
      assert(branch.recorded and not branch.herbs and #branch.points==3 and branch.revision==1)
      filtersForCopy()
      builder.name:SetText('Evening Dreamfoil'); builder.herbs.rows[1].scripts.OnClick()
      builder.adaptive.scripts.OnClick(); builder.planning:Set('Exact',70)
      builder.preview.scripts.OnClick(); R.ClosePreview(); builder.save.scripts.OnClick()
      assert(#R.items==5 and R.items[5]==branch and branch.revision==2 and not branch.recorded)
      assert(branch.visibility=='manual' and not branch.enabled and branch.name=='Evening Dreamfoil')
      assert(#branch.spawns==2 and branch.herbs[13463] and not branch.herbs[13467])
      assert(trail.recorded and #trail.points==3 and not trail.herbs and not trail.adaptive and trail.revision==1)
      filtersForCopy()
      assert(builder.herbs.selected[13463] and builder.weighted and builder.planning.radius:GetText()=='70')
      builder.cancel.scripts.OnClick()
      R.Trash(branch); R.Delete(branch)
      local original=R.items[3]
      local duplicate=R.Duplicate(original)
      manager.rows[1].edit.scripts.OnClick(); edit.filters.scripts.OnClick()
      assert(builder.sessions.count==2 and builder.visits:GetText()=='2' and builder.herbs.selected[13463])
      builder.herbs.all.scripts.OnClick(); builder.visits:SetText('1')
      builder.preview.scripts.OnClick(); R.ClosePreview(); builder.save.scripts.OnClick()
      assert(not duplicate.herbs and duplicate.minVisits==1 and #duplicate.spawns==3)
      assert(original.herbs[13463] and original.minVisits==2 and #original.spawns==2)
      R.Trash(duplicate); R.Delete(duplicate)
    end
    R.Duplicate(combined); R.Duplicate(combined)
    manager.next.scripts.OnClick()
    assert(manager.page==2 and manager.rows[1].route==R.items[1])
    do
      local function point(x,y) return {x=x/3000,y=y/2000,map=17} end
      local lane={point(400,800),point(1600,800)}
      local sites={point(800,750),point(800,850),point(390,800),point(1651,800)}
      local flags={}
      local covered,distance=R.MeasureCoverage(sites,lane,3000,2000,50,flags)
      assert(covered==3 and flags[1] and flags[2] and flags[3] and not flags[4])
      assert(math.abs(distance-1200)<0.01,'A two-point route is one leg, not a round trip')
      assert(R.MeasureCoverage(sites,lane,3000,2000,49)==1)
      local triangle={point(300,800),point(800,1400),point(1300,800)}
      assert(R.MeasureCoverage({point(800,800)},triangle,3000,2000,0)==1,'Include the closing edge')
      assert(R.MeasureCoverage({point(300,800)},{triangle[1],triangle[1]},3000,2000,0)==1)
      local zigzag={point(200,800),point(550,765),point(900,835),point(1200,765),point(1700,800),point(1000,835)}
      local draft={map=17,color={1,1,1},name='Corridor',thickness=2,opacity=1}
      local _,exact=R.MeasureCoverage(zigzag,zigzag,3000,2000,0)
      for mode,radius in pairs({Conservative=50,Balanced=75,Aggressive=95,Custom=100}) do
        assert(R.Plan(draft,zigzag,mode,100))
        local n,yards=R.MeasureCoverage(zigzag,draft.points,3000,2000,radius)
        assert(n==#zigzag and yards<exact and #draft.points<#zigzag,mode)
        assert(zigzag[1].x==200/3000 and zigzag[2].y==765/2000)
      end
      assert(not R.Plan(draft,zigzag,'Custom',0) and not R.Plan(draft,zigzag,'Balanced',501))
      assert(not R.Plan(draft,zigzag,'Aggressive',-1) and not R.Plan(draft,zigzag,'Custom',2.5))
      local screen=R.Preview(draft)
      local controls=screen.planning
      local band=screen.map.corridor
      assert(controls.count.text:find('6 covered') and controls.count.text:find('100.0%%'))
      assert(controls.exact.text:find('6 points') and controls.current.text:find('km') and controls.saved.text:find('shorter'))
      assert(math.abs(band.caps[1].width-34)<0.01 and band.legs[1].shown and band.markers[6].shown)
      controls.toggle.scripts.OnClick()
      assert(not band.markers[1].shown and not band.legs[1].shown)
      controls.toggle.scripts.OnClick()
      local slider=controls.settings.slider
      mx=42
      slider.scripts.OnMouseDown(slider)
      assert(controls.settings.radius.text=='250')
      mx=100
      slider.scripts.OnUpdate(slider)
      slider.scripts.OnMouseUp(slider)
      assert(controls.settings.radius.text=='500' and not slider.scripts.OnUpdate)
      controls.settings.radius:SetText('1'); controls.settings.radius.scripts.OnTextChanged()
      assert(not controls.count.text:find('0 missed') and math.abs(band.caps[1].width-0.34)<0.01)
      controls.settings.mode.scripts.OnClick()
      controls.rebuild.scripts.OnClick()
      assert(#screen.points==6 and #draft.points<6 and screen.points[2].y==765/2000)
      screen.undo.scripts.OnClick()
      assert(#screen.points==#draft.points and controls.settings.mode.text=='Custom')
      controls.settings.mode.scripts.OnClick(); controls.rebuild.scripts.OnClick(); screen.save.scripts.OnClick()
      assert(draft.mode=='Exact' and #draft.points==6 and draft.points~=draft.spawns)
      controls.settings:Set('Balanced',80)
      controls.default.scripts.OnClick()
      assert(R.DefaultPlan(17)=='Balanced' and options.detectionYards.get()==80)
      R.ClosePreview()
      local original=combined.spawns[1].x
      combined.points[1].x=0.001
      assert(update(combined) and combined.spawns[1].x==original and combined.mode=='Exact')
      local generated=R.Generate(17,nil,nil,1)
      assert(generated.mode=='Balanced' and generated.radius==80)
      assert(R.MeasureCoverage(generated.spawns,generated.points,3000,2000,60)==#generated.spawns)
      local duplicatePlan=R.Duplicate(generated)
      assert(duplicatePlan.spawns~=generated.spawns and duplicatePlan.spawns[1]~=generated.spawns[1])
      assert(update(duplicatePlan) and duplicatePlan.mode=='Balanced' and duplicatePlan.radius==80)
      local copied=duplicatePlan.points
      duplicatePlan.spawns,duplicatePlan.mode,duplicatePlan.radius=nil,nil,nil
      R.Load()
      assert(duplicatePlan.points==copied and duplicatePlan.spawns~=copied and duplicatePlan.legacy and duplicatePlan.mode=='Exact')
      local mapAPI=C_Map
      C_Map=nil
      assert(R.DefaultPlan(1001)=='Exact')
      local unknown={{x=0.1,y=0.2,map=1001},{x=0.6,y=0.7,map=1001}}
      assert(R.Plan({map=1001},unknown,'Exact',0) and not R.Plan({map=1001},unknown,'Custom',80))
      C_Map=mapAPI
      R.Close(); R.CreateWindow()
      assert(builder.planning.mode.text=='Balanced')
      builder.planning.mode.scripts.OnClick(); builder.preview.scripts.OnClick()
      assert(builder.draft.mode=='Aggressive' and #builder.draft.spawns==5, 'Keep the two locations from deleted sessions')
      R.ClosePreview(); builder.cancel.scripts.OnClick()
      options.detectionYards.set(nil,0)
    end
    manager.hideAll.scripts.OnClick()
    assert(R.db.hidden and not line.shown and not ghost.shown)
    R.Close(); addon.fffroutes()
    assert(manager:IsShown() and manager.page==1)
    m:OnDisable()
    assert(not manager:IsShown() and not builder:IsShown())

    do
      local saved=R.items[1]
      local oldPoints,oldRadius=saved.points,saved.radius
      local expire
      function m:ScheduleTimer(fn,delay) expire=fn; return 'mark' end
      function m:CancelTimer(id) if id=='mark' then expire=nil else timers[id]=nil end end
      function addon:Print(text) self.lastMessage=text end
      function GetBindingKey() return 'CTRL-G' end
      local visible=150
      C_Minimap.GetViewRadius=function() return visible end
      local history={}
      addon.db.char.herbSessions=history
      addon.db.char.herbSessionActive=nil
      m:OnEnable()
      addon.fffroutes()
      manager.calibrate.scripts.OnClick()
      local calibration=R.OpenCalibration()
      assert(not calibration.apply.shown and calibration.key.text:find('CTRL%-G'))
      local preview=R.Preview(saved)
      local planner=preview.planning
      planner.recommended.scripts.OnClick()
      assert(planner.note.text:find('No recommendation') and not preview.undoStack and saved.radius==oldRadius)
      R.ClosePreview()
      local function turnLog(yards)
        return {route={{x=0.1,y=0.2,t=0,map=17},{x=0.12,y=0.2,t=5,map=17},
          {x=0.12,y=0.2+yards/2000,t=14,map=17}},pickups={{node=true,point=3}}}
      end
      for i=1,8 do history[i]=turnLog(80) end
      local broken=turnLog(100); broken.route[3].gap=true; history[9]=broken
      local straight=turnLog(60); straight.route[3].x=0.14; straight.route[3].y=0.2; history[10]=straight
      calibration.scan.scripts.OnClick()
      assert(calibration.auto.text:find('8 used') and calibration.source.text:find('Low'))
      assert(calibration.recommended==72 and options.detectionYards.get()==0)
      x,y,map=0.1,0.2,17
      m:StartSession()
      loot(cloth)
      now=now+5; x=0.12; timers[0.5]()
      now=now+5; y=0.23; timers[0.5]()
      now=now+2; y=0.24
      openHerb(); loot(herb)
      assert(calibration.auto.text:find('9 used') and m.log.pickups[2].turnYards==80)
      options.recordRoute.set(nil,false)
      local function sighting(yards)
        x,y,map=0.2,0.2,17
        FictiveFixesForever_HerbSighting()
        now=now+12; y=0.2+yards/2000
        loot(cloth)
        openHerb(); loot(herb); loot(herb)
      end
      sighting(100); sighting(102); sighting(98); sighting(240)
      assert(calibration.manual.text:find('3 used') and calibration.manual.text:find('1 rejected'))
      assert(calibration.recommended==93 and calibration.source.text:find('Moderate'))
      assert(options.detectionYards.get()==0 and not expire)
      visible=60; calibration.scripts.OnEvent()
      assert(calibration.recommended==60)
      visible=nil; calibration.scripts.OnEvent()
      assert(calibration.recommended==93 and calibration.visible.text=='Unavailable')
      visible=150
      calibration.apply.scripts.OnClick()
      assert(options.detectionYards.get()==93 and saved.points==oldPoints and saved.radius==oldRadius)
      local other=R.items[2]
      local otherRadius=other.radius
      visible=60
      R.Preview(saved)
      planner.recommended.scripts.OnClick()
      assert(preview.mode=='Balanced' and preview.radius==60 and saved.radius==oldRadius)
      preview.undo.scripts.OnClick()
      assert(preview.mode=='Exact' and preview.radius==oldRadius)
      planner.recommended.scripts.OnClick()
      preview.cancel.scripts.OnClick()
      assert(saved.mode=='Exact' and saved.radius==oldRadius and saved.points==oldPoints)
      planner.recommended.scripts.OnClick()
      preview.save.scripts.OnClick()
      assert(saved.radius==60 and saved.mode=='Balanced' and saved.points[1].x==oldPoints[1].x)
      assert(options.detectionYards.get()==93 and other.radius==otherRadius)
      visible=150
      planner.settings:Set('Conservative',60)
      planner.recommended.scripts.OnClick()
      assert(preview.mode=='Conservative' and preview.radius==93 and saved.radius==60)
      planner.rebuild.scripts.OnClick()
      preview.save.scripts.OnClick()
      assert(saved.mode=='Conservative' and saved.radius==93 and saved.points[1].x~=oldPoints[1].x)
      assert(R.MeasureCoverage(saved.spawns,saved.points,3000,2000,46.5)==#saved.spawns)
      R.ClosePreview()
      R.CloseCalibration()
      sighting(100); sighting(101); sighting(101); sighting(99)
      assert(addon.lastMessage:find('99 yd'))
      FictiveFixesForever_HerbSighting(); expire()
      assert(addon.lastMessage:find('expired'))
      FictiveFixesForever_HerbSighting(); m:Pause(); assert(not expire)
      FictiveFixesForever_HerbSighting(); assert(not expire); m:Pause()
      FictiveFixesForever_HerbSighting(); map=18; now=now+10
      openHerb(); loot(herb)
      assert(not m.log.pickups[#m.log.pickups].sighting)
      x=nil; FictiveFixesForever_HerbSighting(); assert(not expire)
      x=0.25; FictiveFixesForever_HerbSighting(); m:Reset(); assert(not expire)
      m:OnDisable(); m:OnEnable()
      R.OpenCalibration()
      assert(calibration.source.text:find('High') and calibration.manual.text:find('7 used'))
      assert(R.items[1].mode=='Conservative' and R.items[1].radius==93)
      assert(options.detectionYards.get()==93)
      m:OnDisable()
    end
    assert(xpcall(assert(load(${JSON.stringify(fs.readFileSync(path.join(__dirname,'HerbGather.lua'),'utf8'))}, '@HerbGather.lua')),debug.traceback,H,m,ns,options))
    -- The insight cases supply their own history. Don't mix in the earlier deleted sessions.
    R.db.knowledge=nil
    assert(xpcall(function()
      ${insightCases}
    end, debug.traceback))
  end
`));
if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
console.log('Herb session: tracking, playback, routes, coverage, encounters, insights and adaptive routes passed in Fengari.');
