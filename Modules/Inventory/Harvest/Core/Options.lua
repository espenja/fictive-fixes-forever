-- Keep profile option names stable while sampling and storage lifetimes change.
local _, addonTable = ...
local H = addonTable.Harvest
local pages, I, S = H.module.options.args, H.Insights, H.Storage
local args = {}
pages.privacy = {type = "group", name = "Data & Privacy", order = 50, args = args}
local function Toggle(key, name, order, desc)
  args["insights_" .. key] = {
    type = "toggle", name = name, order = order, desc = desc, width = "full",
    get = function() return I.Enabled(key) end,
    set = function(_, value)
      -- Finish the current sample under the old privacy settings.
      I.Stop()
      local settings = H.settings()
      settings.insights = settings.insights or {}
      settings.insights[key] = value
      I.Start()
    end,
  }
end

Toggle("record", "Record outdoor farming insights", 51, "Record server time, zone, subzone and gathering yields while the session is active. This does not control route recordings.")
Toggle("positions", "Keep resource coordinates and map cells", 52, "Save herb and mining locations for routes even when no session is running or the session is paused.")
Toggle("players", "Record anonymous player encounters", 53, "On by default. Store counts, faction and visible time, never names or player IDs.")
Toggle("background", "Background player detection", 53.5, "Temporarily enable friendly player nameplates during outdoor tracking. Fade standard player plates if they were off. Custom plates may remain visible. Changes wait for combat to end.")
args.insights_background.disabled = function() return not I.Enabled("record") or not I.Enabled("players") end
Toggle("activity", "Measure travel, combat and gathering attempts", 54, "Record mounted and moving time, approximate speed, dry stretches, deaths and cast outcomes.")
Toggle("visits", "Estimate site availability", 55, "Use known resource locations, tracking state and your configured range to count visits.")
Toggle("prices", "Save periodic resource prices", 56, "Save available market estimates for gathered materials every 30 minutes.")
Toggle("alerts", "Suggest alternatives when a run underperforms", 57, "Show an optional chat message after enough time and historical observations.")
args.forgetResources = {
  type = "execute", name = "Forget learned materials", order = 58, width = "full",
  desc = "Forget which extra materials came from each profession. Keep pickups, observations and route sites.",
  confirm = true, confirmText = "Forget learned materials for this character? Your history and routes will stay intact.",
  disabled = function() return not addonTable.Addon.db.char.harvestResources end,
  func = H.ForgetResources,
}
local function Unavailable() return not S.Ready() end
args.inspectInsights = {type = "execute", name = "Open farming insights", order = 59, disabled = Unavailable, func = I.Open}

local storage = {}
pages.storage = {type = "group", name = "Harvest storage", order = 60, args = storage}
storage.storageMiB = {
  type = "range", name = "Soft budget (MiB, 0 = unlimited)", order = 61,
  min = 0, max = 256, step = 1, width = "full",
  desc = "At 90% of this target, optimization can summarize observations early, even with unlimited detail. Saved routes, favorites and Trash stay intact.",
  get = function() return S.Budget() / (1024 * 1024) end,
  set = function(_, value)
    H.settings().storageMiB = value
    S.RefreshStats()
  end,
}

local function Retention(key, feature, label, order, desc)
  storage[key] = {
    type = "range", name = label .. " (days, 0 = unlimited)", order = order,
    min = 0, max = 365, step = 1, width = "full", desc = desc,
    get = function() return S.Days()[feature] end,
    set = function(_, value) H.settings()[key] = value end,
  }
end

Retention("activityDays", "activity", "Keep detailed activity", 62, "Summarize older activity by hour and location.")
Retention("encounterDays", "encounters", "Keep detailed encounters", 63, "Summarize older anonymous player observations by hour and location.")
Retention("siteDays", "sites", "Keep detailed site visits", 64, "Combine older visits into statistics for each known site.")
Retention("priceDays", "prices", "Keep detailed prices", 65, "Combine older quotes into daily averages.")
Retention("pickupDays", "pickups", "Delay stronger pickup compression", 66, "Compress older pickups more strongly without deleting entries. Set to zero to keep standard compression.")
storage.inspectStorage = {type = "execute", name = "View storage", order = 67, disabled = Unavailable, func = function() I.Open("Data") end}
storage.optimizeStorage = {
  type = "execute", name = "Optimize storage", order = 68,
  disabled = function() return S.busy or not S.Ready() end,
  func = function()
    if not S.busy and S.Optimize() then S.RefreshStats() end
  end,
}
