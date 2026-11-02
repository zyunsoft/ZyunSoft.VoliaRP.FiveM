local Runtime = dofile('tests/lua/runtime.lua')
local r, pressed, entity, callback, sounds, blocked = Runtime.new(), false, 10, nil, {}, 0
local e = r.env
local pendingChecks = 0
e.Volia.Vehicle={Controls={cinematicSlowmo=7},actionCooldownKey='vehicle',actionCooldownMilliseconds=1000}
e.Volia.Cooldowns={tryAction=function() return true end,notifyBlocked=function() blocked=blocked+1 end,
	checkAction=function() pendingChecks=pendingChecks+1; return false end}
e.Volia.Targeting={getTarget=function() return {providerId='vehicle',entity=entity} end}
e.Volia.UI={isScreenActive=function() return true end,isGameplayInputAvailable=function() return true end,
	send=function() end,requestServer=function(_,_,done) callback=done end}
e.PlayerPedId=function() return 1 end
e.GetVehiclePedIsIn=function() return 0 end
e.DoesEntityExist=function(id) return id==entity end
e.DisableControlAction=function() end
e.IsDisabledControlJustPressed=function() local value=pressed; pressed=false; return value end
e.NetworkGetNetworkIdFromEntity=function(id) return id==10 and 99 or 0 end
e.PlaySoundFromEntity=function(id,name,vehicle,set,network)
	assert(id==-1 and vehicle==10 and set=='PI_MENU_SOUNDS' and network==true)
	sounds[#sounds+1]=name
end
r.load('client/features/vehicle/locks.lua')
local function request() pressed=true; r.advance(1); assert(callback) end
request(); pressed=true; r.advance(1)
assert(pendingChecks==1, 'Повтор під час очікування перевіряє спільний КД')
r.advance(11000)
callback({ok=true,allowed=true,locked=true})
assert(sounds[1]=='REMOTE_CONTROL_CLOSE', 'Підтверджене замикання відтворює звук')
callback({ok=true,allowed=true,locked=true}); assert(#sounds==1, 'Повторна відповідь не дублює звук')
request(); callback({ok=true,allowed=false}); assert(#sounds==1, 'Відмова без звуку')
request(); callback({ok=true,cooldown=true}); assert(#sounds==1 and blocked==1, 'КД без звуку')
request(); callback({ok=true,unchanged=true,locked=true}); assert(#sounds==1, 'Незмінений стан без звуку')
request(); callback({ok=true,allowed=true,locked=false})
assert(sounds[2]=='REMOTE_CONTROL_OPEN', 'Підтверджене відмикання відтворює звук')
request(); entity=11; callback({ok=true,allowed=true,locked=true})
assert(#sounds==2, 'Видалений або замінений транспорт не озвучується')
print('PASS: lock and unlock sounds, failures, duplicates and stale vehicle')

e.GetVehiclePedIsIn=function() return 10 end
e.GetPedInVehicleSeat=function() return 2 end
local disabled=0
e.DisableControlAction=function() disabled=disabled+1 end
callback=nil; pressed=true;r.advance(150)
local before=disabled;r.advance(10)
assert(disabled-before==10 and callback==nil, 'Passenger lock control is blocked every frame and never sends a request')
