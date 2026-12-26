const fs = require("node:fs");
const path = require("node:path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(process.argv[2] || "fengari");

const source = fs.readFileSync(path.join(__dirname, "..", "Core", "Items.lua"), "utf8");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
const script = `
  local namespace = {}
  assert(load(${JSON.stringify(source)}, "@Core/Items.lua"))("FictiveFixesForever", namespace)
  local items = namespace.Items
  local frame, loaded, requests, reads, timers = {}, {}, {}, {}, {}
  function CreateFrame() return frame end
  function frame:SetScript(key, fn) self[key] = fn end
  function frame:RegisterEvent(event) self.event = event end
  function frame:UnregisterEvent(event) self.event = nil end
  function frame:finish(id, success)
    loaded[id] = success
    if self.event then self:OnEvent(self.event, id, success) end
  end
  C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}
  C_Item = {
    GetItemInfo = function(id)
      reads[id] = (reads[id] or 0) + 1
      if loaded[id] then return "Name" .. id, nil, nil, nil, 12, nil, nil, nil, nil, 99 end
    end,
    GetItemInfoInstant = function() return nil, nil, nil, nil, 88 end,
    RequestLoadItemDataByID = function(id) requests[id] = (requests[id] or 0) + 1 end,
  }
  local a, b, c = {}, {}, {}
  local function receive(owner, results)
    owner.results = results
    owner.calls = (owner.calls or 0) + 1
  end
  items:Get(1, a, receive)
  items:Get(1, a, receive)
  local name, icon = items:Get(1, b, receive)
  assert(not name and icon == 88 and requests[1] == 1 and reads[1] == 1, "Share a missing item's instant icon and request")
  items:Get(2, a, receive)
  items:Get(2, c, receive)
  items:Cancel(c)
  frame:finish(1, true)
  frame:finish(1, true)
  frame:finish(2, false)
  items:Cancel(b)
  assert(#timers == 1 and not a.results and not frame.event)
  table.remove(timers, 1)()
  assert(not b.results and not c.results, "Cancel both queued and pending callbacks")
  assert(a.calls == 1 and a.results[1] and a.results[2] == false, "Report both outcomes together")
  local name, icon, level = items:Get(1)
  assert(name == "Name1" and icon == 99 and level == 12)
  assert(items:Get(1) == name and reads[1] == 2, "Reuse a loaded item")
  items:Get(2, a, receive)
  assert(requests[2] == 2, "A failed request can be retried")
  frame:finish(2, true)
  table.remove(timers, 1)()
  assert(a.calls == 2 and a.results[2] and not a.results[1])
  for id = 3, 1024 do loaded[id] = true; items:Get(id) end
  assert(items:Get(1) == name and reads[1] == 3, "Old entries expire instead of retaining the whole inventory history")
`;
try {
  if (lauxlib.luaL_dostring(state, to_luastring(script)) !== lua.LUA_OK) {
    throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
  }
  console.log("Shared item tests passed.");
} finally {
  lua.lua_close(state);
}
