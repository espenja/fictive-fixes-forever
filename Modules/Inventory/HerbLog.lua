local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module

local function Zone()
  local name = GetRealZoneText()
  return name and name ~= "" and name or GetZoneText()
end

function M:Seconds()
  return self.started and (self.pausedAt or GetTime()) - self.started or 0
end

local function SaveTime()
  local session = M.session
  if not session then return end
  local seconds = M:Seconds()
  local zone = session.zones[M.zone]
  zone.seconds = zone.seconds + seconds - session.seconds
  session.seconds = seconds
end

function M:OnZone()
  if not self.session or self.paused then return end
  SaveTime()
  self.zone = Zone()
  local zones = self.session.zones
  zones[self.zone] = zones[self.zone] or {seconds = 0, count = 0, value = 0, nodes = 0}
end

function M:Pause()
  if not self.started then return end
  if self.paused then
    self.started = self.started + GetTime() - self.pausedAt
    self.pausedAt, self.paused = nil, false
    self:OnZone()
  else
    self.pausedAt, self.paused = GetTime(), true
    SaveTime()
    self.gathering, self.untilTime = false, 0
  end
  self:Refresh()
end

function H.CloseSession()
  SaveTime()
  M.session, M.pausedAt, M.zone = nil, nil, nil
  M.paused, M.newNode = false, false
  M.gathering, M.untilTime = false, 0
  M.rollingCounts, M.firstRecent = {}, 1
end

function H.LoadLog()
  local char = addonTable.Addon.db.char
  char.herbSessions = char.herbSessions or {}
  M.sessions = char.herbSessions
end

local function Add(target, count, price, node)
  target.count = target.count + count
  if node then target.nodes = target.nodes + 1 end
  if price then target.value = target.value + count * price else target.missing = true end
end

function H.Record(entry, price)
  if not M.session then
    M.started = GetTime()
    M.session = {start = time(), count = 0, nodes = 0, value = 0, seconds = 0, pickups = {}, zones = {}}
    M.sessions[#M.sessions + 1] = M.session
    M.zone = Zone()
    M.session.zones[M.zone] = {seconds = 0, count = 0, value = 0, nodes = 0}
  else
    M:OnZone()
  end
  local s = M.session
  Add(s, entry.count, price, M.newNode)
  Add(s.zones[M.zone], entry.count, price, M.newNode)
  M.newNode = false
  entry.at, entry.zone, entry.elapsed = time(), M.zone, s.seconds
  entry.price = price or nil
  s.pickups[#s.pickups + 1] = entry
  local best = s.pickups[s.best]
  if price and (not best or price * entry.count > best.price * best.count) then s.best = #s.pickups end
  M.rollingCounts[entry.id] = (M.rollingCounts[entry.id] or 0) + entry.count
end

function H.Clock(seconds)
  return ("%02d:%02d:%02d"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, math.floor(seconds) % 60)
end

function H.Rate(value, seconds, missing)
  return seconds >= 1 and H.Money(value * 3600 / seconds, missing) or "—"
end

function H.UpdateStats(seconds)
  local panel, session = M.panel, M.session
  local rate = "—"
  if session then
    local recent = M.rollingCounts
    local pickup = session.pickups[M.firstRecent]
    while pickup and pickup.elapsed <= seconds - 900 do
      local count = recent[pickup.id] - pickup.count
      recent[pickup.id] = count > 0 and count or nil
      M.firstRecent = M.firstRecent + 1
      pickup = session.pickups[M.firstRecent]
    end
    local value, missing = 0, false
    for id, count in pairs(recent) do
      local price = M.prices[id]
      if price then value = value + count * price else missing = true end
    end
    rate = H.Rate(value, math.min(seconds, 900), missing)
  end
  panel.recent:SetText("15m/hr: " .. rate)
  panel.nodes:SetText(seconds >= 1 and ("%.1f nodes/hr"):format(session.nodes * 3600 / seconds) or "— nodes/hr")
end

H.SaveLog = SaveTime
