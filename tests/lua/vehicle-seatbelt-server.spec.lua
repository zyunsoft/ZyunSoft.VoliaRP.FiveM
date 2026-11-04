local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local handlers, messages, screenListener = {}, {}, nil
local connection={characters={{id='c1',status=2,gender=2}}}
local vehicle, kind, allow = 20, 'automobile', true
local model=100
local beltAllowed=true
e.GetEntityModel=function() return model end
local windscreenEnabled=false
e.SetConvarReplicated=function(key,value) windscreenEnabled=key=='game_enableFlyThroughWindscreen' and value=='false' end
e.Volia.UI={Requests={register=function(name,fn) handlers[name]=fn end},Screens={get=function() return {id='game'} end,
	onChange=function(fn) screenListener=fn end}}
e.Volia.Player={State={getSelectedCharacterId=function() return 'c1' end}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function() return connection end}}}
e.Volia.Vehicle={checkPolicy=function(action,_,_,context)assert(action=='seatbelt' and type(context.fastened)=='boolean');return beltAllowed end,resolve=function(id) return {entity=id} end,actionCooldownKey='vehicle:actions',actionCooldownMilliseconds=1000,
	publishCompleted=function(_,action,character) messages[#messages+1]={action=action,gender=character.gender,success=true,kind='me'} end,
	publishAttempt=function(_,action,character,_,success) messages[#messages+1]={action=action,gender=character.gender,success=success} end}
e.Volia.Cooldowns={try=function() return allow end}
e.GetPlayerPed=function() return 4 end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.DoesEntityExist=function() return true end
e.GetEntityType=function() return 2 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetEntityRoutingBucket=function() return 0 end
e.GetVehiclePedIsIn=function() return vehicle end
e.GetVehicleType=function() return kind end
r.load('server/core/player/context.lua');r.load('server/features/vehicle/seatbelt.lua')
assert(windscreenEnabled, 'Ресурс вимикає конкуруючий штатний виліт через скло')
local function toggle(fastened, player)
	local result
	handlers['vehicle-seatbelt-toggle'](player or 1,{networkId=10,fastened=fastened},function(value) result=value end)
	return result
end
local first=toggle(false)
assert(first.ok and first.fastened and messages[1].action=='seatbeltOn' and messages[1].gender==2)
screenListener(1,{id='game'})
local stale=toggle(false)
assert(stale.ok and stale.resync and stale.fastened and #messages==1, 'Повтор старого стану синхронізується без дубля відігровки')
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

-- Exit roleplay uses the authoritative belt and actual replicated occupancy.
e.GetEntityHealth=function()return 200 end
local exitMessages={}
local publishBelt=e.Volia.Vehicle.publishAttempt
e.Volia.Vehicle.publishAttempt=function(player,action,character,car,success)
 if action~='exit' then return publishBelt(player,action,character,car,success) end
 assert(action=='exit');exitMessages[#exitMessages+1]={player=player,kind='try',success=success}
 exitMessages[#exitMessages+1]={player=player,kind='do',text='пасок'}
end
e.Volia.Player.Chat={publishAction=function(player,kind,text)
 exitMessages[#exitMessages+1]={player=player,kind=kind,text=text};return true
end}
local function exit(player)
 local response
 handlers['vehicle-exit-attempt'](player or 1,{networkId=10},function(value)response=value end,{id='exit:1'})
 return function()return response end
end
local denied=exit()
assert(denied().ok and not denied().exited and #exitMessages==2)
assert(exitMessages[1].kind=='try' and not exitMessages[1].success and exitMessages[2].kind=='do'
 and exitMessages[2].text:find('пасок'),'Fastened exit emits failed TRY and DO explanation')
assert(toggle(true,1).fastened==false)
exitMessages={}
local success=exit()
assert(success()==nil and #exitMessages==0,'A key press cannot claim a successful exit')
local repeated=exit()
assert(repeated().ok==false and #exitMessages==0,'Repeated presses cannot start a second exit')
vehicle=0;r.advance(100)
assert(success().exited and #exitMessages==2 and exitMessages[1].success,'Success waits for replicated exit')
vehicle=20;exitMessages={}
local blocked=exit(2);r.advance(6001)
assert(blocked().ok and not blocked().exited and #exitMessages==2 and exitMessages[2].kind=='do',
 'A blocked door/unfinished exit gets failure, never success')
exitMessages={}
local stale=exit(2)
connection={characters={{id='c1',status=2,gender=2}}};r.advance(100)
assert(stale().ok==false and #exitMessages==0,'Replacement connections cannot inherit exit results')
print('PASS: exit TRY/DO, belt refusal, delayed success, blocked doors, repeated presses and stale sessions')

e.Volia.Vehicle.SeatbeltServer.reset(1)
e.Volia.Vehicle.checkPolicy=function()error('Seatbelt must not roll a random TRY')end
assert(toggle(false,1).fastened==true and messages[#messages].kind=='me')
assert(toggle(true,1).fastened==false and messages[#messages].kind=='me')
e.Volia.Player.Actions={allows=function()return false end}
assert(not toggle(false,1).ok,'Knocked occupant cannot change the belt')
print('PASS: deterministic belt completion uses ME and rejects blocked characters')
