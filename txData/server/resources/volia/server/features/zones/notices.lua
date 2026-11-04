local messages = {
	green = 'Ви в зеленій зоні. Застосування зброї та завдання шкоди заборонені.',
	yellow = 'Ви в жовтій зоні.',
}
local exits = {
	green = 'Ви залишили зелену зону.',
	yellow = 'Ви залишили жовту зону.',
}

-- State changes are authoritative; polling, HUD refreshes and OOC overlays do not repeat notices.
AddEventHandler('volia:zones:changed', function(player, current, previous)
	if not current then return end
	local sameCharacter = previous and current.characterId == previous.characterId
	if sameCharacter and current.type == previous.type then return end
	local message = messages[current.type]
	if not message and sameCharacter then message = exits[previous.type] end
	if message then Volia.Player.Chat.notice(player, message, 'Зони', false, {automatic=true}) end
end)
