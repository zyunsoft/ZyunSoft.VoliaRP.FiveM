local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
r.load('shared/world/zones.lua')
local Zones = e.Volia.World.Zones
local function square(size) return {{x=-size,y=-size},{x=size,y=-size},{x=size,y=size},{x=-size,y=size}} end
local definitions = {
	{id='yellow',type='yellow',points=square(100),minZ=-100,maxZ=100,bucket=0,priority=900},
	{id='green-b',type='green',points=square(20),minZ=-20,maxZ=20,bucket=0,priority=0},
	{id='green-a',type='green',points=square(20),minZ=-20,maxZ=20,bucket=0,priority=0},
}
assert(Zones.resolve(definitions,{x=0,y=0,z=0},0).id == 'green-a')
assert(Zones.resolve(definitions,{x=50,y=0,z=0},0).type == 'yellow')
assert(Zones.resolve(definitions,{x=101,y=0,z=0},0) == nil)
assert(Zones.resolve(definitions,{x=0,y=0,z=0},9) == nil)
assert(Zones.resolve(definitions,{x=0/0,y=0,z=0},0) == nil)
assert(Zones.resolve(definitions,{x=0,y=0,z=101},0) == nil)
-- Контур може бути увігнутим; напрям обходу не змінює результат.
local polygon = {type='green',bucket=0,minZ=0,maxZ=10,points={
	{x=0,y=0},{x=6,y=0},{x=6,y=2},{x=2,y=2},{x=2,y=6},{x=0,y=6}}}
assert(Zones.contains(polygon,{x=1,y=5,z=5},0))
assert(not Zones.contains(polygon,{x=4,y=4,z=5},0), 'Виріз увігнутого контуру не належить зоні')
for _, position in ipairs({{x=0,y=0,z=0},{x=3,y=0,z=10},{x=2,y=4,z=5}}) do
	assert(Zones.contains(polygon,position,0), 'Вершини, ребра та межі висоти включені')
end
assert(not Zones.contains(polygon,{x=1,y=1,z=-0.01},0))
assert(not Zones.contains(polygon,{x=1,y=1,z=10.01},0))
local reversed = {}
for i=#polygon.points,1,-1 do reversed[#reversed+1]=polygon.points[i] end
polygon.points=reversed
assert(Zones.contains(polygon,{x=1,y=5,z=5},0))
assert(not Zones.contains(polygon,{x=4,y=4,z=5},0))
polygon.points={{x=0,y=0},{x=1,y=0},{x=0,y=1}}
assert(not Zones.contains(polygon,{x=0,y=0,z=5},0), 'Потрібно щонайменше чотири вершини')
polygon.points=square(2);polygon.points[2].x=0/0
assert(not Zones.contains(polygon,{x=0,y=0,z=5},0))
polygon.points={{x=0,y=0},{x=1,y=0},{x=2,y=0},{x=3,y=0}}
assert(not Zones.contains(polygon,{x=0,y=0,z=5},0), 'Вироджений контур відхиляється')
polygon.points=square(2);polygon.minZ=11
assert(not Zones.contains(polygon,{x=0,y=0,z=5},0))
assert(Zones.policy({type='normal'}).canAttack and Zones.policy({type='yellow'}).canAttack)
assert(not Zones.policy({type='green'}).canAttack)
local privateZone = {id='private',type='green',bucket=9,minZ=-10,maxZ=10,points=square(10)}
assert(Zones.resolve({privateZone},{x=0,y=0,z=0},9)==nil, 'Зони заборонені навіть із визначенням приватного виміру')
local positions = {[101]={x=0,y=0,z=0},[102]={x=150,y=0,z=0}}
local buckets = {[1]=0,[2]=0}
local characters = {[1]='one',[2]='two'}
local screens = {[1]='game',[2]='game'}
local screenHandler, dimensionHandler, command
local cancelled, changes = false, 0
r.players[1],r.players[2] = 'one','two'
e.GlobalState = {}
e.Volia.Player.Dimension = {StateKey='dimension'}
e.Volia.Player.State = {
	getSelectedCharacterId=function(player) return characters[player] end,
	onChange=function(_,callback) dimensionHandler=callback end,
}
e.Volia.ServiceClient = {Server={PlayerConnection={get=function(player)
	if characters[player] then return {characters={{id=characters[player],status=2}}} end
end}}}
e.Volia.UI.Screens = { get=function(player) return screens[player] and {id=screens[player]} or nil end,
	onChange=function(callback) screenHandler=callback end }
