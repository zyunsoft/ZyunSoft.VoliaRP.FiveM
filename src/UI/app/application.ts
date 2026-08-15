import Alpine from 'alpinejs';

import { resolvePlayerPage, type PlayerState } from './player_page_resolver';
import { registerAuthorizationFeature } from '../features/authorization/feature';
import { registerCharactersFeature } from '../features/characters/feature';
import { registerCharacterEditorFeature } from '../features/characters/editor_feature';
import { subscribePlayerState } from '../shared/state/player_state';

/** Глобальний оркестратор frontend-стану та сторінок. */
export const registerApplication = (): void => {
	registerAuthorizationFeature();
	registerCharactersFeature();
	registerCharacterEditorFeature();

	Alpine.data('application', () => ({
		playerState: null as PlayerState | null,
		page: resolvePlayerPage(null),
		unsubscribePlayerState: null as (() => void) | null,

		init() {
			this.unsubscribePlayerState?.();
			this.unsubscribePlayerState = subscribePlayerState((state) => {
				this.playerState = state;
				this.page = resolvePlayerPage(state);
			});
		},

		destroy() {
			this.unsubscribePlayerState?.();
			this.unsubscribePlayerState = null;
		},
	}));
};
