Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State
local VisualState = {}
Volia.Player.CharacterVisualState = VisualState
local stateKeys = {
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
	eyebrows = {
		'appearanceEyebrowsCode',
		'appearanceEyebrowsColorCode',
		'appearanceEyebrowsSecondaryColorCode',
		'appearanceEyebrowsOpacity',
	},
	makeup = { 'appearanceMakeupCode', 'appearanceMakeupColorCode', 'appearanceMakeupSecondaryColorCode', 'appearanceMakeupOpacity' },
	blush = { 'appearanceBlushCode', 'appearanceBlushColorCode', 'appearanceBlushSecondaryColorCode', 'appearanceBlushOpacity' },
	lipstick = {
		'appearanceLipstickCode',
		'appearanceLipstickColorCode',
		'appearanceLipstickSecondaryColorCode',
		'appearanceLipstickOpacity',
	},
	skinAgeing = { 'appearanceSkinAgeingCode', 'appearanceSkinAgeingOpacity' },
	skinBlemish = { 'appearanceSkinBlemishCode', 'appearanceSkinBlemishOpacity' },
	skinBodyBlemish = { 'appearanceSkinBodyBlemishCode', 'appearanceSkinBodyBlemishOpacity' },
	skinAddBodyBlemishes = { 'appearanceSkinAddBodyBlemishesCode', 'appearanceSkinAddBodyBlemishesOpacity' },
	skinComplexion = { 'appearanceSkinComplexionCode', 'appearanceSkinComplexionOpacity' },
	skinSunDamage = { 'appearanceSkinSunDamageCode', 'appearanceSkinSunDamageOpacity' },
	skinMole = { 'appearanceSkinMoleCode', 'appearanceSkinMoleOpacity' },
	chestHair = {
		'appearanceChestHairCode',
		'appearanceChestHairColorCode',
		'appearanceChestHairSecondaryColorCode',
		'appearanceChestHairOpacity',
	},
}

local clothingSlots = {
	mask = 'maskCode',
	upperBody = 'upperBodyCode',
	trousers = 'trousersCode',
	backpack = true, -- Visual component sourced from equipped inventory, never from the outfit.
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

---@param playerSource number
---@return boolean
function VisualState.clearCharacterVisuals(playerSource)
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

local function equal(first, second)
	if first == second then return true end
	if type(first) ~= 'table' or type(second) ~= 'table' then return false end
	for key, value in pairs(first) do if not equal(value, second[key]) then return false end end
	for key in pairs(second) do if first[key] == nil then return false end end
	return true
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
	player.state:set(State.key(stateKeys.CHARACTER_VISUAL_CORE), core, true)
	local values = {}
	local function capture(key)
		values[key] = player.state[State.key(key)]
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
	Volia.Logger.debug(
		('Надіслано зовнішність гравця %s: ревізія=%s, модель=%s.'):format(
			tostring(playerSource),
			tostring(core.revision),
			core.model
		)
	)
end

---@param playerSource number
---@param character table
---@return boolean
function VisualState.setCharacterVisuals(playerSource, character)
	if type(character) ~= 'table' or type(character.id) ~= 'string' or character.id == '' then
		Volia.Logger.error(
			('Некоректні дані зовнішності персонажа гравця %s.'):format(tostring(playerSource))
		)
		return false
	end
	local model = Volia.Player.CharacterModels.byGender[tonumber(character.gender)]
	if model == nil then
		Volia.Logger.error(
			('Непідтримувана стать персонажа гравця %s: %s.'):format(
				tostring(playerSource),
				tostring(character.gender)
			)
		)
		return false
	end

	local player = Player(playerSource)
	if player == nil then
		Volia.Logger.error(
			('Не вдалося змінити зовнішність: гравця %s немає.'):format(tostring(playerSource))
		)
		return false
	end
	local visualCoreKey = State.key(stateKeys.CHARACTER_VISUAL_CORE)
	local previousVisualCore = player.state[visualCoreKey]
	local set = function(key, value)
		player.state:set(State.key(key), value, true)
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
		local code
		if slot == 'backpack' then
			local inventory = type(character.inventory) == 'table' and character.inventory or {}
			local equipped = type(inventory.backpack) == 'table' and inventory.backpack.item or nil
			code = type(equipped) == 'table' and equipped.kind == 'backpack' and equipped.code or nil
		else
			code = outfit[field]
		end
		set(('player:character:clothing:%s'):format(slot), code)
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
		characterId = character.id,
		change = 'full',
		model = model,
		face = faceValues,
	})

	return true
end

---@param field string
---@param value any
---@return boolean
function VisualState.isCharacterAppearanceFieldValueValid(field, value)
	if type(field) ~= 'string' then
		return false
	end
	local key = appearanceStateKeyByField[field]
	local limits = appearanceFieldLimits[field]
	if key == nil then
		return false
	end
	if appearanceCatalogFields[field] then
		if type(value) ~= 'string' then
			return false
		end
		if value == 'base' then
			return field == 'appearanceHairCode'
		end
		if field == 'appearanceHairCode' and Volia.Player.AppearanceCatalog.parseHairCode(value) ~= nil then
			return true
		end
		local nativeIndex = value:match('^native:(%d%d?%d?)$')
		return (nativeIndex ~= nil and tonumber(nativeIndex) <= 255)
			or (appearanceCatalogCodes[field] ~= nil and appearanceCatalogCodes[field][value] == true)
	end
	return limits ~= nil
		and type(value) == 'number'
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value >= limits[1]
		and value <= limits[2]
		and (limits[3] ~= true or value % 1 == 0)
