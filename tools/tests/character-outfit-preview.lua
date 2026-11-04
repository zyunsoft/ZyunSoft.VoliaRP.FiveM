local callbacks, screen, preview, expectedModel = {}, nil, nil, nil
local spawning, presentationActive, cameraFocus = true, false, nil
local cameraUpdates = 0
local function noop() end
local env
env = setmetatable({
	Volia = {
		Player = {
			CharacterModels = { byGender = { [1] = 'mp_m_freemode_01', [2] = 'mp_f_freemode_01' } },
			StarterOutfits = {
				{ code = 'male.1', gender = 1, items = { topCode = 'male-top' } },
				{ code = 'female.1', gender = 2, items = { topCode = 'female-top' } },
			},
			CharacterAppearance = {
				isSpawning = function()
					return spawning
				end,
				setOutfitPreview = function(outfit, model)
					preview = outfit
					expectedModel = model
				end,
			},
		},
		Presentation = {
			stop = noop,
			isActive = function()
				return presentationActive
			end,
			start = function(_, profile)
				presentationActive = true
				cameraFocus = profile.camera.initialFocus
				return true
			end,
			focus = function(_, focus)
				if not presentationActive then
					return false
				end
				cameraFocus = focus
				return true
			end,
			update = function()
				cameraUpdates = cameraUpdates + 1
				return true
			end,
		},
		World = {
			Time = { setPresentationOverride = noop, clearPresentationOverride = noop },
			Weather = { setPresentationOverride = noop, clearPresentationOverride = noop },
		},
		UI = {
			registerScreen = function(id, definition)
				screen = dofile('tests/lua/page-fixture.lua')(env, id, definition)
			end,
		},
	},
	RegisterNUICallback = function(name, handler)
		callbacks[name] = handler
	end,
	RegisterNetEvent = noop,
	AddEventHandler = noop,
	RequestAnimDict = noop,
	CreateThread = noop,
	GetEntityModel = function()
		error('Preview selection must not depend on the currently loading ped')
	end,
}, { __index = _G })
env.Volia.Player.Spawn = { isSpawning = env.Volia.Player.CharacterAppearance.isSpawning or function()
	return spawning
end }
dofile('tools/tests/ui-contracts.lua')(env)
assert(loadfile('txData/server/resources/volia/client/core/animations/poses.lua', 't', env))()
assert(loadfile('txData/server/resources/volia/client/features/player/character-creation.lua', 't', env))()
screen.onState({ id = 'character-creation', data = { character = { gender = 2 } } })
local result
callbacks['character-creation-outfit-preview']({ visible = true, code = 'female.1', frame = true }, function(value)
	result = value
end)
assert(
	result.ok and preview.topCode == 'female-top' and expectedModel == 'mp_f_freemode_01',
	'A preview selected while a model is loading must be retained for the expected gender'
)
assert(
	cameraFocus == 'outfit' and cameraUpdates == 0,
	'Outfit focus must be retained without positioning the camera while the character is spawning'
)
spawning = false
screen.onFrame()
assert(cameraFocus == 'outfit' and cameraUpdates == 1, 'The first preview frame after spawning must use the requested outfit focus')
callbacks['character-creation-outfit-preview']({ visible = true, code = 'male.1' }, function(value)
	result = value
end)
assert(not result.ok and preview.topCode == 'female-top', 'Wrong-gender requests must not replace the desired outfit')
callbacks['character-creation-outfit-preview']({ visible = false }, function(value)
	result = value
end)
assert(result.ok and next(preview) == nil, 'Face tabs must switch back to underwear')
print('PASS: outfit preview during model loading, gender validation, hidden clothing')
