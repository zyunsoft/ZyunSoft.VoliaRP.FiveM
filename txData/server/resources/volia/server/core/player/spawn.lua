local State = Volia.Player.State
local Spawn = {}
Volia.Player.Spawn = Spawn
local characterSpawnSequence = 0
local stateKeys = { CHARACTER_SPAWN_POSITION = 'player:character:spawnPosition' }

---@param playerSource number
---@param position table
---@param previewRequestId number|nil
---@param previewCharacterId string|nil
---@return boolean
function Spawn.setPosition(playerSource, position, previewRequestId, previewCharacterId)
	if
		type(position) ~= 'table'
		or type(position.x) ~= 'number'
		or type(position.y) ~= 'number'
		or type(position.z) ~= 'number'
		or type(position.heading) ~= 'number'
	then
		Volia.Logger.error(
			('Некоректна позиція спавну персонажа гравця %s.'):format(tostring(playerSource))
		)
		return false
	end

	local spawnPosition = {
		x = position.x,
		y = position.y,
		z = position.z,
		heading = position.heading,
	}
	characterSpawnSequence = characterSpawnSequence + 1
	spawnPosition.spawnId = ('%s:%s'):format(tostring(GetGameTimer()), tostring(characterSpawnSequence))
	if type(previewRequestId) == 'number' then
		spawnPosition.previewRequestId = previewRequestId
	end
	if type(previewCharacterId) == 'string' then
		spawnPosition.previewCharacterId = previewCharacterId
	end

	if not State.set(playerSource, stateKeys.CHARACTER_SPAWN_POSITION, spawnPosition, true) then
		return false
	end
	TriggerClientEvent('volia:player:character:spawn', playerSource, spawnPosition)
	return true
end
