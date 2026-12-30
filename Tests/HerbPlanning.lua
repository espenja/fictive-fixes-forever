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
do
  -- This order crosses the return leg. A reset must ignore both the saved
  -- waypoint order and the order in which the locations were discovered.
  local corners={point(300,300),point(2300,300),point(300,1500),point(2300,1500)}
  corners[1].profession='mining'
  local loop=assert(R.Plan({map=17},corners,'Exact',0))
  local hits,perimeter=R.MeasureCoverage(corners,loop.points,3000,2000,0)
  assert(loop.closed and hits==4 and #loop.points==4 and math.abs(perimeter-6400)<0.001,
    'Exact must visit each corner without crossing the return leg')
  assert(corners[3].x==0.1 and corners[3].y==0.75 and not loop.points[1].profession,
    'Loop ordering must not reorder or retag known nodes')
  local previous=perimeter
  for _,radius in ipairs({50,150,300}) do
    assert(R.Plan(loop,corners,'Custom',radius))
    local count,length=R.MeasureCoverage(corners,loop.points,3000,2000,radius)
    assert(count==4 and loop.closed and length<previous,'Larger ranges should cut the corners further')
    for _,turn in ipairs(loop.points) do
      for _,node in ipairs(corners) do
        assert(turn.x~=node.x or turn.y~=node.y,'Discovery turns should not visit the original corners')
      end
    end
    previous=length
  end
