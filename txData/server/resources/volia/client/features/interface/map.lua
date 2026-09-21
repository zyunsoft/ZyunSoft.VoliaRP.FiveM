Volia = Volia or {}
Volia.Interface = Volia.Interface or {}

local InterfaceMap = {}
Volia.Interface.Map = InterfaceMap

local visible = true

---@param value boolean
function InterfaceMap.setVisible(value)
	visible = value == true
	DisplayRadar(visible)
	if not visible then
		SetBigmapActive(false, false)
	end
end

function InterfaceMap.isVisible()
	return visible
end

CreateThread(function()
	while true do
		if visible then
			Wait(250)
		else
			DisplayRadar(false)
			SetRadarBigmapEnabled(false, false)
			HideHudAndRadarThisFrame()
			HideHudComponentThisFrame(3)
			HideHudComponentThisFrame(4)
			Wait(0)
		end
	end
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	InterfaceMap.setVisible(true)
end)
