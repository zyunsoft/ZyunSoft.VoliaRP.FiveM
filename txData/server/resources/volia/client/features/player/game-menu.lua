RegisterCommand('volia_game_menu', function()
	if not Volia.UI.isScreenActive('game') then return end
	Volia.UI.toggleOverlay('game-menu')
end, false)

RegisterKeyMapping('volia_game_menu', 'Відкрити OOC меню', 'keyboard', 'F1')
