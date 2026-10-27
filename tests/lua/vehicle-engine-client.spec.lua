local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local engine, context, radio, driver = false, false, false, true
local vehicle, candidate = 10, 0
local previousContext = false
local hasControl = true
local inputAvailable, defer, responseCallback = true, false, nil
local operations, disabled, keep, controlRequests, changes = {}, {}, 0, 0, 0
e.Volia.UI = {
	isScreenActive=function() return true end,
	isGameplayInputAvailable=function() return inputAvailable end,
	send=function(message) r.sent[#r.sent+1]=message end,
	requestServer=function(name,data,callback)
		operations[#operations+1]={name=name,data=data}
		if name=='vehicle-engine-request' and defer then responseCallback=callback
		elseif name=='vehicle-engine-request' then callback({ok=true,allowed=true,token='token'}) else callback({ok=true}) end
	end,
}
e.PlayerPedId=function() return 1 end
e.GetVehiclePedIsIn=function() return vehicle end
e.DoesEntityExist=function() return true end
e.GetPedInVehicleSeat=function() return driver and 1 or 2 end
e.GetIsVehicleEngineRunning=function() return engine end
e.NetworkHasControlOfEntity=function() return hasControl end
e.NetworkRequestControlOfEntity=function() controlRequests=controlRequests+1 end
e.NetworkGetNetworkIdFromEntity=function() return 99 end
e.GetVehiclePedIsTryingToEnter=function() return candidate end
e.GetSeatPedIsTryingToEnter=function() return -1 end
e.SetVehicleEngineOn=function(_,value,_,disableAutoStart) assert(disableAutoStart); changes=changes+1; engine=value end
e.SetVehicleKeepEngineOnWhenAbandoned=function(_, value) if value then keep=keep+1 end end
e.DisableControlAction=function(_,control) disabled[control]=(disabled[control] or 0)+1 end
e.IsControlPressed=function(_,control) return control==51 and context end
e.IsControlJustPressed=function(_,control)
	if control~=51 then return false end
	local pressed=context and not previousContext
	previousContext=context
	return pressed
end
e.IsDisabledControlJustPressed=function() return false end
e.IsDisabledControlPressed=function(_,control) return control==85 and radio or control==86 and context end
r.load('shared/core/cooldowns.lua')
r.load('client/core/cooldowns.lua')
r.load('shared/player/vehicle.lua')
r.load('client/features/vehicle/engine.lua')
r.advance(5)
assert(keep==1 and disabled[85] and disabled[86], 'У водія вимкнене радіоколесо і сигнал при непрацюючому двигуні')
context=true; r.advance(5)
assert(engine and #operations==2 and operations[1].data.running==true, 'Коротке натискання запускає двигун')
local hornBefore=disabled[86]; r.advance(100)
assert(disabled[86]>hornBefore and #operations==2, 'Сигнал заблокований до відпускання, дія не повторюється')
context=false; r.advance(1000)
radio=true; r.advance(500); radio=false; r.advance(10); assert(engine)
radio=true; r.advance(1005); assert(not engine and #operations==4 and operations[3].data.running==false)
r.advance(100); assert(#operations==4, 'Утримування радіо не повторює дію')
local throttleBlocks=disabled[71] or 0
engine=true; r.advance(5)
assert(not engine and (disabled[71] or 0)>throttleBlocks, 'Газ не повинен автоматично заводити двигун після вимкнення')
driver=false; engine=true; r.advance(55)
assert(engine, 'Пасажир не вимикає двигун іншому водію')
engine=false
radio=false; driver=false; vehicle=0; candidate=10; r.advance(100)
engine=true; driver=true; vehicle=10; candidate=0; r.advance(100)
assert(not engine, 'Заглушений двигун відновлюється після посадки водія')
driver=false; vehicle=0; candidate=10; engine=true; r.advance(100)
engine=false; driver=true; vehicle=10; candidate=0; r.advance(100)
assert(engine, 'Працюючий двигун зберігається після посадки водія')
driver=false; vehicle=0; candidate=10; engine=false; r.advance(100)
hasControl=false; engine=true; driver=true; vehicle=10; candidate=0
local beforeOwnership=disabled[71] or 0
r.advance(100)
assert((disabled[71] or 0)>beforeOwnership, 'Газ заблокований до отримання контролю')
hasControl=true; r.advance(2)
assert(not engine, 'Початковий вимкнений стан відновлюється після отримання контролю')
r.advance(1100)
defer=true; context=true; r.advance(2)
assert(responseCallback ~= nil, 'Запит двигуна очікує відповіді')
inputAvailable=false; responseCallback({ok=true,allowed=true,token='token'})
context=false; r.advance(2); inputAvailable=true; defer=false
r.advance(1100); context=true; r.advance(3)
assert(engine, 'Відповідь під час втрати фокусу не блокує наступну спробу')
context=false; driver=false; vehicle=0; r.advance(100)
local oldRequests, oldChanges=controlRequests, changes
r.advance(300)
assert(controlRequests==oldRequests and changes==oldChanges, 'Після виходу водія ресурс не перехоплює керування та не змінює двигун')
print('Успішно: утримування, запуск, вимкнення, сигнал і радіоколесо')
