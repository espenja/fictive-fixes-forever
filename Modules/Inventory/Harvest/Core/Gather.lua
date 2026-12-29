-- Match successful player casts to personal loot. Never persist a source GUID.
local _, addonTable = ...
local H, Resources = addonTable.Harvest, addonTable.Resources
local M = H.module
local spells = {
  [2366] = "herbs", [2368] = "herbs", [3570] = "herbs", [11993] = "herbs",
  [2575] = "mining", [2576] = "mining", [3564] = "mining", [10248] = "mining",
}
local function Secret(value) return issecretvalue and issecretvalue(value) end

function H.GatherSpell(id)
  if Secret(id) or not id then return end
  if spells[id] then return spells[id] end
  if not C_Spell or not C_Spell.GetSpellName then return end
  local name = C_Spell.GetSpellName(id)
  if Secret(name) or not name then return end
  if name == M.herbalism then return "herbs" end
  if name == M.mining then return "mining" end
end

local action, previous, serial
local lastMiss, rejected

local function Miss(entry, reason)
  if not Resources.Matches(entry.id, "both") then return end
  lastMiss = ("Item %d x%d: %s (node %s, %s)."):format(entry.id, entry.count, reason,
    action and action.object or "unknown", action and action.profession or "no active gather")
end

function H.ShowGatherMiss()
  addonTable.Addon:Print(lastMiss or "No unmatched gathering materials since reload.")
end
local pending = {}

function H.ForgetResources()
  wipe(pending)
  addonTable.Addon.db.char.harvestResources = nil
  if M.panel then M:Refresh() end
end

local function FinishEarly(a, success)
  if not a or not a.early then return end
  if a.timer then M:CancelTimer(a.timer); a.timer = nil end
  for _, row in ipairs(a.early) do H.ReceiveLoot(row.entry, row.link, success and a or nil) end
  a.early = nil
end

function H.ClearGather(keepPending)
  FinishEarly(action, false)
  if keepPending then
    -- Finish classifying loot across zone changes, but don't offer to start
    -- a session for a gather in the zone we just left.
    for _, rows in pairs(pending) do
      for _, row in ipairs(rows) do row.silent = true end
    end
  else
    wipe(pending)
  end
  action, previous = nil, nil
end

function H.InitGather()
  H.ClearGather()
  serial = 0
  if M.log then
    local entries = M.log.pickups
    for i = #entries, 1, -1 do
      if entries[i].action then serial = entries[i].action; break end
    end
  end
  local name = C_Spell and C_Spell.GetSpellName
  local herbalism, mining = name and name(2366), name and name(2575)
  M.herbalism = not Secret(herbalism) and herbalism or nil
  M.mining = not Secret(mining) and mining or nil
end

function M:OnCast(event, unit, cast, spell)
  if Secret(unit) or unit ~= "player" or Secret(cast) then return end
  local success = event == "UNIT_SPELLCAST_SUCCEEDED"
  if success then H.Activity() else H.Insights.Cast(event, unit, cast, spell) end
  if self.inCity then return end
  local profession = H.GatherSpell(spell)
  if not profession then return end
  rejected = nil
  if event == "UNIT_SPELLCAST_START" then
    FinishEarly(action, false)
    action = {profession = profession, cast = cast, expires = GetTime() + 10}
  elseif success then
    if not action or action.success or action.cast ~= cast or action.profession ~= profession then
      FinishEarly(action, false)
      action = {profession = profession, cast = cast}
    end
    if action.closed and not action.guid then
      FinishEarly(action, GetTime() <= action.expires)
      action = nil
      return
    end
    action.success = true
    -- Auto-loot can close before the cast succeeds. Keep the window's deadline.
    if not action.open and not action.closed then action.expires = GetTime() + 3 end
    FinishEarly(action, true)
  elseif action and action.cast == cast then
    FinishEarly(action, false)
    action = nil
  end
end

