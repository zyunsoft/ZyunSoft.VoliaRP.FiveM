local root = 'txData/server/resources/volia/'
local commands, events, handlers, responses, saved = {}, {}, {}, {}, {}
local now, bucket, selected, currentScreen = 1000, 0, 'character', nil
local suspended, applied, played = 0, {}, {}
local permissions = { [1] = true }
local failScreen = false
local notices = {}
local encodedMetadata
local connection = { characters = { { id = 'character', gender = 1, status = 2 } } }
local playerConnection = {
	get = function()
		return connection
	end,
}
local resumeCharacter = function(playerSource, characterId, expectedScreenId)
	if bucket ~= 7 or selected ~= characterId then
		return false
	end
	if expectedScreenId == nil then
		if currentScreen ~= nil and currentScreen.id ~= 'game' then
			return false
		end
	elseif currentScreen == nil or currentScreen.id ~= expectedScreenId then
		return false
	end
	applied[#applied + 1] = characterId
	bucket = 0
	currentScreen = { id = 'game', data = {} }
	played[#played + 1] = characterId
	return true
end
local env
local function noop() end
env = setmetatable({
	Volia = {
		Admin = {Operator={notice=function(player,message) notices[#notices+1]={player=player,message=message} end,allowed=function(player)return permissions[player]==true end,register=function(id,handler)commands[id]={handler=handler}end}},
		Player = {
			State = {
				getSelectedCharacterId = function()
					return selected
				end,
				get = function()
					return currentScreen
				end,
				setSelectedCharacterId = function(_, id)
					selected = id
					return true
				end,
				setUiScreen = function(_, id, data)
					if failScreen then
						return false
					end
					currentScreen = id and { id = id, data = data } or nil
					return true
				end,
			},
			Dimension = {
				enterPrivate = function()
					bucket = 7
					return 7
				end,
				enterShared = function()
					bucket = 0
					return true
				end,
				isPrivate = function()
					return bucket == 7
				end,
			},
			CharacterStatePersistence = {
				suspend = function()
					suspended = suspended + 1
					return { characterId = 'character', x = 1, y = 2, z = 3, heading = 4, observedAtUnixMilliseconds = 5000 }
				end,
			},
		},
		ServiceClient = { Server = { PlayerConnection = playerConnection } },
	},
	RegisterCommand = function(name, handler, restricted)
		commands[name] = { handler = handler, restricted = restricted }
	end,
	RegisterNetEvent = function(name, handler)
		events[name] = handler
	end,
	AddEventHandler = function(name, handler)
		handlers[name] = handler
	end,
	IsPlayerAceAllowed = function(player, ace)
		assert(ace == 'command.photostudio')
		return permissions[player] == true
	end,
	GetPlayerName = function(player)
		return player == 1 and 'Admin' or nil
	end,
	GetPlayerRoutingBucket = function()
		return bucket
	end,
	GetGameTimer = function()
		return now
	end,
	TriggerClientEvent = function(name, player, requestId, data)
		if name == 'volia:photo-studio:result' then
			responses[#responses + 1] = { player = player, id = requestId, data = data }
		end
	end,
	TriggerEvent = function(name, playerSource, characterId)
		if name == 'volia:player:character:playing' then
			played[#played + 1] = characterId
		end
	end,
	GetResourceState = function()
		return 'started'
	end,
	GetCurrentResourceName = function()
		return 'volia'
	end,
	GetResourcePath = function()
		return '/resource/volia'
	end,
	SaveResourceFile = function(_, path, contents)
		saved[#saved + 1] = { path = path, contents = contents }
		return true
	end,
	json = {
		encode = function(value)
			encodedMetadata = value
			return value.noBlink and '{"noBlink":true}' or '{"noBlink":false}'
		end,
	},
	SetTimeout = noop,
}, { __index = _G })
env.Volia.Player.CharacterSelection = { resume = resumeCharacter }
env.Volia.UI = {
	Screens = {
		set = function(player, id, data)
			if failScreen then
				return false
			end
			if id == 'game' then
				env.Volia.Player.Dimension.enterShared(player)
			elseif id == 'photo-studio' then
				env.Volia.Player.Dimension.enterPrivate(player)
			end
			return env.Volia.Player.State.setUiScreen(player, id, data)
		end,
		prepare = function(player)
			return env.Volia.Player.Dimension.enterPrivate(player) ~= nil
		end,
		get = function(id)
			return env.Volia.Player.State.get(id, 'player:ui:screen')
		end,
	},
}
dofile('tools/tests/ui-contracts.lua')(env)
assert(loadfile(root .. 'shared/core/clock.lua', 't', env))()
assert(loadfile(root .. 'shared/core/cooldowns.lua', 't', env))()
dofile('tests/lua/photo-studio-definitions-fixture.lua')(env)
assert(loadfile(root .. 'server/features/admin/photo-studio.lua', 't', env))()
assert(commands['photo-studio'], 'The feature registers an operator action')
commands['photo-studio'].handler(2)
assert(suspended == 0 and currentScreen == nil, 'An unauthorized command must not change player state')
commands['photo-studio'].handler(1)
assert(
	suspended == 1 and bucket == 7 and selected == 'character' and currentScreen.id == 'photo-studio',
	'Opening the studio must suspend position tracking while retaining the active character identity'
)
local sessionId = currentScreen.data.sessionId
local screenDataFields = 0
for _ in pairs(currentScreen.data) do
	screenDataFields = screenDataFields + 1
end
assert(
	screenDataFields == 2 and currentScreen.data.gender == connection.characters[1].gender,
	'The client screen should receive only its session token and the gender needed to build the preview'
)
local function request(player, requestId, token, action, data)
	env.source = player
	env.Volia.UI.Requests.handlers['photo-studio-request'](player, { sessionId = token, action = action, data = data }, function(result)
		responses[#responses + 1] = { player = player, id = requestId, data = result }
	end)
	return responses[#responses].data
end
assert(not request(2, 1, sessionId, 'capture', { subject = 'hair', code = 'test' }).ok)
assert(not request(1, 2, sessionId + 1, 'capture', { subject = 'hair', code = 'test' }).ok)
assert(#saved == 0, 'Neither a foreign player nor a stale session may save a capture')
assert(
	not request(1, 3, sessionId, 'vehicle', { code = 'sultan' }).ok,
	'Vehicle actions must remain unavailable until vehicle photography is implemented'
)
local image = 'data:image/webp;base64,UklGRjgAAABXRUJQVlA4ICwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=='
local capture = request(
	1,
	4,
	sessionId,
	'capture',
	{ subject = 'hair', code = '../../outside', gender = 1, camera = { fov = 35 }, noBlink = true, pose = 'waiting', image = image }
)
assert(
	capture.ok and capture.path:match('^captures/hair%-') and not capture.path:find('/%.%./'),
	'A successful capture must be stored under the studio capture directory'
)
assert(#saved == 2 and saved[1].contents:sub(1, 4) == 'RIFF', 'The server must decode and save the submitted WebP image')
assert(saved[2].contents:find('true') ~= nil, 'The photo metadata must record the no-blink choice')
assert(encodedMetadata.pose == 'neutral', 'Captures must use the single supported static pose')
local originFields = 0
for _ in pairs(encodedMetadata.origin) do
	originFields = originFields + 1
end
assert(
	originFields == 4 and encodedMetadata.origin.characterId == nil and encodedMetadata.origin.observedAtUnixMilliseconds == nil,
	'Photo metadata must retain only the location fields needed to identify the scene'
)
assert(
	not request(1, 5, sessionId, 'capture', { subject = 'hair', code = 'next', gender = 1, image = image }).ok,
	'Captures must respect the server-side minimum interval'
)
now = 2500
local oversizedImage = 'data:image/webp;base64,' .. string.rep('A', 2200000)
assert(
	not request(1, 6, sessionId, 'capture', { subject = 'hair', code = 'large', gender = 1, image = oversizedImage }).ok and #saved == 2,
	'Oversized decoded images must be rejected without writing a capture'
)
now = 4000
assert(
	request(1, 7, sessionId, 'capture', { subject = 'hair', code = 'recovery', gender = 1, image = image }).ok and #saved == 4,
	'A rejected image must release the capture state for a later valid request'
)
permissions[1] = false
assert(request(1, 8, sessionId, 'close', {}).ok, 'An existing session must remain escapable after admin access is revoked')
assert(
	selected == 'character' and bucket == 0 and currentScreen.id == 'game' and applied[1] == 'character' and played[1] == 'character',
	'Exiting must restore the same character in the shared dimension and resume position persistence'
)
assert(
	not request(1, 9, sessionId, 'capture', { subject = 'hair', code = 'test' }).ok and #saved == 4,
	'A closed studio session must reject later requests'
)
permissions[1] = true
failScreen = true
commands['photo-studio'].handler(1)
assert(
	suspended == 2 and bucket == 0 and selected == 'character' and currentScreen.id == 'game' and #applied == 1,
	'If the photo-studio screen cannot open, the transition must return the same character to shared play'
)
failScreen = false
commands['photo-studio'].handler(1)
local restartSessionId = currentScreen.data.sessionId
handlers.onResourceStop('another-resource')
assert(bucket == 7 and currentScreen.id == 'photo-studio', 'Stopping an unrelated resource must not change the active studio session')
handlers.onResourceStop('volia')
assert(
	bucket == 0 and selected == 'character' and currentScreen.id == 'game' and applied[2] == 'character',
	'Stopping the game resource must restore the active character before losing the studio session'
)
assert(
	not request(1, 10, restartSessionId, 'capture', { subject = 'hair', code = 'test' }).ok,
	'A resource stop must invalidate its session token'
)
print('PASS: admin-only photo studio, session lifecycle, capture validation, bounded image decoding, and same-character return')

local clearCount,writeCount,failBatch=0,0,false
env.exports={volia={
 clearPhotoStudioScenario=function(_,id)assert(id=='top_male');clearCount=clearCount+1;return true end,
 writePhotoStudioBatchCapture=function(_,id,filename,_,item)
  assert(id=='top_male' and filename:find('top_male_d00002_t00003'))
  if failBatch then return false end
  writeCount=writeCount+1;return true
 end,
}}
now=now+2000
commands['photo-studio'].handler(1)
local batchSession=currentScreen.data.sessionId
assert(request(1,30,batchSession,'batch-start',{subject='top',gender=1}).ok and clearCount==1)
local function batchData(code)
 return {subject='top',gender=1,code=code or 'd00002_t00003',image=image,batchScenarioId='top_male',
  asset={collection='customDlc',localIndex=2},build=3788,camera={focus='legs'}}
end
now=now+2000
assert(request(1,31,batchSession,'capture',batchData()).ok and writeCount==1)
assert(encodedMetadata.metadata.asset.slot==11 and encodedMetadata.metadata.asset.texture==3)
assert(encodedMetadata.metadata.asset.collection=='customDlc' and encodedMetadata.metadata.build==3788)
now=now+2000
assert(not request(1,32,batchSession,'capture',batchData()).ok and writeCount==1,'Duplicate frames are rejected before storage')
now=now+2000
assert(not request(1,33,batchSession,'capture',batchData('d2_t3')).ok,'Clothing codes must be canonical drawable/texture pairs')
assert(request(1,34,batchSession,'batch-start',{subject='top',gender=1}).ok)
now=now+2000;failBatch=true
assert(not request(1,35,batchSession,'capture',batchData()).ok)
now=now+2000;failBatch=false
assert(request(1,36,batchSession,'capture',batchData()).ok and writeCount==2,'A failed storage append leaves the frame retryable')
assert(request(1,37,batchSession,'close',{}).ok)
print('PASS: clothing batch validation, native asset metadata, duplicate rejection and failed append retry')
