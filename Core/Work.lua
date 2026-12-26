-- One queue for all owners. A job runs at most once per frame; a slow slice
-- goes to the back so other windows still get time on the next frame.
local _, ns = ...
local Work = {}
ns.Work = Work
local clock = GetTimePreciseSec and function() return GetTimePreciseSec() * 1000 end or debugprofilestop
local queue, deadline, turn = {}, 0, 0
local function Find(owner, key)
  for index, job in ipairs(queue) do
    if job.owner == owner and job.key == key then return index end
  end
end

function Work:Busy(owner, key)
  if not owner then return #queue > 0 end
  return Find(owner, key) ~= nil
end

function Work:Cancel(owner, key)
  local i = Find(owner, key)
  if i then table.remove(queue, i) end
  if self.frame and not queue[1] then self.frame:Hide() end
end

function Work:CancelAll(owner)
  for i = #queue, 1, -1 do
    if queue[i].owner == owner then table.remove(queue, i) end
  end
  if self.frame and not queue[1] then self.frame:Hide() end
end

function Work:TimeLeft()
  return clock() < deadline
end

function Work:Tick()
  if InCombatLockdown() then return end
  turn, deadline = turn + 1, clock() + 1.5
  repeat
    local job = queue[1]
    if not job or job.turn == turn then break end
    job.turn = turn
    local perf = ns.Perf
    local started = perf and perf:Start()
    local ok, again = pcall(job.step)
    if perf then perf:Finish(job.label, started) end
    -- A callback may cancel or replace its own job, including in done().
    if queue[1] == job then
      table.remove(queue, 1)
      if ok and again then queue[#queue + 1] = job end
    end
    if not ok then
      local report = job.onError or geterrorhandler()
      report(tostring(again))
    end
  until not queue[1] or not self:TimeLeft()
  if not queue[1] then self.frame:Hide() end
end

function Work:Start(owner, key, step, onError)
  self:Cancel(owner, key)
  if not self.frame then
    self.frame = CreateFrame("Frame")
    self.frame:SetScript("OnUpdate", function() Work:Tick() end)
  end
  queue[#queue + 1] = {owner = owner, key = key, step = step, onError = onError, turn = turn, label = "Background: " .. key}
  self.frame:Show()
  return self.frame
end

-- Call check between records, never inside a native sort comparison or metamethod.
function Work:Run(owner, key, body, done, onError)
  local remaining
  local function Check()
    remaining = remaining - 1
    if remaining <= 0 or not Work:TimeLeft() then coroutine.yield() end
  end
  local thread = coroutine.create(body)
  return self:Start(owner, key, function()
    remaining = 64
    local ok, result = coroutine.resume(thread, Check)
    if not ok then error(result, 0) end
    if coroutine.status(thread) ~= "dead" then return true end
    if done then done(result) end
  end, onError)
end

local function Less(a, b) return a < b end

-- Merge sorted runs in Lua so large reports can yield between comparisons.
function Work:Sort(rows, less, check)
  local n = #rows
  if not check or n <= 64 then return table.sort(rows, less) end
  less = less or Less
  local from, to, width = rows, {}, 1
  while width < n do
    for start = 1, n, 2 * width do
      local mid, last = math.min(start + width, n + 1), math.min(start + 2 * width, n + 1)
      local i, j = start, mid
      for k = start, last - 1 do
        if i < mid and (j == last or not less(from[j], from[i])) then
          to[k], i = from[i], i + 1
        else
          to[k], j = from[j], j + 1
        end
        check()
      end
    end
    from, to, width = to, from, width * 2
  end
  if from ~= rows then
    for i = 1, n do rows[i] = from[i]; check() end
  end
end