end

---@return string[]
function VisualState.getCharacterAppearanceFields()
	local fields = {}
	for field in pairs(appearanceStateKeyByField) do
		fields[#fields + 1] = field
	end
	table.sort(fields)
	return fields
end

---@param field string
---@return boolean
function VisualState.isCharacterAppearanceCatalogField(field)
	return appearanceCatalogFields[field] == true
end

---@param field string
---@param code string
---@return boolean
function VisualState.registerCharacterAppearanceCode(field, code)
	if
		appearanceCatalogFields[field] ~= true
		or type(code) ~= 'string'
		or #code == 0
		or #code > 80
		or code:match('^[%w][%w._:-]*$') == nil
		or code == 'base'
		or code:match('^native:') ~= nil
	then
		Volia.Logger.error(
			('Некоректна реєстрація коду зовнішності: поле=%s, код=%s.'):format(
				tostring(field),
				tostring(code)
			)
		)
		return false
	end
	appearanceCatalogCodes[field] = appearanceCatalogCodes[field] or {}
	if appearanceCatalogCodes[field][code] == true then
		return false
	end
	appearanceCatalogCodes[field][code] = true
	return true
end

---@param slot string
---@param model string
---@param code string
---@return boolean
function VisualState.registerCharacterClothingCode(slot, model, code)
	if
		clothingSlots[slot] == nil
		or type(model) ~= 'string'
		or model == ''
		or #model > 80
		or type(code) ~= 'string'
		or code == ''
		or #code > 80
		or code:match('^[%w][%w._:-]*$') == nil
	then
		Volia.Logger.error(
			('Некоректна реєстрація коду одягу: слот=%s, модель=%s, код=%s.'):format(
				tostring(slot),
				tostring(model),
				tostring(code)
			)
		)
		return false
	end
	clothingCatalogCodes[model] = clothingCatalogCodes[model] or {}
	clothingCatalogCodes[model][slot] = clothingCatalogCodes[model][slot] or {}
	if clothingCatalogCodes[model][slot][code] == true then
		return false
	end
	clothingCatalogCodes[model][slot][code] = true
	return true
end

---@param playerSource number
---@param values table<string, any>
---@param requestId number|nil
---@return boolean
function VisualState.setCharacterAppearanceFields(playerSource, values, requestId)
	if type(values) ~= 'table' then
		return false
	end
	for field, value in pairs(values) do
		if not VisualState.isCharacterAppearanceFieldValueValid(field, value) then
			return false
		end
	end
	local player = Player(playerSource)
	if player == nil then
		return false
	end
	local updates, previous = {}, {}
	for field, value in pairs(values) do
		local key = appearanceStateKeyByField[field]
		if updates[key] == nil then
			updates[key] = {}
			local current = player.state[State.key(key)]
			previous[key] = current
			if type(current) == 'table' then
				for name, item in pairs(current) do
					updates[key][name] = item
				end
			end
		end
		updates[key][field] = value
	end
	if next(updates) == nil then
		return false
	end
	local changed = false
	for key, updated in pairs(updates) do
		if not equal(updated, previous[key]) then
			player.state:set(State.key(key), updated, true)
			changed = true
		end
	end
	local visualCore = player.state[State.key(stateKeys.CHARACTER_VISUAL_CORE)]
	-- A repeated preview still needs its request acknowledgement, even with no changes.
	local needsAcknowledgement = requestId ~= nil and type(visualCore) == 'table'
		and visualCore.appearanceRequestId ~= requestId
	if type(visualCore) == 'table' and (changed or needsAcknowledgement) then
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
			characterId = visualCore.characterId,
			change = face ~= nil and 'face' or 'appearance',
			appearanceRequestId = requestId,
			model = visualCore.model,
			face = updatedFace,
		})
	end
	return true
end

function VisualState.setCharacterAppearanceField(playerSource, field, value)
	if type(field) ~= 'string' then
		return false
	end
	return VisualState.setCharacterAppearanceFields(playerSource, { [field] = value })
end

---@param playerSource number
---@param slot string
---@param code string|nil
---@return boolean
function VisualState.setCharacterClothingSlot(playerSource, slot, code)
	local player = Player(playerSource)
	if player == nil then return false end
	if clothingSlots[slot] == nil then
		Volia.Logger.error(('Невідомий слот одягу %s для гравця %s.'):format(slot, tostring(playerSource)))
		return false
	end
	if code ~= nil then
		local visualCore = State.get(playerSource, stateKeys.CHARACTER_VISUAL_CORE)
		local model = type(visualCore) == 'table' and visualCore.model or nil
		local registeredCodes = type(model) == 'string' and clothingCatalogCodes[model] ~= nil and clothingCatalogCodes[model][slot]
		if type(code) ~= 'string' or type(registeredCodes) ~= 'table' or registeredCodes[code] ~= true then
			Volia.Logger.warn(
				('Відхилено невідомий код одягу: гравець=%s, слот=%s, код=%s.'):format(
					tostring(playerSource),
					slot,
					tostring(code)
				)
			)
			return false
		end
	end
	local key = ('player:character:clothing:%s'):format(slot)
	if player.state[State.key(key)] == code then return true end
	if not State.set(playerSource, key, code, true) then
		return false
	end
	local core = player.state[State.key(stateKeys.CHARACTER_VISUAL_CORE)]
	if type(core) == 'table' then
		publishVisualCore(playerSource, player, {
			revision = (tonumber(core.revision) or 0) + 1,
			characterId = core.characterId,
			change = 'clothing',
			model = core.model,
			face = core.face,
		})
	end
	return true
end
