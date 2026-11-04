local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local engine, context, radio, driver = false, false, false, true
local vehicle, candidate = 10, 0
local previousContext = false
local hasControl = true
local inputAvailable, defer, responseCallback = true, false, nil
local delayStart, deferConfirmation, confirmationCallback = false, false, nil
local denyStart = false
local operations, disabled, keep, controlRequests, changes, engineCalls, sounds = {}, {}, 0, 0, 0, {}, {}
e.Volia.UI = {
	isScreenActive=function() return true end,
	isGameplayControlConsumed=function() return false end,
	isGameplayInputAvailable=function() return inputAvailable end,
	send=function(message) r.sent[#r.sent+1]=message end,
	requestServer=function(name,data,callback)
		operations[#operations+1]={name=name,data=data}
		if name=='vehicle-engine-request' and defer then responseCallback=callback
		elseif name=='vehicle-engine-request' then callback({ok=true,allowed=not denyStart,token='token'})
		elseif deferConfirmation then confirmationCallback=callback else callback({ok=true}) end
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
e.RequestScriptAudioBank=function(name) assert(name=='BARRY3C_IGNITION_FAIL'); return true end
e.ReleaseNamedScriptAudioBank=function() end
local nextSoundId=0
e.GetSoundId=function() nextSoundId=nextSoundId+1; return nextSoundId end
e.StopSound=function() end
e.ReleaseSoundId=function() end
e.PlaySoundFromEntity=function(id, name, entity, soundset, networked)
	sounds[#sounds+1]={id=id,name=name,entity=entity,soundset=soundset,networked=networked}
end
e.SetVehicleEngineOn=function(_,value,instant,disableAutoStart)
	assert(disableAutoStart); changes=changes+1
	if not (value and not instant and delayStart) then engine=value end
	engineCalls[#engineCalls+1]={running=value, instant=instant}
end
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
dofile('tests/lua/vehicle-state-fixture.lua')(r,'client');r.load('client/features/vehicle/engine.lua')
r.advance(5)
assert(keep==1 and disabled[85] and disabled[86], 'У водія вимкнене радіоколесо і сигнал при непрацюючому двигуні')
context=true; r.advance(5)
assert(engine and #operations==2 and operations[1].data.running==true, 'Коротке натискання запускає двигун')
assert(#sounds==1 and sounds[1].id>0 and sounds[1].name=='IGNITION_FAIL' and sounds[1].entity==vehicle and sounds[1].soundset=='BARRY_03_SOUNDSET' and not sounds[1].networked,
	'Кожна спроба запуску супроводжується звуком від автомобіля')
assert(engineCalls[#engineCalls].running and not engineCalls[#engineCalls].instant, 'Запуск використовує штатну послідовність транспорту')
local hornBefore=disabled[86]; r.advance(100)
assert(disabled[86]>hornBefore and #operations==2, 'Сигнал заблокований до відпускання, дія не повторюється')
context=false; r.advance(1000)
radio=true; r.advance(500); radio=false; r.advance(10); assert(engine)
radio=true; r.advance(1005); assert(not engine and #operations==4 and operations[3].data.running==false)
assert(not engineCalls[#engineCalls].running and engineCalls[#engineCalls].instant, 'Вимкнення двигуна залишається негайним')
assert(#sounds==1, 'Вимкнення не відтворює звук спроби запуску')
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
local notificationCount=#r.sent
context=false; r.advance(2); context=true; r.advance(2)
assert(#r.sent==notificationCount+1 and r.sent[#r.sent].payload.type=='warning', 'Повтор запуску під час очікування показує тост КД')
inputAvailable=false; responseCallback({ok=true,allowed=true,token='token'})
context=false; r.advance(2); inputAvailable=true; defer=false
r.advance(1100); context=true; r.advance(3)
assert(engine, 'Відповідь під час втрати фокусу не блокує наступну спробу')
context=false; driver=false; vehicle=0; r.advance(100)
local oldRequests, oldChanges=controlRequests, changes
r.advance(300)
assert(controlRequests==oldRequests and changes==oldChanges, 'Після виходу водія ресурс не перехоплює керування та не змінює двигун')
-- Starting before entry configuration completes could otherwise be undone by the entry snapshot.
vehicle=10; driver=true; hasControl=false; engine=false; r.advance(100)
local beforeRequests=#operations
context=true; r.advance(5)
assert(#operations==beforeRequests, 'Запуск очікує завершення налаштування транспорту')
context=false; hasControl=true; r.advance(1100)
delayStart=true; deferConfirmation=true; context=true; r.advance(5)
assert(confirmationCallback and not engine, 'Сервер підтверджує відкладений запуск')
confirmationCallback({ok=false, error='Не вдалося підтвердити стан двигуна.'})
confirmationCallback=nil; context=false; engine=true; r.advance(5)
assert(not engine, 'Після невдалого підтвердження двигун не заводиться самовільно')
r.advance(1100); context=true; r.advance(5)
assert(confirmationCallback and not engine, 'Повторний запуск очікує відповіді')
context=false; r.advance(12010); engine=true; r.advance(5)
assert(not engine, 'Захист від самовільного запуску відновлюється після тайм-ауту')
deferConfirmation=false; delayStart=false; denyStart=true; r.advance(1100)
local previousSounds=#sounds
context=true; r.advance(5)
assert(not engine and #sounds==previousSounds+1, 'Заборонена спроба також відтворює звук, не запускаючи двигун')
r.advance(500)
assert(#sounds==previousSounds+1, 'Утримання кнопки не повторює звук')
print('Успішно: утримування, запуск, вимкнення, сигнал і радіоколесо')

-- Losing the driver seat is independent from leaving the vehicle altogether.
context=false;driver=false;vehicle=0;r.advance(100)
driver=true;vehicle=10;engine=true;r.advance(100)
local beforeDriverLoss=changes
for _,occupiedVehicle in ipairs({10,0}) do
 driver=false;vehicle=occupiedVehicle;r.advance(300)
 assert(changes==beforeDriverLoss and engine,'Forced driver removal or passenger relocation must not stop the engine')
end

-- SetPedIntoVehicle can auto-start a stopped car when changing from passenger
-- to driver. The engine feature must receive the pre-transfer state.
context=false;driver=false;vehicle=10;engine=false;r.advance(100)
e.Volia.Vehicle.Engine.captureEntry(10,-1)
driver=true;engine=true
e.Volia.UI.isGameplayControlConsumed=function()return true end
hornBefore=disabled[86]or 0;r.advance(60)
assert(not engine and (disabled[86]or 0)>hornBefore,
 'Passenger-to-driver transfer restores the stopped engine and blocks the horn even while the transfer key is consumed')
e.Volia.UI.isGameplayControlConsumed=function()return false end
denyStart=false;context=true;r.advance(10)
assert(engine,'The next distinct context press starts the engine after a seat transfer')
hornBefore=disabled[86]or 0;r.advance(20)
assert((disabled[86]or 0)>hornBefore,'Starting after a seat transfer keeps the horn blocked until key release')

context=false;driver=false;vehicle=0;engine=false;r.advance(100)
e.Volia.Vehicle.Engine.captureEntry(10,-1)
driver=true;vehicle=10;hasControl=true;delayStart=false;r.advance(100)
assert(e.Volia.Vehicle.Engine.isReady(10)and not engine)
local owner={};local featureCurrent=true;local featureResult
local beforeGrant=#operations
e.Volia.UI.isGameplayInputAvailable=function(token)return token==owner end
deferConfirmation=true
local grant={ok=true,allowed=true,token='hotwire:1'}
e.Volia.Vehicle.Engine.applyGrant(10,grant,{inputOwner=owner,isCurrent=function()return featureCurrent end},function(result)featureResult=result end)
r.advance(1)
assert(engine and #operations==beforeGrant+1 and operations[#operations].name=='vehicle-engine-confirm',
 'A feature grant uses shared ignition without requesting a second random authorization')
r.advance(100)
assert(engine and not e.Volia.Vehicle.Engine.isReady(10),'The desired-off loop cannot undo a feature start while confirmation is pending')
confirmationCallback({ok=true});assert(featureResult.ok and e.Volia.Vehicle.Engine.isReady(10))

featureResult=nil;hasControl=false;featureCurrent=true
local beforeCancelled=changes
e.Volia.Vehicle.Engine.applyGrant(10,grant,{inputOwner=owner,isCurrent=function()return featureCurrent end},function(result)featureResult=result end)
r.advance(1);featureCurrent=false;hasControl=true;r.advance(2)
assert(featureResult.cancelled and changes==beforeCancelled,'Stale feature authorization cannot mutate the engine after ownership arrives')
print('PASS: shared feature ignition, input ownership, no second authorization and cancellation before mutation')
