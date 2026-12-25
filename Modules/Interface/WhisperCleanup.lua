-- WhisperMessenger has no public delete API. Change its saved table at logout,
-- not while its window and runtime indexes are using the conversation records.
local _, addonTable = ...
local Addon = addonTable.Addon
local Module = Addon:NewModule("WhisperCleanup")
Module.displayName = "WhisperMessenger cleanup"
Module.description = "Permanently delete WhisperMessenger conversations below the message minimum at logout or reload, including pinned and unread chats."

local function GetMinimum()
  return Addon.db.profile.whisperCleanupMinMessages
end

local function Conversations()
  if not C_AddOns.IsAddOnLoaded("WhisperMessenger") then return end
  local db = WhisperMessengerDB
  if type(db) == "table" and db.schemaVersion == 8 and type(db.conversations) == "table" then return db end
end

local function BelowMinimum(record, minimum)
  return type(record) == "table" and type(record.messages) == "table" and #record.messages < minimum
end

local function Preview()
  local db = Conversations()
  if not db then return Addon:Print("WhisperMessenger history is unavailable or unsupported.") end
  local minimum, count = GetMinimum(), 0
  for _, record in pairs(db.conversations) do
    if BelowMinimum(record, minimum) then count = count + 1 end
  end
  Addon:Print(("Whisper cleanup: %d conversations below %d messages, including pinned and unread chats. Nothing deleted."):format(count, minimum))
end

Module.options = {
  type = "group", name = "History", inline = true,
  args = {
    minimum = {
      type = "range", name = "Minimum messages to keep a chat",
      desc = "Permanently delete chats with fewer messages at logout or reload, including pinned and unread chats. Set to 0 to keep all chats.",
      min = 0, max = 100, step = 1, width = "full", order = 1,
      get = GetMinimum,
      set = function(_, value) Addon.db.profile.whisperCleanupMinMessages = value end,
    },
    preview = {type = "execute", name = "Preview cleanup", order = 2, func = Preview},
  },
}

local function ApplyCleanup()
  local db = Conversations()
  if not db then return end

  local minimum = GetMinimum()
  if minimum == 0 then return end
  local removed
  for key, record in pairs(db.conversations) do
    if BelowMinimum(record, minimum) then
      db.conversations[key] = nil
      removed = removed or {}
      removed[key] = true
    end
  end
  if not removed then return end

  local character = WhisperMessengerCharacterDB
  if type(character) == "table" and removed[character.activeConversationKey] then
    character.activeConversationKey = nil
  end
  if type(db.mergedCharacters) == "table" then
    for key, merge in pairs(db.mergedCharacters) do
      if type(merge) == "table" and removed[merge.bnetKey] then db.mergedCharacters[key] = nil end
    end
  end
end

function Module:OnEnable()
  self:RegisterEvent("PLAYER_LOGOUT", ApplyCleanup)
end

function Module:OnDisable()
  self:UnregisterEvent("PLAYER_LOGOUT")
end

if addonTable.Startup then addonTable.Startup.EndFileGroup("WhisperCleanup") end
