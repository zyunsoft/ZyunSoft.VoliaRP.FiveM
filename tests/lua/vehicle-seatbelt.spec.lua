local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local ped, vehicle, class, active = 1, 10, 0, true
local model=100
e.GetEntityModel=function() return model end
local exitBlocks = 0
local exitPressed, lastWarning = false, nil
local deferredCallback, deferResponse, pendingChecks = nil, false, 0
local flyFlags = {[1]=false, [2]=true}
local prepared, exitRequests=0,0
 e.Volia.Vehicle = {Impact={update=function()end,isEjecting=function()return false end,prepareOccupant=function(p)assert(p==ped);prepared=prepared+1 end},tryAction=function() return true end}
e.Volia.Cooldowns = {tryAction=function() return true end, checkAction=function() pendingChecks=pendingChecks+1; return false end, try=function(key)
	if key ~= 'vehicle:seatbelt:exit-warning' then return true end
	if lastWarning and r.now-lastWarning < 3000 then return false end
	lastWarning=r.now; return true
end}
e.Volia.UI = {}
e.Volia.UI.isScreenActive = function() return active end
e.Volia.UI.isGameplayInputAvailable = function() return active end
e.Volia.UI.send = function(message) r.sent[#r.sent+1] = message end
e.Volia.UI.requestServer = function(name, data, callback)
	if name=='vehicle-exit-attempt' then exitRequests=exitRequests+1;return callback({ok=true,exited=false}) end
	assert(name == 'vehicle-seatbelt-toggle')
	if deferResponse then deferredCallback=callback; return end
	callback({ok=true,fastened=not data.fastened})
end
e.PlayerPedId = function() return ped end
e.GetVehiclePedIsIn = function() return vehicle end
e.DoesEntityExist = function(entity) return entity == vehicle or entity == 1 or entity == 2 end
e.IsEntityDead = function() return false end
e.GetVehicleClass = function() return class end
e.NetworkGetNetworkIdFromEntity = function(entity) return entity*10 end
e.GetPedConfigFlag = function(p, flag) assert(flag == 32); return flyFlags[p] end
e.SetPedConfigFlag = function(p, flag, value) assert(flag == 32); flyFlags[p] = value end
e.DisableControlAction = function(group, control, disabled)
	assert(group == 0 and control == 75 and disabled)
	exitBlocks = exitBlocks + 1
end
e.IsControlJustPressed=function() local pressed=exitPressed;exitPressed=false;return pressed end
e.IsDisabledControlJustPressed = function(_, control)
	assert(control == 75)
	local result=exitPressed; exitPressed=false; return result
end
local blocked=false
e.Volia.Player.Actions={allows=function()return not blocked end}
e.Volia.Minigames={start=function()error('Seatbelt must not start a minigame')end}
r.load('client/features/vehicle/seatbelt.lua')
local seatbelt = e.Volia.Vehicle.Seatbelt
r.emit('volia:ui:screen:applied', 0, { id = 'game' })
assert(seatbelt.state(ped, vehicle) == false)
assert(prepared==1,'Entry prepares native physics once')
assert(flyFlags[1] == false, 'Штатний виліт вимкнений: скрипт обробляє всіх пасажирів')
deferResponse=true
r.emit('volia:vehicle:seatbelt:toggle', 0)
r.emit('volia:vehicle:seatbelt:toggle', 0)
assert(pendingChecks==1, 'Повтор під час очікування перевіряє спільний КД')
deferredCallback({ok=true,fastened=true}); deferResponse=false
assert(seatbelt.state(ped, vehicle) == true)
r.emit('volia:vehicle:seatbelt:toggle', 0)
assert(seatbelt.state(ped, vehicle) == false)
r.emit('volia:vehicle:seatbelt:toggle', 0)
assert(seatbelt.state(ped, vehicle) == true)
assert(flyFlags[1] == false, 'Пристебнутий пасок вимикає стандартний виліт')
assert(seatbelt.state(ped, 0) == nil and seatbelt.state(ped, vehicle) == true, 'Застарілий HUD без авто не скидає активний пасок')
assert(seatbelt.state(2, vehicle) == nil and seatbelt.state(ped, vehicle) == true, 'Застарілий персонаж не скидає активний пасок')
r.advance(100)
assert(exitBlocks > 1, 'Вихід блокується в кожному кадрі, коли ремінь пристебнутий')
exitPressed=true; r.advance(1)
assert(exitRequests==1 and #r.sent==0, 'Спроба виходу передається серверу для RP чату без тоста')
exitPressed=true; r.advance(1)
assert(exitRequests==1, 'Повторні спроби не створюють потік повідомлень')
r.advance(3000); exitPressed=true; r.advance(1)
assert(exitRequests==2, 'Після затримки спроба доступна знову')
r.emit('volia:vehicle:seatbelt:toggle', 0)
r.advance(2)
assert(flyFlags[1] == false, 'Після відстібання штатний виліт не конкурує зі скриптом')
local blocksAfterUnbuckle = exitBlocks
r.advance(100)
assert(exitBlocks == blocksAfterUnbuckle, 'Після відстібання вихід знову доступний')
r.emit('volia:vehicle:seatbelt:toggle', 0)
r.emit('volia:ui:screen:applied', 0, { id = 'game' })
assert(seatbelt.state(ped, vehicle) == true, 'Оновлення поточного екрана не змінює ремінь')
r.emit('volia:ui:screen:applied', 0, { id = 'character-selection' })
r.emit('volia:ui:screen:applied', 0, { id = 'game' })
assert(seatbelt.state(ped, vehicle) == false, 'Зміна екрана скидає стан')
vehicle = 11; r.advance(1)
assert(seatbelt.state(ped, vehicle) == false, 'Інший транспорт має початковий стан')
ped = 2; assert(seatbelt.state(ped, vehicle) == false)
assert(flyFlags[1] == false, 'Початковий прапорець попереднього персонажа відновлено')
vehicle, class = 12, 8
assert(seatbelt.state(ped, vehicle) == nil, 'Мотоцикл не підтримує ремінь')
assert(flyFlags[2] == true, 'Для мотоцикла повернено початковий прапорець')
r.emit('volia:vehicle:seatbelt:toggle', 0)
assert(seatbelt.state(ped, vehicle) == nil)
vehicle = 0; r.advance(1)
vehicle, class = 11, 0; r.advance(300)
assert(seatbelt.state(ped, vehicle) == false, 'Повторна посадка скидає стан')
active = false; r.advance(1)
assert(seatbelt.state(ped, vehicle) == false)
r.emit('onClientResourceStop', 0, 'volia')
assert(flyFlags[2] == true, 'Зупинка ресурсу відновлює початковий прапорець')
print('Успішно: стан ременя, перемикання, типи транспорту та скидання')

vehicle=10; class=0; active=true
assert(seatbelt.state(ped,vehicle)==false)
r.emit('volia:vehicle:seatbelt:toggle',0)
assert(seatbelt.state(ped,vehicle)==true)
model=101
assert(seatbelt.state(ped,vehicle)==false, 'A reused vehicle handle cannot inherit a fastened belt')

r.emit('volia:vehicle:seatbelt:toggle',0)
assert(seatbelt.state(ped,vehicle)==true)
deferResponse=true
r.emit('volia:vehicle:seatbelt:toggle',0)
r.emit('volia:player:character:loading',0)
assert(seatbelt.state(ped,vehicle)==false,'Character loading resets the belt even if the ped and vehicle handles stay the same')
deferredCallback({ok=true,fastened=true})
assert(seatbelt.state(ped,vehicle)==false,'A response belonging to the previous character cannot fasten the new character belt')

-- A delayed terminal reply still belongs to this occupied vehicle. Do not invent a new operation.
deferResponse=true
r.emit('volia:vehicle:seatbelt:toggle',0)
r.advance(12000)
r.emit('volia:vehicle:seatbelt:toggle',0)
local before=pendingChecks
assert(before>=2,'A slow operation remains pending through the shared transport')
deferredCallback({ok=true,fastened=true})
assert(seatbelt.state(ped,vehicle)==true,'A response after ten seconds must reconcile the local belt')

deferResponse=false;blocked=true
r.emit('volia:vehicle:seatbelt:toggle',0)
assert(seatbelt.state(ped,vehicle)==true,'Knock prevents immediate belt changes')
blocked=false;r.emit('volia:vehicle:seatbelt:toggle',0)
assert(seatbelt.state(ped,vehicle)==false,'One press unfastens without a minigame')
print('PASS: immediate belt action respects shared policy and never starts a minigame')
