const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");
const addonPath = path.resolve(__dirname, "..");
const workspace = path.dirname(addonPath);

const mocks = `
  unpack = table.unpack
  UIParent, messages, itemLookups, priceQueries, requests = {}, {}, 0, 0, {}
  catalog, prices = {}, {}
  LE_ITEM_BIND_NONE, LE_ITEM_BIND_ON_EQUIP, LE_ITEM_BIND_ON_USE = 0, 2, 3
  Enum = {ItemBind = {None = 0, OnEquip = 2, OnUse = 3}, ItemQuality = {Artifact = 6, Legendary = 5}}
  function tIndexOf(t, value) for i, v in ipairs(t) do if v == value then return i end end end
  function date() return "12:34:56" end
  NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4, 5
  bit = {band=function(a,b) return a & b end}
  function wipe(t) for k in pairs(t) do t[k]=nil end; return t end
  C_Container = {
    GetContainerNumSlots = function(bag)
      local size=0
      for i in pairs((liveBags or current.bags)[bag+1] or {}) do size=math.max(size,i) end
      return size
    end,
    GetContainerNumFreeSlots = function() return 0,0 end,
    GetContainerItemInfo = function(bag,index)
      local s=(liveBags or current.bags)[bag+1][index]
      if s and s.itemID then return {itemID=s.itemID,stackCount=s.itemCount,hyperlink=s.itemLink,isBound=s.isBound} end
    end,
  }
  C_Item = {
    GetItemInfoInstant = function(id)
      local entry=catalog['item:'..id]
      if not entry or entry.uncached then return end
      local info=entry.info
      return id,nil,nil,nil,nil,info[12],info[13]
    end,
    GetItemInfo = function(link)
      itemLookups = itemLookups + 1
      local entry = catalog[type(link)=='number' and 'item:'..link or link]
      if entry and not entry.uncached then return table.unpack(entry.info, 1, 17) end
    end,
    RequestLoadItemDataByID = function(id) requests[id] = true end,
    IsItemBindToAccountUntilEquip = function(link) return catalog[link].accountBound end,
  }
  function defineItem(id, vendor, auction, bind, accountBound)
    local link = "item:" .. id
    catalog[link] = {info = {[1] = "Item", [2] = link, [3] = 1, [11] = vendor, [12] = 15, [13] = 0, [14] = bind or 0}, accountBound = accountBound}
    prices[link] = auction
    return link
  end
  function slot(id, count, bound)
    return {itemID = id, itemLink = "item:" .. id, itemCount = count, isBound = bound}
  end
  SYNDICATOR_DATA = {
    Characters = {
      ["Current-Realm"] = {bags = {}, bank = {}, bankTabs = {}},
      ["Alt-Realm"] = {bags = {{slot(1, 999, false)}}},
    },
    Warband = {{bank = {{slots = {slot(1, 999, false)}}}}},
  }
  current = SYNDICATOR_DATA.Characters["Current-Realm"]
  Syndicator = {API = {}, Constants = {CharacterBankTabsActive = true}}
  syndicatorTable = {
    Constants = {}, Tracking = {isReady = true},
    BagCache = {currentCharacter = "Current-Realm", isUpdatePending = false},
  }
  Auctionator = {
    API = {v1 = {}}, Utilities = {},
    Constants = {ITEM_INFO = {SELL_PRICE = 11, BIND_TYPE = 14, REAGENT = 17, RARITY = 3}},
    Database = {GetFirstPrice = function(_, keys) priceQueries = priceQueries + 1; return prices[keys[1]] end},
  }
  function Auctionator.Utilities.DBKeyFromLink(link, callback) callback({link}) end
  function Auctionator.Utilities.BasicDBKeyFromLink(link) return link end
  local Addon = {db={profile={},char={}}}
  GOLD_AMOUNT,SILVER_AMOUNT,COPPER_AMOUNT='%d Gold','%d Silver','%d Copper'
  function UIParent:GetWidth() return 1920 end
  function UIParent:GetEffectiveScale() return 1 end
  function Addon:Print(message) messages[#messages + 1] = message end
  function Addon:NewModule()
    Module = {events = {}, enabled = true}
    function Module:IsEnabled() return self.enabled end
    function Module:RegisterEvent(event, method) self.events[event] = method end
    function Module:UnregisterEvent(event) self.events[event] = nil end
    function Module:Enable() self.enabled = true; self:OnEnable() end
    function Module:Disable() self.enabled = false; self:OnDisable(); self.events = {} end
    return Module
  end
  namespace = {Addon = Addon}
  bagFrames, skinListeners = {}, {}
  Baganator = {API = {Skins = {
    GetAllFrames = function() return bagFrames end,
    RegisterListener = function(listener) skinListeners[#skinListeners + 1] = listener end,
  }}}
  UISpecialFrames = {}
  function CreateFrame(kind, name, parent)
    local frame = {parent = parent, shown = true, hooks = {}, scripts = {}}
    function frame:SetSize(width, height)
      self.width, self.height = width, height
      for _, callback in ipairs(self.hooks.OnSizeChanged or {}) do callback(self, width, height) end
    end
    function frame:SetHeight(height) self:SetSize(self.width or 0, height) end
    function frame:GetHeight() return self.height or 0 end
    function frame:SetPoint(...) self.point = {...} end
    function frame:ClearAllPoints() self.point = nil end
    function frame:SetClampedToScreen() end
    function frame:GetCenter() return 1540,500 end
    function frame:GetEffectiveScale() return 1 end
    function frame:EnableMouse() end
    function frame:EnableMouseWheel() end
    function frame:SetMovable() end
    function frame:RegisterForDrag() end
    function frame:SetAllPoints() end
    function frame:SetMultiLine() end
    function frame:SetAutoFocus() end
    function frame:SetFontObject() end
    function frame:SetWidth() end
    function frame:SetScrollChild() end
    function frame:SetFocus() end
    function frame:ClearFocus() end
    function frame:SetCursorPosition() end
    function frame:HighlightText() end
    function frame:GetText() return self.text end
    function frame:SetNormalFontObject() end
    function frame:SetHighlightFontObject() end
    function frame:CreateTexture()
      local function noop() end
      return {SetPoint=noop,SetAllPoints=noop,SetColorTexture=noop,SetHeight=noop}
    end
    function frame:SetBackdrop() end
    function frame:SetBackdropColor() end
    function frame:GetFrameLevel() return self.level or 1 end
    function frame:SetFrameLevel(level) self.level = level end
    function frame:SetFrameStrata(strata) self.strata = strata end
    function frame:SetParent(value) self.parent = value end
    function frame:GetParent() return self.parent end
    function frame:IsShown() return self.shown end
    function frame:SetShown(shown) if shown then self:Show() else self:Hide() end end
    function frame:HookScript(event, callback)
      self.hooks[event] = self.hooks[event] or {}
      table.insert(self.hooks[event], callback)
    end
    function frame:Show()
      local changed = not self.shown
      self.shown = true
      if changed then for _, callback in ipairs(self.hooks.OnShow or {}) do callback(self) end end
    end
    function frame:Hide()
      local changed = self.shown
      self.shown = false
      if changed then for _, callback in ipairs(self.hooks.OnHide or {}) do callback(self) end end
    end
    function frame:SetScript(event, callback) self.scripts[event] = callback end
    function frame:SetText(value) self.text = value end
    function frame:CreateFontString()
      local text = {}
      function text:SetPoint() end
      function text:SetWidth() end
      function text:SetJustifyH() end
      function text:SetTextColor() end
      function text:SetWordWrap() end
      function text:SetText(value) self.value = value end
      function text:GetText() return self.value end
      function text:GetStringHeight() return #self.value / 4 end
      return text
    end
    return frame
  end
  function newBag(shown, tag)
    local frame = CreateFrame("Frame", nil, UIParent)
    frame.shown = shown
    local details = {regionType = "ButtonFrame", region = frame, tags = {tag or "backpack"}}
    bagFrames[#bagFrames + 1] = details
    for _, listener in ipairs(skinListeners) do listener(details) end
    return frame
  end
`;

