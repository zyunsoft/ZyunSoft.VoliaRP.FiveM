Volia = Volia or {}
Volia.Player = Volia.Player or {}

local selectionActive = false
local selectedCharacterId

local presentationProfile = {
	camera = {
		fov = 45.0,
		initialFocus = 'character',
		initialAngle = 0.0,
		initialElevation = math.atan(1.7 / 3.2),
		distance = math.sqrt(3.2 * 3.2 + 1.7 * 1.7),
		transitionMilliseconds = 500,
		idleMotion = { rightAmplitude = 0.3, rightSpeed = 0.18, heightAmplitude = 0.05, heightSpeed = 0.7 },
		focusPoints = { character = { offset = { x = 0.0, y = 0.0, z = 0.0 } } },
	},
	ped = { freeze = true, restoreFrozen = false },
}

local function closeSelection()
	if not selectionActive then
		return
	end
	selectionActive = false
	selectedCharacterId = nil
end

local function openSelection(screen)
	if type(screen) ~= 'table' or screen.id ~= 'character-selection' or type(screen.data) ~= 'table' then
		closeSelection()
		return
	end

	local wasActive = selectionActive
	local previousCharacterId = selectedCharacterId
	local selection = screen.data
	selectionActive = true
	selectedCharacterId = selection.selectedCharacterId
	if not wasActive or previousCharacterId ~= selectedCharacterId then
		Volia.Logger.debug(
			('Відкрито екран вибору персонажа гравця %s: персонаж=%s.'):format(
				tostring(GetPlayerServerId(PlayerId())),
				tostring(selectedCharacterId)
			)
		)
	end
end

Volia.UI.registerScreen('character-selection', {
	presentation = presentationProfile,
	onState = openSelection,
	onClose = closeSelection,
})

Volia.UI.serverCallback('character-selection-preview')
Volia.UI.serverCallback('character-selection-play')
Volia.UI.serverCallback('character-selection-return')
Volia.UI.serverCallback('character-selection-create')
Volia.UI.serverCallback('character-selection-continue')
Volia.UI.serverCallback('character-selection-edit')
