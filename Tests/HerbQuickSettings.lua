local m, options, items, prices, noop = ...
local panel = m.panel
local request = C_Item.RequestLoadItemDataByID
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
assert(report:find('13463\tDreamfoil\t12\t10000\t120000',1,true))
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
assert(d.copyView.box.text:find('650000\t500000\t--\tCapped',1,true))
d.copyView.back.scripts.OnClick()
prices[13468]=5025
toggle(nil,'RightButton'); assert(not d.shown)
toggle(nil,'RightButton'); d.close.scripts.OnClick(); assert(not d.shown)
GameTooltip,IsShiftKeyDown=oldTooltip,oldShift
wipe(items)
items[1]={isBound=false,itemID=13463,stackCount=12}
C_Item.RequestLoadItemDataByID=request
prices[4338]=nil
m:Refresh()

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
panel.GetTop,GameTooltip=nil,oldTooltip

assert(m.session.nodes==1 and panel.space.text=='3 free')
local slots=C_Container.GetContainerNumFreeSlots
C_Container.GetContainerNumFreeSlots=function() return 48,0 end
m:Refresh(); assert(panel.space.text=='48 free')
C_Container.GetContainerNumFreeSlots=function() return 0,0 end
m:Refresh(); assert(panel.space.text=='Bags full')
C_Container.GetContainerNumFreeSlots=slots
m:Refresh()

-- A market update reuses stack counts. A mixed burst reads the final inventory once.
local schedule,cancel,numSlots=m.ScheduleTimer,m.CancelTimer,C_Container.GetContainerNumSlots
local pending,scans=nil,0
function m:ScheduleTimer(fn)
  assert(not pending,'Only one tracker update may be pending')
  pending=fn
  return fn
end
function m:CancelTimer(timer)
  if timer==pending then pending=nil else cancel(self,timer) end
end
local function Flush()
  local fn=pending
  pending=nil
  fn()
end
C_Container.GetContainerNumSlots=function(bag)
  if bag==0 then scans=scans+1 end
  return numSlots(bag)
end
prices[13463]=20000
m:QueuePriceRefresh(); m:QueuePriceRefresh()
assert(panel.bags.text=='12g 0c')
Flush()
assert(scans==0 and panel.bags.text=='24g 0c' and m.value==105025)
m:QueuePriceRefresh(); m:QueueBagRefresh(); m:QueueBagRefresh(); m:QueuePriceRefresh()
items[1].stackCount=13
Flush()
assert(scans==1 and panel.bags.text=='26g 0c')
m:QueueBagRefresh()
items[1].stackCount,prices[13463]=12,10000
panel.refreshPrices.scripts.OnClick()
assert(not pending and scans==2 and panel.bags.text=='12g 0c' and m.value==55025)
m.ScheduleTimer,m.CancelTimer,C_Container.GetContainerNumSlots=schedule,cancel,numSlots
