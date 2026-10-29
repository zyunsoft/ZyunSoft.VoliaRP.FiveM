-- Central policy for the native sprint action; later rules can replace the stub here.
local Sprint = {}
Volia.Player.Sprint = Sprint

function Sprint.canSprint(ped)
	return not Volia.Player.Actions or Volia.Player.Actions.allows('sprint')
end

CreateThread(function()
	while true do
		if Volia.UI.isScreenActive('game') then
			local ped = PlayerPedId()
			if not Sprint.canSprint(ped) then
				local vehicle = IsPedInAnyVehicle(ped, true)
				if vehicle ~= true and vehicle ~= 1 then DisableControlAction(0, 21, true) end
			end
			Wait(0)
		else
			Wait(250)
		end
	end
end)
