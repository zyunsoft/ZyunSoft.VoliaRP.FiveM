local Vehicle = Volia.Vehicle
-- Policy results belong to the server. Replace these stubs when permissions
-- and the transport service provide authoritative decisions.
local function hotwireStub() return true end
local function lockpickStub() return true end
local policies = {
	lockpick=lockpickStub,
	hotwire=hotwireStub,
	enter = function(_, _, _) return true end,
	startEngine = function(_, _, _) return true end,
	toggleLocks = function(_, _, _) return true end,
}
function Vehicle.setPolicies(value)
	assert(type(value) == 'table')
	for _, name in ipairs({ 'enter', 'startEngine', 'toggleLocks' }) do
		assert(type(value[name]) == 'function', 'Missing vehicle policy: ' .. name)
	end
	assert(value.hotwire==nil or type(value.hotwire)=='function','Invalid hotwire policy')
	assert(value.lockpick==nil or type(value.lockpick)=='function','Invalid lockpick policy')
	policies = {enter=value.enter,startEngine=value.startEngine,toggleLocks=value.toggleLocks,lockpick=value.lockpick or lockpickStub,hotwire=value.hotwire or hotwireStub}
end
function Vehicle.checkPolicy(name, character, vehicle, context)
	if name == 'enter' and type(context) == 'table' and context.locked == true then return false end
	local policy = policies[name]
	if not policy then return false end
	return policy(character, vehicle, context) == true
end