function run(name, test) {
  const state = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(state);
  function execute(source, filename, namespaceName) {
    let status = lauxlib.luaL_loadbuffer(state, to_luastring(source), null, to_luastring(filename));
    if (status === lua.LUA_OK) {
      if (namespaceName) {
        lua.lua_pushstring(state, to_luastring("FictiveFixesForever"));
        lua.lua_getglobal(state, to_luastring(namespaceName));
      }
      status = lua.lua_pcall(state, namespaceName ? 2 : 0, 0, 0);
    }
    if (status !== lua.LUA_OK) throw new Error(`${name}: ${to_jsstring(lua.lua_tostring(state, -1))}`);
  }
  function file(relative, namespaceName) {
    const filename = path.join(workspace, ...relative);
    execute(fs.readFileSync(filename, "utf8"), filename, namespaceName);
  }
  try {
    execute(mocks, "mocks");
    file(["Syndicator", "API", "Main.lua"], "syndicatorTable");
    file(["Auctionator", "Source", "API", "Internal.lua"]);
    file(["Auctionator", "Source", "API", "v1", "GetAuctionPrice.lua"]);
    file(["Auctionator", "Source", "Utilities", "IsBound.lua"]);
    file(["Auctionator", "Source", "Utilities", "IsVendorable.lua"]);
    file(["Auctionator", "Source", "Utilities", "CreatePaddedMoneyString.lua"]);
    file(["FictiveFixesForever", "Modules", "Economy", "Pricing.lua"], "namespace");
    file(["FictiveFixesForever", "Modules", "Economy", "Inventory.lua"], "namespace");
    file(["FictiveFixesForever", "Modules", "Economy", "Resources.lua"], "namespace");
    execute(`Auctionator.API.v1.GetAuctionPriceByItemID = function(_, id)
      priceQueries=priceQueries+1; return prices['item:'..id] end`, "Auctionator material quotes");
    for (const script of ["Core/Session.lua", "Core/Values.lua", "UI/Tracker.lua", "UI/Windows.lua", "UI/ValueDebug.lua"]) {
      file(["FictiveFixesForever", "Modules", "Inventory", "Harvest", script], "namespace");
    }
    file(["FictiveFixesForever", "Modules", "Economy", "BagValue.lua"], "namespace");
    execute(test, name);
    console.log(`PASS: ${name}`);
  } finally {
    lua.lua_close(state);
  }
}

