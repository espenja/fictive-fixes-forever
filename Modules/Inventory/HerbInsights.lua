local _, addonTable = ...
local H = addonTable.Harvest
local M, I, UI = H.module, H.Insights, H.UI
local tabs = {"Best zones", "Schedule", "Live", "Competition", "Activity", "Sites", "Prices", "Data"}
local days = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}
local descriptions = {
  ["Best zones"] = "Comparable server hours and days. Estimates use current quotes, not a promise of future yields.",
  Schedule = "Rates use observed time, including time with no finds. Click Group to change the breakdown.",
  Live = "Current session versus earlier observations. Refresh for the latest comparison.",
  Competition = "Sightings depend on visible units and nameplate settings. They are not a population census.",
  Activity = "Outdoor activity while the tracker was running. Dry travel starts 90 seconds after a find.",
  Sites = "A pass without a gather does not prove a node was absent. Revisit times are not respawn timers.",
  Prices = "Saved Auctionator quotes for herbs gathered during a session. These are not completed sales.",
  Data = "Recording controls are in Harvest options > Data & Privacy. Only this character's observations are listed."
}
local rowsPerPage = 8
local window
local function Storage(value)
  if type(value) ~= "table" then return #tostring(value) + 3 end
  local bytes = 2
  for k, v in pairs(value) do bytes = bytes + #tostring(k) + 4 + Storage(v) end
  return bytes
end

