Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State
local CharacterAppearance = Volia.Player.CharacterAppearance or {}
Volia.Player.CharacterAppearance = CharacterAppearance

local defaultHeritageByGender = {
	-- Mirrors CharacterAppearances.DefaultFor in the service.
	[1] = 0,
	[2] = 21,
}

local defaultAppearanceValuesByGender = {
	[1] = { appearanceHeadShapeMix = 0 },
	[2] = { appearanceHeadShapeMix = 0.5 },
}

local heritageFields = {
	appearanceHeadShapeFirstId = true,
	appearanceHeadShapeSecondId = true,
	appearanceHeadShapeThirdId = true,
	appearanceHeadSkinFirstId = true,
	appearanceHeadSkinSecondId = true,
	appearanceHeadSkinThirdId = true,
}

local maleOnlyFields = {
	appearanceBeardCode = true,
	appearanceBeardColorCode = true,
	appearanceBeardSecondaryColorCode = true,
	appearanceBeardOpacity = true,
	appearanceChestHairCode = true,
	appearanceChestHairColorCode = true,
	appearanceChestHairSecondaryColorCode = true,
	appearanceChestHairOpacity = true,
}

---@param gender number|string
---@return string|nil
function CharacterAppearance.getModel(gender)
	return Volia.Player.CharacterModels.byGender[tonumber(gender)]
end

---@param character table
---@param appearanceOverrides table|nil
---@param previewGender number|string|nil
---@return table|nil
function CharacterAppearance.createPreview(character, appearanceOverrides, previewGender)
	if type(character) ~= 'table' then return nil end
	local gender = tonumber(previewGender or character.gender)
	local defaultHeritage = defaultHeritageByGender[gender]
	if defaultHeritage == nil then return nil end
	local defaultAppearanceValues = defaultAppearanceValuesByGender[gender]

	local useSavedAppearance = tonumber(character.gender) == gender
	local isPendingCreation = tonumber(character.status) == 1
	local preview = {
		id = character.id,
		firstName = character.firstName,
		lastName = character.lastName,
		gender = gender,
		outfit = useSavedAppearance and character.outfit or nil,
		appearanceTattooCodes = useSavedAppearance and character.appearanceTattooCodes or {},
	}
	for _, field in ipairs(State.getCharacterAppearanceFields()) do
		local value = type(appearanceOverrides) == 'table' and appearanceOverrides[field] or nil
		if value == nil and useSavedAppearance then
			value = character[field]
			if isPendingCreation and gender == 2 and field == 'appearanceHeadShapeMix' and value == 0 then
				value = defaultAppearanceValues[field]
			end
		end
		if value == nil then
			if field == 'appearanceHairCode' then
				value = 'base'
			elseif State.isCharacterAppearanceCatalogField(field) then
				value = 'native:255'
			elseif field:match('Opacity$') ~= nil then
				value = 1
			elseif heritageFields[field] then
				value = defaultHeritage
			elseif defaultAppearanceValues[field] ~= nil then
				value = defaultAppearanceValues[field]
			else
				value = 0
			end
		end
		preview[field] = value
	end
	return preview
end

---@param playerSource number
---@param character table
---@return boolean
function CharacterAppearance.apply(playerSource, character)
	if type(character) ~= 'table' or CharacterAppearance.getModel(character.gender) == nil then
		Volia.Logger.error(('Не вдалося застосувати зовнішність персонажа гравця %s: некоректна стать або модель.'):format(
			tostring(playerSource)))
		return false
	end
	return State.setCharacterVisuals(playerSource, character)
end

---@param playerSource number
---@param field string
---@param value any
---@param gender number|string
---@return boolean
function CharacterAppearance.setFields(playerSource, values, gender, requestId)
	local normalizedGender = tonumber(gender)
	if normalizedGender ~= 1 and normalizedGender ~= 2 then return false end
	if type(values) ~= 'table' then return false end
	for field in pairs(values) do
		if maleOnlyFields[field] == true and normalizedGender ~= 1 then return false end
	end
	return State.setCharacterAppearanceFields(playerSource, values, requestId)
end

function CharacterAppearance.setField(playerSource, field, value, gender)
	if type(field) ~= 'string' then return false end
	return CharacterAppearance.setFields(playerSource, { [field] = value }, gender)
end

---@param field string
---@param code string
---@return boolean
function CharacterAppearance.registerCatalogCode(field, code)
	return State.registerCharacterAppearanceCode(field, code)
end

---@param slot string
---@param model string
---@param code string
---@return boolean
function CharacterAppearance.registerClothingCode(slot, model, code)
	return State.registerCharacterClothingCode(slot, model, code)
end

---@param playerSource number
---@param slot string
---@param itemCode string|nil
---@return boolean
function CharacterAppearance.setClothingSlot(playerSource, slot, itemCode)
	local visualCore = State.get(playerSource, 'player:character:visualCore')
	if type(visualCore) ~= 'table' then
		Volia.Logger.warn(('Відхилено зміну одягу гравця %s: зовнішність ще не застосована.'):format(
			tostring(playerSource)))
		return false
	end
	if not State.setCharacterClothingSlot(playerSource, slot, itemCode) then return false end
	return true
end
