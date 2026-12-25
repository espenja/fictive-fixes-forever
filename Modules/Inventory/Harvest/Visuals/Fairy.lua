-- Animate the tracker fairy and pickup feedback while their frames are visible.
local _, addonTable = ...
local H = addonTable.Harvest
local M = H.module
local sin, cos, turn = math.sin, math.cos, 2 * math.pi
local moods = {
  calm = {speed = 0.65, bend = 2, reach = 22, rest = 16},
  curious = {speed = 1, bend = 4, reach = 35, rest = 22},
  playful = {speed = 1.2, bend = 6, reach = 35, rest = 25},
  energetic = {speed = 1.7, bend = 5, reach = 38, rest = 32},
}
local green, blue = {0.3, 1, 0.45}, {0.3, 0.7, 1}
local purple, gold = {0.78, 0.42, 1}, {1, 0.76, 0.24}
local tiers = {
  {name = "Green glow", key = "glowCopper", minimum = 5000, color = green},
  {name = "Blue sparkles", key = "sparkleCopper", minimum = 20000, color = blue},
  {name = "Purple trail", key = "trailCopper", minimum = 50000, color = purple},
  {name = "Golden burst", key = "burstCopper", minimum = 100000, color = gold},
}
local lotus = {color = gold}

local function Minimum(tier)
  return H.settings()[tier.key] or tier.minimum
end

local function Effect(entry, price)
  if entry.id == 13468 then return lotus end
  if not price then return end
  local value = price * entry.count
  for i = #tiers, 1, -1 do
    if value >= Minimum(tiers[i]) then return tiers[i] end
  end
end

local function Sparks(parent, count)
  local sparks = {}
  for i = 1, count do
    local spark = H.Light(parent, 0, i % 2 == 0 and 10 or 7)
    local angle = turn * i / count
    spark.dx, spark.dy = cos(angle), sin(angle)
    sparks[i] = spark
  end
  return sparks
end

