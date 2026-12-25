-- Build journal snapshots for dungeon visits, comparisons and farming records.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local Money, Clock, Rate = H.Money, H.Clock, H.Rate

function H.FarmName(log)
  if log.name then return log.name end
  if log.runs and log.runs[1].from == 0 then return log.runs[1].name end
  if log.firstZone then return log.firstZone end
  local first = log.pickups[1]
  return first and first.zone or "No pickups"
end

local function Total(target, value, missing)
  target.value = target.value + value
  if missing then target.missing = true end
end

local function RunRows(log)
  local rows, groups, previous = {}, {}, {}
  if not log or not log.runs then return rows end
  for i, run in ipairs(log.runs) do
    local key = run.name .. ":" .. (run.difficulty or 0)
    local stats = H.RunStats(run, M.mode)
    local group = groups[key]
    if not group then
      group = {name = run.name, count = 0, seconds = 0, value = 0, slow = 0, fast = math.huge}
      groups[key] = group
      rows[#rows + 1] = group
    end
    local last = group.latest
    if last then previous[i] = last end
    if run.done then
      group.latest = stats
      group.count = group.count + 1
      group.seconds = group.seconds + run.seconds
      group.fast = math.min(group.fast, run.seconds)
      group.slow = math.max(group.slow, run.seconds)
      Total(group, stats.value, stats.missing)
    end
  end
  for _, group in ipairs(rows) do
    local n = group.count
    group.left = group.name .. "  ·  " .. n .. " finished"
    group.right = n > 0 and (Money(group.value / n, group.missing) .. "/run") or "In progress"
    group.detail = n > 0 and ("Avg " .. Clock(group.seconds / n) .. "  ·  Fast " .. Clock(group.fast)
      .. "  ·  Slow " .. Clock(group.slow) .. "  ·  " .. Rate(group.value, group.seconds, group.missing) .. "/hr")
      or "Averages include finished visits only."
  end
  for i = #log.runs, 1, -1 do
    local run = log.runs[i]
    local stats = H.RunStats(run, M.mode)
    local last = previous[i]
    rows[#rows + 1] = {left = "#" .. i .. "  " .. run.name .. (run.done and "" or "  ·  Active"),
      run = run, stats = stats, stamp = date("%m-%d %H:%M", run.at),
      previous = last and "  ·  Previous: " .. Money(last.value, last.missing) or ""}
  end
  return rows
end

function H.RunDetail(row)
  local stats, seconds = row.stats, row.run.seconds
  row.right = Money(stats.value, stats.missing)
  row.detail = row.stamp .. "  ·  " .. Clock(seconds) .. "  ·  " .. Rate(stats.value, seconds, stats.missing) .. "/hr" .. row.previous
end

local function Reprice(entry, prices, quote)
  if entry.id == 0 then return entry.price, false end
  local key = entry.variant or entry.id
  local price = prices[key]
  if price == nil then
    price = quote(entry.id, entry.variant)
    prices[key] = price or false
  end
  return price and price * entry.count or 0, not price
end

local function CompareRows(j)
  local rows = {}
  if not j.second then
    for i = #M.sessions, 1, -1 do
      if i ~= j.first then
        local log = M.sessions[i]
        local s = H.Storage.Summary(log)
        rows[#rows + 1] = {index = i, left = H.FarmName(log), right = Rate(s.value, s.seconds, s.missing) .. "/hr",
          detail = date("%Y-%m-%d %H:%M", log.start) .. "  ·  " .. Clock(s.seconds) .. "  ·  " .. Money(s.value, s.missing)}
      end
    end
    return rows
  end
  local prices = {}
  for i, label in ipairs({"Session", "Time", "Quantity", "Coins + quests", "At pickup", "At pickup /hr", "Today", "Today /hr",
      "Nodes / actions", "Nodes /hr", "At pickup /node", "Materials /node"}) do
    rows[i] = {left = label, detail = ""}
  end
  for _, index in ipairs({j.first, j.second}) do
    local log = M.sessions[index]
    local s = H.View(log)
    local current, cash = {value = 0}, 0
    local quote = M.allLoot and H.LootPrice or H.Price
    for _, entry in ipairs(s.pickups) do
      Total(current, Reprice(entry, prices, quote))
      if entry.id == 0 then cash = cash + entry.price end
    end
    local column = index == j.first and "middle" or "right"
    rows[1][column] = H.FarmName(log)
    rows[2][column] = Clock(s.seconds)
    rows[3][column] = s.count .. (M.allLoot and " items" or M.mode == "herbs" and " herbs" or " materials")
    rows[4][column] = Money(cash)
    rows[5][column] = Money(s.value, s.missing)
    rows[6][column] = Rate(s.value, s.seconds, s.missing)
    rows[7][column] = Money(current.value, current.missing)
    rows[8][column] = Rate(current.value, s.seconds, current.missing)
    local gathered = M.allLoot and H.View(log, "both") or s
    local n = gathered.nodes
    rows[9][column] = n .. " / " .. (gathered.actions or n)
    rows[10][column] = s.seconds >= 1 and ("%.1f"):format(n * 3600.0 / s.seconds) or "—"
    rows[11][column] = n > 0 and Money(gathered.value / n, gathered.missing) or "—"
    rows[12][column] = n > 0 and ("%.2f"):format(gathered.count / n) or "—"
  end
  return rows
end

local function FarmRows(byName)
  local rows, groups = {}, {}
  local function Include(name, data)
    local group = groups[name]
    if not group then
      group = {left = name, seconds = 0, value = 0, sessions = 0}
      groups[name] = group
      rows[#rows + 1] = group
    end
    group.seconds = group.seconds + data.seconds
    group.sessions = group.sessions + 1
    Total(group, data.value, data.missing)
  end
  for _, log in ipairs(M.sessions) do
    if byName then
      Include(H.FarmName(log), H.Storage.Summary(log))
    else
      for name, zone in pairs(H.View(log).zones) do Include(name, zone) end
    end
  end
  for _, row in ipairs(rows) do
    row.rate = row.seconds >= 1 and row.value / row.seconds or -1
    row.right = Rate(row.value, row.seconds, row.missing) .. "/hr"
    row.detail = row.sessions .. " sessions  ·  " .. Clock(row.seconds) .. "  ·  " .. Money(row.value, row.missing) .. " total"
  end
  table.sort(rows, function(a, b)
    if a.rate == b.rate then return a.left < b.left end
    return a.rate > b.rate
  end)
  return rows
end

local function Records()
  local now = time()
  local day = date("%Y-%m-%d", now)
  local today, week, lifetime = {value = 0}, {value = 0}, {value = 0}
  local best, fastest, largest, peak = nil, nil, nil, 0
  local topGatherer, nodesPerHour = nil, 0
  for _, log in ipairs(M.sessions) do
    local s = H.View(log)
    Total(lifetime, s.value, s.missing)
    if s.seconds >= 1 and not s.missing and (not fastest or s.value / s.seconds > fastest.value / fastest.seconds) then
      best, fastest = log, s
    end
    if s.seconds >= 1 and s.nodes * 3600 / s.seconds > nodesPerHour then
      topGatherer, nodesPerHour = log, s.nodes * 3600 / s.seconds
    end
    local entry = s.pickups[s.best]
    if entry and entry.count * entry.price > peak then largest, peak = entry, entry.count * entry.price end
    for i = #s.pickups, 1, -1 do
      local e = s.pickups[i]
      if e.at < now - 7 * 86400 then break end
      local value = e.price and e.count * e.price or 0
      Total(week, value, not e.price)
      if date("%Y-%m-%d", e.at) == day then Total(today, value, not e.price) end
    end
  end
  local rows = {
    {left = "Today", right = Money(today.value, today.missing), detail = "Since local midnight"},
    {left = "Last 7 days", right = Money(week.value, week.missing), detail = "Rolling seven days"},
    {left = "Lifetime", right = Money(lifetime.value, lifetime.missing), detail = #M.sessions .. " saved sessions"},
  }
  if best then rows[#rows + 1] = {left = "Best fully priced session", right = Rate(fastest.value, fastest.seconds) .. "/hr",
    detail = H.FarmName(best) .. "  ·  " .. Clock(fastest.seconds)} end
  if largest then rows[#rows + 1] = {left = "Best stack", right = Money(peak), detail = largest.name .. " x" .. largest.count} end
  if topGatherer then rows[#rows + 1] = {left = "Best gathering rate", right = ("%.1f nodes/hr"):format(nodesPerHour),
    detail = H.FarmName(topGatherer) .. "  ·  " .. Clock(topGatherer.seconds)} end
  return rows
end

-- Reports are snapshots. Don't scan historical pickups on every timer tick or bag update.
function H.Report(j)
  if j.tab == "Runs" then return RunRows(M.sessions[j.index]) end
  if j.tab == "Compare" then return CompareRows(j) end
  if j.farms == "Records" then return Records() end
  return FarmRows(j.farms == "Names")
end
