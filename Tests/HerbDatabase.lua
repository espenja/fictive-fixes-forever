local ns = ...
local H, addon = ns.Harvest, ns.Addon
local data, work = ns.Database, ns.Work
runWork()
ns.schema = 1
local sales = {profile={favorites={crafts={[1250790]=true},herbs={[13463]=true}},herbSort={sortKey='market',sortDescending=true}},sv={profiles={}}}
local modules={AlchemyProfits={db=sales},GearDeals={db={char={cart={}}}},WhisperCleanup={},HerbSession=H.module}
function addon:GetModule(key) return assert(modules[key]) end
function addon:IterateModules() return next,modules,nil end
local profile={modules={WhisperCleanup=true,HerbSession=true},herbSession={mode='mining',theme='forest'},
  herbPanel={lists={{name='Elixirs',id='one',itemIDs={},craftQuantities={[250341]=20}}}}}
addon.db.char={herbSessions={}}
addon.db.profile,addon.db.sv=profile,{profiles={Default=profile}}
local buttons, button = {}, H.UI.Button
function H.UI.Button(parent,text,...)
  local b = button(parent,text,...)
  buttons[text]=b
  return b
end
local w=addon.fffdata('')
H.UI.Button=button
local function click(name)
  local b=assert(buttons[name],name)
  b.scripts.OnClick(b)
  runWork()
end
runWork()
assert(w.description.text:find('Database v1') and w.description.text:find('sessions %(0%)'),w.status.text)
click('Validate')
assert(w.description.text:find('passed validation'),w.status.text)
click('Export lists')
local text = w.box:GetText()
assert(text:find('^FFF1:'),w.status.text)
click('Import'); w.box:SetText(text); click('Preview')
assert(w.description.text:find('Skip 1') and #profile.herbPanel.lists==1)
click('Apply import'); assert(#profile.herbPanel.lists==1)
profile.herbPanel.lists={}
click('Import'); w.box:SetText(text); click('Add chunk'); click('Preview')
assert(w.apply.shown and #profile.herbPanel.lists==0)
click('Apply import'); assert(profile.herbPanel.lists[1].craftQuantities[250341]==20)
click('Import'); w.box:SetText(text:sub(1,-3)); click('Preview')
assert(not w.apply.shown and #profile.herbPanel.lists==1)
for i=1,350 do profile.herbPanel.lists[i+1]={name='List '..i,id='list-'..i,itemIDs={13463}} end
click('Export settings')
local parts=w.pages
assert(#parts>1 and w.nextPage.shown,w.status.text)
click('Next'); assert(w.box:GetText()==parts[2])
click('Import')
for _,part in ipairs(parts) do w.box:SetText(part); click('Add chunk') end
click('Preview'); assert(w.apply.shown and not addon.db.sv.profiles['Imported 1'],w.status.text)
click('Apply import')
local saved = assert(addon.db.sv.profiles['Imported 1'],w.status.text)
assert(addon.db.profile==profile and not saved.modules.WhisperCleanup and saved.herbSession.mode=='mining')
assert(#saved.herbPanel.lists==351 and sales.sv.profiles['Imported 1'].favorites.crafts[1250790])
local function noop() end
local bad=H.Transfer.Encode({kind='lists',version=1,lists={{id='x',name='Bad',itemIDs={},craftQuantities={[250341]=-1}}}})
assert(not pcall(data.Preview,bad,noop) and #profile.herbPanel.lists==351)
click('Rebuild indexes'); assert(w.repair and not H.Storage.busy)
w:Hide(); assert(not w.plan and not w.pages and not w.repair)
addon.fffdata(''); w:Hide(); runWork()
assert(not work:Busy(w,'data') and not w.pages and not w.box.shown)
print('Database overview, validation, chunked backup, previews, profile isolation and cancellation passed.')
