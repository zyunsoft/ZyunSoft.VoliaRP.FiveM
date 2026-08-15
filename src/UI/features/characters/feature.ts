import Alpine from 'alpinejs';

import {
	createCharacterSelectionUiState,
	handleCharacterMessage,
	requestCharacterSelection,
	restartCharacterDraft,
	selectCharacter,
	startCharacterDraft,
} from './ui_state';

type NuiMessage = {
	action?: string;
	state?: {
		lifecycle?: string;
		authorization?: string;
		character?: { status?: string; draftId?: number | null };
	};
};

export const registerCharactersFeature = (): void => {
	Alpine.data('characterSelectionFeature', () => ({
		characters: createCharacterSelectionUiState(),
		lastSelectionStateKey: null as string | null,

		init() {
			window.addEventListener('message', (event: MessageEvent<NuiMessage>) => {
				if (event.data.action === 'playerStateChanged') {
					const state = event.data.state;
					const characterStatus = state?.character?.status;
					const selectionStateKey = state === undefined ? null : [
						state.lifecycle,
						state.authorization,
						characterStatus,
						state.character?.draftId ?? '',
					].join(':');
					if (state?.lifecycle === 'authorized'
						&& state.authorization === 'authorized'
						&& characterStatus !== 'editing'
						&& characterStatus !== 'naming'
						&& selectionStateKey !== this.lastSelectionStateKey) {
						this.lastSelectionStateKey = selectionStateKey;
						void requestCharacterSelection();
					}
					return;
				}

				handleCharacterMessage(this.characters, event.data);
			});
		},

		async startDraft(gender?: number) {
			await startCharacterDraft(this.characters, gender);
		},

		async selectCharacter() {
			await selectCharacter(this.characters);
		},

		async restartDraft() {
			await restartCharacterDraft(this.characters);
		},
	}));
};
