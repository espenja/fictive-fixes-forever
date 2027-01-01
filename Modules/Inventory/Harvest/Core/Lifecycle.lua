-- Own the tracker’s commands, event subscriptions and shutdown order.
local _, addonTable = ...
local H = addonTable.Harvest
local Module, Addon = H.module, addonTable.Addon
local profileEvents = {"OnProfileChanged", "OnProfileCopied", "OnProfileReset"}
local castEvents = {"UNIT_SPELLCAST_START", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED"}

local function OpenTracker(input)
  if input:match("^%s*miss%s*$") then return H.ShowGatherMiss() end
  if input:match("^%s*paintstats%s*$") then return H.MapPaint.PrintStats() end
  local name = input:match("^name%s+(.+)$")
  if name and Module.log then H.RenameSession(Module.log, name) end
  Module:Open()
end

local function LeaveWorld()
  H.MapPaint.BreakStroke()
  H.ClearGather(true)
  H.DismissStart()
  H.Insights.Stop()
  H.StopRoute(true)
end

local function Logout()
  H.ClearGather()
  H.Routes.ResetDiscoveryIndex()
  H.Insights.Stop()
  H.StopRoute()
  H.SaveLog()
end

local function WatchScans(self)
  local bus = Auctionator and Auctionator.EventBus
  if not bus or not bus.Register or not bus.Unregister then return end
  local full = Auctionator.FullScan and Auctionator.FullScan.Events
  local browse = Auctionator.IncrementalScan and Auctionator.IncrementalScan.Events
  local first, second = full and full.ScanComplete, browse and browse.ScanComplete
  if not first and not second then return end
  self.scanEvents = {first or second}
  if first and second and first ~= second then self.scanEvents[2] = second end
  self.scanBus = bus
  bus:Register(self, self.scanEvents)
end

function Module:ReceiveEvent()
  self:QueuePriceRefresh()
end

local function RegisterEvents(self)
  for _, event in ipairs(castEvents) do self:RegisterEvent(event, "OnCast") end
  self:RegisterEvent("PLAYER_DEAD", H.Insights.Death)
  self:RegisterEvent("PLAYER_FLAGS_CHANGED", "CheckPause")
  self:RegisterEvent("PLAYER_UPDATE_RESTING", "CheckPause")
  self:RegisterEvent("PLAYER_CONTROL_LOST", "CheckPause")
  self:RegisterEvent("PLAYER_CONTROL_GAINED", "CheckPause")
  self:RegisterEvent("PLAYER_STARTED_MOVING", H.GatherMoved)
  self:RegisterEvent("PLAYER_REGEN_DISABLED", H.Activity)
  self:RegisterEvent("PLAYER_REGEN_ENABLED", H.Activity)
  self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnCast")
  self:RegisterEvent("LOOT_READY", "OnLootOpened")
  self:RegisterEvent("LOOT_OPENED", "OnLootOpened")
  self:RegisterEvent("LOOT_CLOSED", "OnLootClosed")
  self:RegisterEvent("CHAT_MSG_LOOT", "OnLoot")
  self:RegisterEvent("CHAT_MSG_MONEY", "OnMoney")
  self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfo")
  self:RegisterEvent("QUEST_TURNED_IN", "OnQuest")
  self:RegisterEvent("BAG_UPDATE_DELAYED", "QueueBagRefresh")
  self:RegisterEvent("AUCTION_HOUSE_CLOSED", "QueuePriceRefresh")
  self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "OnWorld")
  self:RegisterEvent("ZONE_CHANGED", "CheckCity")
  self:RegisterEvent("ZONE_CHANGED_INDOORS", "CheckCity")
  self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnWorld")
  self:RegisterEvent("PLAYER_LEAVING_WORLD", LeaveWorld)
  self:RegisterEvent("PLAYER_LOGOUT", Logout)
  for _, event in ipairs(profileEvents) do Addon.db.RegisterCallback(self, event, "ProfileChanged") end
end

function Module:OnEnable()
  local ok, problem = H.LoadLog()
  self.loadProblem = problem
  if not ok then
    Addon:Print("Harvest paused to protect your history: " .. problem .. ". Use /fffdata to check your data.")
    return
  end
  self.mode = H.Mode()
  self.allLoot = self.mode == "all"
  H.Routes.Load()
  if not self.panel then self:CreatePanel() end
  self.patterns, self.notices = H.LootPatterns(), self.notices or {}
  H.InitGather()
  H.ResetGoal()
  H.Filter()
  self:ProfileChanged()
  H.MapReminders.Enable()
  H.UpdateCityPrompt()
  H.RestoreGuide()
  H.Storage.Optimize()
  H.Routes.WarmResourceCatalog()

  Addon:RegisterChatCommand("fffharvest", OpenTracker)
  Addon:RegisterChatCommand("fffroutes", H.Routes.Open)
  Addon:RegisterChatCommand("fffinsights", H.Insights.Open)
  RegisterEvents(self)
  WatchScans(self)
end

function Module:OnDisable()
  if self.loadProblem then return end
  H.MapReminders.Disable()
  H.ShowHerbRange(false)
  if self.scanBus then
    self.scanBus:Unregister(self, self.scanEvents)
    self.scanBus, self.scanEvents = nil, nil
  end
  self:UnregisterAllEvents()
  for _, event in ipairs(profileEvents) do Addon.db.UnregisterCallback(self, event) end
  Addon:UnregisterChatCommand("fffharvest")
  Addon:UnregisterChatCommand("fffroutes")
  Addon:UnregisterChatCommand("fffinsights")

  -- Stop sampling before releasing the active log. Disabling is not a reset.
  H.Storage.Stop()
  H.CloseSession()
  self.dungeon = nil
  self:CancelTrackerRefresh()
  H.Routes.ResetDiscoveryIndex()
  H.StopGuide()
  H.Routes.ClosePreview()
  H.Routes.CloseCalibration()
  H.Routes.CloseBuilder()
  H.Routes.CloseQuickRoutes()
  H.Routes.CloseTools()
  H.Routes.Close()
  for _, route in ipairs(H.Routes.items) do addonTable.Work:Cancel(route, "baseSites") end
  H.Insights.Close()
  H.CloseRecap()
  if self.playback then self.playback:Hide() end
  self.panel:Hide()
  for _, row in ipairs(self.notices) do row:Hide() end
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("HerbSession") end
