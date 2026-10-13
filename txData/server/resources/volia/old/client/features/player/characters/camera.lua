Volia = Volia or {}
Volia.Player = Volia.Player or {}

local CharacterSelectionCamera = {}
Volia.Player.CharacterSelectionCamera = CharacterSelectionCamera

local camera
local activePed

local cameraDistance = 2.90
local cameraHeight = 0.62
local cameraFov = 50.0
local pelvisBone = 11816

local function getInterfaceMap()
	return Volia.Interface and Volia.Interface.Map
end

local function getCharacterSelectionPose()
	return Volia.Player and Volia.Player.CharacterSelectionPose
end

local function updateCamera()
	if camera == nil or activePed == nil or not DoesEntityExist(activePed) then
		return false
	end

	local position = GetOffsetFromEntityInWorldCoords(activePed, 0.0, cameraDistance, cameraHeight)
	local target = GetPedBoneCoords(activePed, pelvisBone, 0.0, 0.0, 0.0)
	SetCamCoord(camera, position.x, position.y, position.z)
	PointCamAtCoord(camera, target.x, target.y, target.z)
	return true
end

---@param ped integer
function CharacterSelectionCamera.open(ped)
	if type(ped) ~= 'number' or ped == 0 or not DoesEntityExist(ped) then
		return false
	end

	CharacterSelectionCamera.close()
	activePed = ped
	local pose = getCharacterSelectionPose()
	if pose == nil or not pose.open(activePed) then
		activePed = nil
		return false
	end
	local interfaceMap = getInterfaceMap()
	if interfaceMap ~= nil then
		interfaceMap.setVisible(false)
	end
	FreezeEntityPosition(activePed, true)
	camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
	if camera == nil or camera == 0 then
		FreezeEntityPosition(activePed, false)
		pose.close(activePed)
		if interfaceMap ~= nil then
			interfaceMap.setVisible(true)
		end
		camera = nil
		activePed = nil
		return false
	end

	SetCamFov(camera, cameraFov)
	SetCamActive(camera, true)
	updateCamera()
	RenderScriptCams(true, true, 500, true, true)
	return true
end

function CharacterSelectionCamera.close()
	local pose = getCharacterSelectionPose()
	if pose ~= nil then
		pose.close(activePed)
	end

	if activePed ~= nil and DoesEntityExist(activePed) then
		FreezeEntityPosition(activePed, false)
	end

	if camera ~= nil then
		RenderScriptCams(false, true, 350, true, true)
		DestroyCam(camera, false)
	end

	camera = nil
	activePed = nil
	SetCinematicModeActive(false)
	local interfaceMap = getInterfaceMap()
	if interfaceMap ~= nil then
		interfaceMap.setVisible(true)
	end
end

CreateThread(function()
	while true do
		if camera ~= nil then
			InvalidateIdleCam()
			SetCinematicModeActive(false)
			DisableAllControlActions(0)
			updateCamera()
			Wait(0)
		else
			Wait(250)
		end
	end
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then
		CharacterSelectionCamera.close()
	end
end)
