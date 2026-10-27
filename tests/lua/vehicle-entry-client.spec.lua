local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local target, pressed, allowed, tasks, cleared, captures = 0, false, false, 0, 0, 0
local playerLock = false
local taskFails = false
local cancelled=0
local aim, blocks, requests=10, 0, 0
e.Volia.Targeting={getTarget=function() return aim and {providerId='vehicle',entity=aim} or nil end}
e.Volia.Vehicle={tryAction=function() return true end,Engine={captureEntry=function(vehicle,seat) assert(vehicle==10 and seat==-1); captures=captures+1 end,
	cancelEntry=function(vehicle) assert(vehicle==10); cancelled=cancelled+1 end}}
e.Volia.Cooldowns={remaining=function() return 0 end,tryAction=function() return true end,notifyBlocked=function() end}
e.Volia.UI={
	isScreenActive=function() return true end,
	isGameplayInputAvailable=function() return true end,
	send=function() end,
	requestServer=function(name,data,callback)
		requests=requests+1
		assert(name=='vehicle-enter-request' and data.networkId==9 and data.seat==-1)
		callback({ok=true,allowed=allowed})
	end,
}
e.PlayerPedId=function() return 1 end
e.GetVehiclePedIsIn=function() return 0 end
e.IsEntityDead=function() return false end
e.DisableControlAction=function(_,control) assert(control==23); blocks=blocks+1 end
e.IsControlJustPressed=function(_,control)
	assert(control==23)
	local result=pressed; pressed=false; return result
end
e.GetVehiclePedIsTryingToEnter=function() return target end
e.GetSeatPedIsTryingToEnter=function() return -1 end
e.PlayerId=function() return 1 end
e.GetVehicleDoorsLockedForPlayer=function() return playerLock end
e.SetVehicleDoorsLockedForPlayer=function(_,_,locked) playerLock=locked end
e.NetworkGetNetworkIdFromEntity=function() return 9 end
e.DoesEntityExist=function() return true end
e.ClearPedTasks=function() target=0; cleared=cleared+1 end
e.TaskEnterVehicle=function(_, vehicle, _, seat)
	if taskFails then error('task failed') end
	assert(vehicle==10 and seat==-1); tasks=tasks+1; target=vehicle
end
r.load('client/features/vehicle/entry.lua')
aim=nil; pressed=true; target=0; r.advance(2)
assert(blocks>0 and requests==0, 'Без наведення стандартна посадка вимкнена')
pressed=false; aim=11; target=10; pressed=true; r.advance(2)
assert(requests==0 and cleared==1, 'Інший автомобіль не обирається автоматично')
cleared=0; aim=10
pressed=true; target=10; r.advance(2)
assert(cleared==1 and tasks==1 and captures==1 and playerLock, 'Відмова відтворює спробу відчинити замкнені двері')
r.advance(4001)
assert(not playerLock and cleared==2, 'Після анімації тимчасове блокування знімається')
assert(cancelled>=1, 'Невдала посадка відкидає попередній стан двигуна')
allowed=true; pressed=true; target=10; r.advance(2)
assert(cleared==3 and tasks==2 and captures==2, 'Дозвіл запускає стандартне завдання посадки')
target=0; r.advance(2)
taskFails=true; allowed=false; pressed=true; target=10; r.advance(2)
assert(not playerLock, 'Помилка анімації не залишає тимчасове блокування')
taskFails=false; target=0; r.advance(2)
allowed=false; pressed=true; target=10; r.advance(2)
assert(playerLock, 'Відмова тимчасово блокує посадку лише для гравця')
r.emit('onClientResourceStop', 0, 'volia')
assert(not playerLock, 'Зупинка ресурсу прибирає тимчасове блокування')
print('Успішно: перехоплення посадки та стандартне завдання після дозволу')