e.GetPlayerPed = function(player) return r.players[player] and player+100 or 0 end
e.DoesEntityExist = function(entity) return positions[entity] ~= nil end
e.GetEntityCoords = function(entity) return positions[entity] end
e.GetPlayerRoutingBucket = function(player) return buckets[player] or 0 end
e.NetworkGetEntityFromNetworkId = function(id) return id == 1 and 101 or id == 2 and 102 or 0 end
e.CancelEvent = function() cancelled = true end
e.RegisterCommand = function(_,callback,restricted) assert(restricted); command=callback end
e.GetConvarInt = function() return 0 end
e.IsPlayerAceAllowed = function() return true end
Zones.Provider = {list=function() return definitions end}
e.AddEventHandler('volia:zones:changed',function() changes=changes+1 end)
r.load('server/features/zones/state.lua')
r.load('server/features/zones/damage.lua')
r.advance(1)
assert(Zones.get(1).type == 'green' and not Zones.canEquipWeapon(1,'weapon',{}))
assert(Zones.canEquipWeapon(2,'weapon',{}))
local count=changes
r.advance(500)
assert(changes==count, 'Незмінний стан не реплікується повторно')
-- Підроблений опублікований стан не змінює авторитетну політику сервера.
e.GlobalState[Zones.StatePrefix..1]={type='normal'}
assert(Zones.get(1).type=='green')
local function event(name,sender,data,expected)
	cancelled=false; r.emit(name,0,sender,data); assert(cancelled==expected,name)
end
event('weaponDamageEvent',2,{hitGlobalId=1},true)
event('weaponDamageEvent',2,{hitGlobalId=0,hitGlobalIds={2,1}},true)
event('weaponDamageEvent',1,{hitGlobalId=2},true)
event('weaponDamageEvent',2,{hitGlobalId=2},false)
event('startProjectileEvent',1,{},true)
event('startProjectileEvent',2,{},false)
event('explosionEvent',2,{posX=0,posY=0,posZ=0},true)
event('explosionEvent',2,{posX=200,posY=0,posZ=0},false)
event('fireEvent',2,{{posX=0,posY=0,posZ=0}},true)
positions[101]={x=50,y=0,z=0}
assert(Zones.get(1).type=='yellow' and Zones.canEquipWeapon(1,'weapon',{}))
positions[101]={x=200,y=0,z=0}
assert(Zones.get(1).type=='normal')
positions[101]={x=0,y=0,z=0}; buckets[1]=10
dimensionHandler(1);r.advance(1)
assert(Zones.get(1).type=='normal', 'Приватний вимір не успадковує зони загального світу')
buckets[1]=0
assert(Zones.get(1).type=='green')
characters[1]='replacement'
assert(Zones.get(1).characterId=='replacement')
screens[1]='character-selection';screenHandler(1)
assert(Zones.get(1)==nil and not Zones.canEquipWeapon(1,'weapon',{}))
assert(e.GlobalState[Zones.StatePrefix..1]==nil)
command(1)
assert(#r.sent==0, 'Візуалізація вимкнена поза dev-режимом')
screens[1]='game'; Zones.get(1)
r.emit('playerDropped',1)
assert(e.GlobalState[Zones.StatePrefix..1]==nil)
r.emit('onResourceStop',0,'volia')
assert(e.GlobalState[Zones.StatePrefix..2]==nil)
r.advance(300)
print('Успішно: пріоритети, полігони, серверна авторитетність, бойові події, зміна персонажа, вимірів та очищення')
