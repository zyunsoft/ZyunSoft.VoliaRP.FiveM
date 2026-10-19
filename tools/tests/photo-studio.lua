local root = 'txData/server/resources/volia/'
local commands, events, handlers, responses, screenshots, saved = {}, {}, {}, {}, {}, {}
local now, bucket, selected, currentScreen = 1000, 0, 'character', nil
local suspended, applied, played = 0, {}, {}
local permissions = {[1]=true}
local failScreen = false
local encodedMetadata
local connection = {characters={{id='character',gender=1,status=2}}}
local playerConnection = {get=function() return connection end}
playerConnection.resumeCharacter = function(playerSource, characterId, expectedScreenId)
	if bucket ~= 7 or selected ~= characterId then return false end
	if expectedScreenId == nil then
		if currentScreen ~= nil then return false end
	elseif currentScreen == nil or currentScreen.id ~= expectedScreenId then
		return false
	end
	applied[#applied+1] = characterId
	bucket = 0
	currentScreen = nil
	played[#played+1] = characterId
	return true
end
local env
local function noop() end
env = setmetatable({
  Volia={
    Player={
      State={getSelectedCharacterId=function() return selected end,get=function() return currentScreen end,
        setSelectedCharacterId=function(_,id) selected=id; return true end,
        setUiScreen=function(_,id,data)
			if failScreen then return false end
			currentScreen=id and {id=id,data=data} or nil
			return true
		end},
      Dimension={enterPrivate=function() bucket=7; return 7 end,enterShared=function() bucket=0; return true end,
        isPrivate=function() return bucket==7 end},
      CharacterPositionPersistence={suspend=function()
		suspended=suspended+1
		return {characterId='character',x=1,y=2,z=3,heading=4,observedAtUnixMilliseconds=5000}
	end},
    },
    ServiceClient={Server={PlayerConnection=playerConnection}},
  },
  RegisterCommand=function(name,handler,restricted) commands[name]={handler=handler,restricted=restricted} end,
  RegisterNetEvent=function(name,handler) events[name]=handler end,
  AddEventHandler=function(name,handler) handlers[name]=handler end,
  IsPlayerAceAllowed=function(player,ace) assert(ace=='command.photostudio'); return permissions[player]==true end,
  GetPlayerName=function(player) return player==1 and 'Admin' or nil end,
  GetPlayerRoutingBucket=function() return bucket end,
  GetGameTimer=function() return now end,
  TriggerClientEvent=function(name,player,requestId,data)
    if name=='volia:photo-studio:result' then responses[#responses+1]={player=player,id=requestId,data=data} end
  end,
  TriggerEvent=function(name,playerSource,characterId)
    if name=='volia:player:character:playing' then played[#played+1]=characterId end
  end,
  GetResourceState=function() return 'started' end,
  GetCurrentResourceName=function() return 'volia' end,
  GetResourcePath=function() return '/resource/volia' end,
  SaveResourceFile=function(_,path,contents) saved[#saved+1]={path=path,contents=contents}; return true end,
	json={encode=function(value)
		encodedMetadata=value
		return value.noBlink and '{"noBlink":true}' or '{"noBlink":false}'
	end},
  SetTimeout=noop,
  exports={screencapture={requestClientScreenshot=function(_,player,options,callback)
    screenshots[#screenshots+1]={player=player,options=options,callback=callback}
  end}},
}, {__index=_G})
assert(loadfile(root..'server/features/admin/photo-studio.lua','t',env))()
assert(commands.photostudio and commands.photostudio.restricted==true,'The command must require server ACE authorization')
commands.photostudio.handler(2)
assert(suspended==0 and currentScreen==nil,'An unauthorized command must not change player state')
commands.photostudio.handler(1)
assert(suspended==1 and bucket==7 and selected=='character' and currentScreen.id=='photo-studio',
	'Opening the studio must suspend position tracking while retaining the active character identity')
local sessionId=currentScreen.data.sessionId
local screenDataFields=0
for _ in pairs(currentScreen.data) do screenDataFields=screenDataFields+1 end
assert(screenDataFields==2 and currentScreen.data.gender==connection.characters[1].gender,
	'The client screen should receive only its session token and the gender needed to build the preview')
local function request(player,requestId,token,action,data)
  env.source=player
  events['volia:photo-studio:request'](requestId,token,action,data)
  return responses[#responses].data
end
assert(not request(2,1,sessionId,'capture',{subject='hair',code='test'}).ok)
assert(not request(1,2,sessionId+1,'capture',{subject='hair',code='test'}).ok)
assert(#screenshots==0,'Neither a foreign player nor a stale session may capture screenshots')
assert(not request(1,3,sessionId,'vehicle',{code='sultan'}).ok,
  'Vehicle actions must remain unavailable until vehicle photography is implemented')
env.source=1
events['volia:photo-studio:request'](4,sessionId,'capture',{subject='hair',code='../../outside',gender=1,camera={fov=35},noBlink=true,pose='waiting'})
assert(#screenshots==1 and screenshots[1].options.encoding=='webp')
assert(screenshots[1].options.fileName:match('^/resource/volia/captures/hair%-') and not screenshots[1].options.fileName:find('%.%.'),
  'Capture filenames must stay inside the studio capture directory')
assert(not request(1,5,sessionId,'close',{}).ok,
	'A studio session cannot return to gameplay while its screenshot is still being written')
assert(not request(1,6,sessionId,'capture',{subject='hair',code='next'}).ok and #screenshots==1,
  'Only one screenshot may be in flight')
screenshots[1].callback(false,'saved.webp')
assert(responses[#responses].id==4 and responses[#responses].data.ok and #saved==1,
  'Successful screenshots must save camera metadata and acknowledge the exact request')
assert(saved[1].contents:find('true')~=nil,'The photo metadata must record the no-blink choice')
assert(encodedMetadata.pose=='neutral','Captures must use the single supported static pose')
local originFields=0
for _ in pairs(encodedMetadata.origin) do originFields=originFields+1 end
assert(originFields==4 and encodedMetadata.origin.characterId==nil
	and encodedMetadata.origin.observedAtUnixMilliseconds==nil,
	'Photo metadata must retain only the location fields needed to identify the scene')
permissions[1]=false
assert(request(1,7,sessionId,'close',{}).ok,'An existing session must remain escapable after admin access is revoked')
assert(selected=='character' and bucket==0 and currentScreen==nil and applied[1]=='character' and played[1]=='character',
  'Exiting must restore the same character in the shared dimension and resume position persistence')
assert(not request(1,8,sessionId,'capture',{subject='hair',code='test'}).ok and #screenshots==1,
  'A closed studio session must reject later requests')
permissions[1]=true
failScreen=true
commands.photostudio.handler(1)
assert(suspended==2 and bucket==0 and selected=='character' and currentScreen==nil and applied[2]=='character',
	'If the photo-studio screen cannot open, the transition must return the same character to shared play')
failScreen=false
commands.photostudio.handler(1)
local restartSessionId=currentScreen.data.sessionId
handlers.onResourceStop('another-resource')
assert(bucket==7 and currentScreen.id=='photo-studio',
	'Stopping an unrelated resource must not change the active studio session')
handlers.onResourceStop('volia')
assert(bucket==0 and selected=='character' and currentScreen==nil and applied[3]=='character',
	'Stopping the game resource must restore the active character before losing the studio session')
assert(not request(1,9,restartSessionId,'capture',{subject='hair',code='test'}).ok,
	'A resource stop must invalidate its session token')
print('PASS: admin-only private photo studio, same-character return to shared play, supported subjects, capture paths, and serialized screenshots')
