-- Character identity owns the lifecycle; appearance refreshes do not change it.
-- Features release their own state through reset/loading, before the next ped is prepared.
local Session = {}
Volia.Player.CharacterSession = Session
local characterId, loading

function Session.getId()
	return characterId
end

function Session.loading()
	if loading then return end
	loading = true
	TriggerEvent('volia:player:character:loading')
end

local function reset(nextId)
	local previousId = characterId
	characterId, loading = nextId, false
	TriggerEvent('volia:player:character:reset', previousId, nextId)
	Session.loading()
end

function Session.begin(nextId)
	assert(type(nextId) == 'string' and nextId ~= '', 'Invalid character identity')
	if characterId == nextId then return false end
	reset(nextId)
	return true
end

function Session.clear()
	reset(nil)
end

AddEventHandler('volia:player:character:spawned', function() loading = false end)
