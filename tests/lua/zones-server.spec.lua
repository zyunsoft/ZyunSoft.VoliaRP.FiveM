local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
r.load('shared/world/zones.lua')
local Zones = e.Volia.World.Zones
local function square(size) return {{x=-size,y=-size},{x=size,y=-size},{x=size,y=size},{x=-size,y=size}} end
r.load('server/features/zones/provider.lua')
local configuredZones = Zones.Provider.list()
assert(Zones.resolve(configuredZones, {x=215,y=-920,z=30.7}, 0).type == 'green', 'Green з провайдера має проходити резолвер')
assert(Zones.resolve(configuredZones, {x=315,y=-920,z=30.7}, 0).type == 'yellow', 'Yellow з провайдера має проходити резолвер')
assert(Zones.resolve(configuredZones, {x=1000,y=1000,z=30.7}, 0) == nil, 'Поза зонами має лишатися normal')
for _, sample in ipairs({
	{position={x=245,y=-890,z=31}, expected='legion-yellow'},
	{position={x=307,y=-595,z=43.3}, expected='pillbox-green'},
	{position={x=380,y=-595,z=44}, expected='pillbox-yellow'},
	{position={x=425,y=-979,z=30.7}, expected='mission-row-green'},
}) do
	local zone = Zones.resolve(configuredZones, sample.position, 0)
	assert(zone and zone.id == sample.expected, 'Тестовий контур має визначати ' .. sample.expected)
end
assert(Zones.resolve(configuredZones,{x=450,y=-950,z=31},0) == nil, 'Виріз Mission Row лишається поза зоною')
assert(Zones.resolve(configuredZones,{x=215,y=-920,z=48},0) == nil, 'Висотні межі заглушок обмежують зони')
local xyz = {type='green',bucket=0,depth=2,height=5,points={
	{x=0,y=0,z=10},{x=8,y=0,z=11},{x=8,y=3,z=12},{x=3,y=3,z=13},{x=3,y=8,z=12},{x=0,y=8,z=11}}}
assert(Zones.contains(xyz,{x=1,y=6,z=8},0), 'XYZ-контур враховує нижній відступ')
assert(Zones.contains(xyz,{x=1,y=6,z=18},0), 'XYZ-контур враховує верхній відступ')
assert(not Zones.contains(xyz,{x=1,y=6,z=18.01},0))
assert(not Zones.contains(xyz,{x=5,y=5,z=12},0), 'Увігнутий виріз XYZ-контру не входить у зону')
xyz.points[3].z = 0/0
assert(not Zones.contains(xyz,{x=1,y=1,z=12},0), 'Некоректний Z відхиляється')
xyz.points[3].z = nil
assert(not Zones.contains(xyz,{x=1,y=1,z=12},0), 'Без явних меж висоти всі точки мають містити Z')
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
local notices = {}
e.Volia.Player.Chat = { notice=function(player, text, title, personalAction, options)
	notices[#notices+1]={player=player,text=text,title=title,personalAction=personalAction,options=options}
end }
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
e.Volia.Admin={Operator={register=function(_,run)command=run end}}
r.load('server/core/player/context.lua');r.load('server/features/zones/state.lua')
r.load('server/features/zones/notices.lua')
r.load('server/features/zones/damage.lua')
r.advance(1)
assert(Zones.get(1).type == 'green' and not Zones.canEquipWeapon(1,'weapon',{}))
assert(Zones.canEquipWeapon(2,'weapon',{}))
assert(#notices==1 and notices[1].player==1 and notices[1].title=='Зони' and notices[1].text:find('зеленій'), 'Initial special-zone presence is personal and visible')
local count=changes
r.advance(500)
assert(changes==count, 'Незмінний стан не реплікується повторно')
assert(#notices==1, 'Polling never repeats zone notices')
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
assert(#notices==2 and notices[2].text:find('жовтій'), 'Green to yellow announces the new state once')
positions[101]={x=200,y=0,z=0}
assert(Zones.get(1).type=='normal')
assert(#notices==3 and notices[3].text:find('залишили жовту'), 'Leaving a zone is visible')
for _,notice in ipairs(notices) do
	assert(notice.personalAction==false and notice.options.automatic==true,
		'Notices duplicating HUD state use the central automatic-message filter')
end
positions[101]={x=0,y=0,z=0}; buckets[1]=10
dimensionHandler(1);r.advance(1)
assert(Zones.get(1).type=='normal', 'Приватний вимір не успадковує зони загального світу')
buckets[1]=0
assert(Zones.get(1).type=='green')
characters[1]='replacement'
assert(Zones.get(1).characterId=='replacement')
local noticeCount=#notices
screens[1]='character-selection';screenHandler(1)
assert(#notices==noticeCount, 'Leaving gameplay is not a physical zone exit')
assert(Zones.get(1)==nil and not Zones.canEquipWeapon(1,'weapon',{}))
assert(e.GlobalState[Zones.StatePrefix..1]==nil)
command(1)
assert(r.sent[#r.sent].event=='volia:zones:debug', 'Межі зон доступні через авторизовану дію оператора')
screens[1]='game'; Zones.get(1)
r.emit('playerDropped',1)
assert(e.GlobalState[Zones.StatePrefix..1]==nil)
r.emit('onResourceStop',0,'volia')
assert(e.GlobalState[Zones.StatePrefix..2]==nil)
r.advance(300)
print('Успішно: пріоритети, полігони, серверна авторитетність, бойові події, зміна персонажа, вимірів та очищення')