local function DataRows()
  local buckets, locations, visits, prices, bytes = 0, 0, 0, 0, 0
  for _, log in ipairs(M.sessions) do
    buckets = buckets + (log.observations and #log.observations or 0)
    visits = visits + (log.sites and #log.sites or 0)
    prices = prices + (log.quotes and #log.quotes or 0)
    bytes = bytes + Storage(log.observations or {}) + Storage(log.sites or {}) + Storage(log.quotes or {})
    for _, e in ipairs(log.pickups) do
      if e.location then locations = locations + 1; bytes = bytes + Storage(e.location) + 12 end
      if e.serverAt then bytes = bytes + 96 + #(e.subzone or "") + #(e.routeTag or "") end
    end
  end
  local retention = H.settings().observationDays or 90
  return {
    {left = "Estimated observation storage", right = ("%.1f KiB"):format(bytes / 1024), detail = "Excludes original pickups, movement recordings and saved routes."},
    {left = "Retention", right = retention == 0 and "Until cleared" or retention .. " days", detail = "Older observations expire on loading and on new farming days."},
    {left = "Time and location summaries", right = buckets, detail = "Summaries group up to five minutes in the same part of a zone."},
    {left = "Persistent herb coordinates", right = locations, detail = "Separate from route recordings. No other players’ coordinates are saved."},
    {left = "Known-site passes", right = visits, detail = "Only observed visits can contribute to availability estimates."},
    {left = "Price snapshots", right = prices, detail = "Collected every 30 minutes during active outdoor sessions."},
    {left = "Anonymous encounter recording", right = I.Enabled("players") and "Enabled" or "Off", detail = "No player names or identifiers are saved. Disabled periods have no encounter estimate."},
  }
end

local function Activity(filter)
  local totals = {}
  I.Each(function(b)
    if not I.Match(b, filter) or not b.active then return end
    local t = totals[b.zone]
    if not t then t = {}; totals[b.zone] = t end
    for key, value in pairs(b) do
      if type(value) == "number" then t[key] = (t[key] or 0) + value end
    end
  end)
  local rows = {}
  for zone, t in pairs(totals) do
    rows[#rows + 1] = {left = zone, right = H.Clock(t.active), detail = ("Moving %s   ·   Mounted %s   ·   %.1f yd/s moving   ·   Dry %s"):format(
      H.Clock(t.moving or 0), H.Clock(t.mounted or 0), (t.yards or 0) / math.max(1,t.moving or 0), H.Clock(t.dry or 0))}
    rows[#rows + 1] = {left = "Gathering and combat", right = (t.deaths or 0) .. " deaths", detail = ("%d attempts   ·   %d failed or interrupted   ·   %d nodes   ·   Combat %s"):format(
      t.attempts or 0, t.failed or 0, t.nodes, H.Clock(t.combat or 0))}
  end
  return rows
end

local function Prices(filter, names)
  local rows = {}
  for i = #M.sessions, 1, -1 do
    local quotes = M.sessions[i].quotes
    if quotes then
      for j = #quotes, 1, -1 do
        local snapshot = quotes[j]
        if I.Match(snapshot, filter) then
          for id, value in pairs(snapshot.prices) do
            if not filter.herb or id == filter.herb then
              local current = H.Price(id)
              rows[#rows + 1] = {left = names[id] or ("Item " .. id), right = H.Money(value),
                detail = ("%08d %02d:00 server hour  ·  %s  ·  Current: %s"):format(snapshot.date, snapshot.hour, snapshot.zone, current and H.Money(current) or "No quote")}
            end
          end
        end
      end
    end
  end
  return rows
end

local function Reports(w)
  local f = w.filter
  f.now = I.Server()
  if w.tab == "Data" then return DataRows() end
  if w.tab == "Activity" then return Activity(f) end
  if w.tab == "Prices" then return Prices(f,w.names) end
  if w.tab == "Sites" then return I.SiteRows(f) end
  return I.IntelRows(w.tab,f)
end

local function Draw(w, refresh)
  if refresh then w.results = Reports(w) end
  local pages = math.max(1, math.ceil(#w.results / rowsPerPage))
  w.page = math.max(1,math.min(w.page,pages))
  w.pageText:SetText(w.page .. " / " .. pages)
  w.description:SetText(descriptions[w.tab])
  w.clear:SetShown(w.tab == "Data")
  w.clear:SetText(w.confirm and "Confirm clear" or "Clear observations")
  if w.confirm then w.description:SetText("Clear all Insights data? Pickups, routes and movement recordings will remain. Click again to confirm.") end
  w.empty:SetShown(#w.results == 0)
  for i, row in ipairs(w.rows) do
    local result = w.results[(w.page - 1) * rowsPerPage + i]
    row:SetShown(result ~= nil)
    if result then
      row.left:SetText(result.left)
      row.right:SetText(tostring(result.right))
      row.detail:SetText(result.detail)
    end
  end
  for key, control in pairs(w.filters) do
    local v = w.filter[key]
    local text = v and (control.labels[v] or tostring(v)) or "All"
    control.button:SetText(control.title .. ": " .. text)
    control.button:SetShown(w.tab ~= "Data" and (key ~= "group" or w.tab == "Schedule" or w.tab == "Competition") and (key ~= "herb" or w.tab ~= "Activity"))
  end
  w.reset:SetShown(w.tab ~= "Data")
end

local function CollectChoices(w)
  local sets = {zone={},sub={},route={},herb={}}
  w.names = {}
  I.Each(function(b)
    for key, set in pairs(sets) do if b[key] then set[b[key]] = true end end
  end)
  for _, log in ipairs(M.sessions) do
    for _, e in ipairs(log.pickups) do
      if e.gathered then w.names[e.id] = e.name; sets.herb[e.id] = true end
    end
  end
  for key, set in pairs(sets) do
    local c = w.filters[key]
    c.values = {false}
    for value in pairs(set) do c.values[#c.values+1] = value end
    if key == "herb" then c.labels = w.names end
    table.sort(c.values, function(a,b) return b and (not a or (c.labels[a] or a) < (c.labels[b] or b)) end)
  end
end

local function Filter(w, key, title, x, y, values, labels)
  local c = {values=values,labels=labels or {},title=title}
  w.filters[key] = c
  local function Next(step)
    local selected = w.filter[key] or false
    for i,v in ipairs(c.values) do
      if v == selected then
        w.filter[key] = c.values[(i-1+step)%#c.values+1] or nil
        break
      end
    end
    w.page = 1
    Draw(w,true)
  end
  c.button = UI.Button(w,"",x,183,function() Next(1) end,y)
  c.button:EnableMouseWheel(true)
  c.button:SetScript("OnMouseWheel",function(_,delta) Next(delta>0 and -1 or 1) end)
end

local function Line(parent, anchor, x, y, width, font)
  local label = H.Label(parent,font,anchor,x,y)
  label:SetWidth(width)
  label:SetJustifyH(x<0 and "RIGHT" or "LEFT")
  label:SetWordWrap(false)
  return label
end

local function Reset(w)
  w.filter = {period=0,group="Zone"}
  w.page, w.confirm = 1, false
  CollectChoices(w)
  Draw(w,true)
end

local function Create()
  local w=CreateFrame("Frame",nil,UIParent)
  w:SetSize(784,596)
  w:SetPoint("CENTER")
  w:SetFrameStrata("FULLSCREEN_DIALOG")
  w:SetClampedToScreen(true)
  w:SetMovable(true)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart",w.StartMoving)
  w:SetScript("OnDragStop",w.StopMovingOrSizing)
  w.title=H.Label(w,"GameFontNormalLarge","TOPLEFT",16,-14,"Farming insights")
  UI.Window(w)
  UI.Section(w,-75,63)
  UI.Button(w,"Close",-14,65,function() w:Hide() end,-10)
  w.reset=UI.Button(w,"Reset filters",-211,108,function() Reset(w) end,-10)
  w.refresh=UI.Button(w,"Refresh",-87,110,function() w.confirm=false; CollectChoices(w); Draw(w,true) end,-10)
  w.clear=UI.Button(w,"Clear observations",-211,155,function()
    if not w.confirm then w.confirm=true; Draw(w,false); return end
    I.Prune(true); I.Start(); Reset(w)
  end,-10,"danger")
  w.rows,w.filters,w.tabs={},{},{}
  for i,tab in ipairs(tabs) do
    local button=UI.Button(w,tab,-680+(i-1)*95,92,function()
      w.tab,w.page,w.confirm=tab,1,false
      w.title:SetText("Farming insights   ·   "..tab)
      Draw(w,true)
    end,-44)
    w.tabs[tab]=button
  end
  local hours={false}
  local labels={}
  for i=0,23 do hours[#hours+1]=i; labels[i]=("%02d:00"):format(i) end
  local dayLabels={unpack(days)}
  dayLabels.weekend,dayLabels.weekday="Weekend","Weekday"
  Filter(w,"period","History",-585,-81,{0,7,30},{[0]="All retained",[7]="7 days",[30]="30 days"})
  Filter(w,"day","Day",-395,-81,{false,"weekend","weekday",1,2,3,4,5,6,7},dayLabels)
  Filter(w,"hour","Server hour",-205,-81,hours,labels)
  Filter(w,"group","Group",-15,-81,{"Zone","Subzone","Hour","Weekday","Route","Herb"})
  Filter(w,"zone","Zone",-585,-109)
  Filter(w,"sub","Area",-395,-109)
  Filter(w,"route","Route",-205,-109)
  Filter(w,"herb","Herb",-15,-109)
  w.description=Line(w,"TOPLEFT",16,-149,752,"GameFontHighlightSmall")
  w.empty=H.Label(w,"GameFontNormal","CENTER",0,-30,"No matching observations yet. Check your filters and Data & Privacy settings.")
  for i=1,rowsPerPage do
    local row=CreateFrame("Frame",nil,w)
    row:SetPoint("TOPLEFT",14,-173-(i-1)*46)
    row:SetSize(756,44)
    local bg=row:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1,1,1,i%2==0 and 0.04 or 0.08)
    row.left=Line(row,"TOPLEFT",9,-5,480,"GameFontHighlight")
    row.right=Line(row,"TOPRIGHT",-9,-5,248,"GameFontNormal")
    row.detail=Line(row,"TOPLEFT",9,-24,734,"GameFontHighlightSmall")
    w.rows[i]=row
  end
  local function Page(delta) w.page=w.page+delta; Draw(w,false) end
  w:EnableMouseWheel(true)
  w:SetScript("OnMouseWheel",function(_,delta) Page(-delta) end)
  UI.Button(w,"Previous",-431,96,function() Page(-1) end,-555)
  UI.Button(w,"Next",-257,96,function() Page(1) end,-555)
  w.pageText=H.Label(w,"GameFontHighlight","TOP",0,-560)
  return w
end

function I.Open()
  if not window then window=Create() end
  window.tab="Best zones"
  window.title:SetText("Farming insights   ·   Best zones")
  Reset(window)
  window:Show()
  return window
end

function I.Close() if window then window:Hide() end end

local args=M.options.args
args.privacy={type="header",name="Data & Privacy",order=50}
local function Toggle(key, name, order, desc)
  args["insights_"..key]={type="toggle",name=name,order=order,desc=desc,width="full",
    get=function() return I.Enabled(key) end,
    set=function(_,value)
      local settings=H.settings()
      I.Stop()
      settings.insights=settings.insights or {}
      settings.insights[key]=value
      I.Start()
    end}
end
Toggle("record","Record outdoor farming insights",51,"Record server time, zone, subzone and herb yields while the session is active. This does not control route recordings.")
Toggle("positions","Keep herb coordinates and map cells",52,"Keep herb positions independently of the movement recording. Used for maps and site visits.")
Toggle("players","Record anonymous player encounters",53,"On by default. Store counts, faction and visible time, never names or player IDs.")
Toggle("background","Background player detection",53.5,"Temporarily enable friendly player nameplates during outdoor tracking. Fade standard player plates if they were off. Custom plates may remain visible. Changes wait for combat to end.")
args.insights_background.disabled=function() return not I.Enabled("record") or not I.Enabled("players") end
Toggle("activity","Measure travel, combat and gathering attempts",54,"Record mounted and moving time, approximate speed, dry stretches, deaths and cast outcomes.")
Toggle("visits","Estimate site availability",55,"Use known herb locations, tracking state and your configured range to count visits.")
Toggle("prices","Save periodic herb prices",56,"Save available Auctionator quotes for gathered herbs every 30 minutes.")
Toggle("alerts","Suggest alternatives when a run underperforms",57,"Show an optional chat message after enough time and historical observations.")
args.observationDays={type="range",name="Keep observations (days, 0 = unlimited)",order=58,min=0,max=365,step=1,
  get=function() return H.settings().observationDays or 90 end,
  set=function(_,v) H.settings().observationDays=v; I.Load() end}
args.inspectInsights={type="execute",name="Open farming insights",order=59,func=I.Open}
