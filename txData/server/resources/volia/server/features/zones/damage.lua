local Zones = Volia.World.Zones
local function protected(playerSource) return Zones.policy(Zones.get(tonumber(playerSource))).ghost end
local function protectedTarget(netId)
	if type(netId) ~= 'number' or netId <= 0 then return false end
	local entity = NetworkGetEntityFromNetworkId(netId)
	if entity == 0 or not DoesEntityExist(entity) then return false end
	for _, playerSource in ipairs(GetPlayers()) do
		playerSource = tonumber(playerSource)
		if GetPlayerPed(playerSource) == entity and protected(playerSource) then return true end
	end
	return false
end
AddEventHandler('weaponDamageEvent', function(sender, data)
	if protected(sender) then CancelEvent(); return end
	if type(data) ~= 'table' then return end
	if protectedTarget(data.hitGlobalId) then CancelEvent(); return end
	for _, netId in ipairs(type(data.hitGlobalIds) == 'table' and data.hitGlobalIds or {}) do
		if protectedTarget(netId) then CancelEvent(); return end
	end
end)
AddEventHandler('startProjectileEvent', function(sender)
	if protected(sender) then CancelEvent() end
end)
AddEventHandler('explosionEvent', function(sender, data)
	if protected(sender) then CancelEvent(); return end
	if type(data) ~= 'table' then return end
	local zone = Zones.resolve(Zones.Provider.list(), {x=data.posX,y=data.posY,z=data.posZ}, GetPlayerRoutingBucket(sender))
	if zone and Zones.policy(zone).ghost then CancelEvent() end
end)
AddEventHandler('fireEvent', function(sender, data)
	if protected(sender) then CancelEvent(); return end
	if type(data) ~= 'table' then return end
	for _, fire in ipairs(data) do
		local zone = Zones.resolve(Zones.Provider.list(), {x=fire.posX,y=fire.posY,z=fire.posZ}, GetPlayerRoutingBucket(sender))
		if zone and Zones.policy(zone).ghost then CancelEvent(); return end
	end
end)
