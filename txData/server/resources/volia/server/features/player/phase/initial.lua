local PhaseManager = Volia.Player.PhaseManager
local Dimensions = Volia.Dimensions
local PersonalDimensions = Volia.PersonalDimensions
local State = Volia.Player.State
local playerPhase = Volia.Player.Phase
local stateKey = Volia.Player.StateKey
local transitionSequence = 0
local transitionPrefix = tostring(os.time()) .. ':' .. tostring(GetGameTimer()) .. ':'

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

	TriggerClientEvent('volia:player:initial:confirmed', playerSource, ticket)
end)
