-- Read only: the connected character already contains the domain inventory DTO.
-- Never accept a requested owner from NUI and never fetch all characters again.
Volia.UI.Requests.register('inventory-state', function(player, _, done)
	local character = Volia.Player.Context.getPlaying(player)
	if not character
		or not Volia.Player.Actions.allows('inventory', { player = player }) then
		return done({ ok = false, error = 'Інвентар зараз недоступний.' })
	end
	if type(character.inventory) ~= 'table' or type(character.outfit) ~= 'table' then
		return done({ ok = false, error = 'Не вдалося отримати інвентар персонажа.' })
	end
	done({ ok = true, state = {
		characterId = character.id, firstName = character.firstName, lastName = character.lastName,
		outfit = character.outfit, inventory = character.inventory,
	} })
end)
