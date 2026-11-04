local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local s={messages={},occupied=0,seat=-1,engine=false,model=100,connection={characters={{id='c',status=2,gender=1}}}}
 local handlers={}
 e.Volia.UI={Requests={register=function(name,fn)handlers[name]=fn end},Screens={get=function()return{id='game'}end,onChange=function()end}}
 e.Volia.Player.State={getSelectedCharacterId=function()return 'c'end}
 e.Volia.Player.Chat={publishAction=function(player,kind,text,outcome,options)
  s.messages[#s.messages+1]={kind=kind,text=text,outcome=outcome,id=options and options.id};return true
 end}
 e.Volia.ServiceClient={Server={PlayerConnection={get=function()return s.connection end}}}
 e.Volia.Cooldowns={try=function()return true end}
 e.GetPlayerPed=function()return 4 end
 e.NetworkGetEntityFromNetworkId=function(id)return id==10 and 20 or 0 end
 e.DoesEntityExist=function()return true end
 e.GetEntityType=function()return 2 end
 e.GetEntityModel=function()return s.model end
 e.GetPlayerRoutingBucket=function()return 0 end
 e.GetEntityRoutingBucket=function()return 0 end
 e.GetEntityCoords=function()return{x=0,y=0,z=0}end
 e.GetVehiclePedIsIn=function()return s.occupied end
 e.GetPedInVehicleSeat=function(_,seat)return s.occupied==20 and seat==s.seat and 4 or 0 end
 e.GetVehicleModelNumberOfSeats=function()return 4 end
 e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.GetVehicleType=function()return'automobile'end
 e.GetIsVehicleEngineRunning=function()return s.engine end
 e.SetConvarReplicated=function()end
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
 e.Volia.Vehicle.resolve=function()return{entity=20,class=0,type='automobile'}end
 e.Volia.Vehicle.checkPolicy=function()return true end
 r.load('server/features/vehicle/chat.lua');r.load('server/core/player/context.lua');r.load('server/features/vehicle/seatbelt.lua')
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/engine.lua');r.load('server/features/vehicle/entry.lua')
 local serial=0
 function s.call(name,data)
  serial=serial+1;local result
  handlers[name](1,data,function(value)result=value end,{id='op:'..serial})
  return function()return result end
 end
 return r,e,s
end
local r,e,s=fixture()
local entry=s.call('vehicle-enter-request',{networkId=10,seat=-1})()
s.occupied=20
s.call('vehicle-seatbelt-toggle',{networkId=10,fastened=false})
assert(#s.messages==4 and s.messages[1].kind=='try' and s.messages[1].text:find('сісти')
 and s.messages[2].kind=='do' and s.messages[3].kind=='me' and s.messages[3].outcome==nil and s.messages[3].text:find('пасок'),'Observed entry is published before buckling even when its client confirm is late')
s.seat=0
local confirmed=s.call('vehicle-enter-confirm',{token=entry.token,seated=true})()
assert(confirmed.ok and confirmed.reported and #s.messages==4,'Late entry confirm acknowledges the previously observed result after a seat change without duplicates')

r,e,s=fixture();s.occupied=20
local start=s.call('vehicle-engine-request',{networkId=10,running=true})()
local confirmation=s.call('vehicle-engine-confirm',{token=start.token})
assert(confirmation()==nil and #s.messages==0)
s.engine=true
s.call('vehicle-seatbelt-toggle',{networkId=10,fastened=false})
assert(#s.messages==4 and s.messages[1].kind=='try' and s.messages[2].kind=='do' and s.messages[3].kind=='me' and s.messages[3].outcome==nil,
 'Confirmed engine TRY and DO precede a dependent belt message')
r.advance(100)
assert(confirmation().ok and #s.messages==4,'Delayed engine poll does not publish again')

r,e,s=fixture();s.occupied=20
local exiting=s.call('vehicle-exit-attempt',{networkId=10})
s.call('vehicle-seatbelt-toggle',{networkId=10,fastened=false})
local count=#s.messages;r.advance(6100)
assert(exiting().ok==false and #s.messages==count and count==3,'Buckling cancels the earlier exit without a late failed TRY')

r,e,s=fixture();s.occupied=20
local exiting=s.call('vehicle-exit-attempt',{networkId=10})
s.connection={characters={{id='c',status=2,gender=1}}};s.occupied=0;r.advance(100)
assert(exiting().ok==false and #s.messages==0,'An old exit cannot narrate into a replacement connection')

r,e,s=fixture();s.locked=true
s.call('vehicle-enter-request',{networkId=10,seat=0})
assert(#s.messages==0,'Fixture policy is responsible for lock denial')
e.Volia.Vehicle.checkPolicy=function(_,_,_,context)return not context.locked end
s.call('vehicle-enter-request',{networkId=10,seat=0})
assert(#s.messages==2 and s.messages[1].outcome=='failure' and s.messages[2].kind=='do'
 and s.messages[2].text=='Двері автомобіля замкнені; сісти на переднє пасажирське місце не вдалося.','A known locked door produces TRY then its factual DO reason')
print('PASS: actual entry/engine/belt/exit modules preserve narrative order, reasons, cancellation and single publication')
