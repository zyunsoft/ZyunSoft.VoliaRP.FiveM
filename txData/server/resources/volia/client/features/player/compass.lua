-- Локальна камера: жодних серверних подій і повторного надсилання всього HUD.
local Settings = Volia.Player.Settings
local enabled = Volia.UI.Contracts.hud.compass.enabled == true
local running, stopped, lastHeading = false, false, nil
local northBlip, northAlpha
local function exists(blip) local value=DoesBlipExist(blip);return value==true or value==1 end
local function restoreNorth()
	if northBlip and exists(northBlip) then SetBlipAlpha(northBlip, northAlpha) end
	northBlip, northAlpha = nil, nil
end
local function syncNorth()
	local blip = GetNorthRadarBlip()
	if blip == 0 or not exists(blip) then return end
	if northBlip ~= blip then
		restoreNorth()
		northBlip, northAlpha = blip, GetBlipAlpha(blip)
	end
	SetBlipAlpha(blip, 0)
end
local function active()
	return enabled and Settings.get('compassEnabled') ~= false and not stopped and Volia.UI.isScreenActive('game') and Volia.UI.isGameplayHudVisible()
end
local function start()
	if running or not active() then return end
	running = true
	CreateThread(function()
		while active() do
			local rotation = GetGameplayCamRot(2)
			local heading = (-rotation.z) % 360
			if heading == heading and heading ~= math.huge then
				local rounded = math.floor(heading * 10 + 0.5) % 3600 / 10
				if rounded ~= lastHeading then
					lastHeading = rounded
					Volia.UI.send({type='ui:compass',payload={heading=rounded}})
				end
			end
			syncNorth()
			Wait(33)
		end
		running, lastHeading = false, nil
		restoreNorth()
	end)
end
AddEventHandler(Settings.ChangedEvent, function()
	lastHeading = nil
	if active() then start() else restoreNorth() end
end)
AddEventHandler('volia:ui:gameplay-hud-visible', function(visible)
	if visible then start() else lastHeading = nil; restoreNorth() end
end)
AddEventHandler('volia:ui:screen:applied', start)
AddEventHandler('volia:ui:ready', function() lastHeading = nil; start() end)
AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	stopped = true
	restoreNorth()
end)
