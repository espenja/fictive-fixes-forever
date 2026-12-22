local H,I,R,m,addon,options=...
local S=H.Storage
do
  local function Roundtrip(key, rows, deep)
    local data, raw = S.Pack(key, rows, deep)
    assert(data, raw)
    assert(not data:find('[^a-zA-Z0-9()]'))
    local decoded, err = S.Unpack(key, data)
    assert(decoded, err)
    assert(#decoded == #rows)
    return decoded, data, raw
  end
  local route = {}
  for i = 1, 131 do
    route[i] = {x = 0.8 - i * 0.00050137, y = 0.2 + i * 0.00265327, t = i * 1.50023, map = i < 65 and 17 or 22}
  end
  route[1].zone = 'Felwood'
  route[64].stop, route[64].ended = 98.1237, 99.6542
  route[65].t, route[65].gap, route[65].zone = 100, true, 'Winterspring'
  route[66].gap = false
  route[68].map = nil
  route[129].zone = 'Winterspring'
  route[129].extra = {mounted = false, tracking = true}
  route[131].ended = 230.4568
  local points, data, raw = Roundtrip('route', route)
  assert(raw < #route * 9 and #data < raw)
  for i, p in ipairs(points) do
    local src = route[i]
    assert(math.abs(p.x - src.x) <= 0.000000501 and math.abs(p.y - src.y) <= 0.000000501)
    assert(math.abs(p.t - src.t) <= 0.000501)
    assert(p.map == src.map and p.zone == src.zone and p.gap == src.gap)
  end
  assert(points[64].stop == 98.124 and points[64].ended == 99.654 and points[131].ended == 230.457)
  assert(points[129].extra.mounted == false and points[129].extra.tracking == true)
  local trail = Roundtrip('points', {{x = 0, y = 1, map = 17}, {x = 1, y = 0, map = 17, gap = true}}, true)
  assert(trail[1].x == 0 and not trail[1].t and trail[2].gap and trail[2].map == 17)
  local spawns = Roundtrip('spawns', {{x = 0.125, y = 0.5, visits = 6, profession = 'both', herbs = {[13463] = true, [2770] = true}}})
  assert(spawns[1].visits == 6 and spawns[1].herbs[13463] and not spawns[1].map)
  assert(spawns[1].profession == 'both' and spawns[1].herbs[2770])
  local trailSites = Roundtrip('trailSites', {{map=17, x=1/3, y=0.5, profession='mining'}}, true)
  assert(trailSites[1].profession == 'mining' and trailSites[1].x == 1/3)

  local names = {}
  for i = 1, 140 do names[i] = 'Site ' .. i end
  names[141], names[142], names[147], names.tag = names[140], false, -197, 'unmapped'
  local source = {
    {name = 'Dreamfoil', id = 13463, count = 2, point = 64, price = false, at = 1800000000,
      location = {x = 0.127814593128143, y = 0.5, map = 17}, elapsed = 1 / 3, node = true, gathered = true},
    {id = 13463, name = 'Dreamfoil', price = 3500, count = 3, tracking = false, metadata = names},
    {id = 0, count = 1, name = 'Looted coins', price = 5000000001.0, icon = 'Interface\\Icons\\INV_Misc_Coin_01'},
    {id = 10620, count = 2, price = 175, profession = 'mining', gathered = true, action = 260, visit = 122, firstAction = true},
    {id = 12363, count = 1, price = 120000, profession = 'mining', gathered = true, action = 260, visit = 122},
  }
  local pickups = Roundtrip('pickups', source, true)
  assert(pickups[1].name == pickups[2].name and pickups[1].price == false and pickups[2].price == 3500)
  assert(pickups[1].at == 1800000000 and pickups[1].elapsed == 1 / 3 and pickups[1].point == 64)
  assert(pickups[1].location.x == 0.127814593128143 and pickups[1].location.y == 0.5 and pickups[1].location.map == 17)
  assert(pickups[2].tracking == false and pickups[3].price == 5000000001.0)
  assert(pickups[4].firstAction and not pickups[4].node and pickups[4].action == 260 and pickups[4].visit == 122)
  assert(pickups[5].profession == 'mining' and pickups[5].action == pickups[4].action and not pickups[5].firstAction)
  local copy = pickups[2].metadata
  assert(copy[141] == names[140] and copy[142] == false and copy[143] == nil and copy[147] == -197 and copy.tag == 'unmapped')
  local obs = Roundtrip('observations', {{seconds = 3.75, herbs = {[13463] = 4, [13464] = 2},
    herbValues = {[13463] = false, [13464] = 10000}, day = 5, hour = 0, sub = 'Été', missing = true}})
  assert(obs[1].herbs[13464] == 2 and obs[1].herbValues[13463] == false and obs[1].sub == 'Été' and obs[1].hour == 0)
  local sites = Roundtrip('sites', {{x = 1 / 24, y = 0.655738, map = 17, nearby = 0, hit = false}})
  assert(sites[1].x == 1 / 24 and sites[1].y == 0.655738 and sites[1].hit == false)
  local quotes = Roundtrip('quotes', {{at = 1800000000, prices = {[13463] = 18001, [13464] = 57}}})
  assert(quotes[1].prices[13463] == 18001 and quotes[1].prices[13464] == 57)
  local empty = Roundtrip('pickups', {})
  assert(next(empty) == nil)

  local function Reject(key, damaged)
    local rows, err = S.Unpack(key, damaged)
    assert(rows == nil and type(err) == 'string')
  end
  Reject('points', data)
  Reject('route', data:sub(1, -2))
  Reject('route', '!' .. data:sub(2))
  Reject('route', data .. 'aaaa')
  local lib = S.deflate
  local bytes = lib:DecodeForPrint(data)
  local bad = bytes:sub(1, -2) .. string.char((bytes:byte(-1) + 1) % 256)
  Reject('route', lib:EncodeForPrint(bad))
  local unpacked = lib:DecompressZlib(bytes)
  assert(#unpacked == raw)
  Reject('route', lib:EncodeForPrint(lib:CompressZlib(unpacked:sub(1, -2))))
  Reject('route', lib:EncodeForPrint(lib:CompressZlib(string.char(255) .. unpacked:sub(2))))
  local invalid, err = S.Pack('pickups', {{name = function() end}})
  assert(invalid == nil and type(err) == 'string')
end
