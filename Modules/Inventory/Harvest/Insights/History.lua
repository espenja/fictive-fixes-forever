-- Build activity and market history rows from retained observations.
local _, addonTable = ...
local H = addonTable.Harvest
local M, I, S = H.module, H.Insights, H.Storage

-- Only sum measurements. Numeric map IDs, dates and coordinates are labels.
local activityFields = {"active", "moving", "mounted", "yards", "dry", "deaths", "combat"}

-- Bound the decision itself. Even one archived stream may need several decode steps.
function I.SmallHistory()
  local remaining = 32 - #M.sessions
  if remaining < 0 then return false end
  for _, log in ipairs(M.sessions) do
    if log.archive then return false end
    remaining = remaining - S.Count(log, "observations") - S.Count(log, "pickups")
      - S.Count(log, "sites") - S.Count(log, "quotes")
    if remaining < 0 then return false end
  end
  return true
end

local function Activity(filter, check)
  local totals = {}
  I.Each(function(b)
    if not I.Match(b, filter) or not (b.active or b.attempts or b.deaths) then return end
    if (filter.mode or M.mode) == "mining" and not b.byProfession then return end
    local t = totals[b.zone]
    if not t then
      t = {attempts = 0, failed = 0, actions = 0, nodes = 0}
      totals[b.zone] = t
      for _, key in ipairs(activityFields) do t[key] = 0 end
    end
    for _, key in ipairs(activityFields) do
      if b[key] then t[key] = t[key] + b[key] end
    end
    local g = I.Metrics(b, filter.mode)
    t.attempts = t.attempts + (g.attempts or 0)
    t.failed = t.failed + (g.failed or 0)
    t.nodes = t.nodes + g.nodes
    t.actions = t.actions + (g.actions or g.nodes)
  end, check)
  local rows = {}
  for zone, t in pairs(totals) do
    if check then check() end
    local speed = t.yards / math.max(1, t.moving)
    rows[#rows + 1] = {
      left = zone, right = H.Clock(t.active),
      detail = ("Moving %s   ·   Mounted %s   ·   %.1f yd/s moving   ·   Dry %s"):format(
        H.Clock(t.moving), H.Clock(t.mounted), speed, H.Clock(t.dry)),
    }
    rows[#rows + 1] = {
      left = "Gathering and combat", right = t.deaths .. " deaths",
      detail = ("%d attempts   ·   %d failed or interrupted   ·   %d actions   ·   %d nodes   ·   Combat %s"):format(
        t.attempts, t.failed, t.actions, t.nodes, H.Clock(t.combat)),
    }
  end
  return rows
end

local function AddPriceRows(rows, snapshot, filter, names, current, check)
  local mode = filter.mode or M.mode
  for id, value in pairs(snapshot.prices) do
    if check then check() end
    local source = snapshot.origins and snapshot.origins[id] or "herbs"
    if (not filter.herb or id == filter.herb) and (mode == "all" or mode == "both" or source == "both" or source == mode) then
      -- Cache missing quotes too. A new report starts with an empty cache.
      if current[id] == nil then current[id] = H.Price(id) or false end
      local quote = current[id] and H.Money(current[id]) or "No quote"
      local period
      if snapshot.samples then
        period = ("daily average (%d quotes)"):format(snapshot.samples[id])
      else
        period = ("%02d:00 server hour"):format(snapshot.hour)
      end
      rows[#rows + 1] = {
        left = names[id] or ("Item " .. id), right = H.Money(value),
        detail = ("%08d %s  ·  %s  ·  Current: %s"):format(snapshot.date, period, snapshot.zone, quote),
      }
    end
  end
end

local function Prices(filter, names, check)
  local rows, current = {}, {}
  for i = #M.sessions, 1, -1 do
    if check then check() end
    local log = M.sessions[i]
    local quotes = log and S.Rows(log, "quotes", check)
    if quotes then
      for j = #quotes, 1, -1 do
        if check then check() end
        local snapshot = quotes[j]
        if I.Match(snapshot, filter) then
          AddPriceRows(rows, snapshot, filter, names, current, check)
        end
      end
    end
  end
  return rows
end

function I.Report(tab, filter, names, check)
  if tab == "Data" then return S.DataRows(check) end
  filter.now = I.Server()
  if tab == "Activity" then return Activity(filter, check) end
  if tab == "Prices" then return Prices(filter, names, check) end
  if tab == "Sites" then return I.SiteRows(filter, check) end
  return I.IntelRows(tab, filter, check)
end

