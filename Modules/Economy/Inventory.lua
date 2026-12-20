-- Scan only equipped bags by default. Bank containers require an open personal bank.
local _, addonTable = ...
local P = addonTable.Pricing

function P.LastBag()
  return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS
end

local function ScanContainer(bag, callback, context)
  for slot = 1, C_Container.GetContainerNumSlots(bag) do
    local item = C_Container.GetContainerItemInfo(bag, slot)
    if item then
      local _, message = callback(context, item, bag, slot)
      if message then return nil, message end
    end
  end
  return true
end

function P.ScanBags(callback, context)
  for bag = 0, P.LastBag() do
    local ok, message = ScanContainer(bag, callback, context)
    if not ok then return nil, message end
  end
  return true
end

-- On clients with tabbed banks, only accept explicit personal tab IDs. Never walk into account storage.
function P.ScanBank(callback, context, tabbed)
  if not BankFrame or not BankFrame:IsShown() then return false end
  local indices = Enum and Enum.BagIndex
  if tabbed then
    local first = indices and indices.CharacterBankTab_1
    if not first or C_Container.GetContainerNumSlots(first) == 0 then return false end
    local tab = 1
    while indices["CharacterBankTab_" .. tab] do
      local ok, message = ScanContainer(indices["CharacterBankTab_" .. tab], callback, context)
      if not ok then return nil, message end
      tab = tab + 1
    end
    return true
  end
  local main = BANK_CONTAINER or (indices and indices.Bank)
  if not main or not NUM_BANKBAGSLOTS or C_Container.GetContainerNumSlots(main) == 0 then return false end
  local ok, message = ScanContainer(main, callback, context)
  if not ok then return nil, message end
  local first = (indices and indices.BankBag_1) or P.LastBag() + 1
  for bag = first, first + NUM_BANKBAGSLOTS - 1 do
    ok, message = ScanContainer(bag, callback, context)
    if not ok then return nil, message end
  end
  return true
end
