Volia.Targeting.registerProvider({
	id = 'player', priority = 20,
	resolve = function(context)
		if not IsEntityAPed(context.entity) or not IsPedAPlayer(context.entity) or IsEntityDead(context.entity) then return end
		local player = NetworkGetPlayerIndexFromPed(context.entity)
		if player == -1 or player == PlayerId() or not NetworkIsPlayerActive(player) then return end
		return { label = 'Гравець', playerServerId = GetPlayerServerId(player) }
	end,
})

Volia.Targeting.registerProvider({
	id = 'vehicle', priority = 10,
	resolve = function(context)
		if IsEntityAVehicle(context.entity) then return { label = 'Транспорт' } end
	end,
})
