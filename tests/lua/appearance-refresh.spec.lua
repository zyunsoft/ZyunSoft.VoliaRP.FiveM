local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local face,hair,loading=0,0,0
local spawned,game=false,true
local model='mp_m_freemode_01'
e.PlayerId=function() return 0 end
e.PlayerPedId=function() return 10 end
e.GetPlayerServerId=function() return 1 end
e.GetPlayerFromServerId=function() return 0 end
e.GetPlayerPed=function() return 10 end
e.GetEntityModel=function() return model end
e.GetHashKey=function(value) return value end
e.DoesEntityExist=function() return true end
e.NetworkIsPlayerActive=function() return true end
e.NetworkIsSessionStarted=function() return false end
e.IsModelInCdimage=function() return true end
e.IsModelValid=function() return true end
e.RequestModel=function() end
e.HasModelLoaded=function() return true end
e.SetModelAsNoLongerNeeded=function() end
e.SetPlayerModel=function() error('Unchanged model must not be replaced') end
e.SetEntityVisible=function() error('Refresh must not change visibility') end
e.Volia.UI={isScreenActive=function() return game end}
e.Volia.Player.State={getPlayer=function() end,onPlayerChange=function() end}
e.Volia.Player.Spawn={hasSpawned=function() return spawned end,
 appearanceLoading=function() loading=loading+1 end,appearanceReady=function() spawned=true end,
 appearanceFailed=function() error('Appearance failed') end}
e.Volia.Player.Clothing={applySlot=function() return true end}
e.Volia.Player.Appearance={faceFromValues=function(v) return v end,captureDefaultHair=function() end,
 applyFace=function() face=face+1;return true end,
 applyHair=function() hair=hair+1;return true end,
 applyOverlay=function() return true end,applyTattoos=function() return true end,clearVisibleDamage=function() end}
e.json={encode=function() return '{}' end}
r.load('shared/player/character.lua')
r.load('client/features/player/character-appearance.lua')
local function update(revision,code)
 r.emit('volia:player:character:visuals',65535,{revision=revision,model=model,face={1},change='full'},
 {['player:character:appearance:face']={1},['player:character:appearance:hair']={appearanceHairCode=code}})
 r.advance(1)
end
update(1,'native:0');assert(face==1 and hair==1 and loading==1)
update(2,'native:0');assert(face==1 and hair==1 and loading==1,'Identical full snapshots do not reapply appearance or restart spawn lifecycle')
update(3,'native:1');assert(face==1 and hair==2 and loading==1,'Only changed hair is applied')
game=false
update(4,'native:2');update(5,'native:3')
assert(hair==2,'Refresh is deferred while outside gameplay')
game=true;r.emit('volia:ui:screen:applied',0,{id='game'});r.advance(1)
assert(face==1 and hair==3 and loading==1,'Deferred updates compare against the last rendered snapshot')
update(6,'native:3');assert(hair==3 and face==1)
print('PASS: full owner refresh and deferred snapshots do not rebuild unchanged appearance')