run("Harvest and Bag Value agree to the copper across live stacks, sorting, transfers and price ceilings", `
  local H=namespace.Harvest
  local tracker={panel={},counts={},cash=0}
  local function herb(id,price)
    local key=defineItem(id,20,price)
    catalog[key].info[12],catalog[key].info[13]=7,9
    return key
  end
  local lotus=herb(13468,70990)
  local dream=herb(13463,5589)
  local other=herb(8838,1300)
  local function check(expected,missing)
    local bags,unknown=H.RefreshValues(tracker,false)
    local r=assert(Module:CalculateValue())
    assert(bags==expected and r.bagHerbs==expected, 'Mismatch: Harvest '..bags..' Bag Value '..r.bagHerbs..' expected '..expected)
    assert(unknown==(missing>0) and r.bags.unpriced==missing)
    return r
  end
  current.bags={{slot(13468,999,false)}} -- Deliberately stale. Neither module should read this.
  liveBags={{slot(13463,5,false),slot(13468,6,false)},[6]={slot(13463,7,false),slot(8838,3,false)}}
  current.bankTabs={{slots={slot(13468,2,false)}}}
  local base=12*5589+3*1300
  local r=check(base+6*70990,0)
  assert(r.bank.auction==2*70990)
  liveBags[1][1],liveBags[6][2]=liveBags[6][2],liveBags[1][1]
  check(base+6*70990,0)
  liveBags[1][2].itemCount=4; current.bankTabs[1].slots[1].itemCount=4
  local moved=check(base+4*70990,0)
  assert(moved.combined.auction==r.combined.auction)
  prices[lotus]=650000; check(base+4*500000,0)
  prices[lotus]=50000; check(base+4*50000,0)
  prices[lotus]=500000; check(base+4*500000,0)
  prices[lotus]=nil; prices[dream]=nil; check(3900+4*500000,12)
  namespace.Addon.db.char.merchantPrices={[8838]=1000}
  check(3000+4*500000,12)
  prices[other]=800; check(2400+4*500000,12)
  liveBags[6][3]=slot(13468,3,true)
  local bound=check(2400+4*500000,12)
  assert(bound.vendorOnly.count==3)
  Auctionator=nil
  local offline=check(3000+4*500000,12)
  assert(offline.bags.best==3000+4*500000+15*20)
`);

run("Forever herbs and minerals agree across both bag totals without counting smelted bars", `
  local stacks={}
  for _,id in ipairs({248823,248821,248822,249399,268418,248815,249391,249425,249426,251291,249726}) do
    local link=defineItem(id,1,100)
    catalog[link].info[12],catalog[link].info[13]=7,7
    stacks[#stacks+1]=slot(id,2,false)
  end
  liveBags={stacks}
  newBag(true); Module:Enable(); Module:Refresh()
  local result=Module.result
  assert(result.bagHerbs==1000 and result.bagMinerals==800 and result.bagMaterials==1800)
  local tracker={panel={},counts={},cash=0}
  for mode,expected in pairs({herbs=1000,mining=800,both=1800}) do
    tracker.mode=mode
    local total,missing=namespace.Harvest.RefreshValues(tracker,false)
    assert(total==expected and not missing)
  end
`);

