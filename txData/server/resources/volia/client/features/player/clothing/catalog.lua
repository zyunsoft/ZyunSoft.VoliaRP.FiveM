local clothing = Volia
	and Volia.Player
	and Volia.Player.Clothing

if type(clothing) ~= 'table' or type(clothing.register) ~= 'function' then
	error('Не завантажено реєстратор каталогу одягу.')
end

local definitions = {
	-- Базовий і кастомний одяг реєструються разом у цьому каталозі.
	-- Додавай окремий запис для кожної варіації текстури.
	-- {
	-- 	slot = 'trousers',
	-- 	code = 'trousers.example',
	-- 	model = 'mp_m_freemode_01',
	-- 	drawable = 0,
	-- 	texture = 0,
	-- 	palette = 0,
	-- },
}

for _, definition in ipairs(definitions) do
	if not clothing.register(
		definition.slot,
		definition.code,
		definition.model,
		definition.drawable,
		definition.texture,
		definition.palette) then
		error(('Не вдалося зареєструвати одяг із кодом %s.'):format(tostring(definition.code)))
	end
end

local starterCatalog = json.decode(LoadResourceFile(GetCurrentResourceName(), 'shared/player/starter-outfits.json'))
Volia.Player.StarterOutfits = starterCatalog.outfits
for _, item in ipairs(starterCatalog.items) do
    assert(clothing.register(item.slot, item.code, item.model, item.drawable, item.texture, 0),
        'Не вдалося зареєструвати стартовий одяг: ' .. item.code)
end
