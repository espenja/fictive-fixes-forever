const fs = require('node:fs');
const path = require('node:path');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = require(process.argv[2] || 'fengari');
const load = name => `assert(load(${JSON.stringify(fs.readFileSync(path.join(__dirname, '../Core', name + '.lua'), 'utf8'))}, '@Core/${name}.lua'))('FictiveFixesForever', ns)`;
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
try {
  const status = lauxlib.luaL_dostring(state, to_luastring(`
    local now, combat = 0, false
    function InCombatLockdown() return combat end
    function debugprofilestop() return now end
    local function noop() end
    function CreateFrame()
      return {SetScript = noop, Show = function(f) f.shown = true end, Hide = function(f) f.shown = false end}
    end
    local ns = {}
    ${load('Work')}
    local work, owner, log = ns.Work, {}, ''
    work:Start(owner,'slow',function() now=now+2; log=log..'A'; return true end)
    work:Start(owner,'fast',function() log=log..'B' end)
    combat=true; work:Tick(); assert(log=='')
    combat=false; work:Tick(); assert(log=='A')
    work:Tick(); assert(log=='ABA','A slow job must not starve the next job')
    work:CancelAll(owner); assert(not work.frame.shown)
    local count, done = 0, false
    work:Run(owner,'cancel',function(check) for i=1,1000 do count=count+1; check() end end,function() done=true end)
    work:Tick(); assert(count>0 and count<1000)
    work:Start(owner,'cancel',function() log=log..'C' end)
    work:Tick(); assert(not done and log=='ABAC' and not work:Busy())
    local rows, failure = {}, nil
    for i=1,505 do rows[i]=506-i end
    work:Run(owner,'test',function(check) work:Sort(rows,nil,check); return #rows end,function(n)
      assert(n==505)
      work:Run(owner,'test',function() error('broken record') end,nil,function(reason) failure=reason end)
    end)
    for i=1,150 do if work:Busy() then work:Tick() end end
    assert(failure:find('broken record') and not work:Busy())
    for i,v in ipairs(rows) do assert(i==v) end

    local registered, database, sandbox = {}, nil, nil
    local addon = {SetDefaultModuleLibraries=noop, SetDefaultModuleState=noop, InitializeOptions=noop,
      Print=noop, CreateMinimapButton=noop, IsEnabled=function() return false end,
      IterateModules=function() return next,{},nil end}
    function addon:RegisterChatCommand(key,func) registered[key]=func end
    function LibStub(name)
      if name=='AceAddon-3.0' then return {NewAddon=function() return addon end} end
      assert(name=='AceDB-3.0')
      return {New=function(_,target)
        sandbox=type(target)=='table'
        if sandbox then return {} end
        assert(target=='FictiveFixesForeverDB')
        return database
      end}
    end
    ns.Pricing={InitializeMerchants=noop}
    ns.Harvest={themeNames={forest='Forest'}}
    ${load('Initialize')}
    for _,saved in ipairs({{fffVersion=99, char={}}, {char='bad'}, {profiles={Default={herbPanel={lists=1}}}}}) do
      FictiveFixesForeverDB=saved
      addon:OnInitialize()
      assert(sandbox and ns.databaseProblem and FictiveFixesForeverDB==saved and saved.fffVersion~=ns.schema)
    end
    database={char={balanceDruidBiSContentScale=85},profile={modules={BalanceDruidBiS=false}},RegisterCallback=noop}
    FictiveFixesForeverDB={char={test=database.char},profiles={Default=database.profile}}
    addon:OnInitialize()
    assert(not sandbox and not ns.databaseProblem and FictiveFixesForeverDB.fffVersion==1)
    assert(database.char.bisContentScale==85 and database.profile.modules.BiS==false)
    database.char.bisContentScale=90
    addon:OnInitialize()
    assert(database.char.bisContentScale==90,'A second load must not undo settings')
  `));
  if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
  console.log('Shared work budget, fairness, cancellation, sorting, version protection and migration passed.');
} finally { lua.lua_close(state); }
