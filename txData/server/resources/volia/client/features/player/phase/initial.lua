local DimensionEnvironment = Volia.DimensionEnvironment
local PlayerSpawn = Volia.Player.Spawn
local LocalState = Volia.Player.LocalState
local stateKey = Volia.Player.StateKey
local playerPhase = Volia.Player.Phase
local lastPlayerPhase

local function handlePlayerPhase(phase)
	if phase == lastPlayerPhase then
		return
	end

	lastPlayerPhase = phase
	if phase == nil then
		return
	end

	DimensionEnvironment.requestSync()

	if phase ~= playerPhase.INITIAL then
		return
	end

	PlayerSpawn.applyInitialModel()
	PlayerSpawn.startAirport()
end

LocalState.onChange(stateKey.PHASE, function(phase)
	handlePlayerPhase(phase)
end)

CreateThread(function()
	while not NetworkIsPlayerActive(PlayerId()) do
		Wait(0)
	end

	handlePlayerPhase(LocalState.get(stateKey.PHASE))
end)
