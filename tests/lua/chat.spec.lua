local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
r.load('shared/player/settings.lua')
local positions={[1]={x=0,y=0,z=0},[2]={x=10,y=0,z=0},[3]={x=100,y=0,z=0},[4]={x=1,y=0,z=0},[5]={x=1,y=0,z=0}}
local connections={}
for id=1,5 do r.players[id]='Player';connections[id]={userId='user'..id,characters={{id='char'..id,status=2,firstName='Тарас',lastName='Шевченко'}}} end
e.Volia.ServiceClient={Server={PlayerConnection={get=function(id) return connections[id] end}}}
e.Volia.Player.State={getSelectedCharacterId=function(id) return 'char'..id end}
e.Volia.UI.Screens={get=function(id) return {id=id==5 and 'character-selection' or 'game'} end}
e.GetPlayerPed=function(id) return id end
e.DoesEntityExist=function() return true end
e.GetEntityCoords=function(ped) return positions[ped] end
e.GetPlayerRoutingBucket=function(id) return id==4 and 1 or 0 end
e.LoadResourceFile=function() return 'chat' end
e.json={decode=function() return assert(loadfile(os.getenv('VOLIA_TEST_CHAT_TYPES')))() end,encode=function() return '{}' end}
e.exports={volia={fingerprintUiRequest=function(_,encoded) return encoded end}}
r.load('server/core/ui/requests.lua')
r.load('server/features/player/chat.lua')
local contract=e.Volia.UI.Contracts
local function send(id,text,kind,player)
 r.emit(contract.transport.requestEvent,player or 1,{id=id,createdAt=os.time()*1000,name='chat-send',data={text=text,type=kind or 'ic'}})
end
send('first','Привіт!')
local delivered={}
for _,message in ipairs(r.sent) do if message.event==contract.chat.messageEvent then delivered[message.player]=message.args[1] end end
assert(delivered[1] and delivered[2] and not delivered[3] and not delivered[4] and not delivered[5])
assert(delivered[2].sender=='Тарас Шевченко' and delivered[2].senderId==1,'Identity belongs to the server')
local before=#r.sent
send('first','Привіт!')
assert(#r.sent==before+1 and r.sent[#r.sent].args[2].ok,'A retransmission only resends the operation result')
send('bad-type','text','admin')
assert(r.sent[#r.sent].args[2].ok==false)
send('bad-control','hello\0world')
assert(r.sent[#r.sent].args[2].ok==false)
send('bad-length',string.rep('а',contract.chat.maximumLength+1))
assert(r.sent[#r.sent].args[2].ok==false)
send('bad-utf8',string.char(255))
assert(r.sent[#r.sent].args[2].ok==false)
send('not-playing','text','ic',5)
assert(r.sent[#r.sent].args[2].ok==false)
for i=1,5 do send('burst'..i,'text') end
assert(r.sent[#r.sent].args[2].ok==false,'Rate limiting must reject bursts on the server')
print('PASS: authoritative chat identity, UTF-8 validation, size/type/control limits, local routing, private buckets, replay deduplication and rate limiting')
