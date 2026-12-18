const fs = require('node:fs');
const path = require('node:path');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = require(process.argv[2] || 'fengari');
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
const source = fs.readFileSync(path.join(__dirname, '../Modules/Inventory/HerbSession.lua'), 'utf8');
const status = lauxlib.luaL_dostring(state, to_luastring(`
  unpack = table.unpack
  local function noop() end
  local now = 100
  function GetTime() return now end
  local methods = {}
  for name in ('SetDrawLayer SetAllPoints SetMovable SetClampedToScreen EnableMouse RegisterForDrag StartMoving StopMovingOrSizing SetNormalFontObject SetHighlightFontObject SetHeight SetTexture SetTexCoord SetJustifyH SetWordWrap SetFrameStrata ClearAllPoints'):gmatch('%S+') do methods[name] = noop end
  function CreateFrame() return setmetatable({shown=true, scripts={}}, {__index=methods}) end
  UIParent = CreateFrame()
  UIParent.height = 1080
  methods.SetBlendMode = noop
  function methods:SetTexCoord(_,_,top) self.top=top end
  methods.CreateTexture, methods.CreateFontString = CreateFrame, CreateFrame
  function methods:SetSize(w,h) self.height=h end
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
  local addon={db={profile={},RegisterCallback=noop,UnregisterCallback=noop},NewModule=function() return m end,RegisterChatCommand=noop,UnregisterChatCommand=noop}
  NUM_BAG_SLOTS=0
  local items={13463,13463,4338}
  C_Container={GetContainerNumSlots=function() return #items end,GetContainerItemID=function(_,i) return items[i] end}
  C_Item={GetItemInfoInstant=function(id) return nil,nil,nil,nil,1,7,id==4338 and 5 or 9 end,
    GetItemCount=function(id) return id==13463 and 12 or 1 end}
  local prices={[13463]=10000,[13468]=5025}
  Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
  LOOT_ITEM_SELF='You receive loot: %s.'
  LOOT_ITEM_SELF_MULTIPLE='You receive loot: %sx%d.'
  LOOT_ITEM_PUSHED_SELF_MULTIPLE='%2$d herbs: %1$s.'
  assert(load(${JSON.stringify(source)}, '@HerbSession.lua'))('FictiveFixesForever',{Addon=addon})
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
  assert(panel.rows[1].amount.text=='+2' and panel.rows[2].value.text=='50s 25c' and panel.rows[3].value.text=='3g 0c')
  local a,b,c=table.unpack(m.notices)
  assert(a.y < b.y and b.y < c.y and c.name.text=='Dreamfoil' and c.value.text=='2g 0c')
  assert(c.y == -270 and c.icon and not c.bg, 'Start one quarter down with an icon and no background')
  assert(panel.glow.shown and panel.crest.top == 0)
  panel.scripts.OnUpdate(panel,0.4)
  assert(panel.glow.alpha > 0.95)
  panel.scripts.OnUpdate(panel,0.5)
  assert(not panel.glow.shown and not panel.scripts.OnUpdate)
  c.scripts.OnUpdate(c,1.9)
  assert(c.y < -370 and c.alpha > 0 and c.alpha < 1)
  c.scripts.OnUpdate(c,0.6)
  assert(not c.shown)
  m:OnLootClosed()
  now=1910
  loot(herb)
  items={}
  m:Refresh()
  assert(panel.rate.text=='11g 50c' and panel.bags.text=='0c' and panel.clock.text=='00:30:00')
  m.options.args.notices.set(nil,false)
  m:OnCast(nil,'player',nil,2366)
  for i=1,10 do loot(herb) end
  assert(#m.history==10 and m.quantity==16 and m.value==155025 and panel.rows[10].amount.text=='+1')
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
  m:OnDisable()
  assert(not panel.shown and not a.shown)
`));
if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
console.log('Herb session: loot, quantities, prices, history, hourly rate, themes and animation passed in Fengari.');
