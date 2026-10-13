Volia = Volia or {}
Volia.Player = Volia.Player or {}
Volia.Player.Appearance = Volia.Player.Appearance or {}

local Settings = Volia.Player.Appearance.Settings or {}
local Common = Volia.Player.Appearance.Common
Volia.Player.Appearance.Settings = Settings

---@param character table
---@return boolean
function Settings.apply(character)
	if type(character) ~= 'table' then return false end

	local ped = PlayerPedId()
	SetPedHeadBlendData(
		ped,
		tonumber(character.headBlendShapeFirst) or 0,
		tonumber(character.headBlendShapeSecond) or 0,
		tonumber(character.headBlendShapeThird) or 0,
		tonumber(character.headBlendSkinFirst) or 0,
		tonumber(character.headBlendSkinSecond) or 0,
		tonumber(character.headBlendSkinThird) or 0,
		Common.clamp(tonumber(character.headBlendShapeMix) or 0, 0, 1),
		Common.clamp(tonumber(character.headBlendSkinMix) or 0, 0, 1),
		Common.clamp(tonumber(character.headBlendThirdMix) or 0, 0, 1),
		false)

	local faceFeatures = {
		character.faceNoseWidth,
		character.faceNosePeakHeight,
		character.faceNosePeakLength,
		character.faceNoseBoneHeight,
		character.faceNosePeakLowering,
		character.faceNoseBoneTwist,
		character.faceEyebrowHeight,
		character.faceEyebrowDepth,
		character.faceCheekboneHeight,
		character.faceCheekboneWidth,
		character.faceCheeksWidth,
		character.faceEyes,
		character.faceLips,
		character.faceJawWidth,
		character.faceJawHeight,
		character.faceChinLength,
		character.faceChinPosition,
		character.faceChinWidth,
		character.faceChinShape,
		character.faceNeckThickness,
	}
	for index, value in ipairs(faceFeatures) do
		SetPedFaceFeature(ped, index - 1, Common.clamp(tonumber(value) or 0, -1, 1))
	end

	SetPedEyeColor(ped, tonumber(character.eyeColorId) or 0)
	Common.applyHeadOverlay(ped, 0, character.blemishStyleId, character.blemishOpacity)
	Common.applyHeadOverlay(ped, 3, character.ageingStyleId, character.ageingOpacity)
	Common.applyHeadOverlay(ped, 6, character.complexionStyleId, character.complexionOpacity)
	Common.applyHeadOverlay(ped, 7, character.sunDamageStyleId, character.sunDamageOpacity)
	Common.applyHeadOverlay(ped, 9, character.moleStyleId, character.moleOpacity)
	Common.applyHeadOverlay(ped, 11, character.bodyBlemishStyleId, character.bodyBlemishOpacity)
	Common.applyHeadOverlay(
		ped,
		10,
		character.chestHairStyleId,
		character.chestHairOpacity,
		character.chestHairColorId)

	return true
end