run("mixed gathering inspectors reconcile shared yields, specialty bags, unknowns and bank transfers", `
  local H=namespace.Harvest
  local function material(id, price, subclass, bind, account)
    local link=defineItem(id, 3, price, bind, account)
    catalog[link].info[12],catalog[link].info[13]=7,subclass
  end
  material(13463,100,9)
  material(8153,150,9) -- Herb byproduct, not a craft-target herb.
  material(2770,700000,7)
  material(2835,nil,7)
  material(12363,800000,7)
  material(2840,500,7) -- A bar is not ore.
  material(2771,100,7,1)
  material(2772,200,7,2,true)
  material(900001,50,7)
  namespace.Addon.db.char.harvestResources={[900001]='both'}
  namespace.Addon.db.char.merchantPrices={[2770]=500}
  assert(H.IsHerb(13463) and not H.IsHerb(8153) and not H.IsHerb(2770))
  liveBags={{slot(13463,2,false),slot(8153,1,false),slot(2770,3,false),slot(2770,4,true),slot(900001,5,false)},
    [6]={slot(2770,2,false),slot(2835,3,false),slot(12363,1,false),slot(2840,8,false),slot(2771,1,false),slot(2772,3,false)}}
  current.bankTabs={{slots={slot(2770,2,false)}}}
  -- Deliberately use a synthetic mining bit. The client, not a hardcoded mask, decides eligibility.
  C_Item.GetItemFamily=function(id) return ({[2447]=32,[2770]=4096})[id] end
  local families={[0]=0,32,4096,4128,128,0}
  C_Container.GetContainerNumFreeSlots=function(bag) return bag+1,families[bag] end
  newBag(true); Module:Enable(); Module.toggleButton.scripts.OnClick()
  Module:Refresh(); Module.debugButton.scripts.OnClick()
  local d=Module.valueDebug
  local tracker={panel={},counts={},cash=0}
  local h=namespace.ValueDebug.Create(UIParent,'Harvest',function() H.RefreshValues(tracker,false) end)
  tracker.panel.valueDebug=h; h:Show()
  local function check(mode,field,expected,count,missing,slots)
    tracker.mode=mode
    local bags,unknown,free=H.RefreshValues(tracker,false)
    assert(free==slots and bags==expected and unknown==(missing>0),mode..' slots or price')
    assert(Module.result[field]==expected and h.totalCopper==expected and d.totalCopper==expected,mode..' totals')
    assert(h.itemCount==count and d.itemCount==count and h.missing==missing and d.missing==missing,mode..' quantities')
  end
  check('herbs','bagHerbs',600,8,0,13)
  local scope=d.scopeButton.scripts.OnClick
  scope(); check('mining','bagMinerals',802750,14,3,14)
  assert(h.title.value:find('Minerals in bags',1,true))
  scope(); check('both','bagMaterials',803100,17,3,16)
  assert(h.title.value:find('Materials in bags',1,true))
  for _,view in ipairs({h,d}) do
    view.copy.scripts.OnClick()
    local text=view.copyView.box.text
    assert(text:find('2770\\tItem\\t5\\t500\\t2500\\t700000\\t500',1,true))
    assert(text:find('2835\\tItem\\t3\\tNo quote',1,true) and text:find('17 items | 803100 copper | 3 not valued',1,true))
    assert(text:find('900001\\tItem\\t5\\t50\\t250',1,true) and not text:find('2840\\t',1,true))
    view.copyView.back.scripts.OnClick()
  end
  local combined=Module.result.combined.auction
  liveBags[1][3],liveBags[6][1]=liveBags[6][1],liveBags[1][3]
  liveBags[1][3].itemCount=1; current.bankTabs[1].slots[1].itemCount=3
  Module:Refresh(); check('both','bagMaterials',802600,16,3,16)
  assert(Module.result.combined.auction==combined and Module.result.bank.auction==1500)
  tracker.mode='all'; tracker.cash=230
  local _,unknown,free=H.RefreshValues(tracker,false)
  assert(free==7 and not unknown and tracker.value==230 and h.title.value:find('All loot',1,true))
  liveBags[1][6]=slot(2770,1,nil)
  catalog['item:900001'].uncached=true; namespace.Addon.db.char.harvestResources=nil
  Module:Refresh(); check('both','bagMaterials',802350,17,9,16)
  assert(requests[900001] and Module.result.missingBinding==1)
  liveBags[1][6].isBound=false; catalog['item:900001'].uncached=nil
  prices['item:2835']=10
  Module:Refresh(); check('both','bagMaterials',802880,12,0,16)
  catalog['item:12363'].uncached=true
  Module:Refresh(); check('both','bagMaterials',2880,12,1,16)
  assert(requests[12363], 'A catalog ID alone cannot prove the stack is tradeable')
  local family=C_Item.GetItemFamily
  C_Item.GetItemFamily=function(id) if id~=2770 then return family(id) end end
  check('both','bagMaterials',2880,12,1,13)
  assert(requests[2770] and tracker.pendingBagFamily[2770])
  C_Item.GetItemFamily=family
  check('both','bagMaterials',2880,12,1,16)
  assert(not tracker.pendingBagFamily[2770])
`);

