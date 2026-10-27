local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local handlers, notices = {}, {}
local allowed, bucket, seatOccupant, position = false, 0, 0, {x=1,y=1,z=0}
local lockStatus=0
e.Volia.UI = {Requests={register=function(name,fn) handlers[name]=fn end},Screens={get=function() return {id='game'} end}}
e.Volia.Player={State={getSelectedCharacterId=function() return 'c1' end}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function() return {characters={{id='c1',status=2,gender=2}}} end}}}
e.Volia.Vehicle={resolve=function(id) return {entity=id} end,checkPolicy=function(_,_,_,context) return allowed and not context.locked end,consumeAction=function() return true end,
	publishAttempt=function(_,_,character,_,outcome) notices[#notices+1]={gender=character.gender,outcome=outcome} end}
e.Volia.Cooldowns={try=function() return true end}
e.GetPlayerPed=function() return 4 end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.DoesEntityExist=function() return true end
e.GetEntityType=function() return 2 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetEntityRoutingBucket=function() return bucket end
e.GetVehiclePedIsIn=function() return 0 end
e.GetPedInVehicleSeat=function() return seatOccupant end
e.GetVehicleDoorLockStatus=function() return lockStatus end
e.GetEntityCoords=function(entity) return entity==4 and {x=0,y=0,z=0} or position end
r.load('server/features/vehicle/entry.lua')
local function request(data)
	local value
	handlers['vehicle-enter-request'](1,data,function(result) value=result end)
	return value
end
local data={networkId=10,seat=-1}
assert(request(data).ok and notices[1].outcome==false and notices[1].gender==2)
allowed=true; assert(request(data).allowed and notices[2].outcome)
lockStatus=2; assert(not request(data).allowed and not notices[3].outcome); lockStatus=0
bucket=1; assert(not request(data).ok); bucket=0
seatOccupant=3; assert(not request(data).ok); seatOccupant=0
position={x=20,y=0,z=0}; assert(not request(data).ok)
assert(#notices==3, 'Некоректні спроби не створюють TRY')
print('Успішно: посадка, серверна політика, дистанція, місце й TRY')
