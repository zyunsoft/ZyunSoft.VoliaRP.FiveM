local handlers, threads, requests, errors = {}, {}, {}, {}
local players = {
  [1]={id='one',bucket=0,x=10,y=20,z=-5,heading=45},
  [2]={id='two',bucket=7,x=100,y=200,z=300,heading=90},
}
local source
local stored, encoded = {}, {}
local nextEncoded = 0
local function clone(value)
  if type(value) ~= 'table' then return value end
  local copy = {}
  for key, item in pairs(value) do copy[key] = clone(item) end
  return copy
end
local gameTimer, unixTime = 4294966000, 5000
local connection = {characters={{id='one'}}}
local env = setmetatable({
  Volia = {
    Player = {State={getSelectedCharacterId=function(id) return players[id] and players[id].id end}},
    Logger = {error=function(message) errors[#errors+1]=message end,warn=function(message) errors[#errors+1]=message end,info=function() end},
    ServiceClient = {Core={Client={execute=function(operation, callback)
      requests[#requests+1]={operation=operation,callback=callback}
    end}}, Server={PlayerConnection={get=function() return connection end}}},
  },
  GetCurrentResourceName=function() return 'volia' end,
  GetResourceKvpString=function(key) return stored[key] end,
  SetResourceKvp=function(key, value) stored[key]=value end,
  DeleteResourceKvp=function(key) stored[key]=nil end,
  json={
    encode=function(value) nextEncoded=nextEncoded+1; local key=tostring(nextEncoded); encoded[key]=clone(value); return key end,
    decode=function(value) return clone(assert(encoded[value])) end,
  },
  GetGameTimer=function() return gameTimer end,
  os={time=function() return unixTime end},
  AddEventHandler=function(name, handler) handlers[name]=handler end,
  CreateThread=function(fn) threads[#threads+1]=coroutine.create(fn) end,
  Wait=function() coroutine.yield() end,
  GetPlayerRoutingBucket=function(id) return players[id].bucket end,
  GetPlayerPed=function(id) return players[id].missing and 0 or id end,
  DoesEntityExist=function() return true end,
  GetEntityCoords=function(id) return players[id] end,
  GetEntityHeading=function(id) return players[id].heading end,
}, {__index=_G})
assert(loadfile('txData/server/resources/volia/server/features/player/character-position-persistence.lua','t',env))()
local function tick(count)
  for _=1,count do
    gameTimer=(gameTimer+1000)%4294967296
    unixTime=unixTime+1
    for _, thread in ipairs(threads) do local ok,error=coroutine.resume(thread); assert(ok,error) end
  end
end
local function drop(id) env.source=id; handlers.playerDropped() end
local function ack(index)
  local ids={}
  for _, position in ipairs(requests[index].operation.body.positions) do ids[#ids+1]=position.characterId end
  requests[index].callback({updated=#ids,updatedCharacterIds=ids},nil)
end
handlers['volia:player:character:playing'](1,'one')
handlers['volia:player:character:playing'](2,'two')
tick(2); tick(59)
assert(#requests==0, 'Periodic saves must wait sixty seconds')
tick(1)
assert(#requests==1 and #requests[1].operation.body.positions==1, 'Only shared-dimension playing characters belong in the batch')
assert(requests[1].operation.scope=='server' and requests[1].operation.body.positions[1].z==-5, 'Negative Z must be preserved for tunnels and water')
local firstTimestamp=requests[1].operation.body.positions[1].observedAtUnixMilliseconds
assert(firstTimestamp >= 5029000, 'Position timestamps must continue advancing when the 32-bit game timer wraps')
players[1].x=25
drop(1)
assert(#requests==1,'Disconnect must not create a parallel request')
local reconnected={characters={{id='one',positionX=10}}}
env.Volia.Player.CharacterPositionPersistence.restoreConnection(reconnected)
assert(reconnected.characters[1].positionX==25, 'Reconnect uses the newest queued position while a save is in flight')
ack(1)
assert(#requests==2 and requests[2].operation.body.positions[1].x==25,'Disconnect must save the latest sampled position after an in-flight batch')
requests[2].callback(nil,{message='network unavailable'})
reconnected.characters[1].positionX=10
env.Volia.Player.CharacterPositionPersistence.restoreConnection(reconnected)
assert(reconnected.characters[1].positionX==25, 'Reconnect retains the queued position after a failed save')
players[1].x=30
handlers['volia:player:character:playing'](1,'one')
tick(4)
assert(#requests==2, 'Failed position writes must wait before retrying')
tick(1)
assert(#requests==3 and requests[3].operation.body.positions[1].x==30, 'New samples must supersede failed writes')
ack(3)
assert(connection.characters[1].positionX==30, 'Successful saves must update the server character cache')
tick(53)
players[1].bucket=9
tick(60)
assert(#requests==3, 'Private dimensions must not contribute samples')
players[1].missing=true
drop(1); drop(2)
assert(#requests==3, 'Leaving in a private dimension must not save a preview position')
players[1]={id='one',bucket=0,x=40,y=50,z=60,heading=-1}
handlers['volia:player:character:playing'](1,'one')
players[1].missing=true
drop(1)
assert(#requests==4 and requests[4].operation.body.positions[1].heading==359, 'Missing disconnect peds must use the last valid sample with normalized heading')
ack(4)
players[1]={id='one',bucket=0,x=80,y=50,z=60,heading=0}
players[2]={id='two',bucket=0,x=90,y=60,z=70,heading=0}
connection.characters[2]={id='two',positionX=55}
handlers['volia:player:character:playing'](1,'one')
handlers['volia:player:character:playing'](2,'two')
tick(60)
assert(#requests==5 and #requests[5].operation.body.positions==2)
requests[5].callback({updated=1,updatedCharacterIds={'one'}},nil)
assert(connection.characters[1].positionX==80, 'Confirmed records must update their local cache')
assert(connection.characters[2].positionX==55, 'Skipped records must keep their original local cache')
local latestTimestamp
for _, position in ipairs(requests[5].operation.body.positions) do
  if position.characterId=='one' then latestTimestamp=position.observedAtUnixMilliseconds end
end
assert(latestTimestamp>firstTimestamp, 'Observation timestamps must advance across samples and reconnects')
assert(#errors==1, 'Only the injected network failure should be logged')
players[1].x=81
players[2].x=91
tick(60)
assert(#requests==6)
requests[6].callback({updated=0,updatedCharacterIds={}},nil)
assert(connection.characters[1].positionX==80 and connection.characters[2].positionX==55,
  'An empty confirmation must not change any cached coordinates')
for id=3,4099 do
  players[id]={id='extra'..id,bucket=0,x=id,y=0,z=0,heading=0}
  handlers['volia:player:character:playing'](id,players[id].id)
end
tick(60)
assert(#requests==7 and #requests[7].operation.body.positions==4096, 'A large outage backlog must be split within the API limit')
ack(7)
assert(#requests==8 and #requests[8].operation.body.positions==3, 'The remaining backlog must be drained serially')
ack(8)
assert(#errors==1, 'Valid partial and empty responses must not trigger retries')
players[1].x=123
local suspended=env.Volia.Player.CharacterPositionPersistence.suspend(1)
assert(suspended.x==123 and connection.characters[1].positionX==123,
  'Entering a presentation must retain the last game position for immediate character selection')
assert(#requests==9 and requests[9].operation.body.positions[1].x==123)
players[1].bucket=9
players[1].x=999
tick(1)
drop(1)
assert(#requests==9,'A suspended photo session must never enqueue its temporary position')
ack(9)
assert(connection.characters[1].positionX==123,'Late confirmations must not replace the retained game position')
-- Stopping must return synchronously, preserving both in-flight and newest samples.
players[2].x=444
env.Volia.Player.CharacterPositionPersistence.suspend(2)
assert(requests[#requests].operation.body.positions[1].x==444)
players[3].x=777
local beforeStop=#requests
handlers.onResourceStop('other')
assert(#requests==beforeStop)
handlers.onResourceStop('volia')
assert(#requests==beforeStop, 'Shutdown persists locally without awaiting a network callback')
local journalKey='player:character-positions:pending'
local final=env.json.decode(assert(stored[journalKey]))
assert(final.two.x==444, 'Shutdown retains an in-flight write')
assert(final.extra3.x==777, 'Shutdown retains the final active position')
-- Reload the feature with the same resource storage, then replay via the service client.
threads={}
assert(loadfile('txData/server/resources/volia/server/features/player/character-position-persistence.lua','t',env))()
tick(1)
assert(#requests==beforeStop, 'Restart waits for resource initialization before replay')
tick(1)
assert(#requests==beforeStop+1, 'Restart replays the durable queue')
local staleConnection = {characters={{id='two',positionX=1},{id='extra3',positionX=2},{id='unrelated',positionX=3}}}
env.Volia.Player.CharacterPositionPersistence.restoreConnection(staleConnection)
assert(staleConnection.characters[1].positionX==444 and staleConnection.characters[2].positionX==777,
  'Character selection restores the final position before the asynchronous replay completes')
assert(staleConnection.characters[3].positionX==3, 'Recovery does not affect unrelated characters')
ack(#requests)
while stored[journalKey] do ack(#requests) end
assert(stored[journalKey]==nil, 'Confirmed durable positions leave the journal')
staleConnection.characters[1].positionX=1
env.Volia.Player.CharacterPositionPersistence.restoreConnection(staleConnection)
assert(staleConnection.characters[1].positionX==444,
  'A stale connection response arriving after the replay acknowledgement still restores the saved position')
handlers['volia:player:character:playing'](2,'two')
staleConnection.characters[1].positionX=555
env.Volia.Player.CharacterPositionPersistence.restoreConnection(staleConnection)
assert(staleConnection.characters[1].positionX==555, 'Resuming gameplay releases the startup position override')
print('PASS: shared-only batches, sixty-second interval, serial disconnect writes, retry supersession, source reuse, cached disconnect sample, partial acknowledgements, monotonic timestamps, backlog chunking')