run("live legacy and tabbed banks replace rather than supplement cached bank stacks", `
  defineItem(100,10,200)
  BankFrame={IsShown=function() return true end}
  BANK_CONTAINER,NUM_BANKBAGSLOTS=-1,2
  current.bank={{slot(100,99,false)}}
  current.bankTabs={{slots={slot(100,98,false)}}}
  Syndicator.Constants.CharacterBankTabsActive=false
  liveBags={[0]={slot(100,1,false)},[7]={slot(100,2,false)},[8]={slot(100,3,false)},[9]={slot(100,300,false)}}
  local r=assert(Module:CalculateValue())
  assert(r.liveBank and r.bank.count==6 and r.combined.auction==1200)
  Syndicator.Constants.CharacterBankTabsActive=true
  Enum.BagIndex={CharacterBankTab_1=6,CharacterBankTab_2=7,AccountBankTab_1=8}
  r=assert(Module:CalculateValue())
  assert(r.liveBank and r.bank.count==5 and r.combined.auction==1000)
`);

run("equipment variants keep their own link quotes and do not inherit material ceilings", `
  local link=defineItem(123,25,300)
  catalog[link].info[12]=4
  catalog['item:123:variant']=catalog[link]; prices['item:123:variant']=900
  current.bags={{slot(123,1,false),slot(123,1,false)}}
  current.bags[1][2].itemLink='item:123:variant'
  namespace.Addon.db.char.merchantPrices={[123]=50}
  local r=assert(Module:CalculateValue())
  assert(r.bags.auction==1200 and r.bags.best==1200)
`);

run("cached tabbed bank, per-stack binding and best-price totals without double-counting", `
  defineItem(1, 6, 140)
  defineItem(2, 100, 80, 2)
  defineItem(3, 10, 200, 1)
  defineItem(4, 5, 200, 2, true)
  defineItem(5, 0, 20)
  defineItem(6, 0, 200, 1)
  defineItem(7, 50, nil)
  current.bags = {{slot(1, 18, false), slot(1, 2, true), slot(2, 3, false),
    slot(3, 4, false), slot(4, 2, false), slot(5, 5, false), slot(6, 7, true), {}}}
  current.bankTabs = {{slots = {slot(1, 10, false), slot(2, 1, true), slot(7, 2, false)}}}
  current.bank = {{slot(1, 999, false)}}
  local result, message = Module:CalculateValue()
  assert(result, message)
  assert(result.character == "Current-Realm" and result.bank)
  assert(result.both.count == 33 and result.both.vendor == 568 and result.both.auction == 4160)
  assert(result.vendorOnly.count == 9 and result.vendorOnly.vendor == 162)
  assert(result.auctionOnly.count == 5 and result.auctionOnly.auction == 100)
  assert(result.combined.best == 4582, "Best total must choose per-stack values, not add vendor and auction")
  assert(result.bags.best == 2982 and result.bank.best == 1600)
  assert(result.bags.unpriced == 0 and result.bank.unpriced == 2 and result.combined.unpriced == 2)
  assert(result.both.unpriced == 2, "Missing auction prices must be counted")
  assert(priceQueries == 4, "Price each auctionable link once and never query bound-only items")
`);

