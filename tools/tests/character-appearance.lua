local root = 'txData/server/resources/volia/'
source = 65535
local events = {}
local spawnCommands = {}
local function noop() end
local errors = {}
local log = {
	debug = function() end, info = noop,
	warn = noop,
	error = function(message)
		errors[#errors + 1] = message
	end,
}
Volia = { Logger = log }
RegisterNetEvent = noop
AddEventHandler = noop
local bag = {}
function bag:set(key, value)
	self[key] = value
end
Player = function()
	return { state = bag }
end
TriggerClientEvent = function(name, target, core, values)
	if name == 'volia:player:character:visuals' then
		events[#events + 1] = { core = core, values = values }
	end
	if name == 'volia:player:character:spawn' then
		spawnCommands[#spawnCommands + 1] = core
	end
end
GetGameTimer = function()
	return 0
end
dofile(root .. 'shared/player/character.lua')
dofile(root .. 'server/core/player/state.lua')
dofile(root .. 'server/core/player/character-visual-state.lua')
dofile(root .. 'server/core/player/spawn.lua')
dofile(root .. 'server/core/player/character-appearance.lua')
local appearance = Volia.Player.CharacterAppearance
assert(Volia.Player.CharacterVisualState.isCharacterAppearanceFieldValueValid('appearanceHairCode', 'gta:base:3'))
assert(not Volia.Player.CharacterVisualState.isCharacterAppearanceFieldValueValid('appearanceBeardCode', 'gta:base:3'))
local savedPreview = appearance.createPreview({ id = 'saved', gender = 1, outfit = { topCode = 'saved-top' } }, nil, 1)
assert(savedPreview.outfit.topCode == 'saved-top', 'Preview must preserve saved outfit')
local pendingPreview = appearance.createPreview({ id = 'pending', gender = 1, status = 1, outfit = { topCode = 'saved-top' } }, nil, 1)
assert(pendingPreview.outfit.topCode == 'saved-top', 'Outfit must always reflect character data for the same gender')
assert(
	appearance.createPreview({ id = 'empty', gender = 1, status = 1 }, nil, 1).outfit == nil,
	'A new character without outfit must remain empty'
)
local character = appearance.createPreview({ id = 'test', gender = 1 }, nil, 2)
assert(appearance.apply(1, character))
assert(#events == 1 and events[1].core.model == 'mp_f_freemode_01' and events[1].core.characterId == 'test')
assert(events[1].values['player:character:appearance:face'].appearanceHeadShapeFirstId == 21)
assert(character.appearanceHeadShapeMix == 0.5, 'Female default head blend must start balanced')
assert(events[1].values['player:character:clothing:top'] == nil)
local maleDefaults = appearance.createPreview({ id = 'male', gender = 1, status = 1, appearanceHeadShapeMix = 0 }, nil, 1)
assert(maleDefaults.appearanceHeadShapeMix == 0, 'An explicitly saved male zero must remain zero')
local newMale = appearance.createPreview({ id = 'new-male', gender = 1, status = 1 }, nil, 1)
assert(newMale.appearanceHeadShapeMix == 0.5 and newMale.appearanceHeadSkinMix == 0.5, 'New male ancestry must start balanced and linked')
local femaleLegacyDefaults = appearance.createPreview({ id = 'female', gender = 2, status = 1, appearanceHeadShapeMix = 0 }, nil, 2)
assert(femaleLegacyDefaults.appearanceHeadShapeMix == 0, 'A saved female zero blend must survive reconnect unchanged')
local explicitFemaleZero = appearance.createPreview(
	{ id = 'female', gender = 2, status = 1, appearanceHeadShapeMix = 0 },
	{ appearanceHeadShapeMix = 0 },
	2
)
assert(explicitFemaleZero.appearanceHeadShapeMix == 0, 'Explicit slider value must override the default')
assert(appearance.setField(1, 'appearanceHeadShapeFirstId', 22, 2))
assert(events[2].core.revision == 2 and events[2].core.face[1] == 22)
assert(appearance.setFields(1, { appearanceHairCode = 'native:3' }, 2, 41))
assert(events[3].core.appearanceRequestId == 41, 'The owner snapshot must acknowledge the exact preview request')
assert(events[3].core.revision == 3 and events[3].values['player:character:appearance:hair'].appearanceHairCode == 'native:3')
assert(events[3].values['player:character:clothing:top'] == nil)

assert(appearance.registerClothingCode('top', 'mp_f_freemode_01', 'test-top'))
assert(appearance.setClothingSlot(1, 'top', 'test-top'))
local equippedEvent = events[#events]
assert(equippedEvent.values['player:character:clothing:top'] == 'test-top')
character.outfit = { topCode = 'test-top' }
assert(appearance.apply(1, appearance.createPreview(character, nil, 2)))
assert(events[#events].values['player:character:clothing:top'] == 'test-top', 'Reopening preview must retain equipped clothing')

local beforeBatch = #events
assert(appearance.setFields(1, { appearanceHeadShapeFirstId = 24, appearanceHeadSkinFirstId = 24 }, 2))
assert(#events == beforeBatch + 1, 'Linked inheritance must publish exactly one visual snapshot')
local batchFace = events[#events].values['player:character:appearance:face']
assert(batchFace.appearanceHeadShapeFirstId == 24 and batchFace.appearanceHeadSkinFirstId == 24)
assert(not appearance.setFields(1, { appearanceHeadShapeFirstId = 25, invalidField = 1 }, 2))
assert(#events == beforeBatch + 1, 'Invalid batches must not partially apply')

local catalog = Volia.Player.AppearanceCatalog
assert(catalog.isStandardAppearanceCode('appearanceHairCode', 'gta:base:3', 1))
assert(catalog.isStandardAppearanceCode('appearanceHairCode', 'gta:mp_m_gunrunning_hair_01:3', 1))
assert(
	not catalog.isStandardAppearanceCode('appearanceHairCode', 'native:3', 1),
	'Creation accepts only canonical standard hair catalog codes'
)
assert(not catalog.isStandardAppearanceCode('appearanceHairCode', 'gta:custom_hair_pack:3', 1))
assert(not catalog.isStandardAppearanceCode('appearanceHairCode', 'gta:mp_m_gunrunning_hair_01:3', 2))
assert(catalog.isStandardAppearanceCode('appearanceEyebrowsCode', 'native:0', 2))
assert(not catalog.isStandardAppearanceCode('appearanceEyebrowsCode', 'volia:eyebrows:custom-1', 2))
assert(appearance.registerCatalogCode('appearanceHairCode', 'volia:hair:custom-1'))
assert(
	not appearance.setFields(1, { appearanceHairCode = 'volia:hair:custom-1' }, 1, nil, true),
	'Character creation must reject registered custom hair codes'
)
assert(
	appearance.setFields(1, { appearanceHairCode = 'volia:hair:custom-1' }, 1, nil, false),
	'Other appearance editors must retain support for registered custom hair codes'
)
assert(
	appearance.setFields(1, { appearanceHairCode = 'gta:mp_m_gunrunning_hair_01:3' }, 1, nil, true),
	'Character creation must accept an approved standard hair code'
)

assert(Volia.Player.Spawn.setPosition(1, { x = 1, y = 2, z = 3, heading = 4 }, 7, 'test'))
assert(
	#spawnCommands == 1 and spawnCommands[1].previewRequestId == 7,
	'The owner must receive an explicit spawn command in addition to replicated state'
)
assert(spawnCommands[1] == bag['volia:player:character:spawnPosition'])

local handlers, changes, threads, applied = {}, {}, {}, {}
local localEventHandlers = {}
local overlayApplications, tattooApplications = 0, 0
local damageCleanupCalls = {}
local emitted, serverEmitted = {}, {}
TriggerEvent = function(name, ...)
	emitted[#emitted + 1] = name
	for _, callback in ipairs(localEventHandlers[name] or {}) do callback(...) end
end
TriggerServerEvent = function(name)
	serverEmitted[#serverEmitted + 1] = name
end
GetResourceState = function()
	return 'started'
end
SetTimeout = noop
local gameTime = 0
local collisionReadyAt = 0
local staleCollisionUntil
local refreshCollisionAfterPlacement = false
GetGameTimer = function()
	return gameTime
end
Wait = function(milliseconds)
	gameTime = gameTime + math.max(milliseconds, 1)
end
local model = 'mp_m_freemode_01'
local components = {}
Volia = { Logger = log, Player = {} }
dofile(root .. 'shared/player/character.lua')
Volia.Player.State = {
	getPlayer = function()
		return nil
	end,
	onPlayerChange = function(key, cb)
		changes[key] = cb
	end,
}
Volia.Player.Appearance = {
	captureDefaultHair = noop,
	faceFromValues = function(values)
		return values
	end,
	applyFace = function(face)
		applied[#applied + 1] = 'face:' .. face[1]
		return true
	end,
	applyHair = function(hair)
		applied[#applied + 1] = 'hair:' .. tostring(hair.appearanceHairCode)
		return true
	end,
	applyOverlay = function()
		overlayApplications = overlayApplications + 1
		return true
	end,
	applyTattoos = function()
		tattooApplications = tattooApplications + 1
		return true
	end,
}
RegisterNetEvent = function(name, cb)
	handlers[name] = cb
end
CreateThread = function(cb)
	threads[#threads + 1] = cb
end
exports = { spawnmanager = { setAutoSpawn = noop } }
PlayerId = function()
	return 0
end
GetPlayerServerId = function()
	return 1
end
GetPlayerFromServerId = function()
	return 0
end
GetPlayerPed = function()
	return 7
end
PlayerPedId = GetPlayerPed
DoesEntityExist = function(ped)
	return ped == 7
end
HasCollisionLoadedAroundEntity = function()
	if staleCollisionUntil ~= nil and gameTime < staleCollisionUntil then
		return true
	end
	return gameTime >= collisionReadyAt
end
RequestCollisionAtCoord = noop
local entityFrozen = false
FreezeEntityPosition = function(_, frozen)
	entityFrozen = frozen
end
IsEntityPositionFrozen = function()
	return entityFrozen
end
GetPlayerInvincible = function()
	return false
end
local playerVisible, playerInvincible, resetRuntimeOnModelChange = true, false, false
IsEntityVisible = function()
	return playerVisible
end
SetEntityVisible = function(_, value)
	playerVisible = value
end
GetPlayerInvincible = function()
	return playerInvincible
end
SetPlayerInvincible = function(_, value)
	playerInvincible = value
end
local positionZ = 3
GetEntityCoords = function()
	return { x = 1, y = 2, z = positionZ }
end
vector3 = function(x, y, z)
	return { x = x, y = y, z = z }
end
GetOffsetFromEntityInWorldCoords = function(_, x, y, z)
	return { x = 1 + x, y = 2 + y, z = positionZ + z }
end
CreateCam = function()
	return 42
end
DoesCamExist = function(camera)
	return camera == 42
end
SetCamFov = noop
SetCamActive = noop
SetCamCoord = noop
PointCamAtCoord = noop
RenderScriptCams = noop
DestroyCam = noop
SetGameplayCamRelativeHeading = noop
SetGameplayCamRelativePitch = noop
local forcedPlacements = 0
local waterPlacements = 0
local shapeHit, inWater, hasWater, waterZ = true, false, false, 0
local shapeQueries = 0
IsEntityInWater = function()
	return inWater
end
GetWaterHeight = function()
	return hasWater, waterZ
end
GetGroundZFor_3dCoord = function()
	return false, 0
end
ClearPedTasksImmediately = noop
SetFocusPosAndVel = noop
ClearFocus = noop
StartShapeTestLosProbe = function(x1, y1, z1, x2, y2, z2, flags, ped)
	assert(
		x1 == x2 and y1 == y2 and z1 - z2 >= 10000 and flags == 17 and ped == 7,
		'Floor probing must stay local and vertical, preserving horizontal coordinates'
	)
	shapeQueries = shapeQueries + 1
	return 1
end
GetShapeTestResult = function()
	return 2, shapeHit, { x = 1, y = 2, z = 2 }, { x = 0, y = 0, z = 1 }, 0
end
SetEntityCoords = function(ped, x, y, z, _, _, _, clearArea)
	assert(
		ped == 7 and x == 1 and y == 2 and z == 2 and clearArea == false,
		'Ground correction must use the nearby surface without horizontal relocation or clearing objects'
	)
	forcedPlacements = forcedPlacements + 1
	if refreshCollisionAfterPlacement then
		staleCollisionUntil = gameTime + 50
		collisionReadyAt = gameTime + 100
	end
end
SetEntityCoordsNoOffset = function(ped, x, y, z)
	assert(
		ped == 7 and x == 1 and y == 2 and z == waterZ and hasWater,
		'Surfacing must preserve horizontal coordinates and require the ped to actually be in water'
	)
	positionZ = z
	waterPlacements = waterPlacements + 1
end
SetEntityVelocity = noop
local groundChecks = 0
local airborneChecksRemaining = 4
local neverLands = false
local selectionPresentation
IsEntityInAir = function()
	if selectionPresentation ~= nil then
		selectionPresentation.onFrame()
	end
	assert(not entityFrozen, 'Presentation must not refreeze the ped while waiting for ground contact')
	assert(Volia.Player.Spawn.isSpawning(), 'Presentation must remain suspended until landing completes')
	groundChecks = groundChecks + 1
	if neverLands then
		return true
	end
	if airborneChecksRemaining > 0 then
		airborneChecksRemaining = airborneChecksRemaining - 1
		return true
	end
	return false
end
IsPedFalling = function()
	return false
end
IsEntityWaitingForWorldCollision = function()
	return false
end
local verticalMotionChecksRemaining = 3
GetEntityVelocity = function()
	if groundChecks >= 4 and verticalMotionChecksRemaining > 0 then
		verticalMotionChecksRemaining = verticalMotionChecksRemaining - 1
		return { x = 0, y = 0, z = -0.2 }
	end
	return { x = 0, y = 0, z = 0 }
end

NetworkIsPlayerActive = function()
	return true
end
GetHashKey = function(value)
	return value
end
IsModelInCdimage = function()
	return true
end
IsModelValid = IsModelInCdimage
HasModelLoaded = IsModelInCdimage
RequestModel = noop
SetModelAsNoLongerNeeded = noop
GetEntityModel = function()
	return model
end
SetPlayerModel = function(_, value)
	model = value
	if resetRuntimeOnModelChange then
		playerVisible, playerInvincible, entityFrozen = false, true, true
	end
end
local defaultVariationResets = 0
SetPedDefaultComponentVariation = function()
	defaultVariationResets = defaultVariationResets + 1
	components = {}
end
IsPedComponentVariationValid = function()
	return true
end
SetPedComponentVariation = function(_, id, drawable, texture)
	components[id] = { drawable, texture }
	applied[#applied + 1] = 'component:' .. id
end
GetPedDrawableVariation = function(_, id)
	return components[id][1]
end
GetPedTextureVariation = function(_, id)
	return components[id][2]
end
ClearPedProp = noop
GetPedPropIndex = function()
	return -1
end
ClearPedBloodDamage = function(ped)
	assert(ped == 7, 'Damage cleanup must target the local character only')
	damageCleanupCalls[#damageCleanupCalls + 1] = { kind = 'blood' }
end
ResetPedVisibleDamage = function(ped)
	assert(ped == 7, 'Visible damage cleanup must target the local character only')
	damageCleanupCalls[#damageCleanupCalls + 1] = { kind = 'visible' }
end
ClearPedDamageDecalByZone = function(ped, zone, damagePack)
	assert(ped == 7 and damagePack == 'ALL', 'Damage cleanup must clear each local ped decal zone')
	damageCleanupCalls[#damageCleanupCalls + 1] = { kind = 'decal', zone = zone }
end

dofile(root .. 'client/features/player/clothing.lua')
dofile(root .. 'client/features/player/spawn-surface.lua')
AddEventHandler = function(name, callback)
	local handlersForEvent = localEventHandlers[name] or {}
	localEventHandlers[name] = handlersForEvent
	handlersForEvent[#handlersForEvent + 1] = callback
end
local appearanceOverrides = {}
for name, value in pairs(Volia.Player.Appearance) do
	appearanceOverrides[name] = value
end
dofile(root .. 'client/features/player/appearance.lua')
for name, value in pairs(appearanceOverrides) do
	Volia.Player.Appearance[name] = value
end
dofile(root .. 'client/core/player/character-session.lua')
dofile(root .. 'client/features/player/spawn.lua')
dofile(root .. 'client/core/player/protection.lua')
dofile(root .. 'client/features/player/character-appearance.lua')
RegisterNUICallback = noop
dofile('tools/tests/ui-contracts.lua')(_G)
dofile(root .. 'shared/core/clock.lua')
dofile(root .. 'client/core/presentation/preview.lua')
local activeScreenId = 'game'
Volia.UI = {
	registerScreen = function(id, screen)
		selectionPresentation = dofile('tests/lua/page-fixture.lua')(_G, id, screen)
	end,
	isScreenActive = function(id)
		return activeScreenId == id
	end,
}
dofile('tools/tests/ui-contracts.lua')(_G)
dofile(root .. 'client/features/player/character-selection.lua')
threads = {}
local function deliver(event)
	handlers['volia:player:character:visuals'](event.core, event.values)
	while #threads > 0 do
		table.remove(threads, 1)()
	end
end
deliver(events[1])
assert(model == 'mp_f_freemode_01' and applied[1] == 'face:21')
assert(#damageCleanupCalls == 0, 'Appearance loading before the actual spawn must defer damage cleanup until the spawned ped is ready')
assert(
	components[4][1] == 15 and components[8][1] == 14 and components[11][1] == 15 and components[6][1] == 35,
	'Empty female outfit must render underwear and bare feet'
)
assert(defaultVariationResets == 0, 'Applying clothing must never restore the GTA default dressed outfit')
local count = #applied
local damageCleanupCount = #damageCleanupCalls
deliver(events[1])
assert(#applied == count, 'Duplicate revision must not apply')
assert(#damageCleanupCalls == damageCleanupCount, 'A duplicate appearance revision must not repeat damage cleanup')
changes['player:character:visualCore'](1, { revision = 99, model = 'mp_m_freemode_01' }, true)
assert(#threads == 0, 'Delayed owner state bags must not override the snapshot')
deliver(events[2])
assert(applied[count + 1] == 'face:22')
deliver(events[3])
assert(components[11][1] == 15 and components[8][1] == 14 and model == 'mp_f_freemode_01')
Volia.Player.Clothing.register('top', 'test-top', 'mp_f_freemode_01', 1, 0)
deliver(equippedEvent)
assert(components[11][1] == 1, 'Explicitly equipped clothing must apply')
Volia.Player.Clothing.setPreview({})
Volia.Player.Clothing.applySlot('top', 'test-top', 'mp_f_freemode_01', PlayerPedId())
assert(components[11][1] == 15, 'Editing face and hair must hide equipped clothing locally')
Volia.Player.Clothing.setPreview({ topCode = 'test-top' })
Volia.Player.Clothing.applySlot('top', nil, 'mp_f_freemode_01', PlayerPedId())
assert(components[11][1] == 1, 'Outfit and identity tabs must show the chosen preview')
Volia.Player.Clothing.setPreview({ topCode = 'not-loaded-male-top' }, 'mp_m_freemode_01')
Volia.Player.Clothing.applySlot('top', nil, 'mp_f_freemode_01', PlayerPedId())
assert(components[11][1] == 15, 'A pending male outfit must not be applied to the previous female model')
Volia.Player.Clothing.setPreview({})
Volia.Player.Clothing.applySlot('top', 'test-top', 'mp_f_freemode_01', 999)
assert(components[11][1] == 1, 'Editor preview must never hide clothing on another player')
Volia.Player.Clothing.setPreview(nil)
Volia.Player.Clothing.applySlot('top', 'test-top', 'mp_f_freemode_01', PlayerPedId())
assert(components[11][1] == 1, 'Closing the editor must restore real equipped items')
handlers['volia:player:character:visuals'](nil, nil)
deliver(events[1])
assert(
	components[11][1] == 15 and components[8][1] == 14,
	'Re-entering with an empty outfit must remove the equipped top and preserve the bra'
)
assert(#errors == 0, table.concat(errors, '\n'))
local applyHair = Volia.Player.Appearance.applyHair
Volia.Player.Appearance.applyHair = function()
	error('Injected native/catalog failure')
end
local broken = { core = { characterId = 'test', revision = 2, model = 'mp_m_freemode_01', face = { 21 } }, values = events[1].values }
deliver(broken)
assert(emitted[#emitted] == 'volia:player:character:failed', 'Native failure must terminate loading explicitly')
local position = { x = 1, y = 2, z = 3, heading = 0, spawnId = 'failed', previewRequestId = 1, previewCharacterId = 'test' }
handlers['volia:player:character:spawn'](position)
assert(serverEmitted[#serverEmitted] == 'volia:player:character:preview-failed', 'Spawn arriving after visual failure must be rejected')
Volia.Player.Appearance.applyHair = applyHair
local recovered = { core = { characterId = 'test', revision = 3, model = 'mp_f_freemode_01', face = { 21 } }, values = events[1].values }
deliver(recovered)
local beforeSpawn = #applied
local damageCleanupCallsBeforeSpawn = #damageCleanupCalls
refreshCollisionAfterPlacement = true
exports.spawnmanager.spawnPlayer = function(_, _, callback)
	callback()
end
position.spawnId = 'retry'
handlers['volia:player:character:spawn'](position)
assert(emitted[#emitted] == 'volia:player:character:spawned', 'A new valid revision must recover after failure')
assert(
	#damageCleanupCalls == damageCleanupCallsBeforeSpawn + 8
		and damageCleanupCalls[damageCleanupCallsBeforeSpawn + 1].kind == 'blood'
		and damageCleanupCalls[damageCleanupCallsBeforeSpawn + 2].kind == 'visible',
	'The successfully spawned local ped must clear blood and visible damage after landing'
)
for zone = 0, 5 do
	local cleanup = damageCleanupCalls[damageCleanupCallsBeforeSpawn + zone + 3]
	assert(cleanup.kind == 'decal' and cleanup.zone == zone, 'The spawned ped must clear face and body decals from all six damage zones')
end
assert(forcedPlacements == 1, 'The ped must be explicitly placed on the detected local floor')
assert(
	gameTime >= collisionReadyAt,
	'Spawn must request and wait for destination collision instead of trusting stale collision from the old position'
)
refreshCollisionAfterPlacement = false
assert(groundChecks == 17, 'Spawn must wait through airborne frames and confirm stable ground contact before marking it ready')
assert(serverEmitted[#serverEmitted] == 'volia:player:character:preview-ready')
assert(#applied == beforeSpawn, 'A ready appearance must not be reapplied just because spawn arrived')
local beforeEmptySlots = #applied
assert(Volia.Player.Clothing.applySlot('trousers', nil, 'mp_m_freemode_01', 7))
assert(Volia.Player.Clothing.applySlot('top', nil, 'mp_m_freemode_01', 7))
assert(
	#applied == beforeEmptySlots + 2 and components[4][1] == 61 and components[4][2] == 1 and components[11][1] == 15,
	'Empty male slots must remove clothing and render plain black boxers with a bare torso'
)
assert(defaultVariationResets == 0, 'No appearance update may restore the GTA default outfit')
local spawns = 0
exports.spawnmanager.spawnPlayer = function(_, _, callback)
	spawns = spawns + 1
	callback()
end
handlers['volia:player:character:visuals'](nil, nil)
local earlySpawn = { x = 1, y = 2, z = 3, heading = 0, spawnId = 'before-appearance', previewRequestId = 8, previewCharacterId = 'test' }
handlers['volia:player:character:spawn'](earlySpawn)
assert(spawns == 0, 'Spawn must wait for a complete appearance')
deliver(events[1])
assert(spawns == 1, 'Spawn arriving before appearance must execute once appearance is ready')
handlers['volia:player:character:spawn'](earlySpawn)
assert(spawns == 1, 'A completed spawn command must not execute twice')
local lateSpawn = { x = 1, y = 2, z = 3, heading = 0, spawnId = 'after-appearance', previewRequestId = 9, previewCharacterId = 'test' }
handlers['volia:player:character:spawn'](lateSpawn)
assert(spawns == 2, 'Spawn arriving after appearance must execute immediately without a state bag callback')
local faceCalls = 0
Volia.Player.Appearance.applyFace = function(face)
	faceCalls = faceCalls + 1
	assert(
		face.appearanceHeadShapeFirstId == 26 and face.appearanceHeadSkinFirstId == 26,
		'Local preview must apply both inheritance fields together'
	)
	return true
end
assert(Volia.Player.CharacterAppearance.applyAppearanceValues({ appearanceHeadShapeFirstId = 26, appearanceHeadSkinFirstId = 26 }))
assert(faceCalls == 1, 'One linked change must call face application once')

local faceCurrentChecks = {}
local previewRequestQueued = false
Volia.Player.Appearance.applyFace = function(_, _, _, isCurrent)
	assert(previewRequestQueued, 'Preview transport must run before any yielding native application')
	faceCurrentChecks[#faceCurrentChecks + 1] = isCurrent
	return true
end
assert(Volia.Player.CharacterAppearance.applyAppearanceValues({ appearanceNoseWidth = 0.25 }, function(requestId)
	assert(type(requestId) == 'number')
	previewRequestQueued = true
end))
assert(Volia.Player.CharacterAppearance.applyAppearanceValues({ appearanceEyes = -0.25 }))
assert(
	faceCurrentChecks[1]() == false and faceCurrentChecks[2]() == true,
	'A newer face preview must invalidate any older asynchronous application'
)

Volia.Player.Appearance.applyFace = function()
	return true
end
local hairApplications, faceApplications, clothingApplications = 0, 0, 0
local originalApplyHair = Volia.Player.Appearance.applyHair
local originalApplyFace = Volia.Player.Appearance.applyFace
local originalApplySlot = Volia.Player.Clothing.applySlot
Volia.Player.Appearance.applyHair = function(...)
	hairApplications = hairApplications + 1
	return originalApplyHair(...)
end
Volia.Player.Appearance.applyFace = function(...)
	faceApplications = faceApplications + 1
	return originalApplyFace(...)
end
Volia.Player.Clothing.applySlot = function(...)
	clothingApplications = clothingApplications + 1
	return originalApplySlot(...)
end
local function clone(source)
	local result = {}
	for key, value in pairs(source) do
		if type(value) == 'table' then
			result[key] = clone(value)
		else
			result[key] = value
		end
	end
	return result
end
local function countAppliedPrefix(prefix)
	local count = 0
	for _, value in ipairs(applied) do
		if value:match('^' .. prefix) then
			count = count + 1
		end
	end
	return count
end
local function countAppliedValue(expected)
	local count = 0
	for _, value in ipairs(applied) do
		if value == expected then
			count = count + 1
		end
	end
	return count
end
Volia.Player.CharacterAppearance.clearAppearancePreview()
local prior = events[1]
deliver(prior)
hairApplications, faceApplications, clothingApplications = 0, 0, 0
local damageCleanupCountBeforePartial = #damageCleanupCalls
local faceOnly = { core = clone(prior.core), values = clone(prior.values) }
faceOnly.core.revision = 200
faceOnly.core.change = 'partial'
faceOnly.core.face[1] = (faceOnly.core.face[1] or 0) + 1
deliver(faceOnly)
assert(
	faceApplications == 1 and hairApplications == 0 and clothingApplications == 0,
	('A face-only owner snapshot must not reapply hair or clothing: face=%s hair=%s clothing=%s'):format(
		faceApplications,
		hairApplications,
		clothingApplications
	)
)
hairApplications, faceApplications, clothingApplications = 0, 0, 0
local hairOnly = { core = clone(faceOnly.core), values = clone(faceOnly.values) }
hairOnly.core.revision = 201
hairOnly.core.change = 'partial'
hairOnly.values['player:character:appearance:hair'].appearanceHairCode = 'native:4'
deliver(hairOnly)
assert(
	hairApplications == 1 and faceApplications == 0 and clothingApplications == 0,
	'A hair-only owner snapshot must not reapply face or clothing'
)
assert(#damageCleanupCalls == damageCleanupCountBeforePartial, 'Partial appearance edits must not clear gameplay damage')
local lastHairColor
Volia.Player.Appearance.applyHair = function(hair)
	hairApplications = hairApplications + 1
	lastHairColor = hair.appearanceHairPrimaryColorCode
	return originalApplyHair(hair)
end
assert(Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceHairPrimaryColorCode', 12))
local delayedEcho = { core = clone(hairOnly.core), values = clone(hairOnly.values) }
delayedEcho.core.revision = 202
delayedEcho.core.change = 'partial'
delayedEcho.values['player:character:appearance:hair'].appearanceHairPrimaryColorCode = 0
deliver(delayedEcho)
assert(lastHairColor == 12, 'An older server echo must not overwrite a newer local appearance preview draft')

-- Серверні підтвердження не мають повертати попередній стан персонажа чи застосовувати неповні дані обличчя.
local originalFaceFromValues = Volia.Player.Appearance.faceFromValues
Volia.Player.Appearance.faceFromValues = function(values)
	return { appearanceHeadShapeFirstId = values[1], appearanceHeadShapeSecondId = values[2], appearanceNoseWidth = values[3] }
end
Volia.Player.CharacterAppearance.clearAppearancePreview()
local faceBaseline = { core = clone(delayedEcho.core), values = clone(delayedEcho.values) }
faceBaseline.core.revision = 203
faceBaseline.core.face = { 26, 22, 0 }
faceBaseline.values['player:character:appearance:face'] = {
	appearanceHeadShapeFirstId = 26,
	appearanceHeadShapeSecondId = 22,
	appearanceNoseWidth = 0,
}
local displayedFaces = {}
Volia.Player.Appearance.applyFace = function(face, _, changedField)
	displayedFaces[#displayedFaces + 1] = { face = clone(face), changedField = changedField }
	assert(
		face.appearanceHeadShapeFirstId ~= nil and face.appearanceHeadShapeSecondId ~= nil,
		'Every face application must retain both selected ancestors'
	)
	return true
end
deliver(faceBaseline)
displayedFaces = {}
assert(Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceNoseWidth', 0.3))
assert(Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceNoseWidth', 0.8))
local faceEcho = { core = clone(faceBaseline.core), values = clone(faceBaseline.values) }
faceEcho.core.revision = 204
faceEcho.core.face[3] = 0.3
faceEcho.values['player:character:appearance:face'].appearanceNoseWidth = 0.3
deliver(faceEcho)
assert(#displayedFaces == 2, 'A delayed acknowledgement must not reapply an older face or restart head blend')
faceEcho = { core = clone(faceEcho.core), values = clone(faceEcho.values) }
faceEcho.core.revision = 205
faceEcho.core.face[3] = 0.8
faceEcho.values['player:character:appearance:face'].appearanceNoseWidth = 0.8
deliver(faceEcho)
assert(#displayedFaces == 2, 'Acknowledging the final local value must not apply the same face again')
assert(Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceNoseWidth', -0.2))
assert(displayedFaces[3].face.appearanceHeadShapeSecondId == 22, 'A new draft after confirmation must start from the full confirmed face')
local independentEcho = { core = clone(faceEcho.core), values = clone(faceEcho.values) }
independentEcho.core.revision = 206
independentEcho.core.face[2] = 25
independentEcho.values['player:character:appearance:face'].appearanceHeadShapeSecondId = 25
deliver(independentEcho)
assert(
	#displayedFaces == 4 and displayedFaces[4].face.appearanceHeadShapeSecondId == 25 and displayedFaces[4].face.appearanceNoseWidth == -0.2,
	'An independent server change must apply once, merged with the latest local slider value'
)
local _, firstRequestId = Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceNoseWidth', 0.1)
local _, secondRequestId = Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceNoseWidth', 0.7)
local _, finalRequestId = Volia.Player.CharacterAppearance.applyAppearancePreview('appearanceNoseWidth', 0.1)
local repeatedEcho = { core = clone(independentEcho.core), values = clone(independentEcho.values) }
repeatedEcho.core.revision = 207
repeatedEcho.core.appearanceRequestId = firstRequestId
repeatedEcho.core.face[3] = 0.1
repeatedEcho.values['player:character:appearance:face'].appearanceNoseWidth = 0.1
deliver(repeatedEcho)
local intermediateEcho = { core = clone(repeatedEcho.core), values = clone(repeatedEcho.values) }
intermediateEcho.core.revision = 208
intermediateEcho.core.appearanceRequestId = secondRequestId
intermediateEcho.core.face[3] = 0.7
intermediateEcho.values['player:character:appearance:face'].appearanceNoseWidth = 0.7
deliver(intermediateEcho)
assert(
	displayedFaces[#displayedFaces].face.appearanceNoseWidth == 0.1,
	'Returning to an earlier value must not let intermediate acknowledgements replace the latest preview'
)
local finalEcho = { core = clone(repeatedEcho.core), values = clone(repeatedEcho.values) }
finalEcho.core.revision = 209
finalEcho.core.appearanceRequestId = finalRequestId
deliver(finalEcho)
local serverCorrection = { core = clone(finalEcho.core), values = clone(finalEcho.values) }
serverCorrection.core.revision = 210
serverCorrection.core.appearanceRequestId = nil
serverCorrection.core.face[3] = 0.4
serverCorrection.values['player:character:appearance:face'].appearanceNoseWidth = 0.4
deliver(serverCorrection)
assert(
	displayedFaces[#displayedFaces].face.appearanceNoseWidth == 0.4,
	'The matching final acknowledgement must release the draft for subsequent server changes'
)
Volia.Player.Appearance.faceFromValues = originalFaceFromValues
Volia.Player.Appearance.applyFace = originalApplyFace

handlers['volia:player:character:visuals'](nil, nil)
deliver(prior)
local spawnCallbacks = {}
exports.spawnmanager.spawnPlayer = function(_, _, callback)
	spawnCallbacks[#spawnCallbacks + 1] = callback
end
local obsoleteReadyCount = #serverEmitted
local obsoleteSpawn = { x = 1, y = 2, z = 3, heading = 0, spawnId = 'cancelled', previewRequestId = 20, previewCharacterId = 'old' }
handlers['volia:player:character:spawn'](obsoleteSpawn)
assert(#spawnCallbacks == 1, 'The first queued spawn must start')
handlers['volia:player:character:visuals'](nil, nil)
local replacementSpawn = { x = 4, y = 5, z = 6, heading = 0, spawnId = 'replacement', previewRequestId = 21, previewCharacterId = prior.core.characterId }
handlers['volia:player:character:spawn'](replacementSpawn)
deliver(prior)
assert(#spawnCallbacks == 1, 'A replacement spawn must wait for the active spawnmanager callback')
spawnCallbacks[1]()
while #threads > 0 do
	table.remove(threads, 1)()
end
assert(#spawnCallbacks == 2, 'The queued replacement must start after the cancelled spawn releases spawnmanager')
assert(#serverEmitted == obsoleteReadyCount, 'A cancelled spawn must not report preview-ready')
spawnCallbacks[2]()
assert(serverEmitted[#serverEmitted] == 'volia:player:character:preview-ready', 'Only the replacement spawn may report preview-ready')
neverLands = true
shapeHit = false
local beforeMissingFloor = forcedPlacements
local failedLanding = { x = 1, y = 2, z = 3, heading = 0, spawnId = 'never-lands', previewRequestId = 22, previewCharacterId = 'test' }
handlers['volia:player:character:spawn'](failedLanding)
assert(#spawnCallbacks == 3)
local beforeFailedLanding = #serverEmitted
spawnCallbacks[3]()
assert(
	serverEmitted[#serverEmitted] == 'volia:player:character:preview-failed' and #serverEmitted == beforeFailedLanding + 1,
	'A character still in the air must report failure instead of preview-ready'
)
assert(not Volia.Player.Spawn.isSpawning(), 'Landing failure must release the spawn attempt')
assert(entityFrozen, 'A spawn without a confirmed surface must stay frozen instead of falling through unloaded ground')
assert(forcedPlacements == beforeMissingFloor, 'Missing ground must not trigger relocation to a distant fallback')
exports.spawnmanager.spawnPlayer = function(_, _, callback)
	callback()
end
local function spawnScenario(id)
	positionZ = 3
	handlers['volia:player:character:spawn']({
		x = 1,
		y = 2,
		z = 3,
		heading = 0,
		spawnId = id,
		previewRequestId = 23,
		previewCharacterId = 'test',
	})
end
neverLands = false
airborneChecksRemaining = 0
groundChecks = 0
verticalMotionChecksRemaining = 0
local originalPlaceSpawnSurface = Volia.Player.SpawnSurface.place
local surfaceSearches = 0
Volia.Player.SpawnSurface.place = function(_, isCurrent)
	surfaceSearches = surfaceSearches + 1
	if surfaceSearches == 1 then
		return false
	end
	assert(isCurrent(), 'The retry must still belong to the active spawn attempt')
	collisionReadyAt = gameTime + 100
	return true
end
collisionReadyAt = gameTime + 10000
spawnScenario('surface-retry')
assert(
	surfaceSearches == 2 and serverEmitted[#serverEmitted] == 'volia:player:character:preview-ready',
	'A failed surface search must retry before waiting for collision at the destination'
)
Volia.Player.SpawnSurface.place = originalPlaceSpawnSurface
inWater = true
hasWater = true
waterZ = 6
shapeHit = true
local beforeWaterQueries = shapeQueries
spawnScenario('underwater')
assert(serverEmitted[#serverEmitted] == 'volia:player:character:preview-ready', 'Water spawns must not require contact with the seabed')
assert(shapeQueries == beforeWaterQueries and forcedPlacements == beforeMissingFloor, 'An underwater ped must never be snapped to a floor')
assert(waterPlacements == 1, 'An underwater ped must be raised vertically to the water surface')
selectionPresentation.onFrame()
assert(not entityFrozen, 'The preview camera must preserve swimming physics')
inWater = false
neverLands = false
hasWater = true
waterZ = 2.2
spawnScenario('surface-water')
assert(forcedPlacements == beforeMissingFloor, 'A floor below the water level must not become a forced spawn target')
waterZ = 6
local beforeDryInteriorWater = waterPlacements
spawnScenario('dry-underwater-interior')
assert(waterPlacements == beforeDryInteriorWater, 'Dry underwater interiors must not be moved to the water surface')
waterZ = 1
spawnScenario('bridge-over-water')
assert(forcedPlacements == beforeMissingFloor + 2, 'A local bridge floor above water must remain a valid surface')
Volia.Player.Appearance.applyHair = originalApplyHair
Volia.Player.Appearance.applyFace = originalApplyFace
Volia.Player.Clothing.applySlot = originalApplySlot

local hudMessages = {}
SendNUIMessage = function(message)
	if message.type == 'ui:hud' then
		hudMessages[#hudMessages + 1] = message.payload
	end
end
GlobalState = {}
json = {
	encode = function(payload)
		return tostring(payload.visible) .. tostring(payload.time)
	end,
}
AddStateBagChangeHandler = noop
Volia.World = {
	Time = {
		getCurrentDateTime = function()
			return { year = 2026, month = 10, day = 20, hour = 12, minute = 30 }
		end,
	},
	Weather = { StateKey = 'world:weather' },
	OnlineCount = { StateKey = 'world:onlineCount' },
	AirAlert = {
		getSelectedLocationName = function()
			return 'Запорізька область / Запорізький район'
		end,
		getSelectedAlertType = function()
			return 'red'
		end,
	},
}
local originalCreateThread = CreateThread
CreateThread = noop -- Do not start the HUD's production timer in this event-driven test.
dofile(root .. 'shared/player/voice.lua')
dofile(root .. 'client/features/player/hud.lua')
CreateThread = originalCreateThread
for _, event in ipairs({ 'volia:ui:screen:applied', 'volia:ui:ready' }) do
	for _, handler in ipairs(localEventHandlers[event] or {}) do
		handler({ id = 'game' })
	end
end
assert(hudMessages[#hudMessages].visible, 'The HUD must be visible after the character spawns in the game screen')
assert(
	hudMessages[#hudMessages].airAlert.subtitle == 'НЕБЕЗПЕКА',
	'The air-alert HUD must show its status without the selected settlement name'
)

local fullRefresh = clone(prior)
fullRefresh.core.revision = 211
fullRefresh.core.change = 'full'
local fullRefreshFaceApplications = 0
local applyFaceBeforeFullRefresh = Volia.Player.Appearance.applyFace
Volia.Player.Appearance.applyFace = function(...)
	fullRefreshFaceApplications = fullRefreshFaceApplications + 1
	return applyFaceBeforeFullRefresh(...)
end
activeScreenId = 'photo-studio'
for _, event in ipairs({ 'volia:ui:screen:applied', 'volia:ui:ready' }) do
	for _, handler in ipairs(localEventHandlers[event] or {}) do
		handler({ id = 'photo-studio' })
	end
end
assert(hudMessages[#hudMessages].visible, 'Global information must remain available while the photo studio screen is active')
model = 'mp_m_freemode_01'
playerVisible, playerInvincible, entityFrozen = true, false, false
resetRuntimeOnModelChange = true
local appearanceCallsBeforeRefresh = #applied
local damageCleanupCallsBeforeRefresh = #damageCleanupCalls
local hairCallsBeforeRefresh = countAppliedPrefix('hair:')
local clothingCallsBeforeRefresh = countAppliedPrefix('component:')
local overlayCallsBeforeRefresh = overlayApplications
local tattooCallsBeforeRefresh = tattooApplications
local lifecycleEventsBeforeRefresh = #emitted
handlers['volia:player:character:visuals'](fullRefresh.core, fullRefresh.values)
assert(
	model == 'mp_m_freemode_01' and #applied == appearanceCallsBeforeRefresh,
	'A full appearance refresh must wait until the photo screen has closed'
)
activeScreenId = 'game'
for _, event in ipairs({ 'volia:ui:screen:applied', 'volia:ui:ready' }) do
	for _, handler in ipairs(localEventHandlers[event] or {}) do
		handler({ id = 'game' })
	end
end
local appearanceUpdateDuringRestore = clone(fullRefresh)
appearanceUpdateDuringRestore.core.revision = 212
appearanceUpdateDuringRestore.core.change = 'partial'
appearanceUpdateDuringRestore.values['player:character:appearance:hair'].appearanceHairCode = 'native:9'
handlers['volia:player:character:visuals'](appearanceUpdateDuringRestore.core, appearanceUpdateDuringRestore.values)
while #threads > 0 do
	table.remove(threads, 1)()
end
resetRuntimeOnModelChange = false
assert(
	model == fullRefresh.core.model and #applied > appearanceCallsBeforeRefresh,
	'Returning from the photo screen must restore the saved model, face, and hair'
)
assert(
	countAppliedValue('hair:native:9') > 0,
	'A newer appearance snapshot must win if it arrives while the full refresh is still applying'
)
assert(
	fullRefreshFaceApplications > 0
		and countAppliedPrefix('hair:') > hairCallsBeforeRefresh
		and countAppliedPrefix('component:') > clothingCallsBeforeRefresh
		and overlayApplications > overlayCallsBeforeRefresh
		and tattooApplications > tattooCallsBeforeRefresh,
	('Returning from the photo screen must reapply face, hair, overlays, tattoos, and clothing: face=%s hair=%s/%s clothing=%s/%s overlays=%s/%s tattoos=%s/%s'):format(
		fullRefreshFaceApplications,
		countAppliedPrefix('hair:'),
		hairCallsBeforeRefresh,
		countAppliedPrefix('component:'),
		clothingCallsBeforeRefresh,
		overlayApplications,
		overlayCallsBeforeRefresh,
		tattooApplications,
		tattooCallsBeforeRefresh
	)
)
assert(
	playerVisible and not playerInvincible and not entityFrozen,
	'A full appearance refresh must preserve normal gameplay visibility, invincibility, and freeze state'
)
assert(
	#damageCleanupCalls == damageCleanupCallsBeforeRefresh + 8,
	'A full appearance restoration must centrally clear damage once after all updates settle'
)
for index = lifecycleEventsBeforeRefresh + 1, #emitted do
	assert(
		emitted[index] ~= 'volia:player:character:loading',
		'Restoring appearance in gameplay must not restart the character spawn lifecycle'
	)
	assert(
		emitted[index] ~= 'volia:player:character:spawned',
		'Restoring appearance in gameplay must not create a duplicate character spawn lifecycle'
	)
end
assert(hudMessages[#hudMessages].visible, 'The HUD must return as soon as the shared screen transition returns to the game')
Volia.Player.Appearance.applyFace = applyFaceBeforeFullRefresh
print('PASS: character outfits, clothing, snapshots, appearance recovery, and damage cleanup')

character.outfit = { topCode = 'test-top', backpackCode = 'ignored-outfit-bag' }
character.inventory = { backpack = { item = { kind = 'backpack', code = 'equipped-bag' } } }
assert(appearance.apply(1, appearance.createPreview(character, nil, 2)))
assert(events[#events].values['player:character:clothing:backpack'] == 'equipped-bag', 'Only the equipped inventory bag owns the back component')
character.inventory.backpack = nil
assert(appearance.apply(1, appearance.createPreview(character, nil, 2)))
assert(events[#events].values['player:character:clothing:backpack'] == nil, 'Removing equipment clears the bag without falling back to outfit')
print('PASS: backpack appearance follows equipped inventory through preview and removal')
