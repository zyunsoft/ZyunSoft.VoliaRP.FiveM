local Runtime = dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
r.load('shared/world/zones.lua')
local Zones=e.Volia.World.Zones
local invincible,screen,ped,vehicle=false,'game',10,0
local collisionCalls, shotsBlocked, weapons=0,0,0
local isDriver, carrierPairs = true, 0
local ragdoll = {[10]=true,[11]=true}
local streetHash,crossingHash,districtCode=1,2,'DESERT'
local addressEvents, bagHandler={}
e.PlayerId=function() return 0 end
e.GetPlayerServerId=function(player) return player+1 end
e.PlayerPedId=function() return ped end
e.GetPlayerPed=function(player) return player==0 and ped or 20 end
e.GetPlayerInvincible=function() return invincible end
e.SetPlayerInvincible=function(_,value) invincible=value end
e.CanPedRagdoll=function(entity) return ragdoll[entity] end
e.SetPedCanRagdoll=function(entity,value) ragdoll[entity]=value end
e.GetActivePlayers=function() return {0,1} end
e.DoesEntityExist=function(entity) return entity~=0 end
e.GetEntityCoords=function() return {x=0,y=0,z=0} end
e.GetGamePool=function(pool) return pool=='CPed' and {ped,20,30} or {40,50} end
e.GetVehiclePedIsIn=function(entity) return entity==ped and vehicle or 0 end
e.GetPedInVehicleSeat=function(entity) return entity==40 and isDriver and ped or 30 end
e.IsEntityAPed=function(entity) return entity<40 end
e.SetEntityNoCollisionEntity=function(first,second,frameOnly)
	assert(frameOnly and first~=second)
	assert(first~=999 and second~=999, 'Геометрія світу не втрачає колізії')
	if first==40 or second==40 then carrierPairs=carrierPairs+1 end
	collisionCalls=collisionCalls+1
end
e.SetEntityCollision=function() error('Заборонено глобально вимикати колізії') end
e.SetEntityInvincible=function() error('Автомобіль не повинен ставати невразливим') end
e.SetEntityAlpha=function() error('Зовнішність духу не змінюється') end
e.RemoveAllPedWeapons=function() error('Зброя не видаляється') end
e.SetCurrentPedWeapon=function(entity,hash) assert(entity==ped and hash==123);weapons=weapons+1 end
e.GetHashKey=function(name) assert(name=='WEAPON_UNARMED');return 123 end
e.DisableControlAction=function(_,_,disabled) assert(disabled) end
e.DisablePlayerFiring=function(_,disabled) assert(disabled);shotsBlocked=shotsBlocked+1 end
e.AddStateBagChangeHandler=function(_,_,callback) bagHandler=callback end
e.GlobalState={}
e.Volia.UI={isScreenActive=function(id) return screen==id end}
e.Volia.Player.Spawn={isSpawning=function() return false end}
e.GetStreetNameAtCoord=function() return streetHash,crossingHash end
e.GetStreetNameFromHashKey=function(hash) return hash==1 and 'Senora Rd' or 'Joshua Rd' end
e.GetNameOfZone=function() return districtCode end
e.GetLabelText=function(code) return code=='DESERT' and 'Grand Senora Desert' or 'NULL' end
e.AddEventHandler('volia:address:changed',function(address) addressEvents[#addressEvents+1]=address end)
r.load('client/core/player/protection.lua')
r.load('client/features/zones/state.lua')
r.load('client/features/zones/ghost.lua')
r.load('client/features/zones/address.lua')
local function state(value)
	e.GlobalState[Zones.StatePrefix..1]=value
	bagHandler('global',Zones.StatePrefix..1)
	r.advance(1)
end
r.emit('volia:player:character:spawned',0)
r.advance(1)
assert(not invincible and collisionCalls==0)
local firstAddress=addressEvents[#addressEvents]
assert(firstAddress.street=='Senora Rd' and firstAddress.district=='Grand Senora Desert' and firstAddress.crossing=='Joshua Rd')
local count=#addressEvents
r.advance(600)
assert(#addressEvents==count, 'Незмінна адреса не надсилається повторно')
state({type='green',id='test',characterId='one'})
assert(weapons>0, 'Вхід у Green не очікує періодичного сканування для прибирання зброї')
r.advance(250)
assert(invincible and collisionCalls>0 and shotsBlocked>0 and weapons>0 and not ragdoll[ped])
local releasePage=e.Volia.Player.Protection.acquire('page:test')
state({type='yellow',id='yellow'})
r.advance(250)
assert(invincible, 'Вихід із Green не знімає захист іншого власника')
releasePage()
assert(not invincible)
invincible=true
local releaseExternal=e.Volia.Player.Protection.acquire('treatment')
releaseExternal()
assert(invincible, 'Попередня невразливість зберігається')
invincible=false
state({type='green',id='test'})
r.advance(250)
ped=11; vehicle=40
r.advance(260)
assert(invincible and carrierPairs>0)
isDriver, carrierPairs=false,0
r.advance(260)
assert(carrierPairs==0, 'Пасажир Green не змінює колізії автомобіля')
isDriver=true
state(nil)
r.advance(260)
assert(ragdoll[10] and ragdoll[11], 'Після заміни ped обидві власні заборони падіння зняті')
assert(not invincible, 'Втрата серверного стану звільняє лише захист зон')
local oldCollisions=collisionCalls
r.advance(300)
assert(collisionCalls==oldCollisions)
-- Інший клієнт також виключає зіткнення з серверним Green, навіть якщо локальний гравець у Normal.
e.GlobalState[Zones.StatePrefix..2]={type='green'}
r.advance(260)
assert(collisionCalls>oldCollisions and not invincible)
streetHash,crossingHash,districtCode=0,0,'INVALID'
r.advance(510)
local address=addressEvents[#addressEvents]
assert(address.street=='Поза вулицями' and address.district=='Невідома місцевість' and address.crossing==nil)
state({type='green'})
r.advance(250)
assert(invincible)
screen='character-selection'
r.emit('volia:ui:screen:applied',0)
assert(not invincible, 'Вихід із гри звільняє Ghost Mode')
screen='game'
r.emit('volia:player:character:spawned',0)
assert(invincible)
r.emit('onClientResourceStop',0,'volia')
assert(not invincible)
oldCollisions=collisionCalls
r.advance(300)
assert(oldCollisions==collisionCalls)
print('Успішно: адреса й перехрестя, захист із власниками, заміна ped, транспорт, віддалений дух, відсутність глобальних колізій та очищення')
