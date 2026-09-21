Volia = Volia or {}
Volia.Player = Volia.Player or {}

local CharacterSelectionPose = {}
Volia.Player.CharacterSelectionPose = CharacterSelectionPose

local scenarioName = 'WORLD_HUMAN_STAND_IMPATIENT_UPRIGHT'
local posedPed

---@param ped integer
function CharacterSelectionPose.open(ped)
	if type(ped) ~= 'number' or ped == 0 or not DoesEntityExist(ped) then
		return false
	end

	ClearPedTasksImmediately(ped)
	SetPedCanPlayAmbientAnims(ped, false)
	SetPedCanPlayAmbientBaseAnims(ped, false)
	SetPedCanPlayGestureAnims(ped, false)
	TaskStartScenarioInPlace(ped, scenarioName, 0, true)
	SetPedKeepTask(ped, true)
	posedPed = ped
	return true
end

---@param ped integer|nil
function CharacterSelectionPose.close(ped)
	local targetPed = ped or posedPed
	if targetPed ~= nil and DoesEntityExist(targetPed) then
		ClearPedTasks(targetPed)
		SetPedCanPlayAmbientAnims(targetPed, true)
		SetPedCanPlayAmbientBaseAnims(targetPed, true)
		SetPedCanPlayGestureAnims(targetPed, true)
	end

	posedPed = nil
end
