local Targeting = Volia.Targeting
local ContextMenus = Volia.ContextMenus
local interactionRange = Volia.UI.Contracts.reticles.interaction.maxDistance
local binding
for _, item in ipairs(Volia.UI.Contracts.keyBindings) do
	if item.event == 'volia:context-menu:target:toggle' then binding = item; break end
end
local menuTargets = {}

local function yes(value) return value == true or value == 1 end
local function finite(value) return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge end

local function inRange(ped, target, kind)
	local position = GetEntityCoords(ped)
	if not position or not finite(position.x) or not finite(position.y) or not finite(position.z) then return false end
	local point
	if kind == 'vehicle' then
		-- Measure from the player to the nearest point in the vehicle's oriented model bounds.
		point = GetOffsetFromEntityGivenWorldCoords(target, position.x, position.y, position.z)
		local minimum, maximum = GetModelDimensions(GetEntityModel(target))
		if not point or not minimum or not maximum then return false end
		local distanceSquared = 0
		for _, axis in ipairs({ 'x', 'y', 'z' }) do
			local value, low, high = point[axis], minimum[axis], maximum[axis]
			if not finite(value) or not finite(low) or not finite(high) or low > high then return false end
			local delta = value < low and low - value or value > high and value - high or 0
			distanceSquared = distanceSquared + delta * delta
		end
		return distanceSquared <= interactionRange * interactionRange
	end
	point = GetEntityCoords(target)
	if not position or not point then return false end
	local distanceSquared = 0
	for _, axis in ipairs({ 'x', 'y', 'z' }) do
		if not finite(position[axis]) or not finite(point[axis]) then return false end
		distanceSquared = distanceSquared + (position[axis] - point[axis])^2
	end
	return distanceSquared <= interactionRange * interactionRange
end

local function resolveTarget(kind, requireGameplayInput)
	local ped = PlayerPedId()
	if not Volia.UI.isScreenActive('game') or (requireGameplayInput and not Volia.UI.isGameplayInputAvailable())
		or yes(IsPauseMenuActive()) or yes(IsEntityDead(ped)) or yes(IsPlayerSwitchInProgress())
		or yes(IsPedInAnyVehicle(ped, false)) or yes(IsPedGettingIntoAVehicle(ped)) then return nil end

	local target = Targeting.getTarget()
	if not target or target.providerId ~= kind or not target.entity or target.entity == 0
		or not yes(DoesEntityExist(target.entity)) then return nil end
	-- Match the interaction reticle's ray-hit range; vehicle centers can be farther away than their doors.
	if type(target.distance) ~= 'number' or target.distance > interactionRange then return nil end

	if kind == 'player' then
		if not yes(IsEntityAPed(target.entity)) or not yes(IsPedAPlayer(target.entity)) or yes(IsEntityDead(target.entity)) then return nil end
		local player = NetworkGetPlayerIndexFromPed(target.entity)
		if player == -1 or player == PlayerId() or not yes(NetworkIsPlayerActive(player)) then return nil end
		local serverId = GetPlayerServerId(player)
		if serverId < 1 or serverId ~= target.playerServerId then return nil end
		return target, { kind = 'player', playerServerId = serverId }
	end

	if kind == 'vehicle' then
		if not yes(IsEntityAVehicle(target.entity)) then return nil end
		local networkId = NetworkGetNetworkIdFromEntity(target.entity)
		local data = { kind = 'vehicle' }
		if networkId and networkId > 0 then data.networkId = networkId end
		return target, data
	end
end

local function validMenuTarget(kind, selection)
	local target = selection and selection.target
	if not target or not Volia.UI.isScreenActive('game') or yes(IsPauseMenuActive()) then return false end
	local ped = PlayerPedId()
	if yes(IsEntityDead(ped)) or yes(IsPlayerSwitchInProgress()) or yes(IsPedInAnyVehicle(ped, false))
		or yes(IsPedGettingIntoAVehicle(ped)) or not target.entity or target.entity == 0 or not yes(DoesEntityExist(target.entity))
		or not inRange(ped, target.entity, kind) then return false end
	if kind == 'player' then
		if not yes(IsEntityAPed(target.entity)) or not yes(IsPedAPlayer(target.entity)) or yes(IsEntityDead(target.entity)) then return false end
		local player = NetworkGetPlayerIndexFromPed(target.entity)
		return player ~= -1 and player ~= PlayerId() and yes(NetworkIsPlayerActive(player))
			and GetPlayerServerId(player) == target.playerServerId
	end
	if kind ~= 'vehicle' or not yes(IsEntityAVehicle(target.entity)) then return false end
	local networkId = selection.data.networkId
	return not networkId or NetworkGetNetworkIdFromEntity(target.entity) == networkId
end

local function registerTargetMenu(id, kind)
	ContextMenus.register(id, {
		control = binding.control,
		validateBeforeAction = true,
		canOpen = function(alreadyOpen)
			if alreadyOpen then return validMenuTarget(kind, menuTargets[id]) end
			return resolveTarget(kind, true) ~= nil and validMenuTarget(kind, menuTargets[id])
		end,
		context = function()
			local selected = menuTargets[id]
			if selected and validMenuTarget(kind, selected) then return selected.data end
			local _, data = resolveTarget(kind)
			return data or {}
		end,
	})
end

registerTargetMenu('target-player', 'player')
registerTargetMenu('target-vehicle', 'vehicle')

-- The central binding handles a single completed press, with no hold threshold.
-- Opening after release prevents the opening key from also closing the new NUI menu.
AddEventHandler('volia:context-menu:target:toggle', function()
	local current = Targeting.getTarget()
	if not current then return end
	local target, data = resolveTarget(current.providerId, true)
	if not target then return end
	local menuId = target.providerId == 'player' and 'target-player' or 'target-vehicle'
	menuTargets[menuId] = { target = target, data = data }
	ContextMenus.toggle(menuId)
end)

AddEventHandler('volia:ui:interaction-state', function(data)
	for id in pairs(menuTargets) do
		if data.overlayId ~= 'context-menu' or data.contextMenuId ~= id then menuTargets[id] = nil end
	end
end)
