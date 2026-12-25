-- Sample startup without resetting the shared timer or forcing garbage collection.
local addonName, addonTable = ...
local Now = GetTimePreciseSec and function() return GetTimePreciseSec() * 1000 end or debugprofilestop
local function Heap() return collectgarbage("count") end
local fileRows, initRows, enableRows, loadGap = {}, {}, {}, {}
local startedAt, startedHeap = Now(), Heap()
local Startup = {}
addonTable.Startup = Startup

local function Record(rows, name, beforeTime, beforeHeap)
  rows[#rows + 1] = {name = name, ms = Now() - beforeTime, kib = Heap() - beforeHeap}
end

function Startup.EndFileGroup(name)
  Record(fileRows, name, startedAt, startedHeap)
  startedAt, startedHeap = Now(), Heap()
end

local startupEnded
local function FinishCallback(rows, name, beforeTime, beforeHeap, ...)
  Record(rows, name, beforeTime, beforeHeap)
  return ...
end

local function Wrap(owner, method, rows, name)
  local callback = owner[method]
  if not callback then return end
  owner[method] = function(self, ...)
    owner[method] = callback
    if startupEnded then return callback(self, ...) end
    return FinishCallback(rows, name, Now(), Heap(), callback(self, ...))
  end
end

local function WatchEnables(addon)
  for name, module in addon:IterateModules() do
    if module:IsEnabled() then Wrap(module, "OnEnable", enableRows, name) end
  end
end

local function AddSection(lines, title, rows, sortKey)
  lines[#lines + 1] = ""
  lines[#lines + 1] = title
  table.sort(rows, function(a, b)
    if a[sortKey] == b[sortKey] then return a.name < b.name end
    return a[sortKey] > b[sortKey]
  end)
  if #rows == 0 then lines[#lines + 1] = "  No samples" end
  for _, row in ipairs(rows) do
    lines[#lines + 1] = ("  %8.2f ms   %+10.1f KiB   %s"):format(row.ms, row.kib, row.name)
  end
end

local function Report(byMemory)
  local sortKey = byMemory and "kib" or "ms"
  local lines = {
    addonName .. " startup | " .. (byMemory and "sorted by heap change" or "sorted by time"),
    "Memory is the signed change in the shared Lua heap, not retained memory.",
    "The report does not force garbage collection. Later events and timers are not measured.",
  }
  AddSection(lines, "File loading", fileRows, sortKey)
  AddSection(lines, "Between file loading and addon initialization", loadGap, sortKey)
  AddSection(lines, "OnInitialize", initRows, sortKey)
  AddSection(lines, "OnEnable (enabled modules only)", enableRows, sortKey)
  return table.concat(lines, "\n")
end

local window, editor
local function ShowReport(title, help, text)
  if not window then
    local gui = LibStub("AceGUI-3.0")
    window = gui:Create("Frame")
    window:SetLayout("Fill")
    window:SetWidth(680)
    window:SetHeight(470)
    window:SetCallback("OnClose", function(widget)
      window, editor = nil, nil
      gui:Release(widget)
    end)
    editor = gui:Create("MultiLineEditBox")
    editor:SetLabel("Press Ctrl+C to copy the report")
    editor:DisableButton(true)
    window:AddChild(editor)
  end
  window:SetTitle(addonName .. " " .. title)
  window:SetStatusText(help)
  window:Show()
  editor:SetText(text)
  editor:SetFocus()
  editor:SetCursorPosition(0)
  editor:HighlightText()
end

Startup.ShowReport = ShowReport

function Startup.FinishFiles(addon)
  local beforeTime, beforeHeap
  local initialize = addon.OnInitialize
  addon.OnInitialize = function(self)
    self.OnInitialize = initialize
    Record(loadGap, "Saved variables and load event dispatch", beforeTime, beforeHeap)
    FinishCallback(initRows, "Core", Now(), Heap(), initialize(self))
    WatchEnables(self)
  end
  for name, module in addon:IterateModules() do Wrap(module, "OnInitialize", initRows, name) end
  addon:RegisterChatCommand("fffstartup", function(input)
    ShowReport("startup", "/fffstartup for time | /fffstartup memory for heap change", Report(input:match("^%s*memory%s*$") ~= nil))
  end)
  addon:RegisterEvent("PLAYER_ENTERING_WORLD", function()
    startupEnded = true
    addon:UnregisterEvent("PLAYER_ENTERING_WORLD")
  end)
  addonTable.Startup = nil
  beforeTime, beforeHeap = Now(), Heap()
end
