Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Appearance = Volia.Player.Appearance or {}
local hairCodes = {}
local overlayCodes = {}
local tattooCodes = {}
local defaultHair = {}
local Catalog = assert(
	Volia.Player.AppearanceCatalog,
	'Не завантажено спільний контракт зовнішності персонажа.'
)

local overlaySlots = {
	blemish = 0,
	beard = 1,
	eyebrows = 2,
	ageing = 3,
	makeup = 4,
	blush = 5,
	complexion = 6,
	sunDamage = 7,
	lipstick = 8,
	mole = 9,
	chestHair = 10,
	bodyBlemish = 11,
	addBodyBlemish = 12,
}

local overlayGroups = {
	beard = 'beard',
	eyebrows = 'eyebrows',
	makeup = 'makeup',
	blush = 'blush',
	lipstick = 'lipstick',
	skinBlemish = 'blemish',
	skinAgeing = 'ageing',
	skinComplexion = 'complexion',
	skinSunDamage = 'sunDamage',
	skinMole = 'mole',
	skinBodyBlemish = 'bodyBlemish',
	skinAddBodyBlemishes = 'addBodyBlemish',
	chestHair = 'chestHair',
}

local overlayDefinitions = {
	{
		group = 'beard',
		code = 'appearanceBeardCode',
		color = 'appearanceBeardColorCode',
		secondary = 'appearanceBeardSecondaryColorCode',
		opacity = 'appearanceBeardOpacity',
		overlay = 'beard',
		colorType = 1,
	},
	{
		group = 'eyebrows',
		code = 'appearanceEyebrowsCode',
		color = 'appearanceEyebrowsColorCode',
		secondary = 'appearanceEyebrowsSecondaryColorCode',
		opacity = 'appearanceEyebrowsOpacity',
		overlay = 'eyebrows',
		colorType = 1,
	},
	{
		group = 'makeup',
		code = 'appearanceMakeupCode',
		color = 'appearanceMakeupColorCode',
		secondary = 'appearanceMakeupSecondaryColorCode',
		opacity = 'appearanceMakeupOpacity',
		overlay = 'makeup',
		colorType = 1,
	},
	{
		group = 'blush',
		code = 'appearanceBlushCode',
		color = 'appearanceBlushColorCode',
		secondary = 'appearanceBlushSecondaryColorCode',
		opacity = 'appearanceBlushOpacity',
		overlay = 'blush',
		colorType = 2,
	},
	{
		group = 'lipstick',
		code = 'appearanceLipstickCode',
		color = 'appearanceLipstickColorCode',
		secondary = 'appearanceLipstickSecondaryColorCode',
		opacity = 'appearanceLipstickOpacity',
		overlay = 'lipstick',
		colorType = 2,
	},
	{
		group = 'skinBlemish',
		code = 'appearanceSkinBlemishCode',
		opacity = 'appearanceSkinBlemishOpacity',
		overlay = 'blemish',
	},
	{
		group = 'skinAgeing',
		code = 'appearanceSkinAgeingCode',
		opacity = 'appearanceSkinAgeingOpacity',
		overlay = 'ageing',
	},
	{
		group = 'skinComplexion',
		code = 'appearanceSkinComplexionCode',
		opacity = 'appearanceSkinComplexionOpacity',
		overlay = 'complexion',
	},
	{
		group = 'skinSunDamage',
		code = 'appearanceSkinSunDamageCode',
		opacity = 'appearanceSkinSunDamageOpacity',
		overlay = 'sunDamage',
	},
	{
		group = 'skinMole',
		code = 'appearanceSkinMoleCode',
		opacity = 'appearanceSkinMoleOpacity',
		overlay = 'mole',
	},
	{
		group = 'skinBodyBlemish',
		code = 'appearanceSkinBodyBlemishCode',
		opacity = 'appearanceSkinBodyBlemishOpacity',
		overlay = 'bodyBlemish',
	},
	{
		group = 'skinAddBodyBlemishes',
		code = 'appearanceSkinAddBodyBlemishesCode',
		opacity = 'appearanceSkinAddBodyBlemishesOpacity',
		overlay = 'addBodyBlemish',
	},
	{
		group = 'chestHair',
		code = 'appearanceChestHairCode',
		color = 'appearanceChestHairColorCode',
		secondary = 'appearanceChestHairSecondaryColorCode',
		opacity = 'appearanceChestHairOpacity',
		overlay = 'chestHair',
		colorType = 1,
	},
}