run("bag herbs, other items and bank auction values reconcile across sorts", `
  local herb = defineItem(13463, 100, 10000)
  catalog[herb].info[12], catalog[herb].info[13] = 7, 9
  local lotus = defineItem(13468, 0, 5025)
  catalog[lotus].info[12], catalog[lotus].info[13] = 7, 9
  defineItem(4338, 50, 800)
  current.bags = {{slot(13463, 5, false), slot(4338, 20, false)}, {slot(13468, 2, false), slot(13463, 7, false)}}
  current.bankTabs = {{slots = {slot(13463, 3, false), slot(13463, 2, true)}}}
  newBag(true)
  Module:Enable()
  Module:Refresh()
  local r = Module.result
  assert(r.bagHerbs == 130050 and r.bags.auction == 146050 and r.bank.auction == 30000)
  assert(r.bags.count == 34 and r.bank.count == 5 and r.combined.count == 39)
  assert(r.bags.vendor == 2200 and r.bank.vendor == 500 and r.combined.vendor == 2700)
  assert(r.combined.auction == 176050 and r.combined.best == 176250 and r.vendorOnly.vendor == 200)
  local money = Auctionator.Utilities.CreatePaddedMoneyString
  assert(Module.rows.bags.auction.value == money(146050) and Module.rows.bank.best.value == money(30200))
  assert(Module.rows.combined.label.value == 'Combined (39)' and Module.rows.combined.best.value == money(176250))
  assert(Module.statusText.value:find(Auctionator.Utilities.CreatePaddedMoneyString(130050), 1, true))
  current.bags = {{slot(13468, 2, false), slot(13463, 12, false)}, {slot(4338, 20, false)}}
  local sorted = assert(Module:CalculateValue())
  assert(sorted.combined.best == r.combined.best and sorted.bagHerbs == r.bagHerbs)
  current.bankTabs = {{slots = {}}}
  Module:Refresh()
  assert(Module.rows.bank.best.value == money(0) and Module.rows.combined.best.value == money(146050))
  current.bankTabs = {}
  Module:Refresh()
  assert(Module.rows.bank.best.value == '--' and Module.rows.combined.auction.value == '--')
  assert(Module.rows.bags.best.value == money(146050))
`);

run("debug compares cached prices and quantities without refreshing or losing page totals", `
  local herb = defineItem(13463, 100, 10000)
  catalog[herb].info[1], catalog[herb].info[12], catalog[herb].info[13] = 'Dreamfoil', 7, 9
  local lotus = defineItem(13468, 0, 5025)
  catalog[lotus].info[1], catalog[lotus].info[12], catalog[lotus].info[13] = 'Black Lotus', 7, 9
  current.bags = {{slot(13468,2,false),slot(13463,5,false),slot(13463,7,false)}}
  current.bankTabs = {{slots={slot(13463,3,false),slot(13463,2,true)}}}
  for id=1,12 do defineItem(id,1,100); table.insert(current.bags[1],slot(id,1,false)) end
  newBag(true); Module:Enable(); Module.toggleButton.scripts.OnClick()
  local toggle=Module.debugButton.scripts.OnClick
  toggle()
  local d=Module.valueDebug
  assert(d.shown and d.point[1]=='TOPRIGHT' and d.total.value=='--' and priceQueries==0)
  Module:Refresh()
  local money=namespace.Harvest.Money
  assert(d.count.value=='14' and d.total.value==money(130050))
  assert(d.rows[1].id.value=='13463' and d.rows[1].count.value=='12' and d.rows[1].name.value=='Dreamfoil')
  assert(d.rows[1].price.value==money(10000) and d.rows[1].total.value==money(120000))
  assert(d.rows[2].price.value==money(5025) and d.rows[2].total.value==money(10050))
  local queries=priceQueries
  prices[herb]=20000; current.bags[1][2].itemCount=6
  toggle(); assert(not d.shown); toggle()
  assert(priceQueries==queries and d.total.value==money(130050))
  local scope,column=d.scopeButton.scripts.OnClick,d.columnButton.scripts.OnClick
  scope(); assert(d.itemCount==0 and d.totalCopper==0)
  scope(); assert(d.itemCount==14 and d.totalCopper==130050)
  scope(); assert(d.pageText.value=='1 / 2' and d.total.value==money(131250))
  d.next.scripts.OnClick()
  assert(d.rows[1].id.value=='13463' and d.count.value=='26' and d.total.value==money(131250))
  d.copy.scripts.OnClick()
  local report=d.copyView.box.text
  assert(report:find('Bag Value | Bags | Market',1,true) and not report:find('Current-Realm',1,true))
  assert(report:find('1\\tItem\\t1\\t100\\t100',1,true) and report:find('13468\\tBlack Lotus\\t2\\t5025\\t10050',1,true))
  assert(report:find('26 items | 131250 copper',1,true))
  d.copyView.back.scripts.OnClick()
  scope(); assert(d.total.value==money(30000,true) and d.rows[1].price.value=='Bound')
  column(); assert(d.total.value==money(500) and d.rows[1].count.value=='5')
  column(); assert(d.total.value==money(30200))
  scope(); assert(d.total.value==money(Module.result.combined.best))
  scope(); column(); assert(priceQueries==queries)
  Module:Refresh()
  assert(d.rows[1].count.value=='13' and d.rows[1].price.value==money(20000) and d.total.value==money(270050))
  prices[lotus]=650000
  d.refresh.scripts.OnClick()
  d.sortButton.scripts.OnClick()
  assert(d.rows[1].id.value=='13463' and d.rows[1].count.value=='13')
  d.sortButton.scripts.OnClick()
  assert(d.rows[1].id.value=='13468' and d.rows[1].price.value==money(500000))
  d.sortButton.scripts.OnClick()
  assert(d.rows[1].total.value==money(1000000))
  d.filterButton.scripts.OnClick()
  assert(d.rows[1].source.value=='Capped' and not d.rows[2].shown and d.total.value==money(1260000))
  Module.toggleButton.scripts.OnClick(); assert(not d.shown)
`);

