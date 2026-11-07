Volia.Reticles = {}
local Reticles = Volia.Reticles
local definitions, current = {}, nil

function Reticles.register(definition)
	assert(type(definition) == 'table' and type(definition.id) == 'string' and definition.id ~= '', 'Reticle requires an id')
	assert(type(definition.resolve) == 'function', 'Reticle requires resolve(context)')
	assert(definition.priority == nil or (type(definition.priority) == 'number' and definition.priority == definition.priority and math.abs(definition.priority) < math.huge), 'Reticle priority must be finite')
	assert(definitions[definition.id] == nil, 'Reticle already registered: ' .. definition.id)
	local entry = { id = definition.id, priority = definition.priority or 0, resolve = definition.resolve }
	definitions[entry.id] = entry
	return function() if definitions[entry.id] == entry then definitions[entry.id] = nil end end
end

function Reticles.getState()
	return { visible = current ~= nil, id = current and current.id or '', label = current and current.label or '', danger = current and current.danger or false }
end

function Reticles.update(context, force)
	local ordered = {}
	for _, entry in pairs(definitions) do ordered[#ordered + 1] = entry end
	table.sort(ordered, function(a, b)
		if a.priority == b.priority then return a.id < b.id end
		return a.priority > b.priority
	end)
	local selected
	if context.available then
		for _, entry in ipairs(ordered) do
			local ok, result = pcall(entry.resolve, context)
			if not ok then
				if not entry.failed then Volia.Logger.error(('Помилка вибору прицілу %s: %s'):format(entry.id, tostring(result))) end
				entry.failed = true
			else
				entry.failed = false
				if type(result) == 'table' then
					selected = { id = entry.id, label = type(result.label) == 'string' and result.label or '', danger = result.danger == true }
					break
				end
			end
		end
	end
	local unchanged = (current == nil and selected == nil)
		or (current and selected and current.id == selected.id and current.label == selected.label and current.danger == selected.danger)
	current = selected
	if not unchanged or force then TriggerEvent('volia:reticles:changed', Reticles.getState()) end
end

