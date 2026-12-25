-- Keep one aggregate per operation, never a trace of items or player activity.
local _, addonTable = ...
local Addon, ShowReport = addonTable.Addon, addonTable.Startup.ShowReport
local Now = GetTimePreciseSec and function() return GetTimePreciseSec() * 1000 end or debugprofilestop
local Perf = {}
local timers, counters = {}, {}

function Perf:Start()
  return Now()
end

function Perf:Finish(name, started)
  local elapsed = Now() - started
  local row = timers[name]
  if not row then
    row = {name = name, count = 0, total = 0, peak = 0}
    timers[name] = row
  end
  row.count = row.count + 1
  row.total = row.total + elapsed
  if elapsed > row.peak then row.peak = elapsed end
end

function Perf:Count(name, amount)
  counters[name] = (counters[name] or 0) + (amount or 1)
end

local function Report()
  local lines = {
    addonTable.Perf and "Recording. Use /fffperf off to stop." or "Stopped. Use /fffperf on to start a new recording.",
    "Times include nested work. Do not add them together.",
    "", "Calls     Total ms      Avg ms     Peak ms    Operation",
  }
  local rows = {}
  for _, row in pairs(timers) do rows[#rows + 1] = row end
  table.sort(rows, function(a, b) return a.total > b.total end)
  for _, row in ipairs(rows) do
    lines[#lines + 1] = ("%5d  %11.3f  %10.3f  %10.3f    %s"):format(
      row.count, row.total, row.total / row.count, row.peak, row.name)
  end
  lines[#lines + 1] = "\nCounts"
  local names = {}
  for name in pairs(counters) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do lines[#lines + 1] = ("%8d    %s"):format(counters[name], name) end
  ShowReport("runtime", "/fffperf on | off | reset | /fffperf to refresh", table.concat(lines, "\n"))
end

Addon:RegisterChatCommand("fffperf", function(input)
  local command = input:lower():match("^%s*(.-)%s*$")
  if command == "on" or command == "reset" then
    timers, counters = {}, {}
    if command == "on" then addonTable.Perf = Perf end
    Addon:Print(addonTable.Perf and "Recording performance. Use /fffperf for results." or "Performance counters cleared.")
  elseif command == "off" then
    addonTable.Perf = nil
    Report()
  elseif command == "" then
    Report()
  else
    Addon:Print("Use /fffperf on, off, reset, or /fffperf for results.")
  end
end)
