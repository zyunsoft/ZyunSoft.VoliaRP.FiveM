local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local dev=false
e.GetConvar=function(_,fallback)return dev and 'true' or fallback end
r.load('server/core/player/ownership.lua')
local owner=e.Volia.Player.Ownership
local first=assert(owner.reserveConnection(100,'license'))
assert(not owner.reserveConnection(101,'license'),'Production rejects a second pending login before HTTP resolves')
assert(owner.attachUser(first,'user'))
local other=assert(owner.reserveConnection(102,'other-license'))
assert(not owner.attachUser(other,'user'),'Account ownership also protects alternative identifiers')
owner.releaseConnection(other)
assert(owner.bindConnection(first,7))
r.emit('playerDropped',100)
assert(not owner.reserveConnection(101,'license'),'Dropping the temporary ID does not release a bound connection')
assert(owner.claimCharacter(7,'character'))
dev=true
local second=assert(owner.reserveConnection(8,'license'))
assert(owner.attachUser(second,'user'),'Development permits concurrent account sessions')
assert(not owner.claimCharacter(8,'character'),'Development still prohibits concurrent use of the same character')
assert(owner.claimCharacter(8,'other-character'))
r.emit('playerDropped',7)
assert(owner.claimCharacter(8,'character'),'Disconnect releases character reservations')
owner.releaseCharacters(8,'character')
assert(owner.isCharacterAvailable(9,'other-character') and not owner.isCharacterAvailable(9,'character'))
owner.releaseConnection(first)
dev=false
assert(not owner.reserveConnection(9,'license'),'An old lease cannot release a later session')
r.emit('playerDropped',8)
assert(owner.reserveConnection(9,'license'))

-- Exercise real server selection routes with two development sessions sharing an account.
r=Runtime.new();e=r.env
r.load('shared/core/cooldowns.lua')
local selected,screens,applied,spawns={},{},{},{}
local a={id='a',firstName='Ігор',lastName='Буревій',status=2,gender=1,positionX=1,positionY=2,positionZ=3,positionHeading=0}
local b={id='b',status=1,gender=1,positionX=1,positionY=2,positionZ=3,positionHeading=0}
local connection={userId='user',characters={a,b}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function()return connection end,CharacterUpdatedEvent='character-updated',updateCharacter=function()end}},Core={}}
e.Volia.Player.State={
 getSelectedCharacterId=function(player)return selected[player]end,
 setSelectedCharacterId=function(player,id)selected[player]=id;return true end,
 get=function(player)return selected[player]end,
}
e.Volia.Player.Dimension={isPrivate=function()return true end}
e.Volia.Player.CharacterAppearance={apply=function(player,character)applied[#applied+1]={player,character.id};return true end,createPreview=function(character)return character end,setFields=function()return true end}
e.Volia.Player.CharacterVisualState={clearCharacterVisuals=function()return true end}
e.Volia.Player.CharacterStatePersistence={sessionId=function()return nil end}
e.Volia.Player.Spawn={setPosition=function(player,_,request,id)spawns[#spawns+1]={player=player,request=request,id=id};return true end}
e.Volia.Player.SpawnPosition={validate=function()return true end}
e.Volia.Player.TwoFactor={isAllowed=function()return true end}
e.Volia.Player.CharacterCreationPersistence={new=function(_,_,character)return {character=character}end,flush=function(_,done)done(nil)end,close=function()end,
 complete=function(entry,_,_,_,_,_,done)entry.character.status=2;done(nil)end}
e.GetPlayerPed=function(player)return player+100 end
e.DoesEntityExist=function()return true end
e.GetEntityCoords=function()return {x=1,y=2,z=3}end
e.Volia.UI={Screens={prepare=function()return true end,set=function(player,id,data)screens[player]={id=id,data=data};return true end,get=function(player)return screens[player]end}}
r.load('server/core/player/ownership.lua')
r.load('server/features/player/character-selection.lua')
local selection=e.Volia.Player.CharacterSelection
assert(selection.open(1) and selected[1]=='a')
assert(selection.open(2) and selected[2]=='a','Read-only previews do not reserve characters')
local function ready(player,id,request)
 r.emit('volia:player:character:preview-ready',player,id,request,{x=1,y=2,z=3})
end
local function request(name,player,data)
 local result,calls
 calls=0
 r.call(e.Volia.UI.Requests.handlers[name],player,data,function(value)result=value;calls=calls+1 end,{id='operation:'..name})
 assert(calls==1,'A selection request must complete exactly once')
 return result
end
ready(1,'a',0);ready(2,'a',0);r.advance(1000)
assert(request('character-selection-play',1,{characterId='a'}).ok)
assert(screens[2].data.characters[1].inUse,'Entering the game updates availability in other sessions')
assert(not request('character-selection-play',2,{characterId='a'}).ok,'Playing a reserved character is forbidden')
-- An occupied character remains viewable without acquiring gameplay ownership.
r.advance(1000)
local result
r.call(e.Volia.UI.Requests.handlers['character-selection-preview'],2,{characterId='a',requestId=1},function(value)result=value end)
ready(2,'a',1)
assert(result.ok)
selection.reset(1)
assert(not screens[2].data.characters[1].inUse,'Availability refreshes after a reservation is released')
r.advance(1000)
assert(request('character-selection-play',2,{characterId='a'}).ok and screens[2].id=='game')
assert(not e.Volia.Player.Ownership.isCharacterAvailable(1,'a'),'The reservation persists during gameplay')
assert(selection.open(1) and selected[1]=='b')
ready(1,'b',0);r.advance(1000)
assert(request('character-selection-create',1,{characterId='b',gender=1}).ok)
assert(screens[1].id=='character-creation' and screens[1].data.characterId=='b','Creation uses the selected unfinished slot')
local function completeEditor()
 assert(request('character-creation-complete',1,{firstName='Тарас',lastName='Шевченко',dateOfBirth='2001-01-01',values={}}).ok)
 local preview=screens[1].data
 assert(screens[1].id=='character-selection' and preview.previewPending and not preview.previewError,
  'Completion must show preparation until the new spawn is confirmed')
 assert(spawns[#spawns].request==preview.previewRequestId and spawns[#spawns].id=='b',
  'Completion uses the shared spawn lifecycle with the new preview identity')
 ready(1,'b',preview.previewRequestId-1)
 assert(screens[1].data.previewPending,'A delayed confirmation from before editing cannot unlock play')
 assert(not request('character-selection-play',1,{characterId='b'}).ok,'Play remains blocked during preparation')
 ready(1,'b',preview.previewRequestId)
 assert(not screens[1].data.previewPending and not screens[1].data.previewError)
 assert(request('character-selection-play',1,{characterId='b'}).ok and screens[1].id=='game',
  'The first play request after the new confirmation must succeed')
end
completeEditor()
assert(selection.open(1) and selected[1]=='b')
ready(1,'b',0);r.advance(1000)
assert(request('character-selection-edit',1,{characterId='b'}).ok)
completeEditor()
r.emit('playerDropped',2)
assert(e.Volia.Player.Ownership.isCharacterAvailable(1,'a'))
print('PASS: production account exclusivity, dev exception, character reservations, selection routes, creation slot and disconnect lifecycle')
