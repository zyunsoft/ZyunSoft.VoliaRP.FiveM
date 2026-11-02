local Vehicle = Volia.Vehicle
-- Policy results belong to the server. Replace these stubs when permissions
-- and the transport service provide authoritative decisions.
local function seatbeltStub() return math.random(2)==1 end
local policies = {
	seatbelt=seatbeltStub,
	enter = function(_, _, _) return math.random(2) == 1 end,
	startEngine = function(_, _, _) return math.random(2) == 1 end,
	toggleLocks = function(_, _, _) return math.random(2) == 1 end,
}
function Vehicle.setPolicies(value)
	assert(type(value) == 'table')
	for _, name in ipairs({ 'enter', 'startEngine', 'toggleLocks' }) do
		assert(type(value[name]) == 'function', 'Missing vehicle policy: ' .. name)
	end
	assert(value.seatbelt==nil or type(value.seatbelt)=='function','Invalid seatbelt policy')
	policies = {enter=value.enter,startEngine=value.startEngine,toggleLocks=value.toggleLocks,seatbelt=value.seatbelt or seatbeltStub}
end
function Vehicle.checkPolicy(name, character, vehicle, context)
	if name == 'enter' and type(context) == 'table' and context.locked == true then return false end
	local policy = policies[name]
	if not policy then return false end
	return policy(character, vehicle, context) == true
end
