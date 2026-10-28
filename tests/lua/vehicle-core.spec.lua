local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local exists, kind = true, 2
e.DoesEntityExist = function() return exists end
e.GetEntityType = function() return kind end
e.GetEntityModel = function() return 123 end
e.GetVehicleClass = function() return 2 end
e.GetVehicleNumberPlateText = function() return 'TEST' end
r.load('shared/player/vehicle.lua')
r.load('server/features/vehicle/provider.lua')
r.load('server/features/vehicle/policies.lua')
r.load('server/features/vehicle/chat.lua')
local Vehicle = e.Volia.Vehicle
local hold = Vehicle.Hold.new(1000)
local function update(pressed, now, fired, progress)
	local actual, amount = Vehicle.Hold.update(hold, pressed, now)
	assert(actual == fired and amount == progress)
end
update(true, 100, false, 0)
update(true, 600, false, 0.5)
update(false, 700, false, 0)
update(true, 800, false, 0)
update(true, 1800, true, 1)
update(true, 2000, false, 1)
update(false, 2100, false, 0)
update(true, 4294967290, false, 0)
update(true, 994, true, 1)
local result = Vehicle.resolve(9)
assert(result.source == 'external' and result.id == nil and result.model == 123 and result.plate == 'TEST')
assert(result.fuel.current == 48 and result.fuel.capacity == 65)
Vehicle.setProvider({ find = function() return { id = 'car-1', name = 'Test', fuel = {current=5,capacity=10} } end })
result = Vehicle.resolve(9)
assert(result.source == 'managed' and result.id == 'car-1' and result.fuel.current == 5)
exists = false; assert(Vehicle.resolve(9) == nil)
exists = true; kind = 1; assert(Vehicle.resolve(9) == nil)
Vehicle.setPolicies({enter=function() return true end, startEngine=function() return false end, toggleLocks=function() return true end})
assert(Vehicle.checkPolicy('enter', {}, {}, {}))
assert(not Vehicle.checkPolicy('enter', {}, {}, {locked=true}), 'Замкнений транспорт не пропускає політика навіть при дозволі заглушки')
assert(not Vehicle.checkPolicy('startEngine', {}, {}, {}))
assert(not Vehicle.checkPolicy('unknown', {}, {}, {}))
assert(Vehicle.formatAction('enter', 2, 8) == 'сісти на мотоцикл.')
assert(Vehicle.formatAction('startEngine', 1, 14) == 'завести двигун човна.')
assert(Vehicle.formatAction('stopEngine', 1, 0) == 'заглушив двигун автомобіля.')
assert(Vehicle.formatAction('stopEngine', 2, 14) == 'заглушила двигун човна.')
assert(Vehicle.formatAction('seatbeltOn', 1, 0) == 'пристебнув пасок безпеки.')
assert(Vehicle.formatAction('seatbeltOff', 2, 0) == 'відстебнула пасок безпеки.')
assert(Vehicle.formatAction('flip', 2, 14) == 'перевернула човен, доклавши фізичних зусиль.')
assert(Vehicle.formatAction('flip', 1, 8) == 'перевернув мотоцикл, доклавши фізичних зусиль.')
assert(Vehicle.formatAction('push', 2, 0) == 'уперлася руками в автомобіль і почала його штовхати.')
local message
e.Volia.Player.Chat={publishAction=function(player,kind,text,_,options) message={player=player,kind=kind,text=text,options=options}; return true end}
assert(Vehicle.publishCompleted(1, 'stopEngine', {gender=2}, {class=14}))
assert(message.kind=='me' and message.text=='заглушила двигун човна.')
assert(Vehicle.publishCompleted(1, 'flip', {gender=1}, {class=8}, 'operation:1'))
assert(message.kind=='me' and message.options.source=='vehicle:flip' and message.options.id=='operation:1')
assert(not Vehicle.publishCompleted(1, 'startEngine', {gender=1}, {class=0}))
assert(Vehicle.formatAction('toggleLocks', 2, 0, false) == 'відімкнути автомобіль.')
assert(Vehicle.formatAction('toggleLocks', 1, 9, true) == 'замкнути позашляховик.')
print('Успішно: vehicle provider, policy та утримування')

assert(Vehicle.publishAttempt(1,'push',{gender=1},{class=0},false,nil,'operation:2'))
assert(message.kind=='try' and message.options.source=='vehicle:push:attempt' and message.options.id=='operation:2')
