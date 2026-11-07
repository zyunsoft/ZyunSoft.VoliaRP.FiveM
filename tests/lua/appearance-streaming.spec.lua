local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local visible,ped=true,21
local applied,overlayWrites=0,0
local lastBeard
local colourReads=0
local faceDelay=0
local finishedFaces={}
local hairWrites={}
local changes={}
local model='mp_m_freemode_01'
local bag={
 ['player:character:model']=model,
 ['player:character:visualCore']={model=model,face={1}},
 ['player:character:appearance:face']={1},
 ['player:character:appearance:hair']={appearanceHairCode='native:0'},
 ['player:character:appearance:beard']={appearanceBeardCode='native:0',appearanceBeardColorCode=0},
}
e.PlayerId=function() return 0 end
e.PlayerPedId=function() return 10 end
e.GetPlayerServerId=function(index) return index==0 and 1 or 2 end
e.GetPlayerFromServerId=function(id) return id==1 and 0 or visible and 5 or -1 end
e.GetPlayerPed=function(index) return index==0 and 10 or ped end
e.GetActivePlayers=function() return visible and {0,5} or {0} end
e.GetPedHeadOverlayData=function()error('Stable appearance must never poll native overlay colours')end
e.NetworkIsSessionStarted=function() return true end
e.NetworkIsPlayerActive=function() return true end
e.DoesEntityExist=function(entity) return entity==ped or entity==10 end
e.GetEntityModel=function() return model end
e.GetHashKey=function(value) return value end
e.Volia.Player.State={getPlayer=function(id,key)
 if id==2 and key=='player:character:appearance:beard' then colourReads=colourReads+1 end
 return id==2 and bag[key] or nil
end,
 onPlayerChange=function(key,fn) changes[key]=fn end}
e.Volia.Player.Spawn={hasSpawned=function() return false end}
e.Volia.Player.Clothing={applySlot=function() return true end}
e.Volia.Player.Appearance={
 faceFromValues=function(values) return values end,
 captureDefaultHair=function() end,
 applyFace=function(face,entity,_,isCurrent)
  assert(entity==ped and entity~=10);applied=applied+1
  if faceDelay>0 then e.Wait(faceDelay) end
  if isCurrent and not isCurrent() then return false end
  finishedFaces[#finishedFaces+1]=face[1]
  return true
 end,
 applyHair=function(_,_,entity) hairWrites[#hairWrites+1]=entity;return true end,
 applyOverlay=function(group,data)overlayWrites=overlayWrites+1;if group=='beard'then lastBeard=data end;return true end,
 applyTattoos=function() return true end,

}
e.json={encode=function() return '{}' end}
r.load('shared/player/character.lua')
r.load('client/features/player/character-appearance.lua')
r.advance(1);assert(applied==1,'An initially visible remote player receives full appearance')
local initialOverlays=overlayWrites
r.advance(2000);assert(applied==1 and overlayWrites==initialOverlays,'Stable peds never poll or rewrite overlay colours')
local appliedBeforeRevision=applied
for _,kind in ipairs({'appearance','clothing'}) do
 local core={model=model,face={1},change=kind}
 bag['player:character:visualCore']=core
 r.call(changes['player:character:visualCore'],2,core,true)
 r.advance(1)
end
assert(applied==appliedBeforeRevision,'Partial appearance and clothing revisions must not rebuild a remote face')
local acknowledged={model=model,face={1},change='face',appearanceRequestId=10}
r.call(changes['player:character:visualCore'],2,acknowledged,true)
r.advance(1)
assert(applied==appliedBeforeRevision,'An acknowledgement of an unchanged face never rebuilds a remote head blend')
local previousReads=colourReads
r.advance(1000);assert(colourReads==previousReads,'Stable appearance does not read replicated overlay values repeatedly')
local beard={appearanceBeardCode='native:0',appearanceBeardColorCode=7,appearanceBeardSecondaryColorCode=12}
bag['player:character:appearance:beard']=beard
r.call(changes['player:character:appearance:beard'],2,beard,true)
r.advance(1000);assert(colourReads==previousReads and overlayWrites==initialOverlays+1 and lastBeard.appearanceBeardSecondaryColorCode==12,'Replicated changes apply the received colours once without rereading an older state bag value')
visible=false;r.advance(1000);local before=overlayWrites
r.advance(2000);assert(overlayWrites==before and applied==1,'Out-of-scope peds are not polled or reapplied')
visible=true;r.advance(1000);assert(applied==2,'Returning to scope reapplies appearance even when the ped handle is reused')
ped=22;r.advance(1000);assert(applied==3,'A replacement remote ped is initialized without a state bag change')
local replacementOverlays=overlayWrites
r.advance(1000);assert(applied==3 and overlayWrites==replacementOverlays,'After reinitialization no periodic colour writes are needed')

faceDelay=50;ped=23;r.advance(1000)
local hairCount=#hairWrites
ped=24;r.advance(60)
assert(#hairWrites==hairCount,'A ped replaced during head blending must not receive stale hair or clothing writes')
r.advance(1000);assert(hairWrites[#hairWrites]==24,'The replacement ped receives its own appearance')

-- A newer full face update must supersede a blend still in progress.
local first={model=model,face={2},change='face'}
local second={model=model,face={3},change='face'}
bag['player:character:visualCore']=first
r.call(changes['player:character:visualCore'],2,first,true)
bag['player:character:visualCore']=second
r.call(changes['player:character:visualCore'],2,second,true)
r.advance(60)
assert(finishedFaces[#finishedFaces]==3 and finishedFaces[#finishedFaces-1]~=2,'A newer face revision cancels the older asynchronous blend')
local full={model=model,face={4},change='full'}
local latest={model=model,face={5},change='face'}
bag['player:character:visualCore']=full
r.call(changes['player:character:visualCore'],2,full,true)
r.advance(1)
bag['player:character:visualCore']=latest
r.call(changes['player:character:visualCore'],2,latest,true)
r.advance(60)
assert(finishedFaces[#finishedFaces]==5 and finishedFaces[#finishedFaces-1]~=4,'A face update received during full initialization supersedes the old visual core')
-- The incoming state value is authoritative even before another bag read catches up.
local blend={model=model,face={6},change='face'}
r.call(changes['player:character:visualCore'],2,blend,true)
r.advance(1)
local duringBlend={appearanceBeardCode='native:0',appearanceBeardColorCode=9,appearanceBeardSecondaryColorCode=10}
r.call(changes['player:character:appearance:beard'],2,duringBlend,true)
assert(lastBeard.appearanceBeardColorCode==9,'A callback applies its received value rather than stale replicated state')
r.advance(60)
assert(lastBeard.appearanceBeardColorCode==9 and lastBeard.appearanceBeardSecondaryColorCode==10,'Completion of head blending reapplies the latest overlay colours')
local stableOverlays=overlayWrites
r.advance(1000)
assert(overlayWrites==stableOverlays,'No background colour repair runs after the face revision completes')
print('PASS: appearance scope, event-driven colours, state changes, ped replacement and stale blend cancellation')
