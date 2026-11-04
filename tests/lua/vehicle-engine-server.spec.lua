local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local handlers, attempts, completed = {}, {}, {}
local engine, driver, bucket, allowed = false, 4, 0, true
local model=100
e.GetEntityModel=function() return model end
e.Volia.UI = { Requests = {register = function(name, fn) handlers[name] = fn end}, Screens = {get=function() return {id='game'} end} }
e.Volia.Player = { State = {getSelectedCharacterId=function() return 'c1' end} }
local connection = {characters={{id='c1',status=2,gender=1}}}
e.Volia.ServiceClient = {Server={PlayerConnection={get=function() return connection end}}}
e.Volia.Vehicle = {
	publishReason=function()return true end,
	resolve=function(entity) return {entity=entity, class=0} end,
	checkPolicy=function() return allowed end,
	consumeAction=function() return true end,
	publishAttempt=function(_, _, _, _, success) attempts[#attempts+1]=success end,
	publishCompleted=function(_, action, character, vehicle) completed[#completed+1]={action=action,gender=character.gender,vehicle=vehicle.entity} end,
}
e.Volia.Cooldowns={try=function() return true end}
e.GetPlayerPed=function() return 4 end
e.NetworkGetEntityFromNetworkId=function(id) return id == 10 and 20 or 0 end
e.DoesEntityExist=function() return true end
e.GetEntityType=function() return 2 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetEntityRoutingBucket=function() return bucket end
e.GetVehiclePedIsIn=function() return 20 end
e.GetPedInVehicleSeat=function() return driver end
e.GetIsVehicleEngineRunning=function() return engine end
r.load('server/core/player/context.lua');dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/engine.lua')
local function request(name, data, id)
	local response
	handlers[name](1, data, function(result) response=result end, {id=id or 'request:1'})
	return function() return response end
end
driver=5; assert(not request('vehicle-engine-request',{networkId=10,running=true})().ok)
driver=4; bucket=1; assert(not request('vehicle-engine-request',{networkId=10,running=true})().ok)
bucket=0; allowed=false
assert(request('vehicle-engine-request',{networkId=10,running=true,authorize=true})().allowed == false and attempts[1] == false,
	'Дані клієнта не можуть підмінити серверну політику')
allowed=true
local authorization=request('vehicle-engine-request',{networkId=10,running=true},'request:2')()
assert(authorization.ok and authorization.allowed and authorization.token=='request:2')
assert(not request('vehicle-engine-confirm',{token='wrong'})().ok)
local confirmation=request('vehicle-engine-confirm',{token='request:2'})
assert(confirmation()==nil, 'Немає успіху до підтвердження стану сервером')
assert(not request('vehicle-engine-request',{networkId=10,running=true},'overlap')().ok, 'Pending confirmation excludes a competing grant')
assert(not request('vehicle-engine-confirm',{token='request:2'})().ok, 'Concurrent confirmation does not duplicate polling')
engine=true; r.advance(100)
assert(confirmation().ok and attempts[2] == true)
assert(not request('vehicle-engine-confirm',{token='request:2'})().ok, 'Повторне підтвердження відхилено')
local stop=request('vehicle-engine-request',{networkId=10,running=false},'request:3')()
assert(stop.allowed)
local stopped=request('vehicle-engine-confirm',{token='request:3'})
assert(stopped()==nil and #completed==0, 'ME не публікується до підтвердження вимкнення')
engine=false; r.advance(100)
assert(stopped().ok and #attempts == 2, 'Вимкнення не створює додатковий TRY')
assert(#completed==1 and completed[1].action=='stopEngine' and completed[1].gender==1 and completed[1].vehicle==20)
assert(not request('vehicle-engine-confirm',{token='request:3'})().ok and #completed==1, 'Повторне підтвердження не дублює ME')
engine=true
assert(request('vehicle-engine-request',{networkId=10,running=false},'request:4')().allowed)
local failed=request('vehicle-engine-confirm',{token='request:4'})
r.advance(2100)
assert(not failed().ok and #completed==1, 'Технічна помилка не створює ME про вимкнення')
engine=nil
assert(not request('vehicle-engine-request',{networkId=10,running=false},'request:5')().ok, 'Невідомий стан двигуна не вважається вимкненим')
engine=true
assert(request('vehicle-engine-request',{networkId=10,running=false},'request:6')().allowed)
local oldSession=request('vehicle-engine-confirm',{token='request:6'})
connection={characters={{id='c1',status=2,gender=1}}}
engine=false; r.advance(100)
assert(not oldSession().ok and #completed==1, 'Запізніла відповідь не застосовується до нової сесії')
engine=true
assert(request('vehicle-engine-request',{networkId=10,running=false},'request:7')().allowed)
engine=nil
assert(not request('vehicle-engine-confirm',{token='request:7'})().ok and #completed==1,
	'Невідомий стан не підтверджує вимкнення і не створює повідомлення')
engine=false; allowed=false
local customResult, reports
reports={}
e.Volia.Vehicle.Engine.request(1,{networkId=10,running=true},{id='future:1'},{context={method='future'},
	authorize=function(character,vehicle,context)
		assert(character.id=='c1' and vehicle.entity==20 and context.method=='future' and context.running and not context.currentRunning)
		return true
	end,
	report=function(success,character,vehicle,running) reports[#reports+1]={success=success,id=character.id,vehicle=vehicle.entity,running=running} end,
},function(result) customResult=result end)
assert(customResult.ok and customResult.allowed and #reports==0)
local customConfirm=request('vehicle-engine-confirm',{token='future:1'})
engine=true; r.advance(100)
assert(customConfirm().ok and #reports==1 and reports[1].success and reports[1].running,
	'Майбутня механіка отримує результат лише після підтвердження двигуна')
assert(#attempts==3 and #completed==1, 'Власна механіка керує своїм повідомленням')
engine=false; allowed=true
assert(request('vehicle-engine-request',{networkId=10,running=true},'request:slow')().allowed)
local slowStart=request('vehicle-engine-confirm',{token='request:slow'})
r.advance(3000)
assert(slowStart()==nil and #attempts==3, 'Штатному запуску надано час без завчасного повідомлення')
engine=true; r.advance(100)
assert(slowStart().ok and #attempts==4 and attempts[4], 'Повільний запуск підтверджується лише після зміни стану')
engine=false
assert(request('vehicle-engine-request',{networkId=10,running=true},'request:failed-start')().allowed)
local failedStart=request('vehicle-engine-confirm',{token='request:failed-start'})
r.advance(5100)
assert(not failedStart().ok and #attempts==5 and attempts[5]==false, 'Непідтверджений запуск не оголошується успішним')
print('Успішно: серверні перевірки водія, політики та підтвердження двигуна')

engine=false
assert(request('vehicle-engine-request',{networkId=10,running=true},'reused:model')().allowed)
local replaced=request('vehicle-engine-confirm',{token='reused:model'})
model=101; engine=true; r.advance(100)
assert(not replaced().ok and #attempts==5, 'Reused handles with another model cannot confirm an old action')

engine=false
e.GetEntityHealth=function() return 0 end
assert(not request('vehicle-engine-request',{networkId=10,running=true},'dead:driver')().ok, 'A dead driver cannot authorize an engine action')
