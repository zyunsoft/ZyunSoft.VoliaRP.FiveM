local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local count,reads,running,maximum,finished=100,0,0,0,0
local starts,changes={},{}
local model='mp_m_freemode_01'
local bags={}
for id=2,101 do bags[id]={
 ['player:character:visualCore']={model=model,face={id},revision=1,characterId=tostring(id)},
 ['player:character:appearance:face']={id},
 ['player:character:appearance:hair']={appearanceHairCode='native:0'},
} end
e.PlayerId=function()return 0 end;e.PlayerPedId=function()return 10 end
e.GetPlayerServerId=function(index)return index+1 end
e.GetPlayerFromServerId=function(id)return id-1 end
e.GetPlayerPed=function(index)return index+1000 end
e.GetActivePlayers=function()local list={0};for i=1,count do list[#list+1]=i end;return list end
e.NetworkIsSessionStarted=function()return true end;e.NetworkIsPlayerActive=function()return true end
e.DoesEntityExist=function(ped)return ped>1000 and ped<=count+1000 end
e.GetEntityModel=function()return model end;e.GetHashKey=function(name)return name end
e.Volia.Player.State={getPlayer=function(id,key)reads=reads+1;return bags[id] and bags[id][key]end,
 onPlayerChange=function(key,fn)changes[key]=fn end}
e.Volia.Player.Spawn={hasSpawned=function()return false end}
e.Volia.Player.Clothing={applySlot=function()return true end}
e.Volia.Player.Appearance={faceFromValues=function(v)return v end,captureDefaultHair=function()end,
 applyFace=function(_,_,_,current)
  running=running+1;maximum=math.max(maximum,running)
  starts[r.now]=(starts[r.now] or 0)+1
  e.Wait(50);running=running-1
  if not current()then return false end
  finished=finished+1;return true
 end,
 applyHair=function()return true end,applyOverlay=function()return true end,applyTattoos=function()return true end}
r.load('shared/player/character.lua');r.load('client/features/player/character-appearance.lua')
r.advance(3500)
assert(finished==100 and maximum==2,'All 100 characters initialize, with at most two native reconstructions in flight')
for _,number in pairs(starts)do assert(number<=2,'Full reconstructions start in bounded frame batches')end
local stableReads=reads;r.advance(5000)
assert(reads==stableReads and finished==100,'Stable streamed characters do not deserialize appearance or reconstruct it again')
local hairKey='player:character:appearance:hair'
r.call(changes[hairKey],2,{appearanceHairCode='native:0'},true)
r.advance(100)
assert(reads==stableReads and finished==100,'Identical replicated fields are ignored')
-- Queue many new revisions, then leave scope before they can start.
for id=2,101 do
 local core={model=model,face={id+1},revision=2,characterId=tostring(id),change='full'}
 bags[id]['player:character:visualCore']=core
 r.call(changes['player:character:visualCore'],id,core,true)
end
r.advance(1);count=0;r.advance(2000)
local beforeReturn=finished;count=100;r.advance(3500)
assert(finished==beforeReturn+100,'Returning characters initialize once after obsolete queued work is cancelled')
r.emit('onClientResourceStop',0,'volia');local atStop=finished
r.advance(5000);assert(finished==atStop,'Resource shutdown prevents delayed appearance jobs')
print('PASS: 100 character streaming budget, event cache, duplicate suppression, scope loss and shutdown')

r=Runtime.new();e=r.env
local writes,packets=0,0
local bag={set=function(self,key,value)writes=writes+1;self[key]=value end}
e.Player=function()return{state=bag}end
e.TriggerClientEvent=function()packets=packets+1 end
r.load('shared/player/character.lua');r.load('server/core/player/state.lua');r.load('server/core/player/character-visual-state.lua')
local V=e.Volia.Player.CharacterVisualState
assert(V.setCharacterVisuals(1,{id='a',gender=1,appearanceNoseWidth=0.2}))
local originalWrites,originalPackets=writes,packets
for i=1,100 do assert(V.setCharacterAppearanceFields(1,{appearanceNoseWidth=0.2}))end
assert(writes==originalWrites and packets==originalPackets,'100 unchanged appearance writes produce no replication or owner packets')
assert(V.setCharacterAppearanceFields(1,{appearanceNoseWidth=0.2},41))
assert(writes==originalWrites+1 and packets==originalPackets+1,'An unchanged preview acknowledges the new request without resending field bags')
assert(V.setCharacterAppearanceFields(1,{appearanceNoseWidth=0.2},41))
assert(writes==originalWrites+1 and packets==originalPackets+1,'A repeated acknowledgement is not transmitted twice')
assert(V.registerCharacterClothingCode('top',model,'test-top'))
assert(V.setCharacterClothingSlot(1,'top','test-top'))
local clothingWrites,clothingPackets=writes,packets
for i=1,100 do assert(V.setCharacterClothingSlot(1,'top','test-top'))end
assert(writes==clothingWrites and packets==clothingPackets,'Equipping an unchanged clothing slot does not publish another revision')
assert(V.setCharacterAppearanceFields(1,{appearanceNoseWidth=0.3}))
assert(writes==clothingWrites+2 and packets==clothingPackets+1,'A real appearance change publishes the field and one owner revision')
print('PASS: server appearance no-op replication, preview acknowledgements and clothing deduplication')

e.Player=function()return nil end
assert(not V.setCharacterClothingSlot(1,'top',nil),'A missing player cannot succeed through the no-op path')
