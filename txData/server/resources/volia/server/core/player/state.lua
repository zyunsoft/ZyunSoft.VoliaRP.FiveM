Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State or {}
Volia.Player.State = State
local statePrefix = 'volia:'
local characterSpawnSequence = 0
local uiScreens = {}
local stateKeys = {
	USER_ID = 'userId',
	SELECTED_CHARACTER_ID = 'player:selectedCharacterId',
	UI_SCREEN = 'player:ui:screen',
	CHARACTER_MODEL = 'player:character:model',
	CHARACTER_VISUAL_CORE = 'player:character:visualCore',
	CHARACTER_SPAWN_POSITION = 'player:character:spawnPosition',
	CHARACTER_FACE = 'player:character:appearance:face',
	CHARACTER_HAIR = 'player:character:appearance:hair',
	CHARACTER_TATTOOS = 'player:character:appearance:tattoos',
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

local appearanceFieldLimits = {
	appearanceHeadShapeFirstId = { 0, 45, true },
	appearanceHeadShapeSecondId = { 0, 45, true },
	appearanceHeadShapeThirdId = { 0, 45, true },
	appearanceHeadSkinFirstId = { 0, 45, true },
	appearanceHeadSkinSecondId = { 0, 45, true },
	appearanceHeadSkinThirdId = { 0, 45, true },
	appearanceHeadShapeMix = { 0, 1 },
	appearanceHeadSkinMix = { 0, 1 },
	appearanceHeadThirdMix = { 0, 1 },
	appearanceNoseWidth = { -1, 1 },
	appearanceNosePeakHeight = { -1, 1 },
	appearanceNosePeakLength = { -1, 1 },
	appearanceNoseBoneHeight = { -1, 1 },
	appearanceNosePeakLowering = { -1, 1 },
	appearanceNoseBoneTwist = { -1, 1 },
	appearanceEyebrowHeight = { -1, 1 },
	appearanceEyebrowDepth = { -1, 1 },
	appearanceCheekboneHeight = { -1, 1 },
	appearanceCheekboneWidth = { -1, 1 },
	appearanceCheeksWidth = { -1, 1 },
	appearanceEyes = { -1, 1 },
	appearanceLips = { -1, 1 },
	appearanceJawWidth = { -1, 1 },
	appearanceJawHeight = { -1, 1 },
	appearanceChinLength = { -1, 1 },
	appearanceChinPosition = { -1, 1 },
	appearanceChinWidth = { -1, 1 },
	appearanceChinShape = { -1, 1 },
	appearanceNeckThickness = { -1, 1 },
	appearanceEyeColorCode = { 0, 31, true },
	appearanceHairPrimaryColorCode = { 0, 63, true },
	appearanceHairHighlightColorCode = { 0, 63, true },
	appearanceBeardColorCode = { 0, 63, true },
	appearanceBeardSecondaryColorCode = { 0, 63, true },
	appearanceBeardOpacity = { 0, 1 },
	appearanceEyebrowsColorCode = { 0, 63, true },
	appearanceEyebrowsSecondaryColorCode = { 0, 63, true },
	appearanceEyebrowsOpacity = { 0, 1 },
	appearanceMakeupColorCode = { 0, 63, true },
	appearanceMakeupSecondaryColorCode = { 0, 63, true },
	appearanceMakeupOpacity = { 0, 1 },
	appearanceBlushColorCode = { 0, 63, true },
	appearanceBlushSecondaryColorCode = { 0, 63, true },
	appearanceBlushOpacity = { 0, 1 },
	appearanceLipstickColorCode = { 0, 63, true },
	appearanceLipstickSecondaryColorCode = { 0, 63, true },
	appearanceLipstickOpacity = { 0, 1 },
	appearanceSkinBlemishOpacity = { 0, 1 },
	appearanceSkinAgeingOpacity = { 0, 1 },
	appearanceSkinComplexionOpacity = { 0, 1 },
	appearanceSkinSunDamageOpacity = { 0, 1 },
	appearanceSkinMoleOpacity = { 0, 1 },
	appearanceSkinBodyBlemishOpacity = { 0, 1 },
	appearanceSkinAddBodyBlemishesOpacity = { 0, 1 },
	appearanceChestHairColorCode = { 0, 63, true },
	appearanceChestHairSecondaryColorCode = { 0, 63, true },
	appearanceChestHairOpacity = { 0, 1 },
}
local appearanceCatalogFields = {
	appearanceHairCode = true,
	appearanceBeardCode = true,
	appearanceEyebrowsCode = true,
	appearanceMakeupCode = true,
	appearanceBlushCode = true,
	appearanceLipstickCode = true,
	appearanceSkinBlemishCode = true,
	appearanceSkinAgeingCode = true,
	appearanceSkinComplexionCode = true,
	appearanceSkinSunDamageCode = true,
	appearanceSkinMoleCode = true,
	appearanceSkinBodyBlemishCode = true,
	appearanceSkinAddBodyBlemishesCode = true,
	appearanceChestHairCode = true,
}
local appearanceCatalogCodes = {}
local clothingCatalogCodes = {}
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

	if not State.set(playerSource, stateKeys.CHARACTER_SPAWN_POSITION, spawnPosition, true) then return false end
	TriggerClientEvent('volia:player:character:spawn', playerSource, spawnPosition)
	return true
end

---@param playerSource number
---@param screenId string|nil
---@param data table|nil
---@return boolean
function State.setUiScreen(playerSource, screenId, data)
	if screenId == nil then
		if not State.set(playerSource, stateKeys.UI_SCREEN, nil, true) then return false end
		uiScreens[playerSource] = nil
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
	-- У синхронізованому стані зберігаємо лише ідентифікатор екрана; повні дані отримує його власник.
	if not State.set(playerSource, stateKeys.UI_SCREEN, { id = screenId }, true) then return false end
	uiScreens[playerSource] = screen
	TriggerClientEvent('volia:ui:screen:changed', playerSource, screen)
	return true
end

RegisterNetEvent('volia:ui:screen:request', function()
	local playerSource = source
	TriggerClientEvent('volia:ui:screen:changed', playerSource, uiScreens[playerSource])
end)

AddEventHandler('playerDropped', function()
	uiScreens[source] = nil
end)

---@param playerSource number
---@return boolean
function State.clearCharacterVisuals(playerSource)
	local keys = {
		stateKeys.CHARACTER_MODEL,
		stateKeys.CHARACTER_VISUAL_CORE,
		stateKeys.CHARACTER_SPAWN_POSITION,
	}

	local success = true
	for _, key in ipairs(keys) do
		if not State.set(playerSource, key, nil, true) then
			success = false
		end
	end
	TriggerClientEvent('volia:player:character:visuals', playerSource, nil, nil)
	return success
end

local function copyFields(source, fields)
	local result = {}
	for _, field in ipairs(fields) do
		result[field] = source[field]
	end
	return result
end

-- Стан синхронізується для гравців у зоні завантаження; власник отримує одну повну ревізію.
local function publishVisualCore(playerSource, player, core)
	player.state:set(composeKey(stateKeys.CHARACTER_VISUAL_CORE), core, true)
	local values = {}
	local function capture(key)
		values[key] = player.state[composeKey(key)]
	end
	capture(stateKeys.CHARACTER_FACE)
	capture(stateKeys.CHARACTER_HAIR)
	capture(stateKeys.CHARACTER_TATTOOS)
	for group in pairs(appearanceOverlays) do
		capture(('player:character:appearance:%s'):format(group))
	end
	for slot in pairs(clothingSlots) do
		capture(('player:character:clothing:%s'):format(slot))
	end
	TriggerClientEvent('volia:player:character:visuals', playerSource, core, values)
	Volia.Logger.info(('Надіслано зовнішність гравця %s: ревізія=%s, модель=%s.'):format(
		tostring(playerSource), tostring(core.revision), core.model))
end

---@param playerSource number
---@param character table
---@return boolean
function State.setCharacterVisuals(playerSource, character)
	if type(character) ~= 'table' then
		Volia.Logger.error(('Некоректні дані зовнішності персонажа гравця %s.'):format(tostring(playerSource)))
		return false
	end
	local appearance = Volia.Player.CharacterAppearance
	local model = type(appearance) == 'table'
		and type(appearance.getModel) == 'function'
		and appearance.getModel(character.gender)
		or nil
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
	local visualCoreKey = composeKey(stateKeys.CHARACTER_VISUAL_CORE)
	local previousVisualCore = player.state[visualCoreKey]
	local set = function(key, value)
		player.state:set(composeKey(key), value, true)
	end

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

	-- Один компактний state bag є атомарним джерелом моделі та рис обличчя.
	-- Інакше клієнт може отримати ревізію раніше за окремі поля зовнішності.
	set(stateKeys.CHARACTER_MODEL, model)
	local faceValues = {}
	for index, field in ipairs(appearanceFaceFields) do
		local faceValue = character[field]
		faceValues[index] = faceValue ~= nil and faceValue or false
	end
	publishVisualCore(playerSource, player, {
		revision = (type(previousVisualCore) == 'table' and tonumber(previousVisualCore.revision) or 0) + 1,
		change = 'full',
		model = model,
		face = faceValues,
	})

	return true
end

---@param field string
---@param value any
---@return boolean
function State.isCharacterAppearanceFieldValueValid(field, value)
	if type(field) ~= 'string' then return false end
	local key = appearanceStateKeyByField[field]
	local limits = appearanceFieldLimits[field]
	if key == nil then return false end
	if appearanceCatalogFields[field] then
		if type(value) ~= 'string' then return false end
		if value == 'base' then return field == 'appearanceHairCode' end
		if field == 'appearanceHairCode' and Volia.Player.AppearanceCatalog.parseHairCode(value) ~= nil then return true end
		local nativeIndex = value:match('^native:(%d%d?%d?)$')
		return (nativeIndex ~= nil and tonumber(nativeIndex) <= 255)
			or (appearanceCatalogCodes[field] ~= nil and appearanceCatalogCodes[field][value] == true)
	end
	return limits ~= nil
		and type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
		and value >= limits[1] and value <= limits[2]
		and (limits[3] ~= true or value % 1 == 0)
end

---@return string[]
function State.getCharacterAppearanceFields()
	local fields = {}
	for field in pairs(appearanceStateKeyByField) do
		fields[#fields + 1] = field
	end
	table.sort(fields)
	return fields
end

---@param field string
---@return boolean
function State.isCharacterAppearanceCatalogField(field)
	return appearanceCatalogFields[field] == true
end

---@param field string
---@param code string
---@return boolean
function State.registerCharacterAppearanceCode(field, code)
	if appearanceCatalogFields[field] ~= true
		or type(code) ~= 'string'
		or #code == 0 or #code > 80
		or code:match('^[%w][%w._:-]*$') == nil
		or code == 'base' or code:match('^native:') ~= nil then
		Volia.Logger.error(('Некоректна реєстрація коду зовнішності: поле=%s, код=%s.'):format(
			tostring(field), tostring(code)))
		return false
	end
	appearanceCatalogCodes[field] = appearanceCatalogCodes[field] or {}
	if appearanceCatalogCodes[field][code] == true then return false end
	appearanceCatalogCodes[field][code] = true
	return true
end

---@param slot string
---@param model string
---@param code string
---@return boolean
function State.registerCharacterClothingCode(slot, model, code)
	if clothingSlots[slot] == nil
		or type(model) ~= 'string' or model == '' or #model > 80
		or type(code) ~= 'string' or code == '' or #code > 80
		or code:match('^[%w][%w._:-]*$') == nil then
		Volia.Logger.error(('Некоректна реєстрація коду одягу: слот=%s, модель=%s, код=%s.'):format(
			tostring(slot), tostring(model), tostring(code)))
		return false
	end
	clothingCatalogCodes[model] = clothingCatalogCodes[model] or {}
	clothingCatalogCodes[model][slot] = clothingCatalogCodes[model][slot] or {}
	if clothingCatalogCodes[model][slot][code] == true then return false end
	clothingCatalogCodes[model][slot][code] = true
	return true
end

---@param playerSource number
---@param field string
---@param value any
---@return boolean
function State.setCharacterAppearanceFields(playerSource, values, requestId)
	if type(values) ~= 'table' then return false end
	for field, value in pairs(values) do
		if not State.isCharacterAppearanceFieldValueValid(field, value) then return false end
	end
	local player = Player(playerSource)
	if player == nil then return false end
	local updates = {}
	for field, value in pairs(values) do
		local key = appearanceStateKeyByField[field]
		if updates[key] == nil then
			updates[key] = {}
			local current = player.state[composeKey(key)]
			if type(current) == 'table' then
				for name, item in pairs(current) do updates[key][name] = item end
			end
		end
		updates[key][field] = value
	end
	if next(updates) == nil then return false end
	for key, updated in pairs(updates) do player.state:set(composeKey(key), updated, true) end
	local visualCore = player.state[composeKey(stateKeys.CHARACTER_VISUAL_CORE)]
	if type(visualCore) == 'table' then
		local face = updates[stateKeys.CHARACTER_FACE]
		local updatedFace = visualCore.face
		if face ~= nil then
			updatedFace = {}
			for index, field in ipairs(appearanceFaceFields) do
				updatedFace[index] = face[field] ~= nil and face[field] or false
			end
		end
		publishVisualCore(playerSource, player, {
			revision = (tonumber(visualCore.revision) or 0) + 1,
			change = face ~= nil and 'face' or 'appearance',
			appearanceRequestId = requestId,
			model = visualCore.model,
			face = updatedFace,
		})
	end
	return true
end

function State.setCharacterAppearanceField(playerSource, field, value)
	if type(field) ~= 'string' then return false end
	return State.setCharacterAppearanceFields(playerSource, { [field] = value })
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
	if code ~= nil then
		local visualCore = State.get(playerSource, stateKeys.CHARACTER_VISUAL_CORE)
		local model = type(visualCore) == 'table' and visualCore.model or nil
		local registeredCodes = type(model) == 'string'
			and clothingCatalogCodes[model] ~= nil
			and clothingCatalogCodes[model][slot]
		if type(code) ~= 'string' or type(registeredCodes) ~= 'table' or registeredCodes[code] ~= true then
			Volia.Logger.warn(('Відхилено невідомий код одягу: гравець=%s, слот=%s, код=%s.'):format(
				tostring(playerSource), slot, tostring(code)))
			return false
		end
	end
	if not State.set(playerSource, ('player:character:clothing:%s'):format(slot), code, true) then return false end
	local player = Player(playerSource)
	local core = player.state[composeKey(stateKeys.CHARACTER_VISUAL_CORE)]
	if type(core) == 'table' then
		publishVisualCore(playerSource, player, {
			revision = (tonumber(core.revision) or 0) + 1,
			change = 'clothing',
			model = core.model,
			face = core.face,
		})
	end
	return true
end
