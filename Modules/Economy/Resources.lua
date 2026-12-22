-- Inventory describes what an item is. Only the gathering event tells us where it came from.
local _, addonTable = ...
local Resources = {}
addonTable.Resources = Resources

local herbs, minerals, processed = {}, {}, {}
local function Add(list, kind, ids)
  for _, id in ipairs(ids) do list[id] = kind end
end

-- Hyjal: Demonsage, Death Lotus, Marefoil. Scarce: Stranglevine, Frilled Lichen, Rosecap.
Add(herbs, "herb", {248821, 248822, 248823, 249274, 249399, 249424})
Add(herbs, "herbByproduct", {268415, 268416, 268417, 268418}) -- Herb seeds
Add(herbs, "herb", {765, 785, 2447, 2449, 2450, 2453, 3355, 3356, 3357, 3358, 3369, 3818, 3819, 3820, 3821,
  4625, 8831, 8836, 8838, 8839, 8845, 8846, 13463, 13464, 13465, 13466, 13467, 13468})
Add(herbs, "herbByproduct", {2452, 8153, 11514, 19726})
Add(minerals, "ore", {2770, 2771, 2772, 2775, 2776, 3858, 7911, 10620, 11370, 248815}) -- Includes Heavy Thorium
Add(minerals, "byproduct", {249391, 249425, 249426}) -- Pyrite, Bauxite, Pitchblende
Add(minerals, "ore", {3340, 4278, 5833}) -- Incendicite, Lesser Bloodstone, Indurium
Add(minerals, "byproduct", {22202, 22203, 7076}) -- Obsidian chunks
-- Special nodes in the client database. An item ID alone never creates a visit.
Add(herbs, "herb", {219399, 219444, 219454, 219514, 234012, 274979})
Add(minerals, "ore", {219401, 219486})
Add(minerals, "byproduct", {219445, 219515})
Add(minerals, "stone", {2835, 2836, 2838, 7912, 12365})
Add(minerals, "gem", {774, 818, 1206, 1210, 1529, 1705, 3864, 7909, 7910, 12361, 12363, 12364, 12799, 12800})
Add(minerals, "byproduct", {9262, 11382, 11513, 11754, 19774})
Add(processed, "processed", {2840, 2841, 2842, 3575, 3576, 3577, 3859, 3860, 6037, 11371, 12359, 12360,
  3470, 3478, 3486, 7966, 12644, 12655, 17771, 249726, 251290, 251291})

-- World object IDs, not item IDs. Keep alternate, starter and dungeon spawns.
-- https://www.wowhead.com/forever/objects/herbs and /objects/mineral-veins
local nodes = {}
Add(nodes, "herbs", {1617, 1618, 1619, 1620, 1621, 1622, 1623, 1624, 1628, 2041, 2042, 2043, 2044, 2045, 2046,
  2866, 3724, 3725, 3726, 3727, 3729, 3730, 13891, 141853, 142140, 142141, 142142, 142143, 142144, 142145,
  175566, 175928, 176583, 176584, 176586, 176587, 176588, 176589, 176636, 176637, 176638, 176639, 176640, 176641,
  176642, 176753, 180164, 180165, 180166, 180167, 180168, 439557, 439627, 439762, 439810, 566786, 566788,
  618987, 619105, 654624, 656160, 656161, 677486, 677487, 694732})
Add(nodes, "mining", {324, 1610, 1667, 1731, 1732, 1733, 1734, 1735, 2040, 2047, 2054, 2055, 2653, 3763, 3764,
  19903, 73940, 73941, 103711, 103713, 105569, 123309, 123310, 123848, 150079, 150080, 150081, 150082, 165658,
  175404, 176643, 176645, 177388, 180215, 181068, 181069, 181108, 181109, 439558, 439628, 439778, 439815,
  562111, 566779, 656332, 656333, 678004})

function Resources.NodeProfession(objectID) return nodes[objectID] end

-- These rare nodes can give both the ordinary herb and its rare counterpart.
-- Only use this pair after identifying the actual node, never from bag changes.
local pairsByNode = {
  [566786] = {[13465] = true, [248821] = true}, -- Demonsage
  [566788] = {[13463] = true, [248823] = true}, -- Marefoil
}
function Resources.NodePair(objectID) return pairsByNode[objectID] end

function Resources.Processed(id) return processed[id] ~= nil end

local function Learned()
  local db = addonTable.Addon.db
  return db and db.char and db.char.harvestResources
end

local function Metadata(id, class, subclass)
  if class and subclass then return class, subclass end
  local _, _, _, _, icon, itemClass, itemSubclass = C_Item.GetItemInfoInstant(id)
  return itemClass, itemSubclass, icon
end

local function Classify(id, profession, class, subclass)
  if processed[id] then return false end
  local known = profession == "mining" and minerals or herbs
  if known[id] then return known[id] end
  local learned = Learned()
  local origin = learned and learned[id]
  if origin == profession or origin == "both" then return "byproduct" end
  if minerals[id] or herbs[id] then return false end
  if not class or not subclass then return nil end
  if profession == "herbs" and class == 7 and subclass == 9 then return "herb" end
  return false
end

function Resources.Kind(id, profession, class, subclass)
  local c, s, icon = Metadata(id, class, subclass)
  return Classify(id, profession, c, s), icon
end

function Resources.IsHerb(id, class, subclass)
  local kind, icon = Resources.Kind(id, "herbs", class, subclass)
  if kind == nil then return nil, icon end
  return kind == "herb", icon
end

function Resources.Matches(id, mode, class, subclass)
  local c, s, icon = Metadata(id, class, subclass)
  if mode == "both" or mode == "all" then
    local herb, mineral = Classify(id, "herbs", c, s), Classify(id, "mining", c, s)
    if herb or mineral then return true, icon end
    if herb == nil or mineral == nil then return nil, icon end
    return false, icon
  end
  local kind = Classify(id, mode or "herbs", c, s)
  if kind == nil then return nil, icon end
  return not not kind, icon
end

-- Called only for a personal stack matched to a gather's GameObject loot slot.
function Resources.Learn(id, profession)
  if processed[id] then return false end
  local class, subclass = Metadata(id)
  local kind = Classify(id, profession, class, subclass)
  if kind then return true end
  if not class or not subclass then return nil end
  if class ~= 7 and class ~= 3 and class ~= 15 then return false end
  local char = addonTable.Addon.db.char
  char.harvestResources = char.harvestResources or {}
  local old = char.harvestResources[id]
  char.harvestResources[id] = old and old ~= profession and "both" or profession
  return true
end

function Resources.IDs(mode)
  local ids = {}
  if mode ~= "mining" then
    for id in pairs(herbs) do ids[id] = true end
  end
  if mode ~= "herbs" then for id in pairs(minerals) do ids[id] = true end end
  for id, origin in pairs(Learned() or {}) do
    if mode == "all" or mode == "both" or origin == "both" or mode == origin then ids[id] = true end
  end
  return ids
end
