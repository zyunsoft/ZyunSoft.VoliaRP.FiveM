local Zones = Volia.World.Zones
local running, releaseProtection = true, nil
local scene = { actors={}, targets={} }
local frameRunning = false
local lastPed = 0
local function nativeBoolean(value) return value == true or value == 1 end
local function valid(entity) return entity ~= 0 and nativeBoolean(DoesEntityExist(entity)) end
local function refreshProtection()
	local enabled = Zones.isLocalGhost()
	if enabled and releaseProtection == nil then releaseProtection = Volia.Player.Protection.acquire('zones:green', {noRagdoll=true}) end
	if not enabled and releaseProtection ~= nil then releaseProtection(); releaseProtection = nil end
end
local function near(first, second)
	local a,b = GetEntityCoords(first),GetEntityCoords(second)
	return (a.x-b.x)^2 + (a.y-b.y)^2 + (a.z-b.z)^2 < 100^2
end
local function scanScene()
	local actors = {}
	for _, player in ipairs(GetActivePlayers()) do
		local state = GlobalState[Zones.StatePrefix .. GetPlayerServerId(player)]
		if Zones.policy(state).ghost and (player ~= PlayerId() or Zones.isLocalGhost()) then
			local ped = GetPlayerPed(player)
			if valid(ped) then actors[#actors + 1] = ped end
		end
	end
	local targets = {}
	if #actors > 0 then
		for _, pool in ipairs({ 'CPed', 'CVehicle' }) do
			for _, entity in ipairs(GetGamePool(pool)) do targets[#targets + 1] = entity end
		end
	end
	local nearby = {}
	for _, actor in ipairs(actors) do
		nearby[actor] = {}
		for _, target in ipairs(targets) do
			if target ~= actor and valid(target) and near(actor, target) then nearby[actor][#nearby[actor]+1] = target end
		end
	end
	scene = { actors=actors, targets=nearby }
end
local function separate(first, second)
	SetEntityNoCollisionEntity(first, second, true)
	SetEntityNoCollisionEntity(second, first, true)
end
local function collisions()
	for _, ped in ipairs(scene.actors) do
		if valid(ped) and (ped ~= PlayerPedId() or Zones.isLocalGhost()) then
			local vehicle = GetVehiclePedIsIn(ped, false)
			-- Пасажир не змінює взаємодію автомобіля. Водій Green не може таранити людей чи інше авто.
			-- Змінюються лише пари сутностей на цей кадр; колізії з дорогою та будівлями збережені.
			local driverVehicle = vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped and vehicle or nil
			for _, target in ipairs(scene.targets[ped] or {}) do
				if target ~= ped and target ~= vehicle and valid(target) then
					local sameVehicle = vehicle ~= 0 and nativeBoolean(IsEntityAPed(target)) and GetVehiclePedIsIn(target, false) == vehicle
					if not sameVehicle then
						separate(ped, target)
						if driverVehicle then separate(driverVehicle, target) end
					end
				end
			end
		end
	end
end
local blockedControls = { 24,25,37,45,47,58,68,69,70,91,92,99,100,114,115,116,140,141,142,143,257,263,264,331 }
for control=157,165 do blockedControls[#blockedControls+1] = control end
local function ensureFrameLoop()
	if not running or frameRunning or not Zones.isLocalGhost() and #scene.actors == 0 then return end
	frameRunning = true
	CreateThread(function()
		while running and (Zones.isLocalGhost() or #scene.actors > 0) do
			refreshProtection()
			if lastPed ~= PlayerPedId() then scanScene(); lastPed = PlayerPedId() end
			if Zones.isLocalGhost() then
				Volia.Player.Protection.refresh()
				DisablePlayerFiring(PlayerId(), true)
				for _, control in ipairs(blockedControls) do DisableControlAction(0, control, true) end
				local ped = PlayerPedId()
				if valid(ped) then SetCurrentPedWeapon(ped, GetHashKey('WEAPON_UNARMED'), true) end
			end
			if #scene.actors > 0 then collisions() end
			Wait(0)
		end
		frameRunning = false
	end)
end
local function updateScene()
	if not running then return end
	refreshProtection()
	scanScene()
	ensureFrameLoop()
end
AddEventHandler('volia:zones:local-changed', updateScene)
AddEventHandler('volia:zones:scene-changed', updateScene)
CreateThread(function()
	while running do updateScene(); Wait(250) end
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	running = false
	if releaseProtection then releaseProtection(); releaseProtection = nil end
	scene = { actors={}, targets={} }
end)
