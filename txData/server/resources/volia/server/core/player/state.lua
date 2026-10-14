Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State or {}
Volia.Player.State = State
local statePrefix = 'volia:'
local characterSpawnSequence = 0
local stateKeys = {
	USER_ID = 'userId',
	SELECTED_CHARACTER_ID = 'player:selectedCharacterId',
	UI_SCREEN = 'player:ui:screen',
	CHARACTER_MODEL = 'player:character:model',
	CHARACTER_SPAWN_POSITION = 'player:character:spawnPosition',
	CHARACTER_FACE = 'player:character:appearance:face',
	CHARACTER_HAIR = 'player:character:appearance:hair',
	CHARACTER_TATTOOS = 'player:character:appearance:tattoos',
}
local characterModels = {
	[1] = 'mp_m_freemode_01',
	[2] = 'mp_f_freemode_01',
}
local appearanceFaceFields = {
	'appearanceHeadShapeFirstId',
	'appearanceHeadShapeSecondId',
	'appearanceHeadShapeThirdId',
	'appearanceHeadSkinFirstId',
	'appearanceHeadSkinSecondId',
	'appearanceHeadSkinThirdId',
	'appearanceHeadShapeMix',
	'appearanceHeadSkinMix',
	'appearanceHeadThirdMix',
	'appearanceNoseWidth',
	'appearanceNosePeakHeight',
	'appearanceNosePeakLength',
	'appearanceNoseBoneHeight',
	'appearanceNosePeakLowering',
	'appearanceNoseBoneTwist',
	'appearanceEyebrowHeight',
	'appearanceEyebrowDepth',
	'appearanceCheekboneHeight',
	'appearanceCheekboneWidth',
	'appearanceCheeksWidth',
	'appearanceEyes',
	'appearanceLips',
	'appearanceJawWidth',
	'appearanceJawHeight',
	'appearanceChinLength',
	'appearanceChinPosition',
	'appearanceChinWidth',
	'appearanceChinShape',
	'appearanceNeckThickness',
	'appearanceEyeColorCode',
}

local appearanceHairFields = {
	'appearanceHairCode',
	'appearanceHairPrimaryColorCode',
	'appearanceHairHighlightColorCode',
}

local appearanceOverlays = {
	beard = { 'appearanceBeardCode', 'appearanceBeardColorCode', 'appearanceBeardSecondaryColorCode', 'appearanceBeardOpacity' },
	eyebrows = { 'appearanceEyebrowsCode', 'appearanceEyebrowsColorCode', 'appearanceEyebrowsSecondaryColorCode', 'appearanceEyebrowsOpacity' },
	makeup = { 'appearanceMakeupCode', 'appearanceMakeupColorCode', 'appearanceMakeupSecondaryColorCode', 'appearanceMakeupOpacity' },
	blush = { 'appearanceBlushCode', 'appearanceBlushColorCode', 'appearanceBlushSecondaryColorCode', 'appearanceBlushOpacity' },
	lipstick = { 'appearanceLipstickCode', 'appearanceLipstickColorCode', 'appearanceLipstickSecondaryColorCode', 'appearanceLipstickOpacity' },
	skinAgeing = { 'appearanceSkinAgeingCode', 'appearanceSkinAgeingOpacity' },
	skinBlemish = { 'appearanceSkinBlemishCode', 'appearanceSkinBlemishOpacity' },
	skinBodyBlemish = { 'appearanceSkinBodyBlemishCode', 'appearanceSkinBodyBlemishOpacity' },
	skinAddBodyBlemishes = { 'appearanceSkinAddBodyBlemishesCode', 'appearanceSkinAddBodyBlemishesOpacity' },
	skinComplexion = { 'appearanceSkinComplexionCode', 'appearanceSkinComplexionOpacity' },
	skinSunDamage = { 'appearanceSkinSunDamageCode', 'appearanceSkinSunDamageOpacity' },
	skinMole = { 'appearanceSkinMoleCode', 'appearanceSkinMoleOpacity' },
	chestHair = { 'appearanceChestHairCode', 'appearanceChestHairColorCode', 'appearanceChestHairSecondaryColorCode', 'appearanceChestHairOpacity' },
}

