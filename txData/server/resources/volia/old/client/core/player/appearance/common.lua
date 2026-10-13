Volia = Volia or {}
Volia.Player = Volia.Player or {}
Volia.Player.Appearance = Volia.Player.Appearance or {}

local Common = Volia.Player.Appearance.Common or {}
Volia.Player.Appearance.Common = Common

function Common.clamp(value, minimum, maximum)
	return math.max(minimum, math.min(maximum, value))
end

function Common.applyHeadOverlay(ped, overlayId, styleId, opacity, color)
	SetPedHeadOverlay(ped, overlayId, tonumber(styleId) or 255,
		Common.clamp(tonumber(opacity) or 0, 0, 1))
	if color ~= nil then
		local normalizedColor = math.max(0, tonumber(color) or 0)
		SetPedHeadOverlayColor(ped, overlayId, 1, normalizedColor, normalizedColor)
	end
end
