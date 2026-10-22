Volia = Volia or {}
Volia.Player = Volia.Player or {}

Volia.Player.CharacterModels = {
	byGender = {
		[1] = 'mp_m_freemode_01',
		[2] = 'mp_f_freemode_01',
	},
	genderByModel = {
		mp_m_freemode_01 = 1,
		mp_f_freemode_01 = 2,
	},
}

local Catalog = {}

-- Офіційні колекції, які дозволено обирати під час створення персонажа.
-- Нові стандартні DLC додаються сюди явно; сторонні колекції автоматично лишаються кастомними.
local standardHairCollectionsByGender = {
	[1] = {
		base = true,
		Male_freemode_beach = true,
		Male_freemode_business = true,
		Male_freemode_hipster = true,
		Male_freemode_independence = true,
		mp_m_lowrider_01 = true,
		mp_m_lowrider_02 = true,
		mp_m_bikerdlc_01 = true,
		mp_m_gunrunning_hair_01 = true,
		mp_m_vinewood = true,
		mp_m_tuner = true,
		mp_m_security = true,
		mp_m_sum2 = true,
		mp_m_2023_01 = true,
		mp_m_2023_02 = true,
		mp_m_2024_02 = true,
	},
	[2] = {
		base = true,
		Female_freemode_beach = true,
		Female_freemode_valentines = true,
		Female_freemode_business = true,
		Female_freemode_hipster = true,
		Female_freemode_independence = true,
		mp_f_lowrider_01 = true,
		mp_f_lowrider_02 = true,
		mp_f_bikerdlc_01 = true,
		mp_f_gunrunning_hair_01 = true,
		mp_f_vinewood = true,
		mp_f_tuner = true,
		mp_f_security = true,
		mp_f_sum2 = true,
		mp_f_christmas3 = true,
		mp_f_2023_01 = true,
		mp_f_2023_02 = true,
		mp_f_2024_02 = true,
	},
}

-- Сталий ідентифікатор зачіски GTA: назва колекції та локальний індекс моделі.
function Catalog.hairCode(collection, index)
	return ('gta:%s:%s'):format(collection == '' and 'base' or collection, tostring(index))
end

function Catalog.parseHairCode(code)
	if type(code) ~= 'string' or #code > 100 then return nil end
	local collection, index = code:match('^gta:([%w_]+):(%d%d?%d?%d?)$')
	index = tonumber(index)
	if collection == nil or #collection > 64 or index == nil or index > 4095 then return nil end
	return collection == 'base' and '' or collection, index
end

function Catalog.isStandardHairCollection(model, collection)
	if type(model) ~= 'string' or type(collection) ~= 'string' then
		return false
	end
	local gender = Volia.Player.CharacterModels.genderByModel[model]
	local allowed = gender ~= nil and standardHairCollectionsByGender[gender] or nil
	local key = collection == '' and 'base' or collection
	return allowed ~= nil and allowed[key] == true
end

function Catalog.isStandardAppearanceCode(field, code, gender)
	if type(field) ~= 'string' or type(code) ~= 'string' then
		return false
	end
	if field == 'appearanceHairCode' then
		if code == 'base' then
			return true
		end
		local collection = Catalog.parseHairCode(code)
		local normalizedGender = tonumber(gender)
		local model = normalizedGender ~= nil and Volia.Player.CharacterModels.byGender[normalizedGender] or nil
		return collection ~= nil and Catalog.isStandardHairCollection(model, collection)
	end
	local nativeIndex = code:match('^native:(%d%d?%d?)$')
	return nativeIndex ~= nil and tonumber(nativeIndex) <= 255
end

-- Офіційні варіанти Gunrunning повторюють попередні силуети. Зберігаємо підтримку їхніх кодів,
-- але в каталогах показуємо один силует; кастомні колекції тут лишаються без змін.
-- Джерело: https://forum.cfx.re/t/4794727/12 (перевірені пари моделей).
local repeatedHairDrawables = {
	mp_m_freemode_01 = {},
	mp_f_freemode_01 = {},
}
for drawable = 37, 58 do repeatedHairDrawables.mp_m_freemode_01[drawable] = drawable - 36 end
for drawable = 39, 61 do repeatedHairDrawables.mp_f_freemode_01[drawable] = drawable - 38 end
repeatedHairDrawables.mp_f_freemode_01[74] = 37
repeatedHairDrawables.mp_f_freemode_01[75] = 38

function Catalog.canonicalHairDrawable(model, drawable, collection)
	local expectedCollection = model == 'mp_m_freemode_01' and 'mp_m_gunrunning_hair_01'
		or model == 'mp_f_freemode_01' and 'mp_f_gunrunning_hair_01' or nil
	if collection ~= expectedCollection or expectedCollection == nil then return drawable end
	local repeated = repeatedHairDrawables[model]
	return repeated[drawable] or drawable
end

Volia.Player.AppearanceCatalog = Catalog
