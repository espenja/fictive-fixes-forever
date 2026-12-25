const fs = require('node:fs');
const path = require('node:path');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = require(process.argv[2] || 'fengari');
const source = fs.readFileSync(path.join(__dirname, '../Modules/Interface/WhisperCleanup.lua'), 'utf8');
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
try {
  const status = lauxlib.luaL_dostring(state, to_luastring(`
    local loaded = false
    local logout
    local module = {}
    function module:RegisterEvent(event, callback)
      assert(event == 'PLAYER_LOGOUT')
      logout = callback
    end
    function module:UnregisterEvent(event)
      assert(event == 'PLAYER_LOGOUT')
      logout = nil
    end
    local addon = {NewModule = function() return module end, db = {profile = {whisperCleanupMinMessages = 5}}}
    C_AddOns = {IsAddOnLoaded = function(name) return name == 'WhisperMessenger' and loaded end}
    assert(load(${JSON.stringify(source)}, '@WhisperCleanup.lua'))('FictiveFixesForever', {Addon = addon})
    local function chat(n)
      local messages = {}
      for i = 1, n do messages[i] = {} end
      return {messages = messages}
    end
    local history = {zero = chat(0), four = chat(4), five = chat(5), growing = chat(4), malformed = {messages = false}}
    history.four.pinned, history.four.unreadCount = true, 1
    WhisperMessengerDB = {schemaVersion = 8, conversations = history, channelMessages = {public = chat(1)},
      mergedCharacters = {remove = {bnetKey = 'four'}, keep = {bnetKey = 'five'}}}
    WhisperMessengerCharacterDB = {activeConversationKey = 'four'}
    module:OnEnable()
    assert(history.zero and history.four, 'Enabling must not delete chats before logout')
    logout()
    assert(history.zero and history.four, 'Skip cleanup if WhisperMessenger is not loaded')
    loaded = true
    WhisperMessengerDB.schemaVersion = 99
    logout()
    assert(history.zero and history.four, 'Skip unsupported saved data')
    WhisperMessengerDB.schemaVersion = 8
    local preview
    function addon:Print(text) preview = text end
    module.options.args.preview.func()
    assert(preview:find('3 conversations below 5 messages', 1, true) and history.four and history.zero and history.growing)
    table.insert(history.growing.messages, {})
    history.new = chat(1)
    logout()
    assert(not history.zero and not history.four and not history.new and history.five and history.growing and history.malformed,
      'Delete only conversations below five messages at logout, including pinned and unread chats')
    assert(WhisperMessengerDB.channelMessages.public and not WhisperMessengerDB.mergedCharacters.remove and WhisperMessengerDB.mergedCharacters.keep)
    assert(not WhisperMessengerCharacterDB.activeConversationKey)
    history.nextSession = chat(3)
    logout()
    assert(not history.nextSession, 'Run on subsequent logout events without confirmation')
    local minimum = module.options.args.minimum
    minimum.set(nil, 8)
    history.seven, history.eight = chat(7), chat(8)
    assert(minimum.get() == 8 and history.five and history.seven, 'Changing the option does not delete chats immediately')
    logout()
    assert(not history.five and not history.seven and history.eight, 'Use the configured cutoff and keep the exact minimum')
    minimum.set(nil, 0)
    history.zero = chat(0)
    logout()
    assert(history.zero and history.eight, 'Zero keeps all chats, including empty records')
    module:OnDisable()
    assert(not logout, 'Disabling must stop automatic cleanup')
  `));
  if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
  console.log('WhisperMessenger cleanup: automatic logout, cutoff, saved references, unsupported saves, and opt-out passed in Fengari.');
} finally {
  lua.lua_close(state);
}
