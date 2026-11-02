local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env;local driver=101;local model=900;local exists=true
local actors={[1]={player=1,ped=101,characterId='driver-old',character={id='driver-old'},bucket=0},[2]={player=2,ped=102,characterId='victim',character={id='victim'},bucket=0}}
r.players[1]='A';r.players[2]='B'
e.Volia.Player.Identity={capture=function(player,character)return{characterId=character.id,player=player}end}
e.Volia.Vehicle={typeText=function()return{label='Автомобіль'}end}
r.load('shared/player/damage-sources.lua');r.load('shared/player/injuries.lua');local I=e.Volia.Player.Injuries
I.actor=function(player)return actors[player]end
I.History={captureAttacker=e.Volia.Player.Identity.capture}
e.DoesEntityExist=function()return exists end
e.GetVehiclePedIsIn=function(ped)return ped==driver and 500 or 0 end
e.GetPedInVehicleSeat=function()return driver end
e.NetworkGetNetworkIdFromEntity=function()return 42 end
e.NetworkGetEntityFromNetworkId=function(id)return id==42 and 500 or 0 end
e.GetEntityModel=function()return model end
e.GetEntityType=function()return 2 end
e.GetEntityRoutingBucket=function()return 0 end
e.GetEntityCoords=function()return{x=0,y=0,z=0}end
e.GetVehicleType=function()return'automobile'end
r.load('server/features/injuries/sources.lua')
I.trackDrivers()
assert(I.damageSource(actors[2],42).attacker.characterId=='driver-old')
driver=0
actors[1]={player=1,ped=201,characterId='source-reused',character={id='source-reused'},bucket=0}
local cause=I.damageSource(actors[2],42)
assert(cause.attacker.characterId=='driver-old'and cause.attribution=='recent-driver','An exited driver must retain the captured character, even after source reuse')
driver=201;I.trackDrivers()
assert(I.damageSource(actors[2],42).attacker.characterId=='source-reused','A new actual driver replaces the previous driver')
driver=0;model=901
assert(I.damageSource(actors[2],42).attacker==nil,'Reused entity handles must not inherit another vehicle driver')
model=900;r.advance(15100)
assert(I.damageSource(actors[2],42).attacker==nil,'Old driver evidence expires')
assert(I.damageSource(actors[2],-1)==nil)
actors[2].bucket=10
assert(I.damageSource(actors[2],42)==nil,'Evidence from another routing bucket is rejected')
print('PASS: damage source attribution retains recent driver identity, replaces actual drivers, rejects reuse, expired and cross-bucket evidence')

actors[2].bucket=0
e.Volia.Vehicle.ManeuversServer={getPusher=function(entity)
 assert(entity==500);return 1,actors[1].character
end}
cause=I.damageSource(actors[2],42)
assert(cause.attacker.characterId=='source-reused'and cause.attribution=='vehicle-pusher',
 'A verified pusher supplies attribution for a vehicle with no current driver')
e.Volia.Vehicle.ManeuversServer.getPusher=function()end
assert(I.damageSource(actors[2],42).attacker==nil,'A closed push cannot blame the former pusher')
