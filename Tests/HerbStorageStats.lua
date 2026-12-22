local H,I,R,m,addon,options=...
local S=H.Storage
do
  local sessions, routes, items, db = m.sessions, R.db, R.items, S.db
  local profile = H.settings()
  local budget, activity, encounters = profile.storageMiB, profile.activityDays, profile.encounterDays
  local printable, raw = 0, 0
  local function Archive(key, rows)
    local data, bytes = S.Pack(key, rows)
    assert(data, bytes)
    printable, raw = printable + #data, raw + bytes
    return {data=data, raw=bytes, count=#rows}
  end
  local function Guard(record)
    return setmetatable(record, {__index=function(owner, key)
      if owner.archive[key] then error('Dashboard expanded '..key) end
    end})
  end
  local position = {map=17,x=0.25,y=0.4}
  local pickup = {id=13463, gathered=true, location=position}
  local saved = Guard({seconds=3600, locations=2, encounters=1, catalog={position}, archive={
    pickups=Archive('pickups', {pickup,pickup}),
    observations=Archive('observations', {{watched=100},{seconds=50}}),
    route=Archive('route', {{x=0.1,y=0.3,t=0,map=17},{x=0.2,y=0.3,t=1,map=17}})}})
  local live = {seconds=300,pickups={{id=2770, profession='mining', node=true, gathered=true, location=position}},
    observations={{watched=25}},route={{x=0.1,y=0.2,t=0,map=17}}}
  m.sessions = {saved,live}
  R.items = {Guard({trashed=true, archive={points=Archive('points', {position}),
    trailSites=Archive('trailSites', {{map=17,x=0.25,y=0.4,profession='mining'}})}})}
  R.db, S.db = {items=R.items}, {}
  options.activityDays.set(nil,0)
  options.encounterDays.set(nil,12)
  assert(S.Days().activity==0 and S.Days().encounters==12)
  options.storageMiB.set(nil,0)
  assert(S.Budget()==0)
  local stats = {}
  local bytes = S.Estimate(stats)
  assert(bytes==S.Estimate() and stats.raw==raw and stats.printable==printable)
  assert(stats.features.points.count==1 and stats.features.route.count==3)
  assert(stats.locations==3 and stats.encounters==2 and stats.features.observations.count==3)
  local function Report()
    local rows = {}
    for _, row in ipairs(S.DataRows()) do rows[row.left]=row end
    return rows
  end
  local report = Report()
  assert(report['Soft budget'].right=='Unlimited')
  assert(report['Saved routes and Trash'].detail:find('1 source positions',1,true))
  assert(report['Recorded positions'].detail:find('2 distinct gathering sites',1,true))
  assert(report['Archived payloads'].right==('%d B saved / %d B raw'):format(printable,raw))
  local hourly = report['Estimated growth per farming hour'].right
  R.items[1].name = 'Stored route'
  assert(S.Estimate()>bytes and Report()['Estimated growth per farming hour'].right==hourly)
  options.storageMiB.set(nil,2)
  assert(S.Budget()==2097152)
  m.sessions, R.db, R.items, S.db = sessions, routes, items, db
  profile.storageMiB, profile.activityDays, profile.encounterDays = budget, activity, encounters
end