local function Slots(a, followup)
  if not GetNumLootItems or not GetLootSlotLink then return end
  local count = GetNumLootItems()
  if a.slots and count == 0 then return not followup, "empty loot window" end
  local slots, unlinked = {}, 0
  for i = 1, count do
    local link = GetLootSlotLink(i)
    local id = not Secret(link) and link and tonumber(link:match("item:(%d+)"))
    local guid, quantity, other
    if GetLootSourceInfo then guid, quantity, other = GetLootSourceInfo(i) end
    if Secret(guid) or Secret(quantity) or Secret(other) or other then return false end
    if followup and not guid then return false, "missing follow-up source" end
    if guid and not a.guid then
      if not guid:match("^GameObject%-") then return false end
      local object = tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
      local profession = Resources.NodeProfession(object)
      if profession and profession ~= a.profession then return false end
      a.guid, a.nodeProfession, a.object = guid, profession, object
      a.pair = Resources.NodePair(object)
    elseif guid and guid ~= a.guid then return false, "source changed" end
    local shown = GetLootSlotInfo and select(3, GetLootSlotInfo(i))
    if not Secret(shown) and shown and (not quantity or shown > quantity) then quantity = shown end
    if quantity and quantity > 0 then
      if id then
        slots[id] = (slots[id] or 0) + quantity
        if guid and not a.nodeProfession and not a.primary then
          local kind = Resources.Kind(id, a.profession)
          a.primary = kind == "ore" or kind == "stone" or kind == "herb"
        end
      elseif guid and a.nodeProfession then
        -- An uncached link can be missing at LOOT_READY. Reserve one message
        -- only for a verified gathering object and a known matching material.
        unlinked = unlinked + 1
      end
    end
  end
  if followup then
    -- Keep pending quantities and consumed item IDs across windows.
    for id, remaining in pairs(a.slots) do
      if not slots[id] or slots[id] < remaining then slots[id] = remaining end
    end
    unlinked = math.max(unlinked, a.unlinked)
  end
  a.slots, a.unlinked = slots, unlinked
  return true
end

function M:OnLootOpened(event)
  H.Activity()
  if not action or (action.closed and not action.guid) then return end
  if action.ready and (event == "LOOT_OPENED" or event == "LOOT_READY") then
    if event == "LOOT_OPENED" then action.ready = nil end
    -- A second snapshot may fill in missing links. Never reset consumed slots.
    if action.slots and not action.serial and not action.early and
        (not next(action.slots) or action.unlinked > 0) then
      if Slots(action) == false then rejected, action = "source changed", nil end
    end
    return
  end
  if action.open or action.closed then
    if not action.guid then rejected = "unverified first window"
    elseif GetTime() > action.expires then rejected = "loot expired"
    else
      local matched, reason = Slots(action, true)
      if matched then action.closed = nil
      else rejected = reason or "invalid or mixed loot source" end
    end
  elseif GetTime() > action.expires then rejected = "cast expired"
  elseif Slots(action) == false then rejected = "invalid or mixed loot source" end
  if rejected then
    FinishEarly(action, false)
    action = nil
    return
  end
  action.ready, action.open, action.expires = event == "LOOT_READY", true, GetTime() + 30
end

local function ExpireEarly(a)
  if action ~= a then return end
  a.timer = nil
  FinishEarly(a, false)
  action = nil
end

function M:OnLootClosed()
  -- Forever can close the same window twice before auto-loot chat arrives.
  -- Only the first close starts the grace period for the object's loot chat.
  if not action or action.closed then return end
  if action.open and (action.early or (action.guid and (next(action.slots) or action.unlinked > 0 or action.pair))) then
    action.open, action.closed, action.ready, action.expires = nil, true, nil, GetTime() + 1
    -- Without a source, only the already matched stacks can await cast success.
    if not action.guid then action.timer = self:ScheduleTimer(ExpireEarly, 1, action) end
  else
    rejected = not action.guid and "closed without an object source" or "all slots consumed"
    FinishEarly(action, false)
    action = nil
  end
end

