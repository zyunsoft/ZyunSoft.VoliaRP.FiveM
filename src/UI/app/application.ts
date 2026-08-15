import Alpine from 'alpinejs';

import { resolvePlayerPage, type PlayerState } from './player_page_resolver';
import { registerAuthorizationFeature } from '../features/authorization/feature';
import { registerCharactersFeature } from '../features/characters/feature';
import { registerCharacterEditorFeature } from '../features/characters/editor_feature';

type NuiMessage = {
	action?: string;
	state?: PlayerState;
	data?: { status?: string };
	result?: { action?: string; success?: boolean; data?: { status?: string } };
};

/** Глобальний оркестратор frontend-стану та сторінок. */
export const registerApplication = (): void => {
	registerAuthorizationFeature();
	registerCharactersFeature();
	registerCharacterEditorFeature();

	Alpine.data('application', () => ({
		playerState: null as PlayerState | null,
		page: resolvePlayerPage(null),

		init() {
			window.addEventListener('message', (event: MessageEvent<NuiMessage>) => {
				if (event.data.action === 'playerStateChanged') {
					this.playerState = event.data.state ?? null;
					this.page = resolvePlayerPage(this.playerState);
					return;
				}

				if (event.data.action === 'requestResult') {
					const resultAction = event.data.result?.action;
					// Сторінка визначається canonical player state. Не перемикаємо її
					// за запізнілим getSelection: такий response може прийти після
					// startDraft і повернути UI на екран незавершеного драфта.
					if (event.data.result?.success === true && resultAction === 'character.startDraft') {
						this.page = 'characterEditor';
					}
					if (event.data.result?.success === true && resultAction === 'character.beginNaming') {
						this.page = 'characterNaming';
					}
					if (event.data.result?.success === true && resultAction === 'character.resumeEditing') {
						this.page = 'characterEditor';
					}
				}
			});
		},
	}));
};