end
-- Fold the middle of the southern leg back toward the north. The northern
-- segment already detects the interior site; neither of its endpoints does.
do
  local ring={point(300,400),point(2400,400),point(2400,1500),point(950,560),point(1750,560),point(300,1500)}
  local field={ring[1],ring[2],ring[3],ring[6],point(1350,520),point(1250,1500)}
  -- Add a short southern leg to keep the starting path fully covered.
  table.insert(ring,4,point(1300,1500))
  local function refine(path,resources,radius,mask)
    local before,d=R.MeasureCoverage(resources,path,3000,2000,radius)
    assert(before==#resources)
    local result=R.RefineLoop(resources,path,3000,2000,radius,mask,d)
    local after,length=R.MeasureCoverage(resources,result,3000,2000,radius)
    assert(after==before and length<=d,'No turn change may lose a target or increase distance')
    return result,d-length
  end
  for _,radius in ipairs({127.5,170}) do
    for start=1,#ring do
      local path={}
      for i=1,#ring do path[i]=ring[(start+i-2)%#ring+1] end
      local result,saved=refine(path,field,radius)
      assert(#result==4 and saved>1200,'Remove the entire fold, including across the closing edge')
    end
  end
  local safe=assert(R.CoverAllPath({map=17,closed=true,manualPoints=true},field,'Custom',170,ring))
  for i,p in ipairs(ring) do assert(safe[i].x==p.x and safe[i].y==p.y,'Keep manually placed bends') end
  local left,right=point(400,600),point(2300,600)
  local bottom=point(1300,1700)
  local curved={left,right,bottom}
  local refined,saved=refine(curved,curved,170)
  assert(saved>100 and #refined==3 and bottom.y==0.85,'Shorten turns without moving the resource locations')
  local area={map=17,blocked={}}
  local around={point(400,600),point(1300,300),point(2300,600),point(2200,1700),point(400,1700)}
  local center=point(1300,600)
  area.blocked[math.floor(center.y*R.gridHeight)*R.gridWidth+math.floor(center.x*R.gridWidth)+1]=true
  assert(not R.ClearSegment(area,around[1],around[3]))
  local clear=refine(around,{around[1],around[3],around[4],around[5]},170,area)
  for i,p in ipairs(clear) do assert(R.ClearSegment(area,p,clear[i%#clear+1]),'Keep detours around painted cells') end
  for mode,radius in pairs({Custom=170,Balanced=127.5,Aggressive=161.5}) do
    local planned=assert(R.Plan({map=17},field,mode,170))
    assert(R.MeasureCoverage(field,planned.points,3000,2000,radius)==#field,mode)
  end
end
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
  local targets=R.CoverageLocations(restricted)
  assert(#targets==6 and #restricted.spawns==8 and R.MeasureCoverage(targets,restricted.points,3000,2000,150)==6,
    'Keep discoveries but omit both types of painted sites from coverage')
  for _, ignore in ipairs({false,true}) do
    local clean={point(800,800),point(1800,800)}
    local catalog={clean[1],blockedSite,localSite,clean[2]}
    local mask={map=17,blocked=restricted.blocked,ignoreUnreachable=ignore}
    assert(R.Plan(mask,catalog,'Custom',225))
    local reference=assert(R.Plan({map=17,blocked=restricted.blocked,ignoreUnreachable=ignore},clean,'Custom',225))
    for i,p in ipairs(reference.points) do
      assert(mask.points[i].x==p.x and mask.points[i].y==p.y,'A blocked site within detection range must not pull the path toward it')
    end
    assert(#mask.points==#reference.points and #R.CoverageLocations(mask)==2)
    assert(R.Plan(mask,catalog,'Exact',0) and #mask.points==2)
    assert(not R.Plan(mask,{blockedSite,localSite},'Exact',0),'No targets remain when all sites are painted')
    mask.blocked=nil
    assert(#R.CoverageLocations(mask)==3,'Erase a route block to restore its site, keeping zone blocks')
  end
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
  -- The points on the left are exactly on grid lines. They are not painted.
  local wide={}
  for row=0,R.gridHeight-1 do
    for col=R.gridWidth/2,R.gridWidth-1 do wide[row*R.gridWidth+col+1]=true end
  end
  R.db.zoneBlocks[17]=nil
  local section={map=17,blocked=wide,ignoreUnreachable=true,color=draft.color,opacity=1,thickness=2}
  local resource={point(375,500),point(2300,650),point(1125,1500),point(750,1000)}
  assert(R.Plan(section,resource,'Exact',0))
  assert(#section.points==3 and #R.CoverageLocations(section)==3 and #section.spawns==4,
    'Do not ignore clear Exact stops on cell boundaries')
  assert(R.Plan(section,resource,'Custom',120))
  assert(not section.closed and #section.points==2 and R.ClearPath(section,section.points)==section.points)
  assert(R.MeasureCoverage(resource,section.points,3000,2000,120)==3,
    'A single clear leg should cover the near side of a wide block')
  for _,turn in ipairs(section.points) do
    assert(math.abs(turn.x-0.25)*3000>120,'The middle node should be found along the leg, not at a turn')
  end
  section.name,section.blocked='Across the wall',wall
  resource[5]=point(1500,1000)
  assert(R.Plan(section,resource,'Custom',120))
  local preview=R.Preview(section)
  local panel=preview.planning
  local extra=preview.extraMarkers
  assert(extra.used==2 and extra[1].red==1 and extra[1].green==0.52 and extra[2].red==0.72)
  assert(panel.note.text:find('1 blocked') and panel.note.text:find('1 unreachable') and preview.sites.used==5)
  local counts=panel.count.text
  panel.ignoredToggle.scripts.OnClick()
  assert(extra.used==0 and preview.sites.used==3 and panel.count.text==counts)
  panel.ignoredToggle.scripts.OnClick()
  assert(extra.used==2 and panel.count.text==counts)
  R.ClosePreview()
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
assert(math.abs(band.caps[1].width-screen.map.width*200/3000)<0.01 and band.legs[1].shown and band.markers[6].shown)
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
assert(not controls.count.text:find('0 missed') and math.abs(band.caps[1].width-screen.map.width*2/3000)<0.01)
controls.settings.mode.scripts.OnClick()
controls.rebuild.scripts.OnClick()
assert(#screen.points==6 and #draft.points<6 and R.MeasureCoverage(zigzag,screen.points,3000,2000,0)==#zigzag)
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
local generated=R.Generate(17,nil,1)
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
builder.preview.scripts.OnClick()
assert(builder.draft.mode=='Balanced' and #builder.draft.spawns==5, 'Keep the two locations from deleted sessions')
R.ClosePreview(); builder.cancel.scripts.OnClick()
options.detectionYards.set(nil,0)
