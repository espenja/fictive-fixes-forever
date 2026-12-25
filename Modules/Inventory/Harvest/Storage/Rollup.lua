-- Combine older observations without mixing different exposure or tracking conditions.
local _, addonTable = ...
local H = addonTable.Harvest
local S, I = H.Storage, H.Insights
local floor, max, min = math.floor, math.max, math.min

-- The scheduler only needs the oldest remaining detail in each tier. A shared
-- bucket must keep its detail until both retention periods have passed.
local function Due(at, tier, before, pending)
  if not at then return false end
  if at < before[tier] then return true end
  if not pending[tier] or at < pending[tier] then pending[tier] = at end
  return false
end

local function ObservationKey(b, before, pending)
  if not b.date or not b.hour then return end
  local active = b.active or b.attempts or b.deaths
  local tier = b.watched and (active and "shared" or "encounters") or "activity"
  if not Due(b.at, tier, before, pending) then return end
  local cell = -1
  if b.x and b.y then cell = min(23, floor(b.x * 24)) + min(15, floor(b.y * 16)) * 24 end
  -- Unsplit legacy buckets describe Herbalism. Keep them separate from mixed data.
  return ("%d:%d:%d:%d:%d:%d:%d:%d:%q%q%q"):format(b.date, b.day or 0, b.hour, b.map or -1,
    cell, b.watched and (b.watched > 0 and 2 or 1) or 0, b.active and 1 or 0, b.byProfession and 1 or 0,
    b.zone or "", b.sub or "", b.route or "")
end

-- A suspended worker must not expose partially merged totals or change cached rows.
local function Copy(row, check)
  local result, n = {}, 0
  for key, value in pairs(row) do
    result[key] = type(value) == "table" and Copy(value, check) or value
    n = n + 1
    if n % 64 == 0 then check() end
  end
  return result
end

