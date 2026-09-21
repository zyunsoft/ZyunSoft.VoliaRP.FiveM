Volia = Volia or {}
Volia.Player = Volia.Player or {}

Volia.Player.StateKey = Volia.Player.StateKey or {
	USER_ID = 'userId',
	PHASE = 'player:phase',
	SELECTED_CHARACTER_ID = 'player:selectedCharacterId',
	CHARACTER_SELECTION_READY = 'player:characterSelectionReady',
}

Volia.Player.Phase = Volia.Player.Phase or {
	INITIAL = 'initial',
	SELECTING_CHARACTER = 'selecting_character',
	CREATING_CHARACTER = 'creating_character',
	EDITING_CHARACTER = 'editing_character',
	PLAYING = 'playing',
}
