local Panel = {}
Volia.Player.HudPanel = Panel
local sources = {}

function Panel.registerSource(kind, validate)
	assert(type(kind) == 'string' and type(validate) == 'function' and not sources[kind], 'Invalid panel source')
	sources[kind] = validate
end

local function keys(value, allowed)
	if type(value) ~= 'table' then return false end
	for key in pairs(value) do
		if not allowed[key] then return false end
	end
	return true
end

Panel.registerSource('web', function(source, enabled)
	if not keys(source, { kind = true, url = true }) or type(source.url) ~= 'string' or #source.url > 2048 then return false end
	local url = source.url
	if url == '' then return not enabled end
	if url:find('[%s%c\\]') then return false end
	local host = url:match('^https://([^/?#]+)')
	return host ~= nil and not host:find('@', 1, true) and not host:lower():match('^cfx%-nui%-')
end)

function Panel.validate(value)
	if not keys(value, { enabled = true, source = true, layout = true, viewport = true })
		or type(value.enabled) ~= 'boolean'
		or type(value.source) ~= 'table'
		or not sources[value.source.kind]
		or not sources[value.source.kind](value.source, value.enabled) then
		return nil, false
	end
	for _, group in ipairs({ 'layout', 'viewport' }) do
		local limits = Volia.UI.Contracts.hudPanel[group]
		if not keys(value[group], limits) then return nil, false end
		for key, range in pairs(limits) do
			local number = value[group][key]
			if type(number) ~= 'number' or number % 1 ~= 0 or number < range.min or number > range.max then
				return nil, false
			end
		end
	end
	return value, true
end
