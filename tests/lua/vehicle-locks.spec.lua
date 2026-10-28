local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local handlers, messages, lockState, allowed, bucket = {}, {}, 1, true, 0
local connection={characters={{id='c1',status=2,gender=1}}}
e.Volia.UI={Requests={register=function(name,fn) handlers[name]=fn end},Screens={get=function() return {id='game'} end}}
e.Volia.Player={State={getSelectedCharacterId=function() return 'c1' end}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function() return connection end}}}
e.Volia.Vehicle={resolve=function(id) return {entity=id} end,checkPolicy=function() return allowed end,consumeAction=function() return true end,
	publishAttempt=function(_,_,_,_,success,target) messages[#messages+1]={success=success,target=target} end}
e.Volia.Cooldowns={try=function() return true end}
e.GetVehiclePedIsIn=function() return 0 end
e.GetPlayerPed=function() return 4 end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.DoesEntityExist=function() return true end
e.GetEntityModel=function() return 100 end
e.GetEntityType=function() return 2 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetEntityRoutingBucket=function() return bucket end
e.GetEntityCoords=function() return {x=0,y=0,z=0} end
e.GetVehicleDoorLockStatus=function() return lockState end
e.SetVehicleDoorsLocked=function(_,state) lockState=state end
r.load('server/features/vehicle/locks.lua')
local function toggle()
	local result
	handlers['vehicle-locks-toggle'](1,{networkId=10},function(value) result=value end)
	return result
end
assert(toggle().allowed and lockState==2 and messages[1].success and messages[1].target)
allowed=false; assert(toggle().allowed==false and lockState==2 and not messages[2].success and not messages[2].target)
allowed=true; assert(toggle().allowed and lockState==1 and not messages[3].target)
bucket=1; assert(not toggle().ok and #messages==3)
bucket=0
local future
e.Volia.Vehicle.Locks.change(1,{networkId=10},{targetLocked=true,context={method='future'},
	authorize=function(character, vehicle, context)
		assert(character.id=='c1' and vehicle.entity==20 and context.method=='future' and context.locked and not context.currentLocked)
		return true
	end},function(result) future=result end)
assert(future.ok and future.allowed and future.locked and lockState==2 and #messages==3, 'Інша серверна механіка може застосувати власну політику')
e.Volia.Vehicle.Locks.change(1,{networkId=10},{targetLocked=false,authorize=function() return false end},function(result) future=result end)
assert(future.ok and not future.allowed and lockState==2, 'Відмова сторонньої політики не змінює замок')
e.Volia.Vehicle.Locks.change(1,{networkId=10},{targetLocked=false,authorize=function() error('policy failed') end},function(result) future=result end)
assert(not future.ok and lockState==2, 'Помилка політики не змінює замок')
e.SetVehicleDoorsLocked=function() lockState=nil end
e.Volia.Vehicle.Locks.change(1,{networkId=10},{targetLocked=false},function(result) future=result end)
assert(not future.ok, 'Невдале читання стану повертає помилку')
lockState=2; e.SetVehicleDoorsLocked=function(_,state) lockState=state end
e.Volia.Vehicle.Locks.change(1,{networkId=10},{targetLocked=false},function(result) future=result end)
assert(future.ok and future.allowed and lockState==1, 'Помилка підтвердження не залишає замок зайнятим')
print('Успішно: замки, серверна політика, синхронізація та TRY')

e.GetVehiclePedIsIn=function() return 20 end
e.GetPedInVehicleSeat=function() return 99 end
assert(not toggle().ok, 'Passenger cannot change locks even through a direct request')

e.GetVehiclePedIsIn=function() return 0 end
lockState=1; e.SetVehicleDoorsLocked=function() end
local delayed
handlers['vehicle-locks-toggle'](1,{networkId=10},function(value) delayed=value end)
assert(delayed==nil)
bucket=1; lockState=2; r.advance(100)
assert(not delayed.ok and not e.Volia.Vehicle.Locks.isBusy(20), 'Bucket changes invalidate pending confirmation and release the lock')
