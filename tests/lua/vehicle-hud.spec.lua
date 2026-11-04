local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local visible, screen, vehicle, speed, forward, gear, class = false, 'game', 0, 0, 0, 0, 0
local detections, samples = 0, 0
local engine, indicatorLights = true, 0
e.Volia.UI = {
	isScreenActive = function(id) return screen == id end,
	isGameplayHudVisible = function() return visible end,
	send = function(message) r.sent[#r.sent + 1] = message end,
}
local driver = 7
e.GetPedInVehicleSeat = function() return driver end
e.PlayerPedId = function() return 7 end
e.GetVehiclePedIsIn = function(ped, last) assert(ped == 7 and last == false); detections = detections + 1; return vehicle end
e.DoesEntityExist = function(entity) return entity == vehicle end
e.GetEntitySpeed = function(entity) assert(entity == vehicle); samples = samples + 1; return speed end
e.GetEntitySpeedVector = function(entity, relative) assert(entity == vehicle and relative == true); return { y = forward } end
e.GetVehicleCurrentGear = function() return gear end
local fuel=48
e.GetVehicleFuelLevel=function()return fuel end
e.GetVehicleHandlingFloat=function()return 65 end
e.GetVehicleHighGear = function() return 6 end
e.GetVehicleClass = function() return class end
e.GetIsVehicleEngineRunning = function(entity) assert(entity == vehicle); return engine end
e.GetVehicleIndicatorLights = function(entity) assert(entity == vehicle); return indicatorLights end
r.load('shared/player/vehicle.lua')
r.load('client/core/ui/control-labels.lua')
local stopKey = 't_Q'
e.GetControlInstructionalButton = function(_,control) return control==85 and stopKey or 't_E' end
dofile('tests/lua/vehicle-state-fixture.lua')(r,'client');r.load('client/features/vehicle/hud-state.lua')
local Hud = e.Volia.VehicleHud
assert(Hud.speedKmh(10) == 36 and Hud.speedKmh(-1) == 0 and Hud.speedKmh(0/0) == 0)
for _, sample in ipairs({
	{ 1, 0, 0, 0, 'N' }, { 0, -3, 10, 0, 'R' }, { 0, 3, 10, 0, 'N' }, { 5, 20, 72, 0, '5' },
	{ 255, 3, 10, 0, '—' }, { -1, 3, 10, 0, '—' }, { 2.5, 3, 10, 0, '—' },
}) do assert(Hud.gear(sample[1], sample[2], sample[3], sample[4]) == sample[5]) end
for _, specialClass in ipairs({13,14,15,16,21}) do assert(Hud.gear(1, 3, 10, specialClass) == '—') end
for _, sample in ipairs({{'N',6,'R','1'}, {'R',6,false,'N'}, {'1',6,'N','2'}, {'3',6,'2','4'}, {'6',6,'5',false}, {'—',6,false,false}, {'1',0,false,false}}) do
	local previous, nextGear = Hud.adjacentGears(sample[1], sample[2])
	assert(previous == (sample[3] or nil) and nextGear == (sample[4] or nil))
end
for _, value in pairs(Hud.placeholders()) do assert(value == true) end
r.load('client/features/vehicle/hud.lua')
r.advance(1000)
assert(samples == 0 and detections == 0 and #r.sent == 1 and r.sent[1].payload.visible == false, 'Прихований HUD не читає транспорт')
visible = true
r.advance(500)
assert(samples == 0, 'Пішки немає native-збору швидкості')
vehicle, speed, forward, gear = 30, 10, 10, 2
r.advance(250)
local payload = r.sent[#r.sent].payload
assert(payload.previousGear == '1' and payload.nextGear == '3')
assert(payload.visible and payload.speed == 36 and payload.gear == '2')
assert(payload.engineKey == 'Q')
assert(payload.fuel.current == 48 and payload.fuel.capacity == 65, 'Fuel comes from native state until a server snapshot arrives')
assert(payload.status.engine and payload.status.seatbelt and payload.status.locks and payload.status.fuel)
assert(not payload.status.turnLeft and not payload.status.turnRight)
local signalCount = #r.sent
indicatorLights = 1
r.advance(50)
assert(r.sent[#r.sent].payload.status.turnLeft and not r.sent[#r.sent].payload.status.turnRight, 'Стан лівого поворотника оновлюється')
indicatorLights = 2
r.advance(50)
assert(not r.sent[#r.sent].payload.status.turnLeft and r.sent[#r.sent].payload.status.turnRight, 'Стан правого поворотника оновлюється')
indicatorLights = 3
r.advance(50)
assert(r.sent[#r.sent].payload.status.turnLeft and r.sent[#r.sent].payload.status.turnRight, 'Аварійка вмикає обидві стрілки')
indicatorLights = 0
r.advance(50)
assert(not r.sent[#r.sent].payload.status.turnLeft and not r.sent[#r.sent].payload.status.turnRight)
assert(#r.sent == signalCount + 4, 'Зміна лише поворотників публікується в HUD')
local sent = #r.sent
r.advance(500)
assert(#r.sent == sent, 'Незмінний стан не породжує NUI-повідомлення')
stopKey = 't_J'; r.advance(50)
assert(r.sent[#r.sent].payload.engineKey == 'J' and #r.sent == sent+1, 'Changed bindings update stationary HUD')
sent = #r.sent
engine = false
r.advance(50)
assert(r.sent[#r.sent].payload.engineKey == 'E')
assert(r.sent[#r.sent].payload.status.engine == false and #r.sent == sent + 1, 'Зміна лише двигуна надсилається одразу')
assert(r.sent[#r.sent].payload.status.seatbelt == true and r.sent[#r.sent].payload.status.fuel == true)
engine = 1
r.advance(50); assert(r.sent[#r.sent].payload.status.engine == true, 'Native boolean підтримує 1')
fuel=25
r.advance(50); assert(r.sent[#r.sent].payload.fuel.current == 25, 'Зміна об’єму оновлює HUD без зміни швидкості')
fuel=48
r.advance(50)
fuel=0
r.advance(50); assert(r.sent[#r.sent].payload.status.fuel == false, 'Окрема зміна стану надсилається без зміни швидкості')
fuel=48
r.advance(50); sent = #r.sent
local before = samples
r.emit('volia:ui:ready', 0); r.emit('volia:ui:ready', 0); r.advance(100)
assert(samples - before == 2 and #r.sent == sent + 1, 'UI ready повторює стан без нового циклу')
speed, forward, gear = 20, 20, 3
r.advance(50)
payload = r.sent[#r.sent].payload
assert(payload.speed > 36 and payload.speed < 72 and payload.gear == '3', 'Швидкість згладжується, передача змінюється одразу')
r.advance(1000); assert(r.sent[#r.sent].payload.speed == 72)
-- Стабільність на межі округлення.
for i = 1, 10 do speed = (i % 2 == 0 and 72.49 or 72.51) / 3.6; r.advance(50) end
assert(r.sent[#r.sent].payload.speed == 72)
vehicle, speed, forward, gear = 31, 2, -2, 0
r.advance(50)
assert(r.sent[#r.sent].payload.speed == 7 and r.sent[#r.sent].payload.gear == 'R', 'Зміна транспорту скидає згладжування')
class = 14; r.advance(50); assert(r.sent[#r.sent].payload.gear == '—')
vehicle = 0; r.advance(50)
assert(r.sent[#r.sent].payload.visible == false, 'Вихід ховає спідометр')
before = samples; r.advance(1000); assert(samples == before)
vehicle, class = 32, 0; r.advance(250); assert(r.sent[#r.sent].payload.visible)
visible = false; r.advance(50); assert(r.sent[#r.sent].payload.visible == false)
before = samples; r.advance(1000); assert(samples == before)
visible, screen = true, 'photo-studio'; r.advance(500); assert(samples == before)
screen = 'game'; r.advance(500); assert(r.sent[#r.sent].payload.visible)

driver=8;r.advance(250);assert(not r.sent[#r.sent].payload.visible, 'Passengers never see the speedometer')
driver=7;r.advance(250);assert(r.sent[#r.sent].payload.visible, 'Driver HUD returns after an explicit seat change')


-- A restriction change must publish even when speed and other indicators stay fixed.
local debuff={percent=25,limitKmh=150}
e.Volia.Vehicle.SpeedLimits={status=function()return debuff end}
sent=#r.sent;r.advance(50)
assert(#r.sent==sent+1 and r.sent[#r.sent].payload.speedDebuff.percent==25)
sent=#r.sent;debuff=nil;r.advance(50)
assert(#r.sent==sent+1 and r.sent[#r.sent].payload.speedDebuff==nil)

r.emit('onClientResourceStop', 0, 'other'); r.advance(50); assert(r.sent[#r.sent].payload.visible)
r.emit('onClientResourceStop', 0, 'volia'); before = samples; r.advance(500)
assert(samples == before and r.sent[#r.sent].payload.visible == false, 'Resource stop завершує цикл')
print('Успішно: vehicle HUD, швидкість, передачі, типи транспорту, заглушки, видимість, дедуплікація та єдиний цикл')
