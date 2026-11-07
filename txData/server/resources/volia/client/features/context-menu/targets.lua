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
		local data = Volia.Vehicle.presentation(target.entity)
		data.kind = 'vehicle'
		if networkId and networkId > 0 then data.networkId = networkId end
		return target, data
	end
end

local function validMenuTarget(kind, selection)
	local target = selection and selection.target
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
	if kind ~= 'vehicle' or not yes(IsEntityAVehicle(target.entity)) then return false end
	local networkId = selection.data.networkId
	return not networkId or NetworkGetNetworkIdFromEntity(target.entity) == networkId
end


local function registerTargetMenu(id, kind)
	ContextMenus.register(id, {
		control = binding.control,
		validateBeforeAction = true,
		maxDistance = interactionRange,
		getTargetEntity = function()
			local selection = menuTargets[id]
			return selection and selection.target and selection.target.entity or 0
		end,
		distanceMode = kind == 'vehicle' and 'bounds' or 'entity',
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
local seatMenuId = 'target-vehicle-seats'
registerTargetMenu(seatMenuId, 'vehicle')

-- The central binding handles a single completed press, with no hold threshold.
-- Opening after release prevents the opening key from also closing the new NUI menu.
AddEventHandler('volia:context-menu:target:toggle', function()
	local current = Targeting.getTarget()
	if not current then return end
	local target, data = resolveTarget(current.providerId, true)
	if not target then return end
	local menuId = target.providerId == 'player' and 'target-player' or 'target-vehicle'
	if menuId=='target-player' and Volia.Player.Injuries and Volia.Player.Injuries.prepareTarget then
		Volia.Player.Injuries.prepareTarget(target.playerServerId,function(extra)
			if not extra then return end
			if not validMenuTarget('player',{target=target,data=data}) then return end
			data.targetLabel=extra.targetLabel;data.injury=extra.injury
			menuTargets[menuId]={target=target,data=data};ContextMenus.toggle(menuId)
		end)
		return
	end
	menuTargets[menuId] = { target = target, data = data }
	if menuId == 'target-vehicle' and Volia.Vehicle and Volia.Vehicle.Maneuvers then
		local options = Volia.Vehicle.Maneuvers.options(target.entity)
		Volia.UI.send({type='ui:vehicle-maneuver-options', payload=options or {active=false}})
	end
	if menuId == 'target-vehicle' and Volia.Vehicle and Volia.Vehicle.Lockpicking then
		Volia.UI.send({type='ui:vehicle-lockpick-options',payload=Volia.Vehicle.Lockpicking.options(target.entity) or {available=false}})
	end
	if menuId=='target-vehicle' and Volia.Vehicle.Extraction then Volia.Vehicle.Extraction.updateOptions(target.entity,true) end
	ContextMenus.toggle(menuId)
end)

AddEventHandler('volia:context-menu:target:vehicle-seats:open', function(requestedVehicle)
	local current = Targeting.getTarget()
	if not current or current.providerId ~= 'vehicle' or current.entity ~= requestedVehicle then return end
	local target, data = resolveTarget('vehicle', true)
	if not target or target.entity ~= requestedVehicle then return end
	if type(data.networkId) ~= 'number' or data.networkId < 1 then
		Volia.UI.send({type='ui:notification', payload={type='error', title='Транспорт', message='Транспорт недоступний для синхронізації.'}})
		return
	end
	data.availableSeats = {}
	for _, seat in ipairs(Volia.Vehicle.Seats.available(target.entity)) do
		data.availableSeats[#data.availableSeats+1] = {seat=seat,label=Volia.Vehicle.Seats.label(target.entity,seat)}
	end
	if #data.availableSeats == 0 then
		Volia.UI.send({type='ui:notification', payload={type='warning', title='Транспорт', message='У транспорті немає вільних місць.'}})
		return
	end
	menuTargets[seatMenuId] = {target=target, data=data}
	ContextMenus.toggle(seatMenuId)
end)

Volia.UI.callback('vehicle-enter-seat', function(data, callback)
	local selection = menuTargets[seatMenuId]
	local target = selection and selection.target
	local seat = type(data) == 'table' and data.seat or nil
	local networkId = type(data) == 'table' and data.networkId or nil
	if not ContextMenus.canAct(seatMenuId) or not selection or not validMenuTarget('vehicle', selection)
		or type(seat) ~= 'number' or seat % 1 ~= 0 or seat < -1 or seat > 15 or networkId ~= selection.data.networkId
		or not target or not target.entity or not yes(IsVehicleSeatFree(target.entity, seat)) then
		return callback({ok=false, error='Транспорт або обране місце більше недоступні.'})
	end
	local available = false
	for _, item in ipairs(selection.data.availableSeats or {}) do
		if type(item) == 'table' and item.seat == seat then available = true; break end
	end
	if not available then return callback({ok=false, error='Це місце більше недоступне.'}) end
	if not Volia.Vehicle.Entry or type(Volia.Vehicle.Entry.requestSeat) ~= 'function' then
		return callback({ok=false, error='Посадка в транспорт тимчасово недоступна.'})
	end
	Volia.Vehicle.Entry.requestSeat(target.entity, seat, callback, true)
end)

AddEventHandler('volia:ui:interaction-state', function(data)
	for id in pairs(menuTargets) do
		if data.overlayId ~= 'context-menu' or data.contextMenuId ~= id then menuTargets[id] = nil end
	end
end)
