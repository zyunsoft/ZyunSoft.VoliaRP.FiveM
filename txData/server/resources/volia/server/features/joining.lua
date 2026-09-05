local State = Volia.ServiceClient.Server.State
local Dimensions = Volia.Dimensions

AddEventHandler('playerJoining', function(oldSource)
	local playerSource = source

	State.promotePlayer(playerSource, oldSource)
	Dimensions.assignPlayerToPersonalDimension(playerSource)
	TriggerClientEvent('volia:player:joined', playerSource)
end)
