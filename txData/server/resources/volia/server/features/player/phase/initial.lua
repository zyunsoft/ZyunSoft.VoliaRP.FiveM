local PhaseManager = Volia.Player.PhaseManager
local Dimensions = Volia.Dimensions
local PersonalDimensions = Volia.PersonalDimensions
local State = Volia.Player.State
local DimensionEnvironment = Volia.DimensionEnvironment
local playerPhase = Volia.Player.Phase
local stateKey = Volia.Player.StateKey
local transitionSequence = 0
local transitionPrefix = tostring(os.time()) .. ':' .. tostring(GetGameTimer()) .. ':'
local reportedTransitions = {}

local dimensionStateKeys = {
	[Dimensions.StateKey.TARGET] = true,
	[Dimensions.StateKey.MANAGED] = true,
	[Dimensions.StateKey.BUCKET] = true,
	[Dimensions.StateKey.TYPE] = true,
	[Dimensions.StateKey.KEY] = true,
}

PhaseManager.registerEnterHandler(
	playerPhase.INITIAL,
	function(playerSource)
		local dimension = PersonalDimensions.create(playerSource)
		if dimension == nil
			or Dimensions.assignPlayer(playerSource, dimension) == nil then
			if Volia.Logger ~= nil and Volia.Logger.error ~= nil then
				Volia.Logger.error(
					('Не вдалося призначити персональний вимір гравцю %s'):format(
						tostring(playerSource)))
			end

			return false
		end

		if not State.resetPlayer(playerSource, dimensionStateKeys) then
			if Volia.Logger ~= nil and Volia.Logger.error ~= nil then
				Volia.Logger.error(
					('Не вдалося скинути стани гравця %s'):format(
						tostring(playerSource)))
			end

			return false
		end

		transitionSequence = transitionSequence + 1
		return State.set(playerSource, stateKey.INITIAL_TRANSITION,
			transitionPrefix .. tostring(transitionSequence), true)
	end)

RegisterNetEvent('volia:player:initial:confirm', function(ticket)
	local playerSource = source
	if type(ticket) ~= 'string' or #ticket > 100
		or State.get(playerSource, stateKey.PHASE) ~= playerPhase.INITIAL
		or State.get(playerSource, stateKey.INITIAL_TRANSITION) ~= ticket then return end

	local dimension = Dimensions.getPlayer(playerSource)
	local ped = GetPlayerPed(playerSource)
	if dimension == nil or dimension.type ~= 'personal'
		or dimension.bucket == Dimensions.BaseBucket
		or State.get(playerSource, Dimensions.StateKey.TARGET) ~= dimension.bucket
		or ped == 0 or not DoesEntityExist(ped)
		or GetEntityRoutingBucket(ped) ~= dimension.bucket then return end

	TriggerClientEvent('volia:player:initial:confirmed', playerSource, ticket,
		DimensionEnvironment.createSnapshot(dimension.bucket))
end)

RegisterNetEvent('volia:player:initial:spawned', function(ticket, report)
	local playerSource = source
	if type(ticket) ~= 'string'
		or type(report) ~= 'table'
		or reportedTransitions[playerSource] == ticket
		or State.get(playerSource, stateKey.PHASE) ~= playerPhase.INITIAL
		or State.get(playerSource, stateKey.INITIAL_TRANSITION) ~= ticket then
		return
	end

	local dimension = Dimensions.getPlayer(playerSource)
	local playerBucket = GetPlayerRoutingBucket(playerSource)
	local ped = GetPlayerPed(playerSource)
	local pedBucket = ped ~= 0 and DoesEntityExist(ped)
		and GetEntityRoutingBucket(ped)
		or nil
	local expectedBucket = dimension ~= nil and dimension.bucket or nil
	local bucketCorrect = expectedBucket ~= nil
		and playerBucket == expectedBucket
		and pedBucket == expectedBucket
	reportedTransitions[playerSource] = ticket

	local populationPeds = tonumber(report.populationPeds) or 0
	local populationVehicles = tonumber(report.populationVehicles) or 0
	local message = ('Пост-спавн гравця %s: очікуваний bucket=%s, player=%s, ped=%s, NPC=%s (population=%s), транспорт=%s (population=%s)'):format(
		tostring(playerSource),
		tostring(expectedBucket), tostring(playerBucket), tostring(pedBucket),
		tostring(report.nearbyPeds), tostring(populationPeds),
		tostring(report.nearbyVehicles), tostring(populationVehicles))
	if not bucketCorrect then
		Volia.Logger.error('Некоректний пост-спавн: ' .. message)
	elseif populationPeds ~= 0 or populationVehicles ~= 0 then
		Volia.Logger.warning('У вимірі після спавну виявлено населення: ' .. message)
	else
		Volia.Logger.info(message)
	end
end)

AddEventHandler('playerDropped', function()
	reportedTransitions[source] = nil
end)
