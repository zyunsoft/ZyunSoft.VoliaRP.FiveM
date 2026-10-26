local config = Volia.UI.Contracts.reticles.interaction
Volia.Reticles.register({
	id = 'interaction',
	priority = 10,
	resolve = function(context)
		local target = context.target
		if not config.enabled or context.aiming or context.inVehicle or target == nil then return end
		if target.distance == nil or target.distance > config.maxDistance then return end
		return { label = target.label }
	end,
})
