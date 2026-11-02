Volia.Targeting = Volia.Targeting or {}
local Targeting = Volia.Targeting
local providers, current = {}, nil

-- World geometry, vehicles and objects block physical interactions between peds.
function Targeting.hasClearPath(from, to)
	local clear = HasEntityClearLosToEntity(from, to, 19)
	return clear == true or clear == 1
end

-- Providers identify targets; gameplay features own actions and server validation.
function Targeting.registerProvider(definition)
	assert(type(definition) == 'table' and type(definition.id) == 'string' and definition.id ~= '', 'Targeting provider requires an id')
	assert(type(definition.resolve) == 'function', 'Targeting provider requires resolve(context)')
	assert(definition.priority == nil or (type(definition.priority) == 'number' and definition.priority == definition.priority and math.abs(definition.priority) < math.huge), 'Targeting provider priority must be finite')
	assert(providers[definition.id] == nil, 'Targeting provider already registered: ' .. definition.id)
	local provider = { id = definition.id, priority = definition.priority or 0, resolve = definition.resolve }
	providers[provider.id] = provider
	return function()
		if providers[provider.id] == provider then providers[provider.id] = nil end
	end
end

function Targeting.getTarget()
	if current == nil then return nil end
	local copy = {}
	for key, value in pairs(current) do copy[key] = value end
	return copy
end

function Targeting.resolve(context)
	local ordered = {}
	for _, provider in pairs(providers) do ordered[#ordered + 1] = provider end
	table.sort(ordered, function(a, b)
		if a.priority == b.priority then return a.id < b.id end
		return a.priority > b.priority
	end)
	for _, provider in ipairs(ordered) do
		local ok, target = pcall(provider.resolve, context)
		if not ok then
			if not provider.failed then Volia.Logger.error(('Помилка визначення цілі наведення %s: %s'):format(provider.id, tostring(target))) end
			provider.failed = true
		else
			provider.failed = false
			if type(target) == 'table' and type(target.label) == 'string' and target.label ~= '' then
				return { providerId = provider.id, entity = context.entity, label = target.label, distance = context.distance, playerServerId = target.playerServerId }
			end
		end
	end
end

function Targeting.setTarget(target, force)
	local previous = current
	current = target
	if not force and ((previous == nil and target == nil) or
		(previous and target and previous.entity == target.entity and previous.providerId == target.providerId
			and previous.label == target.label and previous.playerServerId == target.playerServerId
			and math.abs((previous.distance or 0) - (target.distance or 0)) < 0.01)) then return end
	TriggerEvent('volia:targeting:changed', Targeting.getTarget())
end