run("legacy bank bags and sparse slots are included instead of bank tabs", `
  Syndicator.Constants.CharacterBankTabsActive = false
  defineItem(1, 6, 140)
  current.bags = {{[4] = slot(1, 2, false)}}
  current.bank = {[1] = {[7] = slot(1, 3, true)}, [4] = {slot(1, 1, false)}}
  current.bankTabs = {{slots = {slot(1, 999, false)}}}
  local result = assert(Module:CalculateValue())
  assert(result.both.count == 3 and result.vendorOnly.count == 3)
  assert(result.combined.best == 438 and result.bank.best == 158)
  assert(result.bank.auction == 140 and result.bags.auction == 280 and result.bagHerbs == 0)
`);

run("uncached metadata, missing binding and missing market prices stay explicit", `
  defineItem(1, 6, 140)
  defineItem(2, 10, 100)
  catalog["item:2"].uncached = true
  defineItem(3, 7, nil)
  defineItem(4, 0, nil)
  current.bags = {{slot(1, 2, nil), slot(2, 3, false), slot(3, 4, false),
    slot(4, 5, false), {itemID = 5, itemCount = 6}}}
  local result = assert(Module:CalculateValue())
  assert(result.missingBinding == 2 and result.missingData == 9)
  assert(result.both.unpriced == 4 and result.auctionOnly.unpriced == 5)
  assert(result.bags.best == 28 and not result.bank and not result.combined)
  assert(requests[2] and requests[5], "Only a manual calculation may request uncached item data")
`);

run("manual-only refresh, top-center anchoring and preserved results on failure", `
  defineItem(1, 6, 140)
  current.bags = {{slot(1, 2, false)}}
  local bag = newBag(false)
  Module:Enable()
  assert(Module.panel == nil and itemLookups == 0)
  bag:Show()
  assert(Module.panel:GetParent() == bag and Module.panel:IsShown())
  local point = Module.panel.point
  assert(point[1] == "BOTTOM" and point[2] == bag and point[3] == "TOP" and point[4] == 0)
  assert(Module.result == nil and itemLookups == 0 and priceQueries == 0)
  Module.toggleButton.scripts.OnClick()
  Module.refreshButton.scripts.OnClick()
  assert(Module.result.bags.best == 280 and Module.rows.bags.best.value == Auctionator.Utilities.CreatePaddedMoneyString(280))
  assert(Module.statusText.value:find("Bank not cached", 1, true))
  local lookups = itemLookups
  current.bags[1][1].itemCount = 5
  bag:Hide()
  assert(not Module.panel:IsShown())
  bag:Show()
  assert(Module.result.bags.best == 280 and itemLookups == lookups, "Bag events must not recalculate")
  Module.refreshButton.scripts.OnClick()
  assert(Module.result.bags.best == 700)
  syndicatorTable.BagCache.isUpdatePending = true
  Module.refreshButton.scripts.OnClick()
  assert(Module.result.bags.best == 700 and Module.statusText.value:find("Refresh failed", 1, true))
  syndicatorTable.BagCache.isUpdatePending = false
  prices["item:1"] = nil
  Module.refreshButton.scripts.OnClick()
  assert(Module.result.bags.best == 30 and Module.rows.both.auction.value:find("*", 1, true))
`);

