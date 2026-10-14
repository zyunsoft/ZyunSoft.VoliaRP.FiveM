Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Clothing = Volia.Player.Clothing or {}
local itemCodes = {}

-- Нативні базові варіації моделей без предметів одягу в слотах.
local emptySlotComponents = {
	mp_m_freemode_01 = {
		mask = { drawable = 0, texture = 0 },
		upperBody = { drawable = 15, texture = 0 },
		trousers = { drawable = 21, texture = 0 },
		backpack = { drawable = 0, texture = 0 },
		footwear = { drawable = 34, texture = 0 },
		neckAccessory = { drawable = 0, texture = 0 },
		undershirt = { drawable = 15, texture = 0 },
		bodyArmor = { drawable = 0, texture = 0 },
		decal = { drawable = 0, texture = 0 },
		top = { drawable = 15, texture = 0 },
	},
	mp_f_freemode_01 = {
		mask = { drawable = 0, texture = 0 },
		upperBody = { drawable = 15, texture = 0 },
		trousers = { drawable = 15, texture = 0 },
		backpack = { drawable = 0, texture = 0 },
		footwear = { drawable = 35, texture = 0 },
		neckAccessory = { drawable = 0, texture = 0 },
		undershirt = { drawable = 15, texture = 0 },
		bodyArmor = { drawable = 0, texture = 0 },
		decal = { drawable = 0, texture = 0 },
		top = { drawable = 15, texture = 0 },
	},
}

local slots = {
	mask = { kind = 'component', id = 1 },
	upperBody = { kind = 'component', id = 3 },
	trousers = { kind = 'component', id = 4 },
	backpack = { kind = 'component', id = 5 },
	footwear = { kind = 'component', id = 6 },
	neckAccessory = { kind = 'component', id = 7 },
	undershirt = { kind = 'component', id = 8 },
	bodyArmor = { kind = 'component', id = 9 },
	decal = { kind = 'component', id = 10 },
	top = { kind = 'component', id = 11 },
	hat = { kind = 'prop', id = 0 },
	glasses = { kind = 'prop', id = 1 },
	earrings = { kind = 'prop', id = 2 },
	watch = { kind = 'prop', id = 6 },
	bracelet = { kind = 'prop', id = 7 },
}

---@param slot string
---@param code string
---@param model string
---@param drawable number
---@param texture number
---@param palette number|nil
---@return boolean
function Clothing.register(slot, code, model, drawable, texture, palette)
	if slots[slot] == nil
		or type(code) ~= 'string' or code == ''
		or type(model) ~= 'string' or model == ''
		or type(drawable) ~= 'number'
		or type(texture) ~= 'number'
		or (palette ~= nil and type(palette) ~= 'number') then
		Volia.Logger.error(('Некоректні параметри реєстрації одягу: слот=%s, код=%s, модель=%s.'):format(
			tostring(slot), tostring(code), tostring(model)))
		return false
	end

	itemCodes[model] = itemCodes[model] or {}
	itemCodes[model][slot] = itemCodes[model][slot] or {}
	if itemCodes[model][slot][code] ~= nil then
		Volia.Logger.error(('Повторний код одягу: слот=%s, код=%s, модель=%s.'):format(slot, code, model))
		return false
	end

	itemCodes[model][slot][code] = {
		drawable = drawable,
		texture = texture,
		palette = palette or 0,
	}
	return true
end

---@param slotName string
---@param code string|nil
---@param model string
---@param ped number
---@return boolean
function Clothing.applySlot(slotName, code, model, ped)
	local slot = slots[slotName]
	if slot == nil or ped == nil or ped == 0
		or type(model) ~= 'string' or model == '' then
		Volia.Logger.error(('Некоректні параметри застосування одягу: слот=%s, код=%s, модель=%s, ped=%s.'):format(
			tostring(slotName), tostring(code), tostring(model), tostring(ped)))
		return false
	end

	local item
	if code ~= nil then
		local modelItems = itemCodes[model]
		if modelItems == nil then
			Volia.Logger.error(('Не зареєстровано одяг для моделі %s; слот=%s, код=%s.'):format(model, slotName, tostring(code)))
			return false
		end
		local slotItems = modelItems[slotName]
		if slotItems == nil then
			Volia.Logger.error(('Не зареєстровано одяг для слота %s моделі %s; код=%s.'):format(slotName, model, tostring(code)))
			return false
		end
		item = slotItems[code]
		if item == nil then
			Volia.Logger.error(('Не зареєстровано одяг із кодом %s: слот=%s, модель=%s.'):format(tostring(code), slotName, model))
			return false
		end
	end

	if slot.kind == 'component' then
		if item == nil then
			local modelDefaults = emptySlotComponents[model]
			if modelDefaults == nil then
				Volia.Logger.error(('Не визначено вигляд порожніх слотів одягу для моделі %s.'):format(model))
				return false
			end
			local defaultItem = modelDefaults[slotName]
			if defaultItem == nil then
				Volia.Logger.error(('Не визначено вигляд порожнього слота %s для моделі %s.'):format(slotName, model))
				return false
			end
			SetPedComponentVariation(
				ped,
				slot.id,
				defaultItem.drawable,
				defaultItem.texture,
				0)
		else
			SetPedComponentVariation(ped, slot.id, item.drawable, item.texture, item.palette)
		end
	elseif item == nil then
		ClearPedProp(ped, slot.id)
	else
		SetPedPropIndex(ped, slot.id, item.drawable, item.texture, true)
	end

	Volia.Logger.info(('Застосовано слот одягу %s: код=%s, модель=%s, ped=%s.'):format(
		slotName, code or 'відсутній', model, tostring(ped)))
	return true
end

Volia.Player.Clothing = Clothing
