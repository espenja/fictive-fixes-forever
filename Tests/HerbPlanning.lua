local R, options, combined, update, builder = ...
local function point(x,y) return {x=x/3000,y=y/2000,map=17} end
local lane={point(400,800),point(1600,800)}
local sites={point(800,750),point(800,850),point(390,800),point(1651,800)}
local flags={}
local covered,distance=R.MeasureCoverage(sites,lane,3000,2000,50,flags)
assert(covered==3 and flags[1] and flags[2] and flags[3] and not flags[4])
assert(math.abs(distance-1200)<0.01,'A two-point route is one leg, not a round trip')
assert(R.MeasureCoverage(sites,lane,3000,2000,49)==1)
local triangle={point(300,800),point(800,1400),point(1300,800)}
assert(R.MeasureCoverage({point(800,800)},triangle,3000,2000,0)==1,'Include the closing edge')
assert(R.MeasureCoverage({point(300,800)},{triangle[1],triangle[1]},3000,2000,0)==1)
local zigzag={point(200,800),point(550,765),point(900,835),point(1200,765),point(1700,800),point(1000,835)}
local draft={map=17,color={1,1,1},name='Corridor',thickness=2,opacity=1}
local _,exact=R.MeasureCoverage(zigzag,zigzag,3000,2000,0)
for mode,radius in pairs({Conservative=50,Balanced=75,Aggressive=95,Custom=100}) do
  assert(R.Plan(draft,zigzag,mode,100))
  local n,yards=R.MeasureCoverage(zigzag,draft.points,3000,2000,radius)
  assert(n==#zigzag and yards<exact and #draft.points<#zigzag,mode)
  assert(zigzag[1].x==200/3000 and zigzag[2].y==765/2000)
end

do
  local zones = R.db.zoneBlocks
  R.db.zoneBlocks = zones or {}
  local old = R.db.zoneBlocks[17]
  local function cell(p)
    return math.floor(p.y*R.gridHeight)*R.gridWidth+math.floor(p.x*R.gridWidth)+1
  end
  local blockedSite, localSite = point(1500,1000), point(1250,1200)
  R.db.zoneBlocks[17] = {[cell(blockedSite)] = true}
  local crossing={map=17}
  assert(R.ClearPath(crossing,{point(1490,1000),point(1510,1000)}),
    'A short barrier must remain traversable around its free edge')
  local restricted={map=17,blocked={[cell(localSite)]=true}}
  local sites={point(1450,1000),blockedSite,point(1550,1000),point(1530,1080),
    point(1700,1000),point(1450,1200),localSite,point(1300,1200)}
  local planned,problem=R.Plan(restricted,sites,'Balanced',200)
  assert(planned,problem)
  assert(R.MeasureCoverage(sites,restricted.points,3000,2000,150)==#sites,
    'Keep full detection-range coverage after global and route-only detours')
  assert(R.ClearPath(restricted,restricted.points)==restricted.points,
    'Keep every planned leg clear of both masks')

  local wallWithGap={}
  for row=0,R.gridHeight-1 do
    if row~=math.floor(R.gridHeight/8) then wallWithGap[row*R.gridWidth+math.floor(R.gridWidth/2)+1]=true end
  end
  R.db.zoneBlocks[17]=wallWithGap
  local open={map=17,closed=false}
  local around=R.ClearPath(open,{point(1000,1000),point(2000,1000)})
  assert(around and R.ClearPath(open,around)==around,'Route through a narrow opening in a drawn barrier')

  local wall={}
  for row=0,R.gridHeight-1 do wall[row*R.gridWidth+math.floor(R.gridWidth/2)+1]=true end
  R.db.zoneBlocks[17]=wall
  assert(not R.Plan({map=17},{point(1490,1000),point(1510,1000)},'Exact',0),
    'Reject a path split by a continuous wall')
  R.db.zoneBlocks[17]=old
  if not zones then R.db.zoneBlocks=nil end
end
assert(not R.Plan(draft,zigzag,'Custom',0) and not R.Plan(draft,zigzag,'Balanced',501))
assert(not R.Plan(draft,zigzag,'Aggressive',-1) and not R.Plan(draft,zigzag,'Custom',2.5))
local screen=R.Preview(draft)
local controls=screen.planning
local band=screen.map.corridor
assert(controls.count.text:find('6 covered') and controls.count.text:find('100.0%%'))
assert(controls.exact.text:find('6 points') and controls.current.text:find('km') and controls.saved.text:find('shorter'))
assert(math.abs(band.caps[1].width-34)<0.01 and band.legs[1].shown and band.markers[6].shown)
controls.toggle.scripts.OnClick()
assert(not band.markers[1].shown and not band.legs[1].shown)
controls.toggle.scripts.OnClick()
local slider=controls.settings.slider
local cursor = GetCursorPosition
local mx = 42
function GetCursorPosition() return mx, 0 end
slider.scripts.OnMouseDown(slider)
assert(controls.settings.radius.text=='250')
mx=100
slider.scripts.OnUpdate(slider)
slider.scripts.OnMouseUp(slider)
GetCursorPosition = cursor
assert(controls.settings.radius.text=='500' and not slider.scripts.OnUpdate)
controls.settings.radius:SetText('1'); controls.settings.radius.scripts.OnTextChanged()
assert(not controls.count.text:find('0 missed') and math.abs(band.caps[1].width-0.34)<0.01)
controls.settings.mode.scripts.OnClick()
controls.rebuild.scripts.OnClick()
assert(#screen.points==6 and #draft.points<6 and screen.points[2].y==765/2000)
screen.undo.scripts.OnClick()
assert(#screen.points==#draft.points and controls.settings.mode.text=='Custom')
controls.settings.mode.scripts.OnClick(); controls.rebuild.scripts.OnClick(); screen.save.scripts.OnClick()
assert(draft.mode=='Exact' and #draft.points==6 and draft.points~=draft.spawns)
controls.settings:Set('Balanced',80)
controls.default.scripts.OnClick()
assert(R.DefaultPlan(17)=='Balanced' and options.detectionYards.get()==80)
R.ClosePreview()
local original=combined.spawns[1].x
combined.points[1].x=0.001
assert(update(combined) and combined.spawns[1].x==original and combined.mode=='Exact')
local generated=R.Generate(17,nil,nil,1)
assert(generated.mode=='Balanced' and generated.radius==80)
assert(R.MeasureCoverage(generated.spawns,generated.points,3000,2000,60)==#generated.spawns)
local duplicatePlan=R.Duplicate(generated)
assert(duplicatePlan.spawns~=generated.spawns and duplicatePlan.spawns[1]~=generated.spawns[1])
assert(update(duplicatePlan) and duplicatePlan.mode=='Balanced' and duplicatePlan.radius==80)
local copied=duplicatePlan.points
duplicatePlan.spawns,duplicatePlan.mode,duplicatePlan.radius=nil,nil,nil
R.Load()
assert(duplicatePlan.points==copied and duplicatePlan.spawns~=copied and duplicatePlan.legacy and duplicatePlan.mode=='Exact')
local mapAPI=C_Map
C_Map=nil
assert(R.DefaultPlan(1001)=='Exact')
local unknown={{x=0.1,y=0.2,map=1001},{x=0.6,y=0.7,map=1001}}
assert(R.Plan({map=1001},unknown,'Exact',0) and not R.Plan({map=1001},unknown,'Custom',80))
C_Map=mapAPI
R.Close(); R.CreateWindow()
assert(builder.planning.mode.text=='Balanced')
builder.planning.mode.scripts.OnClick(); builder.preview.scripts.OnClick()
assert(builder.draft.mode=='Aggressive' and #builder.draft.spawns==5, 'Keep the two locations from deleted sessions')
R.ClosePreview(); builder.cancel.scripts.OnClick()
options.detectionYards.set(nil,0)
