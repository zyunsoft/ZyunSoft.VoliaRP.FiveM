import Alpine from 'alpinejs';

import { resolvePlayerPage, type PlayerState } from './player_page_resolver';
import { registerAuthorizationFeature } from '../features/authorization/feature';

type NuiMessage = {
	action?: string;
	state?: PlayerState;
};

/** Глобальний оркестратор frontend-стану та сторінок. */
export const registerApplication = (): void => {
	registerAuthorizationFeature();

	Alpine.data('application', () => ({
		playerState: null as PlayerState | null,
		page: resolvePlayerPage(null),

		init() {
			window.addEventListener('message', (event: MessageEvent<NuiMessage>) => {
				if (event.data.action !== 'playerStateChanged') return;
				this.playerState = event.data.state ?? null;
				this.page = resolvePlayerPage(this.playerState);
			});
		},
	}));
};
