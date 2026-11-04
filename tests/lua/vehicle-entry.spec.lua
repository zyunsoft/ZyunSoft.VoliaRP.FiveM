local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local handlers, notices = {}, {}
local allowed, bucket, seatOccupant, position = false, 0, 0, {x=1,y=1,z=0}
local lockStatus=0
local occupied, model=0,7
e.GetEntityModel=function() return model end
e.GetVehicleModelNumberOfSeats=function() return 4 end
local connection={characters={{id="c1",status=2,gender=2}}}
e.Volia.UI = {Requests={register=function(name,fn) handlers[name]=fn end},Screens={get=function() return {id='game'} end}}
e.Volia.Player={State={getSelectedCharacterId=function() return 'c1' end}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function() return connection end}}}
e.Volia.Vehicle={resolve=function(id) return {entity=id} end,checkPolicy=function(_,_,_,context) return allowed and not context.locked end,consumeAction=function() return true end,
	publishAttempt=function(_,_,character,_,outcome,_,id,context) notices[#notices+1]={gender=character.gender,outcome=outcome,id=id,seat=context and context.seat};return true end}
e.Volia.Cooldowns={try=function() return true end}
e.GetPlayerPed=function() return 4 end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.DoesEntityExist=function() return true end
e.GetEntityType=function() return 2 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetEntityRoutingBucket=function() return bucket end
e.GetVehiclePedIsIn=function() return occupied end
e.GetPedInVehicleSeat=function() return seatOccupant end
e.GetVehicleDoorLockStatus=function() return lockStatus end
e.GetEntityCoords=function(entity) return entity==4 and {x=0,y=0,z=0} or position end
r.load('server/core/player/context.lua');dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/entry.lua')
local function request(data)
	local value
	handlers['vehicle-enter-request'](1,data,function(result) value=result end,{id='entry:1'})
	return value
end
local data={networkId=10,seat=-1}
assert(request(data).ok and notices[1].outcome==false and notices[1].gender==2)
allowed=true; local grant=request(data)
assert(grant.allowed and grant.token and #notices==1, 'Authorization cannot report a completed entry')
local confirmation
occupied=20; seatOccupant=4
handlers['vehicle-enter-confirm'](1,{token=grant.token,seated=true},function(value) confirmation=value end)
assert(confirmation.ok and confirmation.reported and notices[2].outcome)
occupied=0;seatOccupant=0
handlers['vehicle-enter-confirm'](1,{token=grant.token,seated=true},function(value) confirmation=value end)
assert(not confirmation.ok and #notices==2, 'Confirmation is idempotent')
lockStatus=2; assert(not request(data).allowed and not notices[3].outcome); lockStatus=0
bucket=1; assert(not request(data).ok); bucket=0
seatOccupant=3; assert(not request(data).ok); seatOccupant=0
position={x=20,y=0,z=0}; assert(not request(data).ok)
assert(#notices==3, 'Некоректні спроби не створюють TRY')
print('Успішно: посадка, серверна політика, дистанція, місце й TRY')

position={x=1,y=1,z=0}
local grant=request(data)
local delayed
handlers['vehicle-enter-confirm'](1,{token=grant.token,seated=true},function(value) delayed=value end)
assert(delayed==nil, 'Client success alone is insufficient')
model=8;occupied=20;seatOccupant=4;r.advance(100)
assert(not delayed.ok and #notices==3, 'Reused entities cannot confirm an earlier entry')

assert(notices[1].seat==-1 and notices[2].seat==-1, 'Both denied and confirmed entry retain the selected seat')
occupied=0;seatOccupant=0;data.seat=2
local passenger=request(data)
occupied=20;seatOccupant=4
local passengerResult
handlers['vehicle-enter-confirm'](1,{token=passenger.token,seated=true},function(value) passengerResult=value end)
assert(passengerResult.ok and notices[#notices].seat==2 and notices[#notices].outcome, 'Passenger entry passes the original seat to the shared RP publisher')

occupied=0;seatOccupant=0;lockStatus=2;data.seat=-1;allowed=true
local S=e.Volia.Vehicle.State
S.set(20,'condition',{doors={{index=0,broken=true},{index=1,broken=false}}},'physics')
assert(request(data).allowed,'Missing driver door permits the driver seat despite global locks')
data.seat=0;assert(not request(data).allowed,'A missing driver door does not unlock an intact passenger door')
S.set(20,'condition',{doors={}},'physics');data.seat=-1;data.missingDoor=true
assert(not request(data).allowed,'A client claim or missing model door cannot bypass authoritative locks')
S.set(20,'condition',{doors={{index=0,broken=false}}},'physics')
assert(not request(data).allowed,'Repaired driver door blocks locked entry again')
print('PASS: centralized door access, locked driver entry, intact passenger isolation and untrusted claims')
