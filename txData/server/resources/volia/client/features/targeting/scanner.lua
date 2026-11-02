local Targeting = Volia.Targeting
local config = Targeting.Config
local stopped = false
local probe, probeStartedAt
-- eTraceFlags: IntersectEverything (511), excluding IntersectFoliage (256).
-- Keep solid world, objects, vehicles and glass as occluders.
local traceWithoutFoliage = 511 & ~256

local function active()
	local ped = PlayerPedId()
	return config.enabled and not stopped and Volia.UI.isScreenActive('game')
		and Volia.UI.isGameplayInputAvailable()
		and not IsPauseMenuActive() and not IsEntityDead(ped) and not IsPlayerSwitchInProgress()
end

local function scan()
	local ped = PlayerPedId()
	if not probe then
		local camera, rotation = GetGameplayCamCoord(), GetGameplayCamRot(2)
		local pitch, yaw = math.rad(rotation.x), math.rad(rotation.z)
		local direction = vector3(-math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch))
		local length = #(camera - GetEntityCoords(ped)) + config.maxDistance
		local endpoint = camera + direction * length
		-- Trace world geometry too: a wall must block targets behind it.
		probe = StartShapeTestLosProbe(camera.x, camera.y, camera.z, endpoint.x, endpoint.y, endpoint.z, traceWithoutFoliage, ped, 4)
		probeStartedAt = GetGameTimer()
		-- Read immediately, then poll pending handles each frame without the scan interval delay.
	end

	local status, hit, position, _, entity = GetShapeTestResult(probe)
	if status == 1 and Volia.Clock.elapsed(probeStartedAt) < 250 then return 0 end
	probe = nil
	local target
	if status == 2 and (hit == true or hit == 1) and entity ~= 0 and entity ~= ped and DoesEntityExist(entity) then
		local distance = #(position - GetEntityCoords(ped))
		if distance <= config.maxDistance then
			target = Targeting.resolve({ entity = entity, playerPed = ped, distance = distance })
		end
	end
	Targeting.setTarget(target)
	return config.scanIntervalMilliseconds
end

CreateThread(function()
	while not stopped do
		if active() then Wait(scan())
		else probe = nil; Targeting.setTarget(nil); Wait(100) end
	end
end)

AddEventHandler('volia:ui:ready', function() probe = nil; Targeting.setTarget(nil, true) end)
AddEventHandler('volia:player:character:loading', function() probe = nil; Targeting.setTarget(nil, true) end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	probe = nil
	Targeting.setTarget(nil)
end)
