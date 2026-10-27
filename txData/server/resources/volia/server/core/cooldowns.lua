local Cooldowns = Volia.Cooldowns
AddEventHandler('playerDropped', function() Cooldowns.clearSubject(source) end)
CreateThread(function()
	while true do
		Wait(60000)
		Cooldowns.prune()
	end
end)
