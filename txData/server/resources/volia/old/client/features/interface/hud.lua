local firstHudComponent = 1
local lastHudComponent = 22

CreateThread(function()
	while true do
		Wait(0)

		-- Радар не є частиною цього діапазону й керується окремою фічею.
		for component = firstHudComponent, lastHudComponent do
			HideHudComponentThisFrame(component)
		end
	end
end)
