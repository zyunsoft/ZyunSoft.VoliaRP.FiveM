Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Appearance = Volia.Player.Appearance or {}
local hairCodes = {}
local overlayCodes = {}
local tattooCodes = {}
local defaultHair = {}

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
	skinAddBodyBlemishes = 'bodyBlemish',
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
		colorType = 2,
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
		overlay = 'bodyBlemish',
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

---@param code string
---@param model string
---@param drawable number
---@param texture number
---@return boolean
function Appearance.registerHair(code, model, drawable, texture)
	if type(code) ~= 'string' or code == ''
		or type(model) ~= 'string' or model == ''
		or type(drawable) ~= 'number'
		or type(texture) ~= 'number' then
		Volia.Logger.error(('Некоректні параметри реєстрації зачіски: код=%s, модель=%s.'):format(tostring(code), tostring(model)))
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
	if overlayGroups[group] == nil
		or type(code) ~= 'string' or code == ''
		or type(style) ~= 'number' then
		Volia.Logger.error(('Некоректні параметри реєстрації шару зовнішності: група=%s, код=%s.'):format(tostring(group), tostring(code)))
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
	if type(code) ~= 'string' or code == ''
		or type(collectionCode) ~= 'string' or collectionCode == ''
		or type(overlayCode) ~= 'string' or overlayCode == '' then
		Volia.Logger.error(('Некоректні параметри реєстрації татуювання: код=%s, колекція=%s, шар=%s.'):format(
			tostring(code), tostring(collectionCode), tostring(overlayCode)))
		return false
	end

	tattooCodes[code] = { collection = collectionCode, overlay = overlayCode }
	return true
end

local function getOverlayStyle(group, code)
	if code == nil then return 255 end
	local groupCodes = overlayCodes[group]
	return groupCodes ~= nil and groupCodes[code] or nil
end

---@param model string
---@param ped number
---@param force boolean|nil
function Appearance.captureDefaultHair(model, ped, force)
	if type(model) ~= 'string' or model == '' or ped == nil or ped == 0 then
		Volia.Logger.error(('Не можна зберегти базову зачіску: модель=%s, ped=%s.'):format(
			tostring(model), tostring(ped)))
		return
	end
	if defaultHair[model] ~= nil and force ~= true then return end
	defaultHair[model] = {
		drawable = GetPedDrawableVariation(ped, 2),
		texture = GetPedTextureVariation(ped, 2),
	}
end

---@param appearance table
---@param ped number
---@param changedField string|nil
---@return boolean
function Appearance.applyFace(appearance, ped, changedField)
	if type(appearance) ~= 'table' or ped == nil or ped == 0 then
		Volia.Logger.error(('Некоректні параметри застосування рис обличчя: ped=%s.'):format(tostring(ped)))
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
			false)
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
	Volia.Logger.info(('Застосовано риси обличчя: ped=%s, дані=%s.'):format(
		tostring(ped), json.encode(changedField ~= nil and { [changedField] = appearance[changedField] } or appearance)))
	return true
end


---@param appearance table
---@param model string
---@param ped number
---@param changedField string|nil
---@return boolean
function Appearance.applyHair(appearance, model, ped, changedField)
	if type(appearance) ~= 'table' or ped == nil or ped == 0
		or type(model) ~= 'string' or model == '' then
		Volia.Logger.error(('Некоректні параметри застосування зачіски: модель=%s, ped=%s.'):format(tostring(model), tostring(ped)))
		return false
	end

	if changedField == nil or changedField == 'appearanceHairCode' then
		local hairCode = appearance.appearanceHairCode
		if type(hairCode) ~= 'string' or hairCode == '' then
			Volia.Logger.error(('Не задано код зачіски для моделі %s.'):format(model))
			return false
		end
		local hair = hairCode ~= 'base'
			and hairCodes[model] ~= nil
			and hairCodes[model][hairCode]
			or nil
		if hairCode ~= 'base' and hair == nil then
			Volia.Logger.error(('Не зареєстровано зачіску %s для моделі %s.'):format(hairCode, model))
			return false
		end
		if hair ~= nil then
			SetPedComponentVariation(ped, 2, hair.drawable, hair.texture, 0)
		else
			local baseHair = defaultHair[model]
			if baseHair ~= nil then
				SetPedComponentVariation(ped, 2, baseHair.drawable, baseHair.texture, 0)
			end
		end
	end
	if changedField == nil
		or changedField == 'appearanceHairPrimaryColorCode'
		or changedField == 'appearanceHairHighlightColorCode' then
		SetPedHairColor(
			ped,
			appearance.appearanceHairPrimaryColorCode,
			appearance.appearanceHairHighlightColorCode)
	end
	Volia.Logger.info(('Застосовано зачіску: модель=%s, ped=%s, дані=%s.'):format(
		model, tostring(ped), json.encode(changedField ~= nil and { [changedField] = appearance[changedField] } or appearance)))
	return true
end


---@param group string
---@param appearance table|nil
---@param gender number
---@param ped number
---@return boolean
function Appearance.applyOverlay(group, appearance, gender, ped)
	if ped == nil or ped == 0 then
		Volia.Logger.error(('Не можна застосувати шар зовнішності %s без персонажа.'):format(tostring(group)))
		return false
	end
	if group == 'beard' or group == 'chestHair' then
		if gender ~= 1 then
			local definition
			for _, item in ipairs(overlayDefinitions) do
				if item.group == group then definition = item break end
			end
			if definition == nil then
				Volia.Logger.error(('Не визначено групу зовнішності %s.'):format(tostring(group)))
				return false
			end
			SetPedHeadOverlay(ped, overlaySlots[definition.overlay], 255, 0)
			Volia.Logger.info(('Приховано шар зовнішності %s для жіночої моделі: ped=%s.'):format(
				group, tostring(ped)))
			return true
		end
	end

	local definition
	for _, item in ipairs(overlayDefinitions) do
		if item.group == group then definition = item break end
	end
	if definition == nil then
		Volia.Logger.error(('Не визначено групу зовнішності %s.'):format(tostring(group)))
		return false
	end
	local appearanceData = type(appearance) == 'table' and appearance or nil
	local code = appearanceData ~= nil and appearanceData[definition.code] or nil
	local style = getOverlayStyle(group, code)
	if style == nil then
		Volia.Logger.error(('Не зареєстровано стиль зовнішності %s для групи %s.'):format(tostring(code), tostring(group)))
		return false
	end
	local overlayId = overlaySlots[definition.overlay]
	local opacity = 0
	if code ~= nil and appearanceData ~= nil then
		opacity = appearanceData[definition.opacity] or 0
	end
	SetPedHeadOverlay(
		ped,
		overlayId,
		style,
		opacity)
	if code ~= nil and definition.colorType ~= nil and appearanceData ~= nil then
		SetPedHeadOverlayColor(
			ped,
			overlayId,
			definition.colorType,
			appearanceData[definition.color],
			appearanceData[definition.secondary])
	end
	Volia.Logger.info(('Застосовано шар зовнішності %s: ped=%s, дані=%s.'):format(
		group, tostring(ped), json.encode(appearanceData)))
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
	Volia.Logger.info(('Застосовано татуювання: ped=%s, коди=%s.'):format(tostring(ped), json.encode(codes or {})))
	return true
end

Volia.Player.Appearance = Appearance
