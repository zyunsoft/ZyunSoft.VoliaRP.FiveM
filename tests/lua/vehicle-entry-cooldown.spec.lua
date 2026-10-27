local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local pressed, target, disabled, requests, tasks = false, 0, 0, 0, 0
local response
e.Volia.UI = {
	isScreenActive=function() return true end,
	isGameplayInputAvailable=function() return true end,
	send=function(message) r.sent[#r.sent+1]=message end,
	requestServer=function(_,_,callback) requests=requests+1; response=callback end,
}
e.Volia.Targeting={getTarget=function() return {providerId='vehicle',entity=10} end}
e.PlayerPedId=function() return 1 end
e.GetVehiclePedIsIn=function() return 0 end
e.IsEntityDead=function() return false end
e.DoesEntityExist=function(entity) return entity==10 end
e.DisableControlAction=function(_,control) assert(control==23); disabled=disabled+1 end
e.IsControlJustPressed=function() local value=pressed; pressed=false; return value end
e.IsDisabledControlJustPressed=function() local value=pressed; pressed=false; return value end
e.GetVehiclePedIsTryingToEnter=function() return target end
e.GetSeatPedIsTryingToEnter=function() return -1 end
e.NetworkGetNetworkIdFromEntity=function() return 99 end
e.ClearPedTasks=function() target=0 end
e.TaskEnterVehicle=function() tasks=tasks+1 end
r.load('shared/core/cooldowns.lua')
r.load('client/core/cooldowns.lua')
r.load('shared/player/vehicle.lua')
r.load('client/features/vehicle/entry.lua')
r.advance(1)
assert(e.Volia.Cooldowns.try('vehicle:actions',1000))
pressed=true; r.advance(1)
assert(disabled>0 and #r.sent==1 and r.sent[1].payload.type=='warning', 'Натискання під час КД показує тост навіть до появи завдання посадки')
assert(requests==0 and tasks==0)
pressed=true; r.advance(1)
assert(#r.sent==2 and requests==0, 'Повторне натискання оновлює повідомлення, не виконуючи дію')
r.advance(1000)
pressed=true; target=10; r.advance(2)
assert(requests==1 and response and tasks==0, 'Після КД посадка перевіряється сервером')
pressed=true; r.advance(1)
assert(#r.sent==3 and requests==1, 'Повтор під час запиту показує попередження і не дублює запит')
response({ok=true,allowed=false,cooldown=true})
assert(#r.sent==4 and tasks==0, 'Серверний КД використовує централізоване повідомлення')
print('PASS: vehicle entry cooldown before GTA task, during pending request and on server rejection')
