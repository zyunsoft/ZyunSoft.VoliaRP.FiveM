Volia = Volia or {}
Volia.Player = Volia.Player or {}
Volia.Player.Appearance = Volia.Player.Appearance or {}

local Items = Volia.Player.Appearance.Items or {}
local Common = Volia.Player.Appearance.Common
Volia.Player.Appearance.Items = Items

local tattooOverlayCodes = {}

local function tattooKey(collectionCode, overlayId)
	return tostring(collectionCode) .. ':' .. tostring(overlayId)
end

---@param collectionCode string
---@param overlayId number|string
---@param overlayCode string
---@return boolean
function Items.registerTattooOverlay(collectionCode, overlayId, overlayCode)
	if type(collectionCode) ~= 'string'
		or collectionCode == ''
		or type(overlayCode) ~= 'string'
		or overlayCode == '' then
		return false
	end

	tattooOverlayCodes[tattooKey(collectionCode, overlayId)] = overlayCode
	return true
end

local function applyTattoos(ped, tattoos)
	ClearPedDecorations(ped)
	if type(tattoos) ~= 'table' then return end

	for _, tattoo in ipairs(tattoos) do
		if type(tattoo) == 'table'
			and type(tattoo.collectionCode) == 'string'
			and tattoo.collectionCode ~= '' then
			local overlayCode = tattoo.overlayCode
				or tattooOverlayCodes[tattooKey(tattoo.collectionCode, tattoo.overlayId)]
			local overlayHash = type(overlayCode) == 'string' and overlayCode ~= ''
				and GetHashKey(overlayCode)
				or tonumber(tattoo.overlayHash)
				or tonumber(tattoo.overlayId)
			if overlayHash ~= nil then
				AddPedDecorationFromHashes(
					ped,
					GetHashKey(tattoo.collectionCode),
					overlayHash)
			end
		end
	end
end

---@param character table
---@return boolean
function Items.apply(character)
	if type(character) ~= 'table' then return false end

	local ped = PlayerPedId()
	local items = character.appearanceItems
	if type(items) ~= 'table' then
		ClearPedDecorations(ped)
		return true
	end

	Common.applyHeadOverlay(ped, 1, items.beard and items.beard.styleId, items.beard and items.beard.opacity,
		items.beard and items.beard.color)
	Common.applyHeadOverlay(ped, 2, items.eyebrow and items.eyebrow.styleId, items.eyebrow and items.eyebrow.opacity,
		items.eyebrow and items.eyebrow.color)
	Common.applyHeadOverlay(ped, 4, items.makeup and items.makeup.styleId, items.makeup and items.makeup.opacity,
		items.makeup and items.makeup.color)
	Common.applyHeadOverlay(ped, 5, items.blush and items.blush.styleId, items.blush and items.blush.opacity,
		items.blush and items.blush.color)
	Common.applyHeadOverlay(ped, 8, items.lipstick and items.lipstick.styleId, items.lipstick and items.lipstick.opacity,
		items.lipstick and items.lipstick.color)

	if type(items.hair) == 'table' then
		SetPedComponentVariation(
			ped,
			2,
			tonumber(items.hair.drawableId) or 0,
			tonumber(items.hair.textureId) or 0,
			0)
		SetPedHairColor(
			ped,
			tonumber(items.hair.primaryColor) or 0,
			tonumber(items.hair.highlightColor) or 0)
	end

	applyTattoos(ped, items.tattoos)
	return true
end
