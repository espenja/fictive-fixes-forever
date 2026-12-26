-- Estimate saved data size without opening every compressed session.
local addonName, addonTable = ...
local H = addonTable.Harvest
local M, S, R = H.module, H.Storage, H.Routes
local MiB = 1024 * 1024

function S.Days()
  local settings = H.settings()
  return {
    activity = settings.activityDays or 30,
    encounters = settings.encounterDays or 30,
    sites = settings.siteDays or 90,
    prices = settings.priceDays or 90,
    pickups = settings.pickupDays or 90,
  }
end

function S.Budget()
  return (H.settings().storageMiB or 16) * MiB
end

-- Estimate compact Lua text. WoW adds its own spacing, comments and escaping.
local function KeyBytes(key)
  return type(key) == "string" and #key + 6 or #tostring(key) + 4
end

local function Size(value, tick)
  if type(value) == "string" then return #value + 2 end
  if type(value) ~= "table" then return #tostring(value) end
  local bytes = 2
  for key, v in next, value do
    bytes = bytes + KeyBytes(key) + Size(v, tick)
    if tick then
      tick()
      -- The active session can change while suspended. Never resume next with a removed key.
      if rawget(value, key) == nil then break end
    end
  end
  return bytes
end

S.Size = Size

local function Feature(stats, key, value, packed)
  local bytes = KeyBytes(key) + Size(value, stats.tick)
  local feature = stats.features[key]
  if feature then
    feature.bytes = feature.bytes + bytes
    feature.count = feature.count + (packed and value.count or #value)
    if packed then
      stats.raw = stats.raw + value.raw
      stats.printable = stats.printable + #value.data
    end
  end
  return bytes
end

local function Record(stats, record)
  local bytes = 2
  for key, value in next, record do
    if key == "archive" then
      bytes = bytes + KeyBytes(key) + 2
      for name, block in next, value do bytes = bytes + Feature(stats, name, block, true) end
    else
      bytes = bytes + Feature(stats, key, value, false)
    end
    if stats.tick and rawget(record, key) == nil then break end
  end
  return bytes
end

local function CountRowsWithField(log, key, field, countKey, tick)
  -- Normal indexing can unpack an archive. Use its saved count until the rows are loaded.
  local rows = rawget(log, key)
  if not rows then return rawget(log, countKey) or 0 end
  local count = 0
  for _, row in ipairs(rows) do
    if row[field] then count = count + 1 end
    if tick then tick() end
  end
  return count
end

local function SessionBytes(stats)
  stats.seconds, stats.locations, stats.encounters = 0, 0, 0
  local sessions = 2
  for i, log in ipairs(M.sessions) do
    sessions = sessions + KeyBytes(i) + Record(stats, log)
    stats.seconds = stats.seconds + log.seconds
    stats.locations = stats.locations + CountRowsWithField(log, "pickups", "location", "locations", stats.tick)
    stats.encounters = stats.encounters + CountRowsWithField(log, "observations", "watched", "encounters", stats.tick)
    if stats.tick then stats.tick() end
  end
  return sessions
end

local function RouteBytes(stats)
  local routes = 2
  for key, value in next, R.db do
    routes = routes + KeyBytes(key)
    if key == "items" then
      routes = routes + 2
      for i, route in ipairs(value) do
        routes = routes + KeyBytes(i) + Record(stats, route)
        if stats.tick then stats.tick() end
      end
    else
      routes = routes + Size(value, stats.tick)
    end
    if stats.tick and rawget(R.db, key) == nil then break end
  end
  return routes
end

local featureKeys = {"pickups", "route", "catalog", "observations", "sites", "quotes", "points", "spawns", "trailSites"}

-- Maintenance needs only the total. The dashboard also groups the same bytes by feature.
function S.Estimate(stats, check)
  local tick
  if check then
    local remaining = 128
    tick = function()
      remaining = remaining - 1
      if remaining == 0 then remaining = 128; check() end
    end
  end
  if not stats then return Size(M.sessions, tick) + Size(R.db, tick) + Size(S.db, tick) end
  stats.tick = tick
  stats.features = {}
  for _, key in ipairs(featureKeys) do
    stats.features[key] = {bytes = 0, count = 0}
  end
  stats.raw, stats.printable = 0, 0
  stats.sessions = SessionBytes(stats)
  stats.routes = RouteBytes(stats)
  stats.tick = nil
  return stats.sessions + stats.routes + Size(S.db, tick)
end

local function Bytes(n)
  if n >= MiB then return ("%.2f MiB"):format(n / MiB) end
  if n >= 1024 then return ("%.1f KiB"):format(n / 1024) end
  return ("%.0f B"):format(n)
end

local function Memory()
  local read = GetAddOnMemoryUsage or C_AddOns and C_AddOns.GetAddOnMemoryUsage
  if not read then return "Unavailable" end
  local update = UpdateAddOnMemoryUsage or C_AddOns and C_AddOns.UpdateAddOnMemoryUsage
  if update then update() end
  local kib = read(addonName)
  return kib and Bytes(kib * 1024) or "Unavailable"
end

function S.DataRows(check)
  local stats = {}
  local total, limit = S.Estimate(stats, check), S.Budget()
  local f, db = stats.features, S.db
  local unique = S.UniqueCount(check)
  local rate = stats.seconds > 0 and stats.sessions / stats.seconds * 3600
  local status = total > limit and "Over " or total >= limit * 0.9 and "Near " or "Within "
  local rows = {}
  local function Row(label, value, detail)
    rows[#rows + 1] = {left = label, right = value, detail = detail}
  end
  Row("Estimated saved data", Bytes(total), "This character’s sessions, routes and Harvest storage index. Actual SavedVariables formatting varies.")
  Row("Soft budget", limit == 0 and "Unlimited" or status .. Bytes(limit),
    "At 90%, optimization can summarize data early. Saved routes, favorites and Trash stay intact.")
  Row("Last successful optimization", db.lastOptimized and date("%Y-%m-%d %H:%M", db.lastOptimized) or "Never",
    db.problem or (S.busy and not check and "Optimization in progress." or "Local time. Change the budget and retention in Harvest options."))
  Row("Addon memory", Memory(), "All of FictiveFixesForever, including other modules and temporary data. Not saved file size.")
  Row("Archived payloads", ("%d B saved / %d B raw"):format(stats.printable, stats.raw),
    stats.raw > 0 and ("Printable strings vs. compact binary before compression: %.1f%% of raw size. Excludes headers."):format(100 * stats.printable / stats.raw)
      or "No archived payloads yet.")
  Row("Estimated growth per farming hour", rate and Bytes(rate) or "No tracked time",
    "Retained session bytes divided by tracked hours. Includes live data, excludes saved routes and the storage index.")
  Row("Estimated monthly growth", rate and Bytes(rate * 30) or "No tracked time",
    "Assumes one farming hour per day for 30 days at the same rate, before future cleanup.")
  Row("Recorded positions", f.route.count .. " movement points",
    ("%d pickup coordinates  ·  %s distinct gathering sites  ·  %d encounter summaries"):format(stats.locations, unique or "Unknown", stats.encounters))

  local pickups = f.pickups.bytes + f.catalog.bytes
  Row("Pickups and gathering coordinates", Bytes(pickups),
    ("%d loot entries (%s)  ·  Site catalogs (%s)  ·  Older entries can be compressed further, not deleted."):format(f.pickups.count, Bytes(f.pickups.bytes), Bytes(f.catalog.bytes)))
  Row("Movement recordings", Bytes(f.route.bytes), ("%d points. Keep the latest %d recordings plus favorites."):format(f.route.count, H.settings().routeLimit or 20))
  Row("Activity and anonymous encounters", Bytes(f.observations.bytes),
    ("%d time and location summaries, including %d with player detection."):format(f.observations.count, stats.encounters))
  Row("Known-site visits", Bytes(f.sites.bytes), f.sites.count .. " visit records and location summaries.")
  Row("Auction prices", Bytes(f.quotes.bytes), f.quotes.count .. " snapshots and daily summaries.")
  Row("Session details and indexes", Bytes(stats.sessions - pickups - f.route.bytes - f.observations.bytes - f.sites.bytes - f.quotes.bytes),
    #M.sessions .. " sessions. Includes totals, labels and session indexes.")
  Row("Saved routes and Trash", Bytes(stats.routes), ("%d routes  ·  %d waypoints (%s)  ·  %d source positions (%s)"):format(
    #R.items, f.points.count, Bytes(f.points.bytes), f.spawns.count + f.trailSites.count, Bytes(f.spawns.bytes + f.trailSites.bytes)))
  Row("Storage index", Bytes(total - stats.sessions - stats.routes), "Character storage information and optimization status.")
  return rows
end
