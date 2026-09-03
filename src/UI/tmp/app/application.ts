import Alpine from 'alpinejs';

import { resolvePlayerPage, type PlayerState } from './player_page_resolver';
import { subscribePlayerState } from '../shared/state/player_state';

export const registerApplication = (): void => {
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
