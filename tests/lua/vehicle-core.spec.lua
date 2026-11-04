local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local exists, kind = true, 2
e.DoesEntityExist = function() return exists end
e.GetEntityType = function() return kind end
e.GetEntityModel = function() return 123 end
e.GetVehicleClass = function() return 2 end
e.GetVehicleNumberPlateText = function() return 'TEST' end
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/provider.lua')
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
assert(result.fuel==nil, 'Unknown external fuel is not fabricated')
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
assert(Vehicle.formatAction('seatbeltOn', 1, 0) == 'витягнув пасок безпеки та застебнув його.')
assert(Vehicle.formatAction('seatbeltOff', 2, 0) == 'натиснула на кнопку замка й відстебнула пасок безпеки.')
assert(Vehicle.formatAction('flip', 1, 8)==nil,'Flip completion has no duplicate ME text')
assert(Vehicle.formatAction('push', 2, 0) == 'уперлася руками в автомобіль і почала його штовхати.')
local message
local outcomes={}
e.Volia.Player.Chat={publishAction=function(player,kind,text,_,options) if kind=='do' then outcomes[#outcomes+1]={text=text,options=options};return true end;message={player=player,kind=kind,text=text,options=options}; return true end}
assert(Vehicle.publishCompleted(1, 'stopEngine', {gender=2}, {class=14}))
assert(message.kind=='me' and message.text=='заглушила двигун човна.')
assert(not Vehicle.publishCompleted(1, 'flip', {gender=1}, {class=8}, 'operation:1'))
assert(Vehicle.publishOutcome(1,'flip',{class=8},true,'operation:1'))
assert(outcomes[#outcomes].text=='Транспорт поставлено на колеса.')
assert(not Vehicle.publishCompleted(1, 'startEngine', {gender=1}, {class=0}))
assert(Vehicle.formatAction('toggleLocks', 2, 0, false) == 'відімкнути автомобіль.')
assert(Vehicle.formatAction('toggleLocks', 1, 9, true) == 'замкнути позашляховик.')
print('Успішно: vehicle provider, policy та утримування')

assert(Vehicle.publishAttempt(1,'push',{gender=1},{class=0},false,nil,'operation:2'))
assert(message.kind=='try' and message.options.source=='vehicle:push:attempt' and message.options.id=='operation:2')


-- Reproduce FXServer without the client-only detailed class native.
kind=2
e.GetVehicleClass=nil
local networkType='boat'
e.GetVehicleType=function() return networkType end
Vehicle.setProvider({find=function() return nil end})
for _,sample in ipairs({
 {kind='boat',text='сісти у човен на пасажирське місце №1.'},
 {kind='plane',text='сісти у літак на пасажирське місце №1.'},
 {kind='heli',text='сісти у гелікоптер на пасажирське місце №1.'},
 {kind='bike',text='сісти на двоколісний транспорт на пасажирське місце №1.'},
 {kind='train',text='сісти у поїзд на пасажирське місце №1.'},
 {kind='unknown',text='сісти у транспорт на пасажирське місце №1.'},
}) do
 networkType=sample.kind
 local vehicle=Vehicle.resolve(9)
 assert(vehicle.class==nil and vehicle.type==networkType)
 assert(Vehicle.publishAttempt(1,'enter',{gender=1},vehicle,true,nil,'entry:'..networkType,{seat=0}))
 assert(message.text==sample.text, sample.kind..': '..message.text)
end
networkType='boat'
assert(Vehicle.publishCompleted(1,'stopEngine',{gender=1},Vehicle.resolve(9)))
assert(message.text=='заглушив двигун човна.', 'Other vehicle actions share the same fallback')
networkType='plane'
Vehicle.publishAttempt(1,'enter',{gender=1},Vehicle.resolve(9),false,nil,nil,{seat=-1})
assert(message.text=='сісти у літак на місце пілота.')
networkType='automobile'
Vehicle.publishAttempt(1,'enter',{gender=1},Vehicle.resolve(9),true,nil,nil,{seat=3})
assert(message.text=='сісти в автомобіль на пасажирське місце №4.')
Vehicle.publishAttempt(1,'enter',{gender=1},Vehicle.resolve(9),true,nil,nil,{seat=-1})
assert(message.text=='сісти в автомобіль за кермо.')
networkType='bike'
Vehicle.setProvider({find=function() return {class=13} end})
assert(Vehicle.resolve(9).class==13)
Vehicle.publishAttempt(1,'enter',{gender=1},Vehicle.resolve(9),true,nil,nil,{seat=-1})
assert(message.text=='сісти на велосипед за кермо.', 'A known detailed class takes precedence over the network type')
print('PASS: server-only type resolution, neutral unknown type, driver/pilot and numbered passenger seats')

assert(Vehicle.formatAction('exit',1,0)=='вийти з автомобіля.')

local rolls=0
e.math=setmetatable({random=function()rolls=rolls+1;return rolls%2==1 and 1 or 2 end},{__index=math})
r.load('server/features/vehicle/policies.lua')
assert(not Vehicle.checkPolicy('seatbelt',{},{},{}) and rolls==0,
 'Seatbelt no longer has a random policy')
for _,name in ipairs({'enter','startEngine','toggleLocks','hotwire','lockpick'})do
 assert(Vehicle.checkPolicy(name,{},{},{}) and rolls==0,'Default action policy succeeds without randomness: '..name)
end
assert(not Vehicle.checkPolicy('enter',{},{},{locked=true}),'Default success cannot bypass a locked vehicle')
Vehicle.setPolicies({enter=function()return true end,startEngine=function()return true end,toggleLocks=function()return true end})
assert(Vehicle.checkPolicy('enter',{},{},{}) and rolls==0,'Other vehicle policies remain configurable')
assert(Vehicle.checkPolicy('hotwire',{},{},{}) and Vehicle.checkPolicy('lockpick',{},{},{}) and rolls==0,
 'Omitted optional policies keep deterministic defaults')