function H.AnimateNotice(row, age)
  local effect = row.effect
  if not effect then return end
  row.aura:SetAlpha(0.52 + 0.18 * sin(5 * age))
  if effect.color == green then return end
  for i, spark in ipairs(row.sparks) do
    local x, y, alpha
    if effect.color == blue then
      x, y = 21 * spark.dx, 21 * spark.dy
      alpha = 0.55 + 0.45 * sin(8 * age + 3 * i)
    elseif effect.color == purple then
      -- The notice moves down. Leave the trail above its icon.
      local u = (age * 1.8 + i / #row.sparks) % 1
      x, y = 10 * sin(6 * age + i), 12 + 42 * u
      alpha = (1 - u) ^ 2
    elseif effect == lotus then
      local angle = turn * i / #row.sparks + 5 * age
      local radius = 24 + 5 * sin(7 * age + i * math.pi)
      x, y, alpha = radius * cos(angle), radius * sin(angle), 1
    else
      local u = math.min(1, age / 0.85)
      local radius = 12 + 36 * u * (2 - u)
      x, y, alpha = radius * spark.dx, radius * spark.dy, 1 - u
    end
    spark:SetPoint("CENTER", row.icon, "CENTER", x, y)
    spark:SetAlpha(alpha)
  end
end

local function Tint(texture, color, grey)
  texture:SetDesaturated(grey or false)
  texture:SetVertexColor(unpack(color))
end

function H.StyleNotice(row, entry, price)
  local effect = Effect(entry, price)
  row.effect = effect
  local grey = H.settings().greyscale
  local tint = grey and H.Theme().accent or effect and effect.color
  if effect then
    if not row.aura then
      row.aura = H.Light(row, 3, 80)
      row.aura:SetDrawLayer("BACKGROUND")
      row.aura:SetPoint("CENTER", row.icon)
    end
    Tint(row.aura, tint, grey)
    row.aura:Show()
    row.amount:SetTextColor(unpack(tint))
  elseif row.aura then
    row.aura:Hide()
  end
  if effect and effect.color ~= green then
    row.sparks = row.sparks or Sparks(row, 8)
    for i, spark in ipairs(row.sparks) do
      Tint(spark, not grey and effect == lotus and i % 2 == 0 and purple or tint, grey)
      spark:Show()
    end
  elseif row.sparks then
    for _, spark in ipairs(row.sparks) do spark:Hide() end
  end
end

local function SetColor(frame, color)
  if frame.grey then color = frame.color end
  if frame.tint == color then return end
  frame.tint = color
  frame.halo:SetVertexColor(unpack(color))
  frame.wings:SetVertexColor(unpack(color))
  frame.seed:SetVertexColor(unpack(color))
  for _, spark in ipairs(frame.dust) do spark:SetVertexColor(unpack(color)) end
end

local function FlyTo(frame, mode, x, y, duration, bend)
  frame.mode, frame.flight, frame.duration = mode, 0, duration
  frame.fromX, frame.fromY = frame.x, frame.y
  frame.toX, frame.toY, frame.bend = x, y, bend
end

function H.Celebrate(reason)
  if H.settings().calm then return end
  local frame = M.panel.lights
  if not M.panel:IsShown() or not frame:IsShown() then return end
  local color = reason == "requirement" and green or gold
  frame.burst = frame.burst or Sparks(frame, 12)
  frame.burstAge, frame.burstX, frame.burstY = 0, frame.x, frame.y
  for _, spark in ipairs(frame.burst) do
    Tint(spark, frame.grey and frame.color or color, frame.grey)
    spark:SetPoint("CENTER", frame, "TOP", frame.x, frame.y)
    spark:SetAlpha(1)
    spark:Show()
  end
end

function H.Reward(entry, price)
  local effect = Effect(entry, price)
  if not effect or effect.color ~= gold then return end
  if H.settings().rewardSound then PlaySound(888) end -- Level up
  local frame = M.panel.lights
  if effect == lotus and M.panel:IsShown() and frame:IsShown() then
    FlyTo(frame, "lotus", 24, -16, 2.4, 0)
    SetColor(frame, gold)
    H.Celebrate("lotus")
  end
end

local function Burst(frame, dt)
  local u = frame.burstAge + dt / 0.85
  frame.burstAge = u < 1 and u or nil
  for i, spark in ipairs(frame.burst) do
    if u >= 1 then
      spark:Hide()
    else
      local radius = (i % 2 == 0 and 28 or 19) * u * (2 - u)
      spark:SetPoint("CENTER", frame, "TOP", frame.burstX + radius * spark.dx, frame.burstY + radius * spark.dy - 8 * u)
      spark:SetAlpha(1 - u)
    end
  end
end

local function Dust(frame, dt, y, resting)
  for _, spark in ipairs(frame.dust) do
    if spark.age then
      spark.age = spark.age + dt
      local age = spark.age / spark.lifetime
      if age >= 1 then
        spark.age = nil
        spark:Hide()
      else
        spark:SetPoint("CENTER", frame, "TOP", spark.startX + age * spark.drift, spark.startY - 7 * age)
        spark:SetAlpha(0.85 * (1 - age) ^ 2)
      end
    end
  end
  if resting or frame.time < frame.nextSpark then return end
  frame.nextSpark = frame.time + 0.08
  frame.sparkIndex = frame.sparkIndex % #frame.dust + 1
  local spark = frame.dust[frame.sparkIndex]
  spark.startX, spark.startY = frame.x, y + math.random(-2, 2)
  spark.age, spark.lifetime, spark.drift = 0, 0.65 + math.random() * 0.3, math.random(-4, 4)
  spark:SetPoint("CENTER", frame, "TOP", spark.startX, spark.startY)
  spark:SetAlpha(0.85)
  spark:Show()
end

local function React(frame)
  frame.checkMouse = frame.time + 0.2
  if not frame:IsMouseOver() then return end
  local x, y = GetCursorPosition()
  local scale = frame:GetEffectiveScale()
  x, y = x / scale - frame:GetCenter(), y / scale - frame:GetTop()
  local mood = frame.mood
  if (frame.x - x) ^ 2 + (frame.y - y) ^ 2 < 11 ^ 2 then
    FlyTo(frame, "dart", x > 0 and -32 or 32, -13, 0.45 / mood.speed, 3)
  else
    if mood == moods.playful then x = x + 20 * sin(frame.time * 4) end
    x = math.max(-mood.reach, math.min(mood.reach, x))
    y = math.max(-22, math.min(-10, y + 8))
    FlyTo(frame, "inspect", x, y, 0.6 / mood.speed, 0)
  end
  frame.checkMouse = frame.time + frame.duration
end

local function ChooseFlight(frame)
  local t, mood = frame.time, frame.mood
  if M.paused then
    if frame.mode ~= "sleep" then FlyTo(frame, "sleep", frame.x < 0 and -25 or 25, -43, 0.7, 0) end
    return
  end
  if frame.mode == "lotus" and frame.flight < frame.duration then return end
  if t >= frame.checkMouse then React(frame) end
  if frame.mode ~= "sleep" and (frame.flight < frame.duration or (frame.mode == "rest" and t < frame.takeoff)) then return end
  if t >= frame.nextRest then
    FlyTo(frame, "rest", frame.x < 0 and -25 or 25, -43, 0.8, 0)
    frame.takeoff = t + 3 + math.random() * 2
    frame.nextRest = frame.takeoff + mood.rest + math.random(0, 10)
  else
    local x = math.random(-mood.reach, mood.reach)
    local duration = 0.55 + math.random() * 0.85 + math.abs(x - frame.x) / 60
    FlyTo(frame, "wander", x, math.random(-22, -10), duration / mood.speed, math.random(-mood.bend, mood.bend))
  end
end

local function Fly(frame, dt)
  ChooseFlight(frame)
  local t = frame.time
  frame.flight = math.min(frame.duration, frame.flight + dt)
  local u = frame.flight / frame.duration
  local circling = frame.mode == "lotus"
  if circling then
    -- Ease into the first orbit from wherever the fairy was flying.
    local angle = u * 3 * turn
    frame.toX, frame.toY = 24 * cos(angle), -16 + 9 * sin(angle)
    u = math.min(1, u * 8)
  end
  local ease = u * u * (3 - 2 * u)
  frame.x = frame.fromX + (frame.toX - frame.fromX) * ease
  frame.y = frame.fromY + (frame.toY - frame.fromY) * ease + frame.bend * 4 * ease * (1 - ease)
  local resting = (frame.mode == "sleep" or frame.mode == "rest") and u == 1
  local speed = circling and 1.8 or frame.mood.speed
  local y = frame.y + (resting and 0 or sin(t * 4 * speed))
  frame.seed:SetPoint("CENTER", frame, "TOP", frame.x, y)
  if not circling then SetColor(frame, frame.color) end
  if resting then
    frame.wings:SetSize(8 + sin(t * 2), 12)
    frame.halo:SetAlpha(0.35 + 0.2 * sin(t * 2))
  else
    frame.wings:SetSize(15 + 5 * sin(t * 23 * speed), 16)
    frame.halo:SetAlpha(circling and 1 or 0.6 + 0.25 * sin(t * 3))
  end
  Dust(frame, dt, y, resting)
end

local function AnimateLights(frame, elapsed)
  frame.elapsed = frame.elapsed + elapsed
  if frame.elapsed < 1 / 30 then return end
  local dt = math.min(frame.elapsed, 0.1)
  local t = frame.time + dt
  frame.time, frame.elapsed = t, 0
  for i, star in ipairs(frame.stars) do
    star:SetAlpha(0.37 + 0.32 * sin(t * (1.6 + i * 0.1) + i * 2))
  end
  Fly(frame, dt)
  if frame.burstAge then Burst(frame, dt) end
  H.UpdateSeason(frame, t, dt)
end

function H.CreateLights(panel)
  local frame = CreateFrame("Frame", nil, panel)
  frame:SetAllPoints(panel)
  frame.time, frame.elapsed, frame.checkMouse = 0, 0, 0
  frame.stars = {}
  -- Match the stars painted into each 322 x 76 crest.
  for i, point in ipairs({{-25, -41}, {-10, -35}, {10, -35}, {25, -41}}) do
    local star = H.Light(frame, 0, 11)
    star:SetPoint("CENTER", frame, "TOP", point[1], point[2])
    frame.stars[i] = star
  end
  frame.x, frame.y, frame.flight, frame.duration = 0, -17, 0, 0
  frame.dust, frame.sparkIndex, frame.nextSpark = {}, 0, 0
  for i = 1, 12 do
    local spark = H.Light(frame, 0, i % 3 == 0 and 7 or 5)
    spark:Hide()
    frame.dust[i] = spark
  end
  frame.halo = H.Light(frame, 3, 30)
  frame.wings = H.Light(frame, 2, 18)
  frame.seed = H.Light(frame, 1, 13)
  frame.halo:SetPoint("CENTER", frame.seed)
  frame.wings:SetPoint("CENTER", frame.seed, "CENTER", 0, 1)
  return frame
end

function H.UpdateLights(frame, accent)
  local settings = H.settings()
  local animate = not settings.calm and not settings.stillHeader
  frame:SetShown(animate)
  frame:SetScript("OnUpdate", animate and AnimateLights or nil)
  if not animate then return end
  local grey = settings.greyscale or false
  frame.color = not grey and settings.manualColor and settings.fairyColor or accent
  if frame.grey ~= grey then
    frame.grey = grey
    frame.halo:SetDesaturated(grey)
    frame.wings:SetDesaturated(grey)
    frame.seed:SetDesaturated(grey)
    for _, star in ipairs(frame.stars) do star:SetDesaturated(grey) end
    for _, spark in ipairs(frame.dust) do spark:SetDesaturated(grey) end
    if frame.burstAge then
      frame.burstAge = nil
      for _, spark in ipairs(frame.burst) do spark:Hide() end
    end
  end
  SetColor(frame, frame.mode == "lotus" and gold or frame.color)
  local mood = moods[settings.personality or "curious"]
  if frame.mood ~= mood then
    frame.mood, frame.nextRest = mood, frame.time + mood.rest + math.random(0, 10)
  end
  if frame.time == 0 then AnimateLights(frame, 1 / 30) end
end

local function Refresh()
  H.UI.RefreshRecap()
  if M.panel then M:RedrawTracker() end
end

local options = {
  personality = {type = "select", name = "Personality", order = 1,
    values = {calm = "Calm", curious = "Curious", playful = "Playful", energetic = "Energetic"},
    get = function() return H.settings().personality or "curious" end,
    set = function(_, value) H.settings().personality = value; Refresh() end},
  automatic = {type = "toggle", name = "Match theme color", order = 2,
    get = function() return not H.settings().manualColor end,
    set = function(_, value) H.settings().manualColor = not value; Refresh() end},
  color = {type = "color", name = "Fairy color", order = 3,
    disabled = function() return not H.settings().manualColor end,
    get = function()
      local settings = H.settings()
      return unpack(settings.manualColor and settings.fairyColor or H.themes[settings.theme].accent)
    end,
    set = function(_, r, g, b) H.settings().fairyColor = {r, g, b}; Refresh() end},
  sound = {type = "toggle", name = "Play a sound for golden bursts and Black Lotus", width = "full", order = 4,
    get = function() return H.settings().rewardSound or false end,
    set = function(_, value) H.settings().rewardSound = value end},
  thresholds = {type = "description", order = 5,
    name = "Minimum gold per pickup, including the whole stack. Black Lotus always gets its own celebration."},
}
for i, tier in ipairs(tiers) do
  options[tier.key] = {type = "input", name = tier.name .. " (g)", order = 5 + i,
    get = function() return tostring(Minimum(tier) / 10000) end,
    validate = function(_, value)
      local amount = tonumber(value)
      if not amount or amount < 0 or amount >= math.huge then return "Enter a gold amount of zero or more." end
      local copper = math.floor(amount * 10000 + 0.5)
      if (i > 1 and copper <= Minimum(tiers[i - 1])) or (i < #tiers and copper >= Minimum(tiers[i + 1])) then
        return "Keep the amounts in increasing order from green to gold."
      end
      return true
    end,
    set = function(_, value) H.settings()[tier.key] = math.floor(tonumber(value) * 10000 + 0.5) end}
end
M.options.args.fairy = {type = "group", name = "Fairy and harvest effects", order = 10, args = options}
