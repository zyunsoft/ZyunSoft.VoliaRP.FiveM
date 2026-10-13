local PhaseManager = Volia.Player.PhaseManager
local Dimensions = Volia.Dimensions
local PersonalDimensions = Volia.PersonalDimensions
local State = Volia.Player.State
local playerPhase = Volia.Player.Phase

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

		return true
	end)
