local Targeting = Volia.Targeting
local ContextMenus = Volia.ContextMenus
local interactionRange = Volia.UI.Contracts.reticles.interaction.maxDistance
local binding
for _, item in ipairs(Volia.UI.Contracts.keyBindings) do
	if item.event == 'volia:context-menu:target:toggle' then binding = item; break end
end
local menuTargets = {}

local function yes(value) return value == true or value == 1 end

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

local function validMenuTarget(kind, target)
	if not target or not Volia.UI.isScreenActive('game') or yes(IsPauseMenuActive()) then return false end
	local ped = PlayerPedId()
	if yes(IsEntityDead(ped)) or yes(IsPlayerSwitchInProgress()) or yes(IsPedInAnyVehicle(ped, false))
		or yes(IsPedGettingIntoAVehicle(ped)) or not target.entity or target.entity == 0 or not yes(DoesEntityExist(target.entity)) then return false end
	if kind == 'player' then
		if not yes(IsEntityAPed(target.entity)) or not yes(IsPedAPlayer(target.entity)) or yes(IsEntityDead(target.entity)) then return false end
		local player = NetworkGetPlayerIndexFromPed(target.entity)
		return player ~= -1 and player ~= PlayerId() and yes(NetworkIsPlayerActive(player))
			and GetPlayerServerId(player) == target.playerServerId
	end
	return kind == 'vehicle' and yes(IsEntityAVehicle(target.entity))
end

local function registerTargetMenu(id, kind)
	ContextMenus.register(id, {
		control = binding.control,
		canOpen = function(alreadyOpen)
			if alreadyOpen then return validMenuTarget(kind, menuTargets[id] and menuTargets[id].target) end
			return resolveTarget(kind, true) ~= nil
		end,
		context = function()
			local selected = menuTargets[id]
			if selected and validMenuTarget(kind, selected.target) then return selected.data end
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
