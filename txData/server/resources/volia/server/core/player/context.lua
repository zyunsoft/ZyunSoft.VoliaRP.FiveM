-- Shared account/character boundary. Features retain their action, target,
-- distance, seat and physical-state policies.
local Context = {}
Volia.Player.Context = Context

function Context.getPlaying(player)
	local connection = Volia.ServiceClient.Server.PlayerConnection.get(player)
	local screen = Volia.UI.Screens.get(player)
	if not connection or not screen or screen.id ~= 'game' then return nil end
	local selected = Volia.Player.State.getSelectedCharacterId(player)
	if not selected then return nil end
	for _, character in ipairs(connection.characters or {}) do
		if character.id == selected and tonumber(character.status) == 2 then
			return character, connection
		end
	end
end
