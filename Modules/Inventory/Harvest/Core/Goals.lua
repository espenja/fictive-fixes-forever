-- Track gathering targets and missing ingredients for the selected craft list.
local _, addonTable = ...
local H, targets = addonTable.Harvest, addonTable.HerbTargets
local M = H.module
local GOLD, MILESTONE = 10000, 250000
local plan, achieved = {}, false

function H.AfterPickup(entry)
  if not entry.price then return end
  local total = M.session.value
  local before = total - entry.price * entry.count
  -- One pickup can cross several milestones, but they share one burst animation.
  if math.floor(total / MILESTONE) > math.floor(before / MILESTONE) then
    H.Celebrate("milestone")
  end
end

function H.ResetGoal()
  plan, achieved = {}, false
  M.panel.goal.position = 0
end

local function PreparePlan(list, settings)
  -- Herb Panel replaces craftQuantities on save. Reuse the expanded recipes between saves.
  if list == plan.list and list.craftQuantities == plan.quantities and settings.goalRealm == plan.realm then return end
  local ids, required = targets.Requirements(list)
  plan = {
    list = list, quantities = list.craftQuantities, realm = settings.goalRealm,
    ids = ids, required = required, counts = {}, costs = {}, completed = {},
  }
  if settings.goal == "plan" then achieved = false end
end

local function CompleteRequirement(id, owned, picked, need)
  -- Celebrate once per plan. On the first check, ignore herbs already held before this session.
  local completed = plan.completed[id]
  if completed == false or (completed == nil and owned - picked < need) then
    plan.advanced = true
    H.Celebrate("requirement")
  end
  plan.completed[id] = true
end

local function UpdatePlan(settings, quiet)
  local list = settings.goalList and targets.Find(settings.goalList)
  if not list then
    if plan.list then plan = {} end
    return
  end
  PreparePlan(list, settings)
  plan.advanced = false
  local count = plan.realm and targets.Realm or targets.Bag
  local have, total, done, cost, missing, eta = 0, 0, 0, 0, false, 0
  plan.unavailable = false
  for _, id in ipairs(plan.ids) do
    local owned = count(id)
    if owned == nil then
      plan.unavailable = true
      return
    end
    plan.counts[id] = owned
    local need, picked = plan.required[id], M.gatheredCounts[id] or 0
    local left = need - owned
    total = total + need
    have = have + math.min(owned, need)
    if left <= 0 then
      done = done + 1
      if not quiet then CompleteRequirement(id, owned, picked, need) end
    else
      if plan.completed[id] == nil then plan.completed[id] = false end
      local price = M.prices[id]
      if M.allLoot or price == nil then price = H.Price(id) end
      plan.costs[id] = price and price * left
      if price then
        cost = cost + plan.costs[id]
      else
        missing = true
      end
      -- The slowest herb sets the ETA. Without a rate for every missing herb, it's unknown.
      if picked == 0 then
        eta = nil
      elseif eta then
        eta = math.max(eta, left / picked)
      end
    end
  end
  plan.have, plan.total, plan.done = have, total, done
  plan.cost, plan.missing, plan.eta = cost, missing, eta
end

function H.PlanRows()
  if not plan.list then
    return {{left = "Choose a saved Herb Panel list", right = "Harvest options", detail = "Under Farming goals, select a list with saved craft quantities."}}
  end
  if #plan.ids == 0 then
    return {{left = plan.list.name, right = "No craft targets", detail = "Set craft quantities for this list in Herb Panel and save it."}}
  end
  if plan.unavailable then
    return {{left = plan.list.name, right = "No realm counts", detail = "Wait for Syndicator or turn off realm counts to use your bags."}}
  end
  local scope = plan.realm and "Realm bags and banks" or "Current bags"
  local rows = {{left = plan.list.name, right = plan.done .. " / " .. #plan.ids .. " complete",
    detail = scope .. "   ·   Remaining at market: " .. H.Money(plan.cost, plan.missing)}}
  for _, id in ipairs(plan.ids) do
    local owned, need = plan.counts[id], plan.required[id]
    local left, price = need - owned, plan.costs[id]
    local status = left <= 0 and "|cff70efacComplete|r" or (left .. " left   ·   " .. H.Money(price or 0, not price))
    rows[#rows + 1] = {left = targets.Name(id), right = owned .. " / " .. need,
      detail = "+" .. (M.gatheredCounts[id] or 0) .. " this session   ·   " .. status}
  end
  return rows
end

local function Position(bar, x)
  bar.position = x
  bar.fill:SetShown(x > 0)
  if x > 0 then bar.fill:SetWidth(x) end
  bar.orb:SetPoint("CENTER", bar.track, "LEFT", x, 0)
end