function H.LootAction(entry, link)
  local a = action
  if not a then return Miss(entry, rejected or "no matching cast") end
  if GetTime() > a.expires then return Miss(entry, "loot expired") end
  if not (a.open or (a.closed and a.guid)) then return Miss(entry, "no loot window") end
  if a.slots then
    local remaining = a.slots[entry.id]
    local paired = a.pair and a.pair[entry.id]
    local sizes = a.stackSizes and a.stackSizes[entry.id]
    if remaining and remaining > 0 then
      if entry.count > remaining and not a.guid then Miss(entry, "unverified stack size"); return end
      -- Explicit slots can confirm even two stacks of the same size.
      local left = remaining - entry.count
      a.slots[entry.id] = left > 0 and left or (a.guid and 0 or nil)
    elseif remaining == nil and a.unlinked > 0 and Resources.Kind(entry.id, a.profession) then
      a.unlinked = a.unlinked - 1
      a.slots[entry.id] = 0
    elseif a.guid and (remaining ~= nil or paired) and not (sizes and sizes[entry.count]) then
      -- A verified item can arrive in several chat stacks beyond the slot count.
      -- Without more slot quantity, identical stacks could be repeats.
      a.slots[entry.id] = 0
    else
      Miss(entry, remaining and "slot already consumed" or "item missing from loot window")
      return
    end
    if a.guid then
      if not sizes then
        sizes = {}
        a.stackSizes = a.stackSizes or {}
        a.stackSizes[entry.id] = sizes
      end
      sizes[entry.count] = true
    end
  end
  if not a.success then
    a.early = a.early or {}
    a.early[#a.early + 1] = {entry = entry, link = link}
    return false
  end
  return a
end

function H.GatherMoved()
  previous = nil
  H.Activity()
end

local function SameVein(a, now, x, y, map)
  if not previous or a.profession ~= "mining" or previous.profession ~= "mining" or now - previous.at > 20 then return false end
  if a.guid and previous.guid then return a.guid == previous.guid end
  if previous.map ~= map or not x or not previous.x then return false end
  local width, height = H.MapYards(map)
  if not width then return x == previous.x and y == previous.y end
  return ((x - previous.x) * width)^2 + ((y - previous.y) * height)^2 <= 1
end

-- Capture the visit at loot time, not when the item cache responds.
local function Capture(a)
  if a.order then return end
  serial = serial + 1
  a.order, a.at = serial, GetTime()
  local passive = (not M.log or M.paused) and H.Insights.Enabled("positions")
  if a.profession == "mining" or passive then a.x, a.y, a.map = H.PlayerPosition() end
  if SameVein(a, a.at, a.x, a.y, a.map) then
    if passive then a.site = previous.site end
    a.visit = previous.visit
    -- Several strikes may all be waiting for item data. Share a visit only
    -- after one of their materials is confirmed.
    if not a.visit then
      previous.vein = previous.vein or {}
      a.vein = previous.vein
    end
  end
  if passive and a.x and not a.site then a.site = {map = a.map, x = a.x, y = a.y} end
  previous = a
end

local function Tag(entry, a, log)
  if not a.serial then
    Capture(a)
    a.serial, entry.firstAction = a.order, true
    if a.vein then a.visit = a.vein.visit end
    if not a.visit then
      a.visit, entry.node = a.serial, true
      if a.vein then a.vein.visit = a.visit end
    end
  end
  entry.gathered, entry.profession, entry.action, entry.visit = true, a.profession, a.serial, a.visit
  if not log and a.site then H.Routes.SaveGather(entry, a.site) end
end

function H.TagGather(entry, a, link)
  local id, profession = entry.id, a.profession
  local log = not M.paused and M.log or nil
  if not log then entry.at = time() end
  local known = Resources.Kind(id, profession)
  if not known then
    if not a.guid or not (a.nodeProfession or a.primary) or Resources.Processed(id) then return end
    local learned = Resources.Learn(id, profession)
    if learned == false then return end
    if learned == nil then
      Capture(a)
      local runs = log and log.runs
      local run = runs and runs[#runs]
      local rows = pending[id] or {}
      pending[id] = rows
      local row = {entry = entry, action = a, link = link, log = log, run = run and not run.done and run}
      rows[#rows + 1] = row
      if row.log then H.Insights.CapturePending(row) end
      if #rows == 1 then C_Item.RequestLoadItemDataByID(id) end
      return true
    end
  end
  Tag(entry, a, log)
end

function H.RetryResource(id, success)
  local rows = pending[id]
  if not rows then return end
  pending[id] = nil
  if not success then return end
  local changed
  for _, row in ipairs(rows) do
    local entry, a = row.entry, row.action
    local eligible = not row.log or row.log == M.log
    local learned = eligible and Resources.Learn(id, a.profession)
    if learned == nil then
      local waiting = pending[id] or {}
      pending[id] = waiting
      waiting[#waiting + 1] = row
    elseif learned then
      Tag(entry, a, row.log)
      if row.log then
        -- All loot already owns this pickup. Keep its timestamp, zone and route point.
        entry.icon = select(5, C_Item.GetItemInfoInstant(id))
        H.PromoteGather(row)
        changed = true
      elseif not M.log and not row.silent then
        H.ReceiveLoot(entry, row.link)
      end
    end
  end
  if changed then H.Filter() end
  return true
end