local clothingSlots = {
	mask = 'maskCode',
	upperBody = 'upperBodyCode',
	trousers = 'trousersCode',
	backpack = 'backpackCode',
	footwear = 'footwearCode',
	neckAccessory = 'neckAccessoryCode',
	undershirt = 'undershirtCode',
	bodyArmor = 'bodyArmorCode',
	decal = 'decalCode',
	top = 'topCode',
	hat = 'hatCode',
	glasses = 'glassesCode',
	earrings = 'earringsCode',
	watch = 'watchCode',
	bracelet = 'braceletCode',
}

local appearanceStateKeyByField = {}
for _, field in ipairs(appearanceFaceFields) do
	appearanceStateKeyByField[field] = stateKeys.CHARACTER_FACE
end
for _, field in ipairs(appearanceHairFields) do
	appearanceStateKeyByField[field] = stateKeys.CHARACTER_HAIR
end
for group, fields in pairs(appearanceOverlays) do
	local key = ('player:character:appearance:%s'):format(group)
	for _, field in ipairs(fields) do
		appearanceStateKeyByField[field] = key
	end
end

local function composeKey(key)
	if key:sub(1, #statePrefix) == statePrefix then
		return key
	end

	return statePrefix .. key
end

---@param playerSource number
---@param key string
---@return any
function State.get(playerSource, key)
	local player = Player(playerSource)
	if player == nil then
		return nil
	end

	return player.state[composeKey(key)]
end

---@param playerSource number
---@param key string
---@param value any
---@param replicate boolean|nil
---@return boolean
function State.set(playerSource, key, value, replicate)
	local player = Player(playerSource)
	if player == nil then
		Volia.Logger.error(('Не вдалося записати state %s: гравця %s немає.'):format(key, tostring(playerSource)))
		return false
	end

	player.state:set(composeKey(key), value, replicate == true)
	return true
end

---@param key string
---@param handler fun(playerSource: number, value: any, replicated: boolean)
---@return number
function State.onChange(key, handler)
	return AddStateBagChangeHandler(composeKey(key), nil, function(
		bagName,
		_,
		value,
		_,
		replicated)
		local playerSource = GetPlayerFromStateBagName(bagName)
		if playerSource == 0 then
			return
		end

		handler(playerSource, value, replicated)
	end)
end

---@param playerSource number
---@return string|nil
function State.getUserId(playerSource)
	return State.get(playerSource, stateKeys.USER_ID)
end

---@param playerSource number
---@param userId number|string
---@return boolean
function State.setUserId(playerSource, userId)
	return State.set(playerSource, stateKeys.USER_ID, tostring(userId), false)
end

---@param playerSource number
---@return string|nil
function State.getSelectedCharacterId(playerSource)
	return State.get(playerSource, stateKeys.SELECTED_CHARACTER_ID)
end

---@param playerSource number
---@param characterId string|nil
---@return boolean
function State.setSelectedCharacterId(playerSource, characterId)
	return State.set(
		playerSource,
		stateKeys.SELECTED_CHARACTER_ID,
		characterId ~= nil and tostring(characterId) or nil,
		false)
end

---@param playerSource number
---@param position table
---@param previewRequestId number|nil
---@param previewCharacterId string|nil
---@return boolean
function State.setCharacterSpawnPosition(playerSource, position, previewRequestId, previewCharacterId)
	if type(position) ~= 'table'
		or type(position.x) ~= 'number'
		or type(position.y) ~= 'number'
		or type(position.z) ~= 'number'
		or type(position.heading) ~= 'number' then
		Volia.Logger.error(('Некоректна позиція спавну персонажа гравця %s.'):format(tostring(playerSource)))
		return false
	end

	local spawnPosition = {
		x = position.x,
		y = position.y,
		z = position.z,
		heading = position.heading,
	}
	characterSpawnSequence = characterSpawnSequence + 1
	spawnPosition.spawnId = ('%s:%s'):format(tostring(GetGameTimer()), tostring(characterSpawnSequence))
	if type(previewRequestId) == 'number' then
		spawnPosition.previewRequestId = previewRequestId
	end
	if type(previewCharacterId) == 'string' then
		spawnPosition.previewCharacterId = previewCharacterId
	end

	return State.set(playerSource, stateKeys.CHARACTER_SPAWN_POSITION, spawnPosition, true)
end

---@param playerSource number
---@param screenId string|nil
---@param data table|nil
---@return boolean
function State.setUiScreen(playerSource, screenId, data)
	if screenId == nil then
		if not State.set(playerSource, stateKeys.UI_SCREEN, nil, true) then return false end
		TriggerClientEvent('volia:ui:screen:changed', playerSource, nil)
		return true
	end

	if type(screenId) ~= 'string' or screenId:match('%S') == nil or type(data) ~= 'table' then
		Volia.Logger.error(('Некоректний екран інтерфейсу гравця %s: %s.'):format(
			tostring(playerSource), tostring(screenId)))
		return false
	end

	local screen = {
		id = screenId,
		data = data,
	}
	if not State.set(playerSource, stateKeys.UI_SCREEN, screen, true) then return false end
	TriggerClientEvent('volia:ui:screen:changed', playerSource, screen)
	return true
end

---@param playerSource number
---@return boolean
function State.clearCharacterVisuals(playerSource)
	local keys = {
		stateKeys.CHARACTER_MODEL,
		stateKeys.CHARACTER_SPAWN_POSITION,
	}

	local success = true
	for _, key in ipairs(keys) do
		if not State.set(playerSource, key, nil, true) then
			success = false
		end
	end
	return success
end

local function copyFields(source, fields)
	local result = {}
	for _, field in ipairs(fields) do
		result[field] = source[field]
	end
	return result
end

---@param playerSource number
---@param character table
---@return boolean
function State.setCharacterVisuals(playerSource, character)
	if type(character) ~= 'table' then
		Volia.Logger.error(('Некоректні дані зовнішності персонажа гравця %s.'):format(tostring(playerSource)))
		return false
	end
	local model = characterModels[tonumber(character.gender)]
	if model == nil then
		Volia.Logger.error(('Непідтримувана стать персонажа гравця %s: %s.'):format(
			tostring(playerSource), tostring(character.gender)))
		return false
	end

	local player = Player(playerSource)
	if player == nil then
		Volia.Logger.error(('Не вдалося змінити зовнішність: гравця %s немає.'):format(tostring(playerSource)))
		return false
	end
	local set = function(key, value)
		player.state:set(composeKey(key), value, true)
	end

	-- Модель публікується першою: клієнти завантажують її до застосування вигляду.
	set(stateKeys.CHARACTER_MODEL, model)
	local face = copyFields(character, appearanceFaceFields)
	set(stateKeys.CHARACTER_FACE, face)
	set(stateKeys.CHARACTER_HAIR, copyFields(character, appearanceHairFields))
	set(stateKeys.CHARACTER_TATTOOS, character.appearanceTattooCodes or {})

	for group, fields in pairs(appearanceOverlays) do
		local values = copyFields(character, fields)
		if (group == 'beard' or group == 'chestHair') and tonumber(character.gender) ~= 1 then
			values = nil
		end
		set(('player:character:appearance:%s'):format(group), values)
	end

	local outfit = type(character.outfit) == 'table' and character.outfit or {}
	for slot, field in pairs(clothingSlots) do
		set(('player:character:clothing:%s'):format(slot), outfit[field])
	end

	return true
end

---@param playerSource number
---@param field string
---@param value any
---@return boolean
function State.setCharacterAppearanceField(playerSource, field, value)
	local key = appearanceStateKeyByField[field]
	if key == nil then
		Volia.Logger.error(('Невідоме поле зовнішності %s для гравця %s.'):format(field, tostring(playerSource)))
		return false
	end

	local player = Player(playerSource)
	if player == nil then
		Volia.Logger.error(('Не вдалося змінити поле зовнішності %s: гравця %s немає.'):format(field, tostring(playerSource)))
		return false
	end
	local current = player.state[composeKey(key)]
	local updated = {}
	if type(current) == 'table' then
		for currentField, currentValue in pairs(current) do
			updated[currentField] = currentValue
		end
	end
	updated[field] = value
	player.state:set(composeKey(key), updated, true)
	return true
end

---@param playerSource number
---@param slot string
---@param code string|nil
---@return boolean
function State.setCharacterClothingSlot(playerSource, slot, code)
	if clothingSlots[slot] == nil then
		Volia.Logger.error(('Невідомий слот одягу %s для гравця %s.'):format(slot, tostring(playerSource)))
		return false
	end
	return State.set(playerSource, ('player:character:clothing:%s'):format(slot), code, true)
end
