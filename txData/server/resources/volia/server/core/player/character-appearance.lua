local VisualState = Volia.Player.CharacterVisualState
Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State
local CharacterAppearance = Volia.Player.CharacterAppearance or {}
local Catalog = Volia.Player.AppearanceCatalog
Volia.Player.CharacterAppearance = CharacterAppearance

local defaultHeritageByGender = {
	-- Відповідає CharacterAppearances.DefaultFor у сервісі.
	[1] = 0,
	[2] = 21,
}

local defaultAppearanceValues = {
	appearanceHeadShapeMix = 0.5,
	appearanceHeadSkinMix = 0.5,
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
	if type(character) ~= 'table' then
		return nil
	end
	local gender = tonumber(previewGender or character.gender)
	local defaultHeritage = defaultHeritageByGender[gender]
	if defaultHeritage == nil then
		return nil
	end

	local useSavedAppearance = tonumber(character.gender) == gender
	---@type table<string, any>
	local preview = {
		id = character.id,
		firstName = character.firstName,
		lastName = character.lastName,
		dateOfBirth = character.dateOfBirth,
		gender = gender,
		outfit = useSavedAppearance and character.outfit or nil,
		inventory = useSavedAppearance and character.inventory or nil,
		appearanceTattooCodes = useSavedAppearance and character.appearanceTattooCodes or {},
	}
	for _, field in ipairs(VisualState.getCharacterAppearanceFields()) do
		local value = type(appearanceOverrides) == 'table' and appearanceOverrides[field] or nil
		if value == nil and useSavedAppearance then
			value = character[field]
		end
		if value == nil then
			if field == 'appearanceHairCode' then
				value = 'base'
			elseif VisualState.isCharacterAppearanceCatalogField(field) then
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
		Volia.Logger.error(
			('Не вдалося застосувати зовнішність персонажа гравця %s: некоректна стать або модель.'):format(
				tostring(playerSource)
			)
		)
		return false
	end
	return VisualState.setCharacterVisuals(playerSource, character)
end

---@param playerSource number
---@param values table<string, any>
---@param gender number|string
---@param requestId number|nil
---@return boolean
function CharacterAppearance.setFields(playerSource, values, gender, requestId, standardOnly)
	local normalizedGender = tonumber(gender)
	if normalizedGender ~= 1 and normalizedGender ~= 2 then
		return false
	end
	if type(values) ~= 'table' then
		return false
	end
	for field in pairs(values) do
		if maleOnlyFields[field] == true and normalizedGender ~= 1 then
			return false
		end
	end
	if standardOnly == true then
		for field, value in pairs(values) do
			if
				VisualState.isCharacterAppearanceCatalogField(field)
				and not Catalog.isStandardAppearanceCode(field, value, normalizedGender)
			then
				return false
			end
		end
	end
	return VisualState.setCharacterAppearanceFields(playerSource, values, requestId)
end

---@param playerSource number
---@param field string
---@param value any
---@param gender number|string
---@return boolean
function CharacterAppearance.setField(playerSource, field, value, gender)
	if type(field) ~= 'string' then
		return false
	end
	return CharacterAppearance.setFields(playerSource, { [field] = value }, gender)
end

---@param field string
---@param code string
---@return boolean
function CharacterAppearance.registerCatalogCode(field, code)
	return VisualState.registerCharacterAppearanceCode(field, code)
end

---@param slot string
---@param model string
---@param code string
---@return boolean
function CharacterAppearance.registerClothingCode(slot, model, code)
	return VisualState.registerCharacterClothingCode(slot, model, code)
end

---@param playerSource number
---@param slot string
---@param itemCode string|nil
---@return boolean
function CharacterAppearance.setClothingSlot(playerSource, slot, itemCode)
	local visualCore = State.get(playerSource, 'player:character:visualCore')
	if type(visualCore) ~= 'table' then
		Volia.Logger.warn(
			('Відхилено зміну одягу гравця %s: зовнішність ще не застосована.'):format(
				tostring(playerSource)
			)
		)
		return false
	end
	if not VisualState.setCharacterClothingSlot(playerSource, slot, itemCode) then
		return false
	end
	return true
end