local function Animate(bar, elapsed)
  bar.elapsed = bar.elapsed + elapsed
  if bar.elapsed < 1 / 30 then return end
  local dt = bar.elapsed
  bar.elapsed, bar.time = 0, bar.time + dt
  local gap = bar.target - bar.position
  if gap ~= 0 then
    Position(bar, math.abs(gap) < 0.25 and bar.target or bar.position + gap * math.min(1, dt * 7))
  end
  bar.halo:SetAlpha(0.7 + 0.25 * math.sin(bar.time * 4))
  for i, star in ipairs(bar.sparks) do
    local age = (bar.time * 1.4 + i / 4) % 1
    star:SetAlpha(1 - age)
    star:SetPoint("CENTER", bar.orb, "CENTER", -age * math.min(32, bar.position), (i % 2 == 0 and 1 or -1) * age * 8)
  end
end

function H.CreateGoal(panel)
  local bar = CreateFrame("Frame", nil, panel)
  panel.goal = bar
  bar:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -100)
  bar:SetSize(panel:GetWidth() - 24, 44)
  bar.title = H.Label(bar, "GameFontNormalSmall", "TOPLEFT", 0, 0)
  bar.title:SetJustifyH("LEFT")
  bar.title:SetWordWrap(false)
  bar.amount = H.Label(bar, "GameFontHighlightSmall", "TOPRIGHT", 0, 0)
  bar.title:SetPoint("TOPRIGHT", bar.amount, "TOPLEFT", -6, 0)
  bar:EnableMouse(true)
  bar:SetScript("OnEnter", function(frame)
    if not frame.title:IsTruncated() then return end
    GameTooltip:SetOwner(frame, "ANCHOR_TOP")
    GameTooltip:SetText(frame.title:GetText())
    GameTooltip:Show()
  end)
  bar:SetScript("OnLeave", function(frame)
    if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
  end)
  bar.remaining = H.Label(bar, "GameFontHighlightSmall", "TOPLEFT", 0, -27)
  bar.eta = H.Label(bar, "GameFontHighlightSmall", "TOPRIGHT", 0, -27)
  bar.track = bar:CreateTexture(nil, "BACKGROUND")
  bar.track:SetPoint("TOPLEFT", 0, -16)
  bar.track:SetSize(bar:GetWidth(), 6)
  bar.track:SetColorTexture(1, 1, 1, 0.12)
  bar.fill = bar:CreateTexture(nil, "BORDER")
  bar.fill:SetPoint("LEFT", bar.track)
  bar.fill:SetHeight(6)
  bar.halo, bar.orb = H.Light(bar, 3, 26), H.Light(bar, 1, 12)
  bar.halo:SetPoint("CENTER", bar.orb)
  bar.sparks = {}
  for i = 1, 4 do bar.sparks[i] = H.Light(bar, 0, i % 2 == 0 and 7 or 5) end
  bar.time, bar.elapsed, bar.position = 0, 0, 0
  bar:Hide()
end

function H.TickGoal(seconds)
  local bar = M.panel.goal
  if not bar:IsShown() then return end
  local text = "ETA —"
  if bar.complete then text = "Complete"
  elseif M.paused then text = "Paused"
  elseif bar.factor and seconds > 0 then
    local minutes = math.ceil(seconds * bar.factor / 60)
    text = minutes < 60 and ("~" .. minutes .. " min") or ("~%dh %02dm"):format(math.floor(minutes / 60), minutes % 60)
  end
  bar.eta:SetText(text)
end

local function GoalProgress(settings, value, missing)
  local current, goal, title, amount, remaining, factor
  if settings.goal == "gold" then
    current, goal = value, (settings.goalGold or 100) * GOLD
    title = "Session value"
    amount = H.Money(current, missing) .. " / " .. (settings.goalGold or 100) .. "g"
    remaining = H.Money(math.max(0, goal - current)) .. " left"
  elseif settings.goal == "herb" then
    local id = settings.goalHerb or 13463
    current, goal = M.gatheredCounts[id] or 0, settings.goalCount or 100
    title = targets.Name(id)
  elseif settings.goal == "nodes" then
    current, goal, title = M.session and M.session.nodes or 0, settings.goalCount or 100, "Resource visits"
  elseif settings.goal == "materials" then
    current, goal, title = M.gatheredQuantity, settings.goalCount or 100, "Materials gathered"
  elseif settings.goal == "plan" and plan.list and not plan.unavailable and plan.total > 0 then
    current, goal, title, factor = plan.have, plan.total, plan.list.name, plan.eta
    remaining = (goal - current) .. " left   ·   " .. H.Money(plan.cost, plan.missing)
  end
  return current, goal, title, amount, remaining, factor
end

function H.GoalRecap(value, missing)
  local settings = H.settings()
  if settings.goal == "plan" then UpdatePlan(settings, true) end
  local current, goal, title, amount = GoalProgress(settings, value, missing)
  if current then return "Goal: " .. title .. " " .. (amount or current .. " / " .. goal) end
  if settings.goal == "plan" then return "Goal: progress unavailable" end
