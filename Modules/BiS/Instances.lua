-- Map guide sources to journal categories, instances and encounters.
local _, addonTable = ...
local BiS = addonTable.BiS

-- Both guides use wing names, while GetInstanceInfo usually names the whole instance.
local locations = {
  "Alcaz Prison", "Blackmaw Hold", "Blackrock Depths", "Blackrock Spire", "Dire Maul",
  "Gnomeregan", "Krol'dok Stronghold", "Maraudon", "Razorfen Downs", "Scarlet Monastery",
  "Scholomance", "Shaper's Terrace", "Stratholme", "Sunken Temple", "The Drowned City", "Zul'Farrak",
  "Hyjal Summit", "Onyxia's Lair", "The Barrow Deeps",
}
local raids = {["Hyjal Summit"] = true, ["Onyxia's Lair"] = true, ["The Barrow Deeps"] = true}
local names = {["Temple of Atal'Hakkar"] = "Sunken Temple"}
for _, name in ipairs(locations) do names[name:gsub("^The ", "")] = name end

local function InstanceName(label)
  if not label then return end
  local name = label:gsub("’", "'"):gsub("^The ", ""):gsub("[,:(].*", ""):gsub("%s+$", "")
  if name:find("Blackrock Spire", 1, true) then return "Blackrock Spire" end
  if name:match("^Dire Maul") then return "Dire Maul" end
  if name:match("^Stratholme") then return "Stratholme" end
  if name:match("^Scarlet Monastery") then return "Scarlet Monastery" end
  return names[name]
end

local function CurrentInstance()
  if not GetInstanceInfo then return end
  local name, kind = GetInstanceInfo()
  if kind == "party" or kind == "raid" then return InstanceName(name) end
end

local professions = {
  Blacksmithing = true, Leatherworking = true, Enchanting = true, Engineering = true,
  Tailoring = true, Alchemy = true,
}

local function Category(kind, zone, instructions)
  local key = kind:lower()
  if key:find("quest", 1, true) then return "Quests" end
  if professions[kind] or key:find("craft", 1, true) then return "Crafting" end
  if key:find("reputation", 1, true) or (kind == "PvP vendor" and
      (instructions:find("Friendly") or instructions:find("Honored") or instructions:find("Revered") or instructions:find("Exalted"))) then
    return "Reputation"
  end
  if key:find("vendor", 1, true) or key:find("undermine real", 1, true) or key:find("pvp", 1, true) then return "Vendors" end
  if zone then return raids[zone] and "Raids" or "Dungeons" end
  return "Other"
end

local function Encounter(kind, instructions, info)
  if kind:lower():find("trash", 1, true) or kind == "Zone drop" then return "Trash" end
  if kind == "Tribute chest" then return "Gordok Tribute" end
  -- WoWTBC stores encounter and location separately. Wowhead often adds directions
  -- after the encounter name. Keep disputed and reported sources marked as such.
  if info and info[2] and info[2] ~= "" and info[2] ~= "Unknown" and not instructions:find("WoWTBC", 1, true) then
    return info[2]
  end
  local boss = instructions:match("^[^;:\n]+") or instructions
  return (boss:gsub("%.$", ""):gsub("^Method lists (.+)$", "%1 (reported)"))
end

local function Source(entry)
  local route, info = entry.acquisition, entry.wowtbc
  local title = route.title
  local kind, location = title:match("^(.-)%s+·%s+(.+)$")
  kind = kind or title
  local zone = InstanceName(location)
  local tbcZone = info and InstanceName(info[3])
  if not zone and (kind == "Wowhead source" or not location or kind == "Dungeon drop") then
    zone = tbcZone
    if zone then location = info[3] end
  end
  if kind == "Wowhead source" and info and info[3] then kind = info[3] end
  local category = Category(kind, zone, route.instructions)
  local group = title
  if category == "Dungeons" or category == "Raids" then
    local boss = Encounter(kind, route.instructions, tbcZone == zone and info)
    local wing = location or zone
    if zone == "Blackrock Spire" or zone == "Dire Maul" or zone == "Stratholme" then
      group = wing .. "  ·  " .. boss
    else
      group = zone .. "  ·  " .. boss
    end
  elseif info and title == info[3] and info[2] ~= "" then
    group = title .. "  ·  " .. info[2]
  end
  return {entry = entry, category = category, zone = zone, group = group}
end

local function ByEncounter(a, b)
  if a.category ~= b.category then return a.category < b.category end
  if a.zone ~= b.zone then return (a.zone or "") < (b.zone or "") end
  if a.group ~= b.group then return a.group < b.group end
  if a.entry.slot ~= b.entry.slot then return a.entry.slot < b.entry.slot end
  return a.entry.item[2] < b.entry.item[2]
end

local function Sources(catalog)
  if catalog.sources then return catalog.sources end
  local sources = {}
  for _, slot in ipairs(catalog.slots) do
    for _, entry in ipairs(slot.all) do sources[#sources + 1] = Source(entry) end
  end
  table.sort(sources, ByEncounter)
  catalog.sources = sources
  return sources
end

BiS.Instances = {Sources = Sources, CurrentInstance = CurrentInstance}
