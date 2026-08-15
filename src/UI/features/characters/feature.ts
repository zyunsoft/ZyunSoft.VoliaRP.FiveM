import Alpine from 'alpinejs';

import {
	createCharacterSelectionUiState,
	handleCharacterMessage,
	requestCharacterSelection,
	restartCharacterDraft,
	selectCharacter,
	startCharacterDraft,
} from './ui_state';
import { subscribeNuiMessages } from '../../shared/transport/nui_messages';
import { subscribePlayerState } from '../../shared/state/player_state';
import type { CharacterMessage } from './contracts';

export const registerCharactersFeature = (): void => {
	Alpine.data('characterSelectionFeature', () => ({
		characters: createCharacterSelectionUiState(),
		lastSelectionStateKey: null as string | null,
		selectionRetryTimer: null as ReturnType<typeof setTimeout> | null,
		selectionRetryCount: 0,
		unsubscribeNuiMessages: null as (() => void) | null,
		unsubscribePlayerState: null as (() => void) | null,

		init() {
			this.unsubscribePlayerState?.();
			this.unsubscribePlayerState = subscribePlayerState((state) => {
				const characterStatus = state.character.status;
				const selectionStateKey = [
					state.sessionGeneration,
					state.lifecycle,
					state.authorization,
					characterStatus,
					state.character.draftId ?? '',
				].join(':');
				// Дані selection повертає команда, а state лише ініціює bootstrap.
				// Повторні GET на кожен ready/gender revision створювали гонки відповідей.
				const selectionBootstrapRequired = characterStatus === 'none';
				if (
					state.lifecycle === 'authorized' &&
					state.authorization === 'authorized' &&
					selectionBootstrapRequired &&
					selectionStateKey !== this.lastSelectionStateKey
				) {
					this.lastSelectionStateKey = selectionStateKey;
					void requestCharacterSelection();
				}
			});
			this.unsubscribeNuiMessages?.();
			this.unsubscribeNuiMessages = subscribeNuiMessages<CharacterMessage>((message) => {
				if (
					message.action === 'requestResult' &&
					message.result?.action === 'character.getSelection' &&
					message.result.success !== true &&
					this.selectionRetryCount < 5
				) {
					this.selectionRetryCount += 1;
					if (this.selectionRetryTimer !== null) clearTimeout(this.selectionRetryTimer);
					this.selectionRetryTimer = setTimeout(
						() => {
							this.selectionRetryTimer = null;
							this.characters.loading = true;
							this.characters.error = false;
							void requestCharacterSelection();
						},
						Math.min(4000, 500 * 2 ** (this.selectionRetryCount - 1)),
					);
				}
				if (message.action === 'requestResult' && message.result?.action === 'character.getSelection' && message.result.success === true) {
					if (this.selectionRetryTimer !== null) clearTimeout(this.selectionRetryTimer);
					this.selectionRetryTimer = null;
					this.selectionRetryCount = 0;
				}
				handleCharacterMessage(this.characters, message);
			});
		},

		destroy() {
			if (this.selectionRetryTimer !== null) clearTimeout(this.selectionRetryTimer);
			this.selectionRetryTimer = null;
			this.unsubscribeNuiMessages?.();
			this.unsubscribeNuiMessages = null;
			this.unsubscribePlayerState?.();
			this.unsubscribePlayerState = null;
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

		async retrySelection() {
			if (this.selectionRetryTimer !== null) clearTimeout(this.selectionRetryTimer);
			this.selectionRetryTimer = null;
			this.selectionRetryCount = 0;
			this.characters.loading = true;
			this.characters.error = false;
			await requestCharacterSelection();
		},
	}));
};