end

function H.RefreshGoal(skipPlan)
  local settings, bar = H.settings(), M.panel.goal
  if not skipPlan and (settings.goalList or plan.list) then UpdatePlan(settings) end
  local current, goal, title, amount, remaining, factor = GoalProgress(settings, M.value, M.missing)
  if not current then bar:Hide(); return 0 end
  if settings.goal ~= "plan" and current > 0 then factor = (goal - current) / current end
  bar.factor, bar.complete = factor, current >= goal
  if bar.complete and not achieved then
    if settings.goal ~= "plan" or plan.advanced then H.Celebrate("goal") end
    achieved = true
  end
  bar.title:SetText(title)
  bar.amount:SetText(amount or current .. " / " .. goal)
  bar.remaining:SetText(remaining or math.max(0, goal - current) .. " left")
  local accent = H.Theme().accent
  bar.fill:SetColorTexture(accent[1], accent[2], accent[3], 0.78)
  bar.halo:SetVertexColor(unpack(accent))
  bar.halo:SetDesaturated(settings.greyscale or false)
  bar.orb:SetDesaturated(settings.greyscale or false)
  local animate = not settings.calm and not settings.stillHeader and not M.paused
  for _, star in ipairs(bar.sparks) do
    star:SetDesaturated(settings.greyscale or false)
    star:SetShown(animate)
  end
  bar.target = math.min(1, current / goal) * bar:GetWidth()
  Position(bar, animate and bar.position or bar.target)
  bar:SetScript("OnUpdate", animate and Animate or nil)
  bar:Show()
  return 44
end

local function Refresh()
  if M.panel then M:RedrawTracker("plan") end
end

function targets.Changed(id)
  local settings = H.settings()
  if id ~= settings.goalList then return end
  if not targets.Find(id) then settings.goalList = nil end
  Refresh()
end

local function SetGoal(info, value)
  local key = info[#info]
  if key == "goalCount" or key == "goalGold" then value = tonumber(value) end
  if value == "none" then value = nil end
  local settings = H.settings()
  if settings[key] == value then return end
  settings[key] = value
  if key ~= "goalRealm" and key ~= "goalList" then achieved = false end
  Refresh()
end

local function MaterialNames()
  -- Keep the old Herb Panel choices and saved target, including uncached items.
  local names = targets.Herbs()
  for id in pairs(addonTable.Resources.IDs("both")) do names[id] = true end
  for id in pairs(M.gatheredCounts or {}) do names[id] = true end
  names[H.settings().goalHerb or 13463] = true
  for id in pairs(names) do names[id] = targets.Name(id) end
  return names
end

local function ValidateAmount(_, value)
  if value:match("^%d+$") and tonumber(value) >= 1 and tonumber(value) <= 99999 then return true end
  return "Enter a whole number from 1 to 99999."
end

M.options.args.goals = {type = "group", name = "Farming goals", order = 20, args = {
  goal = {type = "select", name = "Progress bar", order = 21,
    values = {none = "Off", gold = "Session gold", herb = "One material", nodes = "Resource visits",
      materials = "Total materials", plan = "Herb Panel list"},
    get = function() return H.settings().goal or "none" end, set = SetGoal},
  goalGold = {type = "input", name = "Target gold", order = 22,
    hidden = function() return H.settings().goal ~= "gold" end,
    get = function() return tostring(H.settings().goalGold or 100) end, validate = ValidateAmount, set = SetGoal},
  goalHerb = {type = "select", name = "Gathered material", order = 23, width = "double",
    hidden = function() return H.settings().goal ~= "herb" end,
    values = MaterialNames,
    get = function() return H.settings().goalHerb or 13463 end, set = SetGoal},
  goalCount = {type = "input", name = "Target quantity", order = 24,
    hidden = function()
      local goal = H.settings().goal
      return goal ~= "herb" and goal ~= "nodes" and goal ~= "materials"
    end,
    get = function() return tostring(H.settings().goalCount or 100) end, validate = ValidateAmount, set = SetGoal},
  goalList = {type = "select", name = "Saved Herb Panel list", order = 25, width = "double",
    values = targets.Lists, get = function() return H.settings().goalList or "none" end, set = SetGoal},
  goalRealm = {type = "toggle", name = "Realm counts", order = 26,
    desc = "Use bags and banks on this realm from Syndicator instead of this character's bags.",
    get = function() return H.settings().goalRealm or false end, set = SetGoal},
  help = {type = "description", order = 27,
    name = "Gold, visits and materials follow the current session view. Only gathered items count toward material goals, even in All loot. Mining the same vein several times in one visit counts once. The Plan tab uses craft quantities saved in Herb Panel."},
}}
