-- Compare time-weighted yields and encounters across comparable farming sessions.
local _, addonTable = ...
local H = addonTable.Harvest
local M, I = H.module, H.Insights
local Work = addonTable.Work
local days = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}
local empty = {}
local minimum = 20 * 60

local function Row(rows, left, right, detail)
  rows[#rows + 1] = {left = left, right = right, detail = detail}
end

local function Stats(key)
  return {key = key, seconds = 0, watched = 0, encounters = 0, friendly = 0, hostile = 0,
    repeats = 0, gatherers = 0, visible = 0, peak = 0, yield = 0, saved = 0.0, value = 0.0,
    nodes = 0, actions = 0, materials = 0}
end

local function Observe(g, b)
  g.seconds = g.seconds + b.seconds
  if not b.watched then return end
  g.watched = g.watched + b.watched
  g.encounters = g.encounters + (b.encounters or 0)
  g.friendly = g.friendly + (b.friendly or 0)
  g.hostile = g.hostile + (b.hostile or 0)
  g.repeats = g.repeats + (b.repeatPlayers or 0)
  g.gatherers = g.gatherers + (b.gatherers or 0)
  g.visible = g.visible + (b.visibleSeconds or 0)
  g.peak = math.max(g.peak, b.peak or 0)
end

-- Read each quote once per report, including missing quotes. Never mix today's
-- prices and pickup prices into a single estimate.
local function Quote(g, prices, id, count)
  if prices[id] == nil then prices[id] = H.Price(id) or false end
  if prices[id] then g.value = g.value + prices[id] * count
  else g.unpriced = true end
end

local function Gather(g, b, prices, herb, check)
  g.nodes = g.nodes + b.nodes
  g.actions = g.actions + (b.actions or b.nodes)
  local herbs = b.herbs or empty
  local count = herb and (herbs[herb] or 0) or b.nodes
  g.yield = g.yield + count
  if herb then
    if count > 0 then
      g.materials = g.materials + count
      Quote(g, prices, herb, count)
      local saved = b.herbValues and b.herbValues[herb]
      if saved then g.saved = g.saved + saved else g.missing = true end
    end
  else
    for id, quantity in pairs(herbs) do
      if check then check() end
      g.materials = g.materials + quantity
      if g.quantities then g.quantities[id] = (g.quantities[id] or 0) + quantity
      else Quote(g, prices, id, quantity) end
    end
    g.saved = g.saved + b.value
    g.missing = g.missing or b.missing
  end
  return count
end

local function Rate(amount, seconds)
  return seconds >= 1 and ("%.1f"):format(amount * 3600.0 / seconds) or "—"
end

local function Yield(g, seconds, herb)
  return Rate(g.yield, seconds) .. (not herb and " nodes/hr" or g.minerals and " materials/hr" or " herbs/hr")
end

local function Gold(g, seconds)
  return g.unpriced and "Missing quotes" or H.Rate(g.value, seconds) .. "/hr"
end

local function Saved(g, seconds)
  return g.missing and "Pickup price unknown" or "Saved " .. H.Rate(g.saved, seconds) .. "/hr"
end

local function Encounters(g)
  if g.watched < 1 then return "Sightings unknown" end
  return Rate(g.encounters, g.watched) .. " sightings/hr"
end

local function Traffic(g)
  if g.watched < minimum then return "Unknown" end
  local rate = g.encounters * 3600.0 / g.watched
  return rate < 10 and "Low" or rate < 25 and "Moderate" or "High"
end

local function Summary(rows, name, g, t, herb, shared)
  local sightings = shared and "" or "  ·  " .. Encounters(t)
  local sample = t.seconds < minimum and "Short sample: " or ""
  Row(rows, name, Gold(g, t.seconds), sample .. H.Clock(t.seconds) .. "  ·  " .. Yield(g, t.seconds, herb)
    .. sightings .. "  ·  " .. Saved(g, t.seconds))
  local n = t.nodes
  if n > 0 then
    local current = g.unpriced and "—" or H.Money(g.value / n)
    local saved = g.missing and "—" or H.Money(g.saved / n)
    Row(rows, ("%d nodes  ·  %d actions  ·  %d materials"):format(n, t.actions, g.materials),
      ("%.3f materials/node"):format(g.materials / n), "Per node: today " .. current .. "  ·  At pickup " .. saved)
  end
end

local function PlayerRows(rows, name, g, yield)
  if g.watched < 1 then
    Row(rows, name, "Not observed", H.Clock(g.seconds) .. " farmed. No player observation time recorded.  " .. (yield or ""))
    return
  end
  Row(rows, name, Encounters(g), ("Watched %s of %s  ·  %d sightings  ·  %s gatherers/hr  ·  %s"):format(
    H.Clock(g.watched), H.Clock(g.seconds), g.encounters, Rate(g.gatherers, g.watched), Traffic(g) .. " traffic"))
  Row(rows, ("Average visible: %.2f  ·  Peak: %d"):format(g.visible / g.watched, g.peak), yield or "",
    ("%d friendly  ·  %d hostile  ·  %d repeats  ·  %d gathering  ·  %s player-time"):format(
      g.friendly, g.hostile, g.repeats, g.gatherers, H.Clock(g.visible)))
end

local function GroupKey(b, group)
  if group == "Hour" then return b.hour end
  if group == "Weekday" then return b.day end
  if group == "Route" then return b.route or "No route" end
  if group == "Subzone" and b.sub ~= b.zone and b.sub ~= "" then return b.zone .. ": " .. b.sub end
  return b.zone
end

local function GroupName(key, group)
  if group == "Hour" then return ("%02d:00–%02d:00"):format(key, (key + 1) % 24) end
  if group == "Weekday" then return days[key] end
  if group == "Herb" then return C_Item.GetItemInfo(key) or "Item " .. key end
  if group == "Profession" then return H.modeNames[key] end
  return key
end

local function Schedule(filter, players, check)
  local group = filter.group
  local rows, keys, groups, prices = {}, {}, {}, {}
  local function Get(key)
    if not groups[key] then
      groups[key] = Stats(key)
      keys[#keys + 1] = key
    end
    return groups[key]
  end
  local mode = filter.mode or M.mode
  local byYield, byProfession = group == "Herb", group == "Profession"
  local shared = (byYield or byProfession) and Stats()
  local function Collect(g, b, profession)
    local metrics = I.Metrics(b, profession)
    g.minerals = profession ~= "herbs"
    if players and not shared then
      g.yield = g.yield + (filter.herb and ((metrics.herbs or empty)[filter.herb] or 0) or metrics.nodes)
    else
      Gather(g, metrics, prices, filter.herb, check)
    end
  end
  I.Each(function(b)
    if not I.Match(b, filter) or mode == "mining" and not b.byProfession then return end
    if shared then Observe(shared, b) end
    if byYield then
      -- Rare yields use all observed nodes, not just the lucky finds.
      local metrics = I.Metrics(b, mode)
      shared.nodes = shared.nodes + metrics.nodes
      shared.actions = shared.actions + (metrics.actions or metrics.nodes)
      if filter.herb then Gather(Get(filter.herb), metrics, prices, filter.herb)
      else
        for id in pairs(metrics.herbs or empty) do
          if check then check() end
          Gather(Get(id), metrics, prices, id)
        end
      end
    elseif byProfession then
      if mode ~= "mining" then
        local g = Get("herbs")
        g.seconds = g.seconds + b.seconds
        Collect(g, b, "herbs")
      end
      if mode ~= "herbs" and b.byProfession then
        local g = Get("mining")
        g.seconds = g.seconds + b.seconds
        Collect(g, b, "mining")
      end
    else
      local g = Get(GroupKey(b, group))
      Observe(g, b)
      Collect(g, b, mode)
    end
  end, check)
  if shared and shared.seconds > 0 then
    if players then PlayerRows(rows, "Shared observation time", shared)
    else Row(rows, "Shared observation time", Encounters(shared), "Sightings are not specific to a profession or yield.") end
  end
  Work:Sort(keys, nil, check)
  for _, key in ipairs(keys) do
    if check then check() end
    local g, name = groups[key], GroupName(key, group)
    if byYield then g.minerals = mode ~= "herbs" end
    if players and not shared then PlayerRows(rows, name, g, Yield(g, g.seconds, filter.herb))
    else Summary(rows, name, g, byYield and shared or g, byYield or filter.herb, shared) end
  end
  return rows
end

local function DayType(day)
  return (day == 1 or day == 7) and "Weekend" or "Weekday"
end

local function Context(day, hour, filter)
  local d = filter.day
  local label = days[d] or (d == "weekend" and "Weekend") or (d == "weekday" and "Weekday") or DayType(day)
  return label .. (filter.hour and ("  ·  %02d:00 server hour"):format(filter.hour)
    or ("  ·  %02d:00–%02d:00 server time"):format((hour + 23) % 24, (hour + 2) % 24))
end

local function Comparable(b, filter, mode, day, hour)
  if not filter.day and DayType(b.day) ~= DayType(day) then return false end
  local delta = math.abs(hour - b.hour)
  if not filter.hour and delta > 1 and delta ~= 23 then return false end
  if mode == "mining" and not b.byProfession then return false end
  return I.Match(b, filter)
end

local function Active(log, zone, filter, day, hour, prices, check)
  local g = Stats(zone)
  local mode = filter.mode or M.mode
  g.minerals = mode ~= "herbs"
  for _, b in ipairs(log.observations or empty) do
    if check then check() end
    if b.zone == zone and Comparable(b, filter, mode, day, hour) then
      Observe(g, b)
      Gather(g, I.Metrics(b, mode), prices, filter.herb, check)
    end
  end
  return g
end

local function History(filter, now, day, hour, prices, check, forAlert)
  local zones = {}
  local recent = now - 30 * 86400
  local mode = filter.mode or M.mode
  I.Each(function(b, log)
    if not Comparable(b, filter, mode, day, hour) then return end
    local metrics = I.Metrics(b, mode)
    local g = zones[b.zone]
    if not g then
      g = Stats(b.zone)
      if forAlert then g.quantities = {} end
      g.minerals = mode ~= "herbs"
      g.logs, g.dates, g.sessions, g.days, g.recent = {}, {}, 0, 0, 0
      zones[b.zone] = g
    end
    Observe(g, b)
    if b.at >= recent then g.recent = g.recent + b.seconds end
    -- Dry time counts toward rates, but cannot turn one lucky find into a trend.
    if Gather(g, metrics, prices, filter.herb, check) > 0 then
      if not g.logs[log] then g.logs[log], g.sessions = true, g.sessions + 1 end
      if not g.dates[b.date] then g.dates[b.date], g.days = true, g.days + 1 end
    end
  end, check, M.log)
  for _, g in pairs(zones) do
    if check then check() end
    g.logs, g.dates = nil, nil
    if g.seconds >= 3600 and g.sessions >= 2 and g.days >= 2 and g.recent >= minimum then
      g.confidence = g.seconds >= 10800 and g.sessions >= 4 and g.days >= 3 and g.recent >= 3600 and "High" or "Medium"
      if not g.unpriced and g.value > 0 then g.rate = g.value / g.seconds end
    end
  end
  return zones
end

local function Better(a, b)
  if a.rate ~= b.rate then return (a.rate or 0) > (b.rate or 0) end
  return a.key < b.key
end

local function Evidence(g)
  return ("%s farmed  ·  Harvests in %d sessions on %d days  ·  %dm in last 30 days"):format(
    H.Clock(g.seconds), g.sessions, g.days, math.floor(g.recent / 60))
end

local function Best(zones, filter, context, check)
  local rows, list = {}, {}
  for _, g in pairs(zones) do
    if check then check() end
    list[#list + 1] = g
  end
  if #list == 0 then
    Row(rows, context, "No history", "No other sessions match. Try a different day, hour or zone.")
    return rows
  end
  Work:Sort(list, Better, check)
  Row(rows, context, "Current market value", "Rank requires 1h, harvests in 2 sessions on 2 days, 20m in the last 30 days and full prices.")
  for rank, g in ipairs(list) do
    if check then check() end
    local label = g.rate and ("#" .. rank .. "  " .. g.key) or ("Not ranked: " .. g.key)
    Row(rows, label, Gold(g, g.seconds), Yield(g, g.seconds, filter.herb) .. "  ·  " .. Saved(g, g.seconds)
      .. "  ·  " .. Encounters(g) .. "  ·  " .. Traffic(g) .. " traffic")
    Row(rows, (g.confidence or "Low") .. " confidence", g.rate and "" or g.unpriced and "Missing quotes" or "Need more data", Evidence(g))
  end
  return rows
end

local function Assess(active, past, zones, check)
  if active.seconds < minimum then return "Observe at least 20 minutes here to compare rates." end
  if not past or not past.confidence then return "Not enough comparable history for this zone." end
  local expected = past.yield * active.seconds / past.seconds
  if expected < 3 then return "Too few expected finds to judge this session yet." end
  local watched = active.watched >= minimum and past.watched >= minimum
  local usual = watched and past.encounters * 3600.0 / past.watched
  local high = watched and active.encounters * 3600.0 / active.watched >= math.max(usual * 1.5, usual + 10)
  if active.yield < expected * 0.75 then
    local message = high and "Slow gathering. Sightings are higher than usual."
      or watched and "Slow gathering without a surge in sightings. Check route timing."
      or "Slow gathering. Not enough player observations to compare."
    local best
    if not active.unpriced then
      for _, g in pairs(zones) do
        if check then check() end
        if g ~= past and g.rate and g.rate > active.value / active.seconds * 1.2 and (not best or Better(g, best)) then best = g end
      end
    end
    return message, true, best
  end
  if not active.unpriced and not past.missing and active.value / active.seconds < past.saved / past.seconds * 0.75 then
    if not past.unpriced and past.value < past.saved * 0.75 then
      return "Gathering is on pace, but today's prices are lower for previous finds."
    end
    return "Gathering is on pace. Lower value may reflect prices or the mix of materials."
  end
  return high and "More sightings than usual, but gathering is on pace." or "Gathering is on pace."
end

local function Live(rows, active, zones, filter, context, check)
  local past = zones[active.key]
  local message, _, best = Assess(active, past, zones, check)
  Row(rows, active.key, "Live comparison", context)
  Summary(rows, "Active session", active, active, filter.herb)
  local nearby = I.Nearby()
  Row(rows, nearby and ("Visible now: " .. nearby) or "Nearby players unknown", Traffic(active) .. " traffic",
    "Watching players: " .. H.Clock(active.watched) .. " this session, " .. (past and H.Clock(past.watched) or "no data") .. " in other sessions.")
  if past then
    Summary(rows, "Other sessions at today's prices", past, past, filter.herb)
    Row(rows, (past.confidence or "Low") .. " confidence", "", Evidence(past))
  end
  Row(rows, "Outlook", "", message)
  if best then Summary(rows, "Consider " .. best.key, best, best, filter.herb) end
end

function I.IntelRows(tab, filter, check)
  if tab == "Schedule" or tab == "Competition" then return Schedule(filter, tab == "Competition", check) end
  local rows, live = {}, tab == "Live" and I.Bucket()
  local now, day, hour = I.Server()
  if not day or (tab == "Live" and not live) then
    Row(rows, "Waiting for observations", "", "Server time is needed. Live comparisons also need an active, unpaused session.")
    return rows
  end
  local prices = {}
  local active = live and Active(M.log, live.zone, filter, day, hour, prices, check)
  local zones = History(filter, now, day, hour, prices, check)
  local context = Context(day, hour, filter)
  if not active then return Best(zones, filter, context, check) end
  Live(rows, active, zones, filter, context, check)
  return rows
end

local alerted = setmetatable({}, {__mode = "k"})
local baseline

function I.CancelAlert()
  Work:Cancel(I, "alert")
  baseline = nil
end

local function AlertsEnabled()
  return M.log and not alerted[M.log] and not H.settings().calm and I.Enabled("alerts")
end

function I.CheckAlert()
  if not AlertsEnabled() or Work:Busy(I, "alert") then return end
  local live = I.Bucket()
  local now, day, hour = I.Server()
  if not live or not day then return end
  local log, mode, zone = M.log, M.mode, live.zone
  local sessions, count = M.sessions, #M.sessions
  local optimized = H.Storage.db and H.Storage.db.lastOptimized
  local function Compare(check)
    local prices, filter = {}, {mode = mode}
    local active = Active(log, zone, filter, day, hour, prices, check)
    if active.seconds < minimum then return end
    -- Reuse finished sessions during this server hour, but reprice their totals on every check.
    if not baseline or baseline.log ~= log or baseline.mode ~= mode or baseline.day ~= day
      or baseline.hour ~= hour or baseline.sessions ~= sessions or baseline.count ~= count or baseline.optimized ~= optimized then
      baseline = {log = log, mode = mode, day = day, hour = hour, sessions = sessions, count = count,
        optimized = optimized, zones = History(filter, now, day, hour, prices, check, true)}
    end
    local zones = baseline.zones
    for _, g in pairs(zones) do
      if check then check() end
      if g.confidence then
        g.value, g.unpriced, g.rate = 0.0, nil, nil
        for id, quantity in pairs(g.quantities) do
          if check then check() end
          Quote(g, prices, id, quantity)
        end
        if not g.unpriced and g.value > 0 then g.rate = g.value / g.seconds end
      end
    end
    local message, slow, best = Assess(active, zones[zone], zones, check)
    if not slow then return end
    if best then message = message .. " Consider " .. best.key .. " (" .. Gold(best, best.seconds) .. " historically at today's prices)." end
    return message
  end
  local function Notify(message)
    local current = I.Bucket()
    if not message or not current or current.zone ~= zone or log ~= M.log or mode ~= M.mode or not AlertsEnabled() then return end
    local _, currentDay, currentHour = I.Server()
    if day ~= currentDay or hour ~= currentHour or sessions ~= M.sessions or count ~= #sessions then return end
    alerted[log], baseline = true, nil
    print("Harvest: " .. zone .. " — " .. message)
  end
  if I.SmallHistory() then Notify(Compare())
  else Work:Run(I, "alert", Compare, Notify) end
end
