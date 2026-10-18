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

-- Офіційні варіанти Gunrunning повторюють попередні силуети. Зберігаємо підтримку їхніх кодів,
-- але в редакторах показуємо один варіант кожного силуету. Власні колекції не фільтруємо.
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
