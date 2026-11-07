local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local face,hair,loading=0,0,0
local spawned,game=false,true
local preview=false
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
local pedReplacements=0
e.SetPlayerModel=function() pedReplacements=pedReplacements+1 end
e.SetEntityVisible=function() error('Refresh must not change visibility') end
e.Volia.UI={isScreenActive=function(id) return id=='game' and game or preview and id=='character-selection' end}
local stateChanges,staleBag={},{}
e.Volia.Player.State={getPlayer=function(_,key) return staleBag[key] end,onPlayerChange=function(key,fn) stateChanges[key]=fn end}
e.Volia.Player.Spawn={hasSpawned=function() return spawned end,
 reset=function() spawned=false end,
 appearanceLoading=function() loading=loading+1 end,appearanceReady=function() spawned=true;e.TriggerEvent('volia:player:character:spawned') end,
 appearanceFailed=function() error('Appearance failed') end}
local previewResets=0
e.Volia.Player.Clothing={setPreview=function() previewResets=previewResets+1 end,applySlot=function() return true end}
e.Volia.Player.Appearance={faceFromValues=function(v) return v end,captureDefaultHair=function() end,
 applyFace=function() face=face+1;return true end,
 applyHair=function() hair=hair+1;return true end,
 applyOverlay=function() return true end,applyTattoos=function() return true end,clearVisibleDamage=function() end}
e.json={encode=function() return '{}' end}
r.load('shared/player/character.lua')
r.load('client/core/player/character-session.lua')
e.AddEventHandler('volia:player:character:reset',e.Volia.Player.Spawn.reset)
r.load('client/features/player/character-appearance.lua')
local function update(revision,code,id)
 r.emit('volia:player:character:visuals',65535,{characterId=id or 'a',revision=revision,model=model,face={1},change='full'},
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
assert(pedReplacements==1,'Refreshing the same character never replaces its native ped')
print('PASS: full owner refresh and deferred snapshots do not rebuild unchanged appearance')

-- Selecting a different same-model character must not defer or keep editor drafts.
game=false;preview=true
local resets,changes=0,0
e.AddEventHandler('volia:player:character:reset',function() resets=resets+1 end)
e.AddEventHandler('volia:player:character:loading',function() changes=changes+1 end)
assert(e.Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceHairCode','native:9'))
local beforeFace,beforeHair=face,hair
update(7,'native:4','b')
assert(resets==1 and changes==1 and previewResets==2 and pedReplacements==2,'One character transition resets feature state once')
assert(face==beforeFace+1 and hair==beforeHair+1 and e.Volia.Player.CharacterSession.getId()=='b','A different character applies all visuals immediately on selection')
update(8,'native:5','b')
assert(resets==1 and changes==1 and hair==beforeHair+2 and pedReplacements==2,'Same-character preview updates apply immediately without resetting the session')
update(6,'native:0','a')
assert(e.Volia.Player.CharacterSession.getId()=='b' and resets==1,'A delayed obsolete revision cannot switch back')
update(9,'native:0','a')
assert(resets==2 and changes==2 and face==beforeFace+2,'Switching back reapplies the original character through the same lifecycle')
r.emit('volia:player:character:visuals',0,nil,nil)
assert(e.Volia.Player.CharacterSession.getId()=='a','A local event cannot clear authoritative character visuals')
r.emit('volia:player:character:visuals',65535,nil,nil)
assert(e.Volia.Player.CharacterSession.getId()==nil and resets==3 and not spawned,'Clearing selection releases the current character')
staleBag={['player:character:model']=model,['player:character:visualCore']={characterId='a',revision=1,model=model,face={1}}}
r.call(stateChanges['player:character:visualCore'],1,staleBag['player:character:visualCore'],true)
r.emit('volia:player:character:appearance-required',0)
r.advance(1)
assert(e.Volia.Player.CharacterSession.getId()==nil,'Delayed state bags cannot resurrect the character after central reset')
print('PASS: character identity changes clear drafts and apply same-model previews without deferral')

-- A delayed face blend from another character cannot overwrite the new selection.
local facesBefore,hairBefore=face,hair
e.Volia.Player.Appearance.applyFace=function(_,_,_,isCurrent)
 e.Wait(50)
 if not isCurrent() then return false end
 face=face+1;return true
end
update(10,'native:1','b')
update(11,'native:2','c')
r.advance(60)
assert(face==facesBefore+1 and hair==hairBefore+1,'Only the latest character may finish an asynchronous appearance application')
assert(e.Volia.Player.CharacterSession.getId()=='c')
print('PASS: switching during a face blend cancels obsolete appearance writes')

e.IsEntityVisible=function()return true end
e.GetPlayerInvincible=function()return false end
e.IsEntityPositionFrozen=function()return false end
e.SetEntityVisible=function()end
e.FreezeEntityPosition=function()end
e.Volia.Player.Protection={restore=function()end}
-- Native-only studio changes cannot be detected by comparing two identical snapshots.
game=false;preview=false
local appearances=e.Volia.Player.CharacterAppearance
appearances.beginExternalPreview('photo-studio')
update(12,'native:2','c')
local faceBefore,hairBefore=face,hair
appearances.endExternalPreview('photo-studio')
game=true;r.emit('volia:ui:screen:applied',0,{id='game'});r.advance(60)
assert(face==faceBefore+1 and hair==hairBefore+1,'Leaving native-only previews restores the complete saved appearance even with an unchanged model and snapshot')
print('PASS: same-model photo studio exit restores saved face, hair, overlays and clothes')
