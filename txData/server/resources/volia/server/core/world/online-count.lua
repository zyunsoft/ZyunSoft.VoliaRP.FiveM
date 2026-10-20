local onlineCount = Volia.World.OnlineCount

local function publishOnlineCount()
	GlobalState[onlineCount.StateKey] = #GetPlayers()
end

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	publishOnlineCount()
end)

AddEventHandler('playerJoining', function()
	SetTimeout(0, publishOnlineCount)
end)

AddEventHandler('playerDropped', function()
	SetTimeout(0, publishOnlineCount)
end)
