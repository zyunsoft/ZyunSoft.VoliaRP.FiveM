local requests, timers = {}, {}
local function noop() end
Volia = {Logger={error=noop}, Player={}, ServiceClient={Core={Client={}}}}
Volia.ServiceClient.Core.Client.execute = function(operation, callback)
  requests[#requests+1] = {operation=operation, callback=callback}
end
SetTimeout = function(delay, callback) timers[#timers+1] = callback end
local function tick() local pending=timers; timers={}; for _, callback in ipairs(pending) do callback() end end
local root='txData/server/resources/volia/'
GetGameTimer=function() return 0 end
Player=function() return nil end
RegisterNetEvent=noop
AddEventHandler=noop
TriggerClientEvent=noop
dofile(root..'shared/player/character.lua')
dofile(root..'server/core/player/state.lua')
dofile(root..'server/core/player/character-appearance.lua')
dofile(root..'server/features/player/character-creation-persistence.lua')
local persistence=Volia.Player.CharacterCreationPersistence
local character={id='character',gender=1,firstName='Тарас',lastName='Шевченко',status=1,appearanceBeardCode='native:1'}
local entry=persistence.new(2,'user',character)
persistence.save(entry,1,{appearanceNoseWidth=0.1,appearanceBeardCode='native:255'})
persistence.save(entry,1,{appearanceNoseWidth=0.2,appearanceBeardCode='native:255'})
assert(#requests==0,'Slider changes must be batched before HTTP')
tick()
assert(#requests==1 and requests[1].operation.body.appearance.appearanceNoseWidth==0.2)
assert(requests[1].operation.body.firstName==nil,'Autosave must not submit personal data')
assert(requests[1].operation.body.appearance.appearanceBeardCode==nil,'Absent native overlays must be omitted')
assert(requests[1].operation.userId=='user','Disconnect saves must retain the captured user identity')
persistence.save(entry,1,{appearanceNoseWidth=0.7})
tick()
persistence.save(entry,1,{appearanceNoseWidth=0.9})
tick()
assert(#requests==1,'Only one HTTP write may be in flight')
requests[1].callback({id='character',gender=1,appearanceNoseWidth=0.2},nil)
assert(character.appearanceBeardCode==nil,'Removed layers omitted from the service response must be cleared from the connection cache')
assert(#requests==2 and requests[2].operation.body.appearance.appearanceNoseWidth==0.9,'Queued autosaves must keep the latest values')
local backReady=false
persistence.flush(entry,function(error) assert(error==nil); backReady=true end)
assert(not backReady and #requests==2,'Back must wait without submitting a stale snapshot')
requests[2].callback({id='character',gender=1,appearanceNoseWidth=0.9},nil)
assert(backReady and #requests==2 and character.appearanceNoseWidth==0.9)
local genderReady=false
persistence.changeGender(entry,2,function(error) assert(error==nil); genderReady=true end)
assert(requests[3].operation.body.gender==2 and requests[3].operation.body.appearance==nil)
requests[3].callback({id='character',gender=2,appearanceNoseWidth=0},nil)
assert(genderReady and character.gender==2)
persistence.save(entry,2,{appearanceNoseWidth=0.4})
local finished=false
persistence.complete(entry,2,{appearanceNoseWidth=0.6},'Леся','Українка',function(error) assert(error==nil); finished=true end, 'female.2')
assert(#requests==4 and requests[4].operation.body.firstName=='Леся')
assert(requests[4].operation.body.appearance.appearanceNoseWidth==0.6)
assert(requests[4].operation.body.starterOutfitCode=='female.2', 'Completion must forward the selected starter outfit')
requests[4].callback({id='character',gender=2,status=2,firstName='Леся',lastName='Українка',outfit={topCode='starter.female.top.1'}},nil)
tick()
assert(character.outfit.topCode=='starter.female.top.1', 'The selection screen must receive the real saved outfit')
assert(finished and character.status==2 and #requests==4,'Completion must consume the pending autosave')
persistence.save(entry,2,{appearanceNoseWidth=0.8})
persistence.flush(entry)
requests[5].callback(nil,{message='network error'})
assert(entry.dirty,'A failed save must retain its snapshot for retry')
tick()
assert(#requests==6 and requests[6].operation.body.appearance.appearanceNoseWidth==0.8)
requests[6].callback({id='character',gender=2,appearanceNoseWidth=0.8},nil)
persistence.save(entry,2,{appearanceNoseWidth=0.3})
persistence.flush(entry)
persistence.close(entry)
local reconnectedCharacter={id='character',gender=2,status=2}
local reconnected=persistence.new(3,'user',reconnectedCharacter)
assert(reconnected==entry,'Reconnect must reuse an outstanding save queue instead of racing it')
local reconnectReady=false
persistence.flush(reconnected,function(error) assert(error==nil); reconnectReady=true end)
assert(not reconnectReady)
requests[7].callback({id='character',gender=2,appearanceNoseWidth=0.3},nil)
assert(reconnectReady and reconnectedCharacter.appearanceNoseWidth==0.3,'Reconnect must wait for the final saved appearance')
persistence.close(reconnected)
local fresh=persistence.new(4,'user',reconnectedCharacter)
assert(fresh~=reconnected,'Completed disconnected queues must be released')
persistence.save(fresh,2,{appearanceNoseWidth=0.4})
persistence.flush(fresh)
local backError
persistence.flush(fresh,function(error) backError=error end)
requests[8].callback(nil,{message='temporary failure'})
assert(backError~=nil and fresh.dirty,'Failed saves while leaving the editor must remain available for retry')
tick()
requests[9].callback({id='character',gender=2,appearanceNoseWidth=0.4},nil)
assert(not fresh.dirty)
local completionError
persistence.complete(fresh,2,{appearanceNoseWidth=0.5},'','',function(error) completionError=error end)
requests[10].callback(nil,{message='invalid name'})
assert(completionError~=nil and fresh.dirty)
tick()
assert(requests[11].operation.body.firstName==nil and requests[11].operation.body.lastName==nil,
  'Retrying appearance after a failed completion must not autosave the rejected name')
requests[11].callback({id='character',gender=2,appearanceNoseWidth=0.5},nil)
persistence.save(fresh,2,{appearanceNoseWidth=0.6})
persistence.flush(fresh)
requests[12].callback(nil,{message='invalid appearance',status=400})
local requestsAfterPermanentError=#requests
tick()
assert(#requests==requestsAfterPermanentError and fresh.dirty,
  'Permanent validation errors must retain edits without automatic retry loops')
-- Перевіряємо справжній перехід редактора, поки попередня сесія завершує збереження.
local phases={SELECTING='selection',CREATING='creating',EDITING='editing'}
local transitionCharacter={id='transition',gender=1,status=1}
local transitionSelection={phase='selection',selectedCharacterId='transition',creationPersistence={character=transitionCharacter}}
local transitionConnection={userId='user',characters={transitionCharacter}}
local delayedFlush, publishedGender, genderChanges, selectionPublished
local env=setmetatable({
  PlayerConnection={get=function() return transitionConnection end},
  selectionSessions={['2']=transitionSelection},selectionPhase=phases,
  allowSelectionRequest=function() return true end,
  logSelectionRejection=function() error('Unexpected selection rejection') end,
  findCharacter=function() return transitionCharacter end,
  transitionSelectionPhase=function(selection,oldPhase,newPhase) assert(selection.phase==oldPhase); selection.phase=newPhase; return true end,
  publishCharacterSelection=function() selectionPublished=true end,
  publishCharacterCreation=function(_,selection) publishedGender=selection.previewGender; return true end,
  getCharacterCreationModel=function(character) return character end,
  getCharacterAppearance=function() return {apply=function() return true end} end,
  CreationPersistence={
    flush=function(_,callback) delayedFlush=callback end,
    changeGender=function(_,gender,callback) genderChanges=genderChanges+1; transitionCharacter.gender=gender; callback(nil) end,
  },
},{__index=_G})
local transitionHandlers={}
env.Volia={Logger={info=noop,warn=noop,error=noop},Player={},ServiceClient={Server={},Core={}}}
env.RegisterNetEvent=function(name, callback) transitionHandlers[name]=callback end
env.AddEventHandler=noop
assert(loadfile(root..'server/features/player/connection.lua','t',env))()
local function findUpvalue(fn, wanted)
  local index=1
  while true do
    local name,value=debug.getupvalue(fn,index)
    if name==nil then error('Missing upvalue '..wanted) end
    if name==wanted then return value end
    index=index+1
  end
end
local setAction=findUpvalue(transitionHandlers['volia:player:character-selection:create'],'setSelectionAction')
local index=1
while true do
  local name=debug.getupvalue(setAction,index)
  if name==nil then break end
  if name~='_ENV' and rawget(env,name)~=nil then debug.setupvalue(setAction,index,env[name]) end
  index=index+1
end

local function resetTransition()
  transitionSelection.phase='selection'; transitionCharacter.gender=1; transitionCharacter.status=1
  publishedGender=nil; genderChanges=0; selectionPublished=false
end
resetTransition()
setAction(2,'transition','creating',1,true)
transitionCharacter.gender=2
delayedFlush(nil)
assert(publishedGender==2 and genderChanges==0,'Continue must use the gender saved by the previous session, not a stale cached gender')
resetTransition()
setAction(2,'transition','creating',1,false)
transitionCharacter.gender=2
delayedFlush(nil)
assert(publishedGender==1 and genderChanges==1,'An explicitly selected gender must be compared after outstanding writes finish')
resetTransition()
setAction(2,'transition','creating',1,true)
transitionCharacter.status=2
delayedFlush(nil)
assert(publishedGender==nil and selectionPublished,'Completion in the old session must not reopen creation for a ready character')
print('PASS: batched autosave, ordered writes, captured disconnect identity, no name autosave, gender reset, completion, retry')
