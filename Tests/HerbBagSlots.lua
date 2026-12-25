local H = ...
-- Backpack, four 12-slot bags, a 26-slot herb bag and an accessible bank bag.
local original,quotes=C_Container,Auctionator
local bags,total=NUM_BAG_SLOTS,NUM_TOTAL_EQUIPPED_BAG_SLOTS
local slots={[0]={},{},{},{},{},{},{{isBound=false,itemID=13468,stackCount=20}}}
local capacity={[0]=16,12,12,12,12,26,12}
local function add(bag,id,n)
  while n>0 do
    if #slots[bag]==capacity[bag] then bag=bag+1 end
    table.insert(slots[bag],{isBound=false,itemID=id,stackCount=math.min(n,20)})
    n=n-20
  end
  return bag
end
local bag=0
for _,stack in ipairs({{8838,40},{13463,307},{13464,140},{13465,162},{13466,533},{13468,6},{249274,40}}) do
  bag=add(bag,stack[1],stack[2])
end
add(5,2447,4); add(5,8836,265); add(5,8838,112); add(5,249424,23)
local prices={[2447]=17,[8836]=2455,[8838]=1300,[13463]=5589,[13464]=1711,[13465]=529,
  [13466]=1999,[13468]=70990,[249274]=279,[249424]=815}
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
NUM_BAG_SLOTS,NUM_TOTAL_EQUIPPED_BAG_SLOTS=4,5
C_Container={GetContainerNumSlots=function(b) return capacity[b] end,
  GetContainerNumFreeSlots=function(b) return capacity[b]-#slots[b],b==5 and 32 or 0 end,
  GetContainerItemInfo=function(b,s) return slots[b][s] end}
local tracker={panel={},counts={},cash=0}
local function check()
  local value,unknown,free=H.RefreshValues(tracker,false)
  local count=0
  for _,n in pairs(tracker.bagCounts) do count=count+n end
  assert(value==4410616 and not unknown and count==1632 and free==3,'Include the 404 herbs in bag 5 but not the bank')
  assert(tracker.bagCounts[8838]==152 and tracker.bagCounts[249424]==23 and tracker.bagCounts[13468]==6)
end
check()
slots[0][1],slots[5][1]=slots[5][1],slots[0][1]
check()
-- A market notification must preserve the pending quantity until item data arrives.
local info,request=C_Item.GetItemInfo,C_Item.RequestLoadItemDataByID
C_Item.GetItemInfo=function(id) if id~=13468 then return info(id) end end
C_Item.RequestLoadItemDataByID=function() end
for i=1,2 do
  local value,unknown=H.RefreshValues(tracker,false,true)
  assert(unknown and value==4410616-6*prices[13468] and tracker.bagCounts[13468]==-6)
end
C_Item.GetItemInfo,C_Item.RequestLoadItemDataByID=info,request
local value,unknown=H.RefreshValues(tracker,false,true)
assert(value==4410616 and not unknown and tracker.bagCounts[13468]==6)
C_Container,Auctionator=original,quotes
NUM_BAG_SLOTS,NUM_TOTAL_EQUIPPED_BAG_SLOTS=bags,total