local function overlayColors(definition, appearance)
	local count = definition.colorType == 1 and GetNumHairColors() or GetNumMakeupColors()
	local function color(value, fallback)
		if type(value) ~= 'number' or value % 1 ~= 0 or value < 0 or value >= count then return fallback end
		return value
	end
	local primary = color(type(appearance)=='table' and appearance[definition.color], 0)
	local secondary = color(type(appearance)=='table' and appearance[definition.secondary], primary)
	return primary, secondary
end

local faceFeatureFields = {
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
}
local faceFeatureIndexByField = {}
for index, field in ipairs(faceFeatureFields) do
	faceFeatureIndexByField[field] = index - 1
end

local headBlendFields = {
	'appearanceHeadShapeFirstId',
	'appearanceHeadShapeSecondId',
	'appearanceHeadShapeThirdId',
	'appearanceHeadSkinFirstId',
	'appearanceHeadSkinSecondId',
	'appearanceHeadSkinThirdId',
	'appearanceHeadShapeMix',
	'appearanceHeadSkinMix',
	'appearanceHeadThirdMix',
}
local headBlendFieldSet = {}
for _, field in ipairs(headBlendFields) do
	headBlendFieldSet[field] = true
end
local faceFieldOrder = {}
for _, field in ipairs(headBlendFields) do
	faceFieldOrder[#faceFieldOrder + 1] = field
end
for _, field in ipairs(faceFeatureFields) do
	faceFieldOrder[#faceFieldOrder + 1] = field
end
faceFieldOrder[#faceFieldOrder + 1] = 'appearanceEyeColorCode'

---@param code string
---@param model string
---@param drawable number
---@param texture number
---@return boolean
function Appearance.registerHair(code, model, drawable, texture)
	if
		type(code) ~= 'string'
		or code == ''
		or type(model) ~= 'string'
		or model == ''
		or type(drawable) ~= 'number'
		or type(texture) ~= 'number'
	then
		Volia.Logger.error(
			('Некоректні параметри реєстрації зачіски: код=%s, модель=%s.'):format(
				tostring(code),
				tostring(model)
			)
		)
		return false
	end

	hairCodes[model] = hairCodes[model] or {}
	hairCodes[model][code] = { drawable = drawable, texture = texture }
	return true
end

---@param group string
---@param code string
---@param style number
---@return boolean
function Appearance.registerOverlay(group, code, style)
	if overlayGroups[group] == nil or type(code) ~= 'string' or code == '' or type(style) ~= 'number' then
		Volia.Logger.error(
			('Некоректні параметри реєстрації шару зовнішності: група=%s, код=%s.'):format(
				tostring(group),
				tostring(code)
			)
		)
		return false
	end

	overlayCodes[group] = overlayCodes[group] or {}
	overlayCodes[group][code] = style
	return true
end

---@param code string
---@param collectionCode string
---@param overlayCode string
---@return boolean
function Appearance.registerTattoo(code, collectionCode, overlayCode)
	if
		type(code) ~= 'string'
		or code == ''
		or type(collectionCode) ~= 'string'
		or collectionCode == ''
		or type(overlayCode) ~= 'string'
		or overlayCode == ''
	then
		Volia.Logger.error(
			('Некоректні параметри реєстрації татуювання: код=%s, колекція=%s, шар=%s.'):format(
				tostring(code),
				tostring(collectionCode),
				tostring(overlayCode)
			)
		)
		return false
	end

	tattooCodes[code] = { collection = collectionCode, overlay = overlayCode }
	return true
end

local function getOverlayStyle(group, code)
	if code == nil then
		return 255
	end
	local groupCodes = overlayCodes[group]
	return groupCodes ~= nil and groupCodes[code] or nil
end

---@param model string
---@param ped number
---@param force boolean|nil
function Appearance.captureDefaultHair(model, ped, force)
	if type(model) ~= 'string' or model == '' or ped == nil or ped == 0 then
		Volia.Logger.error(
			('Не можна зберегти базову зачіску: модель=%s, ped=%s.'):format(tostring(model), tostring(ped))
		)
		return
	end
	if defaultHair[model] ~= nil and force ~= true then
		return
	end
	defaultHair[model] = {
		drawable = GetPedDrawableVariation(ped, 2),
		texture = GetPedTextureVariation(ped, 2),
	}
end

---@param appearance table
---@param ped number
---@param changedField string|nil
---@param isCurrent function|nil
---@return boolean
function Appearance.applyFace(appearance, ped, changedField, isCurrent)
	if type(appearance) ~= 'table' or ped == nil or ped == 0 then
		Volia.Logger.error(
			('Некоректні параметри застосування рис обличчя: ped=%s.'):format(tostring(ped))
		)
		return false
	end
	if isCurrent ~= nil and not isCurrent() then
		return false
	end

	if changedField == nil or headBlendFieldSet[changedField] then
		SetPedHeadBlendData(
			ped,
			appearance.appearanceHeadShapeFirstId,
			appearance.appearanceHeadShapeSecondId,
			appearance.appearanceHeadShapeThirdId,
			appearance.appearanceHeadSkinFirstId,
			appearance.appearanceHeadSkinSecondId,
			appearance.appearanceHeadSkinThirdId,
			appearance.appearanceHeadShapeMix,
			appearance.appearanceHeadSkinMix,
			appearance.appearanceHeadThirdMix,
			false
		)
		local blendStartedAt = GetGameTimer()
		while
			DoesEntityExist(ped)
			and (isCurrent == nil or isCurrent())
			and not HasPedHeadBlendFinished(ped)
			and Volia.Clock.elapsed(blendStartedAt) < 2000
		do
			Wait(0)
		end
		if isCurrent ~= nil and not isCurrent() then
			return false
		end
		if DoesEntityExist(ped) and not HasPedHeadBlendFinished(ped) then
			Volia.Logger.warn(
				('Head blend не завершився вчасно для ped=%s; застосовую риси обличчя.'):format(
					tostring(ped)
				)
			)
		end
	end

	if isCurrent ~= nil and not isCurrent() then
		return false
	end
	if not DoesEntityExist(ped) then
		return false
	end
	if changedField == nil then
		for index, field in ipairs(faceFeatureFields) do
			SetPedFaceFeature(ped, index - 1, appearance[field])
		end
	elseif faceFeatureIndexByField[changedField] ~= nil then
		SetPedFaceFeature(ped, faceFeatureIndexByField[changedField], appearance[changedField])
	end

	if changedField == nil or changedField == 'appearanceEyeColorCode' then
		SetPedEyeColor(ped, appearance.appearanceEyeColorCode)
	end
	Volia.Logger.debug(
		('Застосовано риси обличчя: ped=%s, дані=%s.'):format(
			tostring(ped),
			json.encode(changedField ~= nil and { [changedField] = appearance[changedField] } or appearance)
		)
	)
	return true
end

---@param values table
---@return table|nil
function Appearance.faceFromValues(values)
	if type(values) ~= 'table' then
		return nil
	end
	local appearance = {}
	for index, field in ipairs(faceFieldOrder) do
		local value = values[index]
		if value ~= false and value ~= nil then
			appearance[field] = value
		end
	end
	return appearance
end

---@param appearance table
---@param model string
---@param ped number
---@param changedField string|nil
---@return boolean
function Appearance.applyHair(appearance, model, ped, changedField)
	if type(appearance) ~= 'table' or ped == nil or ped == 0 or type(model) ~= 'string' or model == '' then
		Volia.Logger.error(
			('Некоректні параметри застосування зачіски: модель=%s, ped=%s.'):format(
				tostring(model),
				tostring(ped)
			)
		)
		return false
	end

	if changedField == nil or changedField == 'appearanceHairCode' then
		local hairCode = appearance.appearanceHairCode
		if type(hairCode) ~= 'string' or hairCode == '' then
			Volia.Logger.error(('Не задано код зачіски для моделі %s.'):format(model))
			return false
		end
		local collection, localIndex = Catalog.parseHairCode(hairCode)
		local nativeDrawable = hairCode:match('^native:(%d+)$')
		if collection ~= nil then
			if localIndex >= GetNumberOfPedCollectionDrawableVariations(ped, 2, collection) then
				Volia.Logger.warn(('Зачіска %s відсутня в колекції моделі %s.'):format(hairCode, model))
				return false
			end
			SetPedCollectionComponentVariation(ped, 2, collection, localIndex, 0, 0)
		elseif nativeDrawable ~= nil then
			local drawable = tonumber(nativeDrawable)
			if drawable >= GetNumberOfPedDrawableVariations(ped, 2) then
				Volia.Logger.warn(('Зачіска %s поза каталогом моделі %s.'):format(hairCode, model))
				return false
			end
			SetPedComponentVariation(ped, 2, drawable, 0, 0)
		elseif hairCode == 'base' then
			local baseHair = defaultHair[model]
			if baseHair ~= nil then
				SetPedComponentVariation(ped, 2, baseHair.drawable, baseHair.texture, 0)
			end
		else
			local hair = hairCodes[model] ~= nil and hairCodes[model][hairCode] or nil
			if hair == nil then
				Volia.Logger.error(('Не зареєстровано зачіску %s для моделі %s.'):format(hairCode, model))
				return false
			end
			SetPedComponentVariation(ped, 2, hair.drawable, hair.texture, 0)
		end
	end
	if
		changedField == nil
		or changedField == 'appearanceHairCode'
		or changedField == 'appearanceHairPrimaryColorCode'
		or changedField == 'appearanceHairHighlightColorCode'
	then
		local primary = appearance.appearanceHairPrimaryColorCode or 0
		local secondary = appearance.appearanceHairHighlightColorCode or primary
		SetPedHairColor(ped, primary, secondary)
	end
	Volia.Logger.debug(
		('Застосовано зачіску: модель=%s, ped=%s, дані=%s.'):format(
			model,
			tostring(ped),
			json.encode(changedField ~= nil and { [changedField] = appearance[changedField] } or appearance)
		)
	)
	return true
end

---@param group string
---@param appearance table|nil
---@param gender number
---@param ped number
---@return boolean
function Appearance.applyOverlay(group, appearance, gender, ped)
	if ped == nil or ped == 0 then
		Volia.Logger.error(
			('Не можна застосувати шар зовнішності %s без персонажа.'):format(tostring(group))
		)
		return false
	end
	if group == 'beard' or group == 'chestHair' then
		if gender ~= 1 then
			local definition
			for _, item in ipairs(overlayDefinitions) do
				if item.group == group then
					definition = item
					break
				end
			end
			if definition == nil then
				Volia.Logger.error(('Не визначено групу зовнішності %s.'):format(tostring(group)))
				return false
			end
			SetPedHeadOverlay(ped, overlaySlots[definition.overlay], 255, 0)
			Volia.Logger.debug(
				('Приховано шар зовнішності %s для жіночої моделі: ped=%s.'):format(group, tostring(ped))
			)
			return true
		end
	end

	local definition
	for _, item in ipairs(overlayDefinitions) do
		if item.group == group then
			definition = item
			break
		end
	end
	if definition == nil then
		Volia.Logger.error(('Не визначено групу зовнішності %s.'):format(tostring(group)))
		return false
	end
	local appearanceData = type(appearance) == 'table' and appearance or nil
	local code = appearanceData ~= nil and appearanceData[definition.code] or nil
	local nativeStyle = type(code) == 'string' and code:match('^native:(%d+)$') or nil
	local style = nativeStyle ~= nil and tonumber(nativeStyle) or getOverlayStyle(group, code)
	if style == nil then
		Volia.Logger.error(
			('Не зареєстровано стиль зовнішності %s для групи %s.'):format(tostring(code), tostring(group))
		)
		return false
	end
	local overlayId = overlaySlots[definition.overlay]
	if style ~= 255 and style >= GetNumHeadOverlayValues(overlayId) then
		Volia.Logger.warn(('Стиль %s поза каталогом шару %s.'):format(tostring(code), group))
		return false
	end
	local opacity = 0
	if code ~= nil and appearanceData ~= nil then
		opacity = appearanceData[definition.opacity] or 1
	end
	SetPedHeadOverlay(ped, overlayId, style, opacity)
	if definition.colorType ~= nil then
		-- Always write a valid palette type and both indices; nil native arguments
		-- can leave a different colour in the replicated overlay than on the owner.
		local primary, secondary = overlayColors(definition, appearanceData)
		SetPedHeadOverlayColor(ped, overlayId, definition.colorType, primary, secondary)
	end
	Volia.Logger.debug(
		('Застосовано шар зовнішності %s: ped=%s, дані=%s.'):format(
			group,
			tostring(ped),
			json.encode(appearanceData)
		)
	)
	return true
end

---@param codes table|nil
---@param ped number
---@return boolean
function Appearance.applyTattoos(codes, ped)
	if ped == nil or ped == 0 then
		Volia.Logger.error('Не можна застосувати татуювання без персонажа.')
		return false
	end
	if codes ~= nil and type(codes) ~= 'table' then
		Volia.Logger.error('Некоректний список татуювань персонажа.')
		return false
	end
	ClearPedDecorations(ped)
	for _, code in ipairs(codes or {}) do
		if type(code) ~= 'string' or tattooCodes[code] == nil then
			Volia.Logger.error(('Не зареєстровано татуювання з кодом %s.'):format(tostring(code)))
			return false
		end
		local tattoo = tattooCodes[code]
		AddPedDecorationFromHashes(ped, GetHashKey(tattoo.collection), GetHashKey(tattoo.overlay))
	end
	Volia.Logger.debug(('Застосовано татуювання: ped=%s, коди=%s.'):format(tostring(ped), json.encode(codes or {})))
	return true
end

-- Read-only comparison of replicated selections with the native appearance.
function Appearance.inspectOverlays(ped, read)
	local result = {}
	for _, definition in ipairs(overlayDefinitions) do
		local id = overlaySlots[definition.overlay]
		local appearance = read(('player:character:appearance:%s'):format(definition.group))
		local code = type(appearance) == 'table' and appearance[definition.code]
		local primary, secondary
		if definition.colorType then primary, secondary = overlayColors(definition, appearance) end
		local row = {group=definition.group, id=id,
			expected={code=code or 'native:255', palette=definition.colorType, primary=primary, secondary=secondary,
				opacity=type(appearance)=='table' and appearance[definition.opacity]}}
		if type(GetPedHeadOverlayData) == 'function' then
			local ok, found, style, palette, first, second, opacity = pcall(GetPedHeadOverlayData, ped, id)
			row.actual = {available=ok and (found==true or found==1), style=style, palette=palette, primary=first, secondary=second, opacity=opacity}
		else row.actual = {available=false} end
		result[#result+1] = row
	end
	return result
end

-- Спільне для створення персонажа й майбутніх редакторів; кількості беремо з поточної збірки гри.
function Appearance.getStandardCatalogs(model, ped, gender)
	if GetEntityModel(ped) ~= GetHashKey(model) then
		return nil
	end
	local catalogs = {
		hair = {},
		colorPalettes = {
			hair = {},
			makeup = {},
		},
	}
	local function appendPalette(palette, count, getColor)
		for index = 0, count - 1 do
			local red, green, blue = getColor(index)
			if type(red) == 'number' and type(green) == 'number' and type(blue) == 'number' then
				palette[#palette + 1] = {
					value = index,
					red = red,
					green = green,
					blue = blue,
				}
			end
		end
	end
	appendPalette(catalogs.colorPalettes.hair, GetNumHairColors(), GetPedHairRgbColor)
	appendPalette(catalogs.colorPalettes.makeup, GetNumMakeupColors(), GetPedMakeupRgbColor)
	local capturedDefaultHair = defaultHair[model]
		or {
			drawable = GetPedDrawableVariation(ped, 2),
			texture = GetPedTextureVariation(ped, 2),
		}
	local hasBaseHairOption = false
	local hairByCode = {}
	for drawable = 0, GetNumberOfPedDrawableVariations(ped, 2) - 1 do
		local collection = GetPedCollectionNameFromDrawable(ped, 2, drawable)
		local index = GetPedCollectionLocalIndexFromDrawable(ped, 2, drawable)
		if collection ~= nil and index >= 0 and Catalog.isStandardHairCollection(model, collection) then
			local canonicalDrawable = Catalog.canonicalHairDrawable(model, drawable, collection)
			local canonicalCollection = GetPedCollectionNameFromDrawable(ped, 2, canonicalDrawable)
			local canonicalIndex = GetPedCollectionLocalIndexFromDrawable(ped, 2, canonicalDrawable)
			local code = Catalog.hairCode(canonicalCollection, canonicalIndex)
			local option = hairByCode[code]
			if option == nil then
				option = {
					value = code,
					legacyValue = ('native:%s'):format(canonicalDrawable),
					label = tostring(canonicalDrawable + 1),
					kind = 'standard',
					collection = canonicalCollection,
					aliases = {},
					isDefault = false,
				}
				hairByCode[code] = option
				catalogs.hair[#catalogs.hair + 1] = option
			end
			if canonicalDrawable ~= drawable then
				option.aliases[#option.aliases + 1] = Catalog.hairCode(collection, index)
				option.aliases[#option.aliases + 1] = ('native:%s'):format(drawable)
			end
			local isDefault = drawable == capturedDefaultHair.drawable and capturedDefaultHair.texture == 0
			option.isDefault = option.isDefault or isDefault
			if option.isDefault then
				option.label = 'Стандартна'
			end
			hasBaseHairOption = hasBaseHairOption or isDefault
		end
	end
	if not hasBaseHairOption then
		table.insert(catalogs.hair, 1, { value = 'base', label = 'Початкова зачіска', kind = 'standard' })
	end
	for _, definition in ipairs(overlayDefinitions) do
		local options = { { value = 'native:255', label = 'Без стилю', kind = 'standard' } }
		local maleOnly = definition.group == 'beard' or definition.group == 'chestHair'
		if not maleOnly or gender == 1 then
			for style = 0, GetNumHeadOverlayValues(overlaySlots[definition.overlay]) - 1 do
				-- Стиль 16 волосся на грудях дублює «Без стилю»; не показуємо його в каталогах.
				if definition.group ~= 'chestHair' or style ~= 16 then
					options[#options + 1] = { value = ('native:%s'):format(style), label = tostring(style + 1), kind = 'standard' }
				end
			end
		end
		catalogs[definition.group] = options
	end
	Volia.Logger.debug(
		('Сформовано стандартні каталоги зовнішності: модель=%s, зачісок=%s, палітр волосся=%s, макіяжу=%s.'):format(
			model,
			tostring(#catalogs.hair - 1),
			tostring(#catalogs.colorPalettes.hair),
			tostring(#catalogs.colorPalettes.makeup)
		)
	)
	return catalogs
end

Volia.Player.Appearance = Appearance

function Volia.Player.Appearance.clearVisibleDamage(ped)
	-- Повні застосування та відновлення зовнішності очищують бойові сліди; часткові зміни проходять окремо.
	local ok, failure = xpcall(function()
		ClearPedBloodDamage(ped)
		ResetPedVisibleDamage(ped)
		for damageZone = 0, 5 do
			ClearPedDamageDecalByZone(ped, damageZone, 'ALL')
		end
	end, debug.traceback)
	if not ok then
		Volia.Logger.warn(
			('Не вдалося очистити видимі ушкодження персонажа: %s.'):format(tostring(failure))
		)
	end
end