-- The impact map compares buckets to a mean that changes with the selected
-- sessions. Only buckets with encounters can ever fall above that mean.
local function Append(samples, values, check)
  for i, v in ipairs(values) do
    samples[#samples + 1] = v
    if check and i % 128 == 0 then check() end
  end
end

local function AppendImpact(samples, mining, b, check)
  if b.impact then
    Append(samples, b.impact, check)
    if mining then Append(mining, b.miningImpact, check) end
  elseif b.encounters and b.encounters > 0 then
    local n = #samples
    samples[n + 1], samples[n + 2], samples[n + 3] = b.watched, b.encounters, b.nodes
    if mining then
      local stats = b.byProfession.mining
      mining[#mining + 1] = stats and stats.nodes or 0
    end
  end
end

local function MergeImpact(a, b, check)
  if not a.map or not a.x or not a.y or not a.watched or a.watched <= 0 then return end
  if not a.impact and not b.impact and (a.encounters or 0) * b.watched == (b.encounters or 0) * a.watched then return end
  if not a.impact then
    local samples, mining = {}, a.byProfession and {}
    AppendImpact(samples, mining, a)
    a.impact, a.miningImpact = samples, mining
  end
  AppendImpact(a.impact, a.miningImpact, b, check)
end

local totals = {
  seconds = true, nodes = true, actions = true, visits = true, misses = true,
  active = true, moving = true, mounted = true, yards = true, dry = true, combat = true,
  attempts = true, failed = true, deaths = true, watched = true, visibleSeconds = true,
  encounters = true, friendly = true, hostile = true, repeatPlayers = true,
  gatherers = true, quietNodes = true,
}

local function MergeTotals(a, b)
  for key, value in pairs(b) do
    if totals[key] then a[key] = (a[key] or 0) + value end
  end
  if b.value then a.value = 0.0 + (a.value or 0) + b.value end
  if b.peak then a.peak = max(a.peak or 0, b.peak) end
  if b.missing then a.missing = true end
  if b.herbs then
    a.herbs, a.herbValues = a.herbs or {}, a.herbValues or {}
    for id, count in pairs(b.herbs) do
      local previous, saved = a.herbs[id], b.herbValues and b.herbValues[id]
      a.herbs[id] = (previous or 0) + count
      if not saved or previous and not a.herbValues[id] then
        a.herbValues[id], a.missing = false, true
      else a.herbValues[id] = 0.0 + (a.herbValues[id] or 0) + saved end
    end
  end
end

local function MergeObservation(a, b, check)
  MergeImpact(a, b, check)
  MergeTotals(a, b)
  if b.byProfession then
    for origin, stats in pairs(b.byProfession) do
      local previous = a.byProfession[origin]
      if previous then MergeTotals(previous, stats)
      else a.byProfession[origin] = check and Copy(stats, check) or stats end
    end
  end
  return a
end

local function SiteKey(pass, before, pending)
  if pass.visits or Due(pass.at, "sites", before, pending) then return I.SiteKey(pass) end
end

local function SameYields(a, b)
  if a == b then return true end
  if not a or not b then return false end
  for id in pairs(a) do if not b[id] then return false end end
  for id in pairs(b) do if not a[id] then return false end end
  return true
end

local function MergeSite(a, b)
  -- A different yield or route between visits can change filtered return times.
  if a.id ~= b.id or a.day ~= b.day or a.hour ~= b.hour or a.route ~= b.route
    or a.zone ~= b.zone or a.sub ~= b.sub or not SameYields(a.ids, b.ids) then return end
  if not a.visits then
    local s = {at = a.at, map = a.map, x = a.x, y = a.y, id = a.id, profession = a.profession, ids = a.ids,
      day = a.day, hour = a.hour, zone = a.zone, sub = a.sub, route = a.route}
    I.AddPass(s, a)
    a = s
  end
  I.AddPass(a, b)
  return a
end

local function PriceKey(q, before, pending)
  if not q.date or not q.prices then return end
  local changed = not q.samples
  if changed and not Due(q.at, "prices", before, pending) then return end
  return ("%d:%q%q%q"):format(q.date, q.zone or "", q.sub or "", q.route or ""), changed
end

local function MergePrice(a, b)
  for id, price in pairs(b.prices) do
    local n, count = a.samples[id] or 0, b.samples[id]
    local old = a.prices[id] or 0
    if a.origins or b.origins then
      local previous = a.origins and a.origins[id] or "herbs"
      local origin = b.origins and b.origins[id] or "herbs"
      a.origins = a.origins or {}
      a.origins[id] = n > 0 and previous ~= origin and "both" or origin
    end
    a.samples[id] = n + count
    a.prices[id] = old + (price - old) * (count / (n + count))
  end
  return a
end

local function Fold(log, field, keyFor, merge, before, pending, check)
  local rows = log[field]
  if not rows or #rows == 0 then return false end
  local out = check and {} or rows
  local owned = check and {}
  local groups, kept, changed = {}, 0, false
  for i, row in ipairs(rows) do
    if check and i % 16 == 0 then check() end
    local key, updated = keyFor(row, before, pending)
    if updated then
      if check then row = Copy(row, check) end
      row.hour, row.samples = nil, {}
      for id in pairs(row.prices) do row.samples[id] = 1 end
      changed = true
    end
    local index = key and groups[key]
    local target = index and out[index]
    if target and check and not owned[index] then target = Copy(target, check) end
    local merged = target and merge(target, row, check)
    if merged then
      out[index], changed = merged, true
      if check then owned[index] = true end
    else
      kept = kept + 1
      out[kept] = row
      if check and updated then owned[kept] = true end
      if key then groups[key] = kept end
    end
  end
  if check then
    if changed then log[field] = out end
  else
    for i = #rows, kept + 1, -1 do rows[i] = nil end
  end
  return changed
end

function S.Rollup(log, now, days, pressure, check)
  local function Cutoff(n)
    if pressure then return math.huge end
    return n > 0 and now - n * 86400 or -math.huge
  end
  local before = {activity = Cutoff(days.activity), encounters = Cutoff(days.encounters),
    sites = Cutoff(days.sites), prices = Cutoff(days.prices)}
  before.shared = min(before.activity, before.encounters)
  local pending = {}
  local changed = Fold(log, "observations", ObservationKey, MergeObservation, before, pending, check)
  changed = Fold(log, "sites", SiteKey, MergeSite, before, pending, check) or changed
  changed = Fold(log, "quotes", PriceKey, MergePrice, before, pending, check) or changed
  return changed, pending
end
