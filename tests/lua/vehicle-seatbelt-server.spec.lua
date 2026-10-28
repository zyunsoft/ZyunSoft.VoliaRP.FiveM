local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local handlers, messages, screenListener = {}, {}, nil
local connection={characters={{id='c1',status=2,gender=2}}}
local vehicle, kind, allow = 20, 'automobile', true
local model=100
e.GetEntityModel=function() return model end
local windscreenEnabled=false
e.SetConvarReplicated=function(key,value) windscreenEnabled=key=='game_enableFlyThroughWindscreen' and value=='true' end
e.Volia.UI={Requests={register=function(name,fn) handlers[name]=fn end},Screens={get=function() return {id='game'} end,
	onChange=function(fn) screenListener=fn end}}
e.Volia.Player={State={getSelectedCharacterId=function() return 'c1' end}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function() return connection end}}}
e.Volia.Vehicle={resolve=function(id) return {entity=id} end,actionCooldownKey='vehicle:actions',actionCooldownMilliseconds=1000,
	publishCompleted=function(_,action,character) messages[#messages+1]={action=action,gender=character.gender} end}
e.Volia.Cooldowns={try=function() return allow end}
e.GetPlayerPed=function() return 4 end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.DoesEntityExist=function() return true end
e.GetEntityType=function() return 2 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetEntityRoutingBucket=function() return 0 end
e.GetVehiclePedIsIn=function() return vehicle end
e.GetVehicleType=function() return kind end
r.load('server/features/vehicle/seatbelt.lua')
assert(windscreenEnabled, 'Ресурс вмикає стандартний виліт через скло на клієнтах')
local function toggle(fastened, player)
	local result
	handlers['vehicle-seatbelt-toggle'](player or 1,{networkId=10,fastened=fastened},function(value) result=value end)
	return result
end
local first=toggle(false)
assert(first.ok and first.fastened and messages[1].action=='seatbeltOn' and messages[1].gender==2)
screenListener(1,{id='game'})
local stale=toggle(false)
assert(stale.ok and stale.resync and stale.fastened and #messages==1, 'Повтор старого стану синхронізується без дубля ME')
allow=false; local cooldown=toggle(true)
assert(cooldown.cooldown and cooldown.fastened and #messages==1)
allow=true; local second=toggle(true)
assert(second.ok and not second.fastened and messages[2].action=='seatbeltOff')
assert(toggle(false).fastened)
screenListener(1,{id='character-selection'})
assert(toggle(false).fastened and messages[#messages].action=='seatbeltOn', 'Зміна екрана очищає серверний стан паска')
kind='bike'; assert(not toggle(false).ok and #messages==4); kind='automobile'
vehicle=0; assert(not toggle(false).ok)
r.advance(300)
vehicle=20; local again=toggle(false)
assert(again.ok and again.fastened and messages[5].action=='seatbeltOn', 'Після виходу стан нового входу відстебнутий')
r.emit('playerDropped',1)
local afterReconnect=toggle(false)
assert(afterReconnect.ok and afterReconnect.fastened)
local passenger=toggle(false,2)
assert(passenger.ok and passenger.fastened, 'Пасажир може пристебнутися в тому самому транспорті')
local passengerOff=toggle(true,2)
assert(passengerOff.ok and not passengerOff.fastened, 'Пасажир керує власним паском')
assert(toggle(false,1).resync, 'Стан пасажира не змінює пасок водія')
print('Успішно: серверний стан паска, ME, повтори, КД та очищення сесії')

model=101
local replacement=toggle(false,1)
assert(replacement.ok and replacement.fastened and not replacement.resync, 'A reused model starts with its own unfastened state')

e.GetEntityHealth=function() return 0 end
assert(not toggle(true,1).ok, 'A dead occupant cannot change the belt')