run("refresh renders every row using Auctionator money formatting without the missing client API", `
  assert(GetCoinTextureString == nil)
  defineItem(1, 6, 140)
  current.bags = {{slot(1, 18, false)}}
  newBag(true)
  Module:Enable()
  Module.toggleButton.scripts.OnClick()
  Module.refreshButton.scripts.OnClick()
  local money = Auctionator.Utilities.CreatePaddedMoneyString
  assert(Module.rows.both.vendor.value == money(108))
  assert(Module.rows.both.auction.value == money(2520))
  assert(Module.rows.vendorOnly.vendor.value == money(0))
  assert(Module.rows.vendorOnly.auction.value == "--")
  assert(Module.rows.auctionOnly.vendor.value == "--")
  assert(Module.rows.auctionOnly.auction.value == money(0))
  assert(Module.rows.bags.best.value == money(2520) and Module.rows.combined.best.value == '--')
  assert(Module.statusText.value:find("Refreshed", 1, true))
`);

run("collapse and expand preserve totals without covering the bag-slot attachment", `
  defineItem(1, 6, 140)
  current.bags = {{slot(1, 2, false)}}
  local bag = newBag(true)
  bag.BagSlots = CreateFrame("Frame", nil, bag)
  bag.BagSlots:SetSize(180, 40)
  Module:Enable()
  assert(Module.collapsed and Module.toggleButton.text == "Expand")
  assert(not Module.content:IsShown() and not Module.refreshButton:IsShown())
  local compactHeight = Module.panel:GetHeight()
  assert(Module.panel.point[5] > bag.BagSlots:GetHeight(), "Leave room for the visible attachment")
  Module.toggleButton.scripts.OnClick()
  assert(not Module.collapsed and Module.toggleButton.text == "Collapse")
  assert(Module.content:IsShown() and Module.refreshButton:IsShown())
  assert(Module.panel:GetHeight() > compactHeight and itemLookups == 0)
  Module.refreshButton.scripts.OnClick()
  local result, lookups, queries = Module.result, itemLookups, priceQueries
  Module.toggleButton.scripts.OnClick()
  assert(Module.panel:GetHeight() == compactHeight)
  bag:Hide()
  bag:Show()
  assert(Module.collapsed and not Module.content:IsShown())
  Module.toggleButton.scripts.OnClick()
  assert(Module.result == result and itemLookups == lookups and priceQueries == queries)
  bag.BagSlots:Hide()
  assert(Module.panel.point[5] == 4)
  bag.BagSlots:Show()
  assert(Module.panel.point[5] > 40)
  bag.BagSlots:SetHeight(60)
  assert(Module.panel.point[5] > 60)
  assert(itemLookups == lookups and priceQueries == queries, "Attachment changes must not calculate")
`);

run("skin/layout changes and module toggles do not duplicate hooks or recalculate", `
  local first = newBag(true)
  Module:Enable()
  assert(Module.panel:GetParent() == first)
  local second = newBag(false)
  first:Hide()
  second:Show()
  assert(Module.panel:GetParent() == second)
  local bank = newBag(true, "bank")
  assert(Module.panel:GetParent() == second, "Ignore bank windows")
  Module:Disable()
  assert(not Module.panel:IsShown())
  second:Hide()
  second:Show()
  assert(not Module.panel:IsShown())
  local nextSkin = newBag(false)
  Module:Enable()
  assert(#skinListeners == 1 and #second.hooks.OnShow == 1)
  second:Hide()
  nextSkin:Show()
  assert(Module.panel:GetParent() == nextSkin and Module.panel:IsShown())
  assert(itemLookups == 0 and priceQueries == 0, "UI lifecycle must not calculate prices")
`);

run("dependency readiness, invalid snapshots and late Baganator loading report failures", `
  syndicatorTable.Tracking.isReady = false
  local result, message = Module:CalculateValue()
  assert(not result and message:find("not ready", 1, true))
  syndicatorTable.Tracking.isReady = true
  local savedAuctionator = Auctionator
  Auctionator = nil
  result, message = Module:CalculateValue()
  assert(result and result.bags.count==0)
  Auctionator = savedAuctionator
  current.bags = {{slot(1, 0, false)}}
  result, message = Module:CalculateValue()
  assert(not result and message:find("stack count", 1, true))
  current.bags, current.bankTabs = {}, {{}}
  result, message = Module:CalculateValue()
  assert(not result and message:find("snapshot", 1, true))
  local savedBaganator = Baganator
  Baganator = nil
  Module:Enable()
  assert(#messages == 1 and Module.events.ADDON_LOADED)
  Baganator = savedBaganator
  Module:OnAddonLoaded("ADDON_LOADED", "Baganator")
  assert(Module.events.ADDON_LOADED == nil and #skinListeners == 1)
`);

console.log("All bag value tests passed using the installed Fengari runtime.");
