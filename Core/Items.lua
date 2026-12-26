-- Share client item requests and notify each owner once per frame.
local _, addonTable = ...
local Items = {}
addonTable.Items = Items

local CACHE_LIMIT = 256
local cache, slots, cursor = {}, {}, 1
local pending, notices = {}, {}
local frame, scheduled, delivering
local EVENT = "GET_ITEM_INFO_RECEIVED"

local function Flush()
  scheduled = false
  delivering, notices = notices, {}
  for owner, notice in pairs(delivering) do
    notice.callback(owner, notice.results)
  end
  delivering = nil
end

local function Received(_, _, id, success)
  local request = pending[id]
  if not request then return end
  pending[id] = nil
  if not next(pending) then frame:UnregisterEvent(EVENT) end
  for owner, callback in pairs(request.listeners) do
    local notice = notices[owner]
    if not notice then
      notice = {callback = callback, results = {}}
      notices[owner] = notice
    end
    notice.results[id] = success ~= false
  end
  if not scheduled then
    scheduled = true
    C_Timer.After(0, Flush)
  end
end

-- Omit owner and callback for a lookup that needs no later notification.
-- Use one callback per owner. It receives (owner, {[itemID] = success}).
function Items:Get(id, owner, callback)
  local entry = cache[id]
  if entry then return entry.name, entry.icon, entry.minLevel end
  local request = pending[id]
  if request then
    if owner then request.listeners[owner] = callback end
    return nil, request.icon
  end

  local get = C_Item and C_Item.GetItemInfo or GetItemInfo
  if not get then return end
  local name, _, _, _, minLevel, _, _, _, _, icon = get(id)
  if not icon and C_Item and C_Item.GetItemInfoInstant then
    icon = select(5, C_Item.GetItemInfoInstant(id))
  end
  if name then
    local old = slots[cursor]
    if old then cache[old] = nil end
    slots[cursor] = id
    cursor = cursor % CACHE_LIMIT + 1
    cache[id] = {name = name, icon = icon, minLevel = minLevel}
  elseif owner then
    if not frame then
      frame = CreateFrame("Frame")
      frame:SetScript("OnEvent", Received)
    end
    if not next(pending) then frame:RegisterEvent(EVENT) end
    pending[id] = {listeners = {[owner] = callback}, icon = icon}
    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
  end
  return name, icon, minLevel
end

function Items:Cancel(owner)
  notices[owner] = nil
  if delivering then delivering[owner] = nil end
  if not next(pending) then return end
  for id, request in pairs(pending) do
    request.listeners[owner] = nil
    if not next(request.listeners) then pending[id] = nil end
  end
  if not next(pending) then frame:UnregisterEvent(EVENT) end
end
