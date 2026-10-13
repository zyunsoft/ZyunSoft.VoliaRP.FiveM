local DimensionEnvironment = Volia.DimensionEnvironment
local State = Volia.Player.State
local stateKey = Volia.Player.StateKey

State.onChange(stateKey.PHASE, function(playerSource, phase)
	if phase == nil or GetPlayerName(playerSource) == nil then
		return
	end

	DimensionEnvironment.syncPlayer(playerSource)
end)
