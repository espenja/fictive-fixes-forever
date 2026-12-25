const fs = require('node:fs');
const path = require('node:path');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = require(process.argv[2] || 'fengari');
const root = path.resolve(__dirname, '..');
const load = file => `assert(load(${JSON.stringify(fs.readFileSync(path.join(root, file), 'utf8'))}, '@${file}'))(name, ns)`;
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
try {
  const status = lauxlib.luaL_dostring(state, to_luastring(`
    local name, ns = 'FictiveFixesForever', {}
    local time, heap, loggedIn = 0, 1000, false
    local function advance(ms, kib) time, heap = time + ms, heap + kib end
    function GetTimePreciseSec() return time / 1000 end
    function collectgarbage(mode) assert(mode == 'count'); return heap end
    function IsLoggedIn() return loggedIn end
    function geterrorhandler() return function(message) error(message) end end
    unpack = table.unpack
    local handlers = {}
    function CreateFrame()
      return {RegisterEvent = function() end, SetScript = function(self, script, callback) handlers[script] = callback end}
    end
    ${load('Core/Startup.lua')}
    advance(6, 50)
    ${load('Libs/LibStub/LibStub.lua')}
    ${load('Libs/AceAddon-3.0/AceAddon-3.0.lua')}
    local events, commands = {}, {}
    local event = LibStub:NewLibrary('AceEvent-3.0', 1)
    function event:Embed(owner)
      function owner:RegisterEvent(name, callback) events[name] = callback end
      function owner:UnregisterEvent(name) events[name] = nil end
    end
    LibStub.libs['AceTimer-3.0'] = {Embed = function() end}
    LibStub.libs['AceConsole-3.0'] = {Embed = function(_, owner)
      function owner:RegisterChatCommand(command, callback) commands[command] = callback end
    end}
    local window, editor, report, selection, closed, released
    local function noop() end
    local gui = {Release = function(_, widget) assert(widget == window); released = true end}
    function gui:Create(kind)
      if kind == 'Frame' then
        window = {SetTitle = noop, SetStatusText = noop, SetLayout = noop, SetWidth = noop, SetHeight = noop,
          SetCallback = function(_, event, callback) assert(event == 'OnClose'); closed = callback end,
          AddChild = function(_, child) assert(child == editor) end, Show = noop}
        return window
      end
      assert(kind == 'MultiLineEditBox')
      editor = {SetLabel = noop, DisableButton = noop, SetFocus = noop, SetCursorPosition = noop,
        SetText = function(_, value) report = value end, HighlightText = function() selection = report end}
      return editor
    end
    LibStub.libs['AceGUI-3.0'] = gui
    LibStub.libs['AceDB-3.0'] = {New = function(_, _, defaults)
      advance(7, 39)
      local modules = setmetatable({Fast = true, Slow = true, Disabled = false}, {__index = defaults.profile.modules})
      return {char = {}, profile = {modules = modules}, RegisterCallback = noop}
    end}
    ${load('Core/Initialize.lua')}
    local addon = ns.Addon
    ${load('Core/Performance.lua')}
    addon.Print = noop
    local cleanup = addon:NewModule('WhisperCleanup')
    local cleanups = 0
    function cleanup:OnEnable() cleanups = cleanups + 1 end
    ns.Pricing = {InitializeMerchants = noop}
    addon.InitializeOptions, addon.CreateMinimapButton = noop, noop
    advance(1, 8)
    ns.Startup.EndFileGroup('Core')
    local slow, fast, disabled = addon:NewModule('Slow'), addon:NewModule('Fast'), addon:NewModule('Disabled')
    advance(50, 200)
    ns.Startup.EndFileGroup('Slow')
    advance(10, 300)
    ns.Startup.EndFileGroup('Fast')
    advance(2, -15)
    ns.Startup.EndFileGroup('Disabled')
    function slow:OnInitialize() advance(2, -4) end
    function disabled:OnInitialize() advance(1, 12) end
    function slow:OnEnable() advance(30, 100) end
    function fast:OnEnable() advance(8, 400) end
    function disabled:OnEnable() error('Disabled during startup') end
    local aceEvent = handlers.OnEvent
    ${load('Core/StartupReady.lua')}
    advance(125, 70000)
    aceEvent(nil, 'ADDON_LOADED', name)
    loggedIn = true
    aceEvent(nil, 'PLAYER_LOGIN')
    events.PLAYER_ENTERING_WORLD()
    commands.fffstartup('')
    assert(selection == report, 'Select the full report for copying')
    local sections, header = {}
    for line in (report .. '\\n'):gmatch('([^\\n]*)\\n') do
      if line == '' then header = nil
      elseif line:match('^  ') then sections[header] = sections[header] .. line .. '\\n'
      else header = line; sections[header] = '' end
    end
    local function row(section, pattern)
      assert(sections[section] and sections[section]:match(pattern), section .. ' missing ' .. pattern .. ': ' .. report)
    end
    row('File loading', '^%s+50%.00 ms%s+%+200%.0 KiB%s+Slow')
    row('File loading', '2%.00 ms%s+%-15%.0 KiB%s+Disabled')
    row('Between file loading and addon initialization', '125%.00 ms%s+%+70000%.0 KiB')
    row('OnInitialize', '7%.00 ms%s+%+39%.0 KiB%s+Core')
    row('OnInitialize', '1%.00 ms%s+%+12%.0 KiB%s+Disabled')
    row('OnEnable (enabled modules only)', '^%s+30%.00 ms%s+%+100%.0 KiB%s+Slow')
    assert(not sections['OnEnable (enabled modules only)']:find('Disabled', 1, true))
    local startupReport = report
    slow:Disable()
    slow:Enable()
    commands.fffstartup('')
    assert(startupReport == report, 'Later re-enabling must not change startup measurements')
    commands.fffstartup('memory')
    assert(report:match('OnEnable %(enabled modules only%)\\n%s+8%.00 ms%s+%+400%.0 KiB%s+Fast'),
      'Memory sort must put the larger heap change first')
    assert(report:match('File loading\\n%s+10%.00 ms%s+%+300%.0 KiB%s+Fast'))
    closed(window)
    assert(released)
    commands.fffstartup('')
    assert(startupReport == report and selection == report, 'Reopening must preserve the original measurements')
    assert(cleanups == 0, 'A new profile must not enable permanent chat deletion')
    addon:SetFeatureEnabled('WhisperCleanup', true)
    assert(cleanups == 1 and cleanup:IsEnabled(), 'An explicit opt-in must enable cleanup')
    assert(not ns.Perf)
    commands.fffperf('on')
    for _, duration in ipairs({3, 7}) do
      local start = ns.Perf:Start()
      advance(duration, 0)
      ns.Perf:Finish('Test operation', start)
      ns.Perf:Count('Rows', duration)
    end
    commands.fffperf('off')
    assert(not ns.Perf and report:match('2%s+10%.000%s+5%.000%s+7%.000%s+Test operation'))
    assert(report:match('10%s+Rows') and selection == report)
    commands.fffperf('reset')
    commands.fffperf('')
    assert(not ns.Perf and not report:find('Test operation') and not report:find('Rows'))
    commands.fffstartup('')
    assert(report == startupReport, 'Runtime recording must leave startup data unchanged')
  `));
  if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
  console.log('Startup report: file groups, saved-variable gap, AceAddon lifecycle, signed heap deltas, and copy output passed in Fengari.');
} finally {
  lua.lua_close(state);
}
