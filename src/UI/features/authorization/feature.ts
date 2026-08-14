import Alpine from 'alpinejs';

import {
	applyAuthorizationPlayerState,
	createAuthorizationUiState,
	handleAuthorizationMessage,
	openAuthorizationUrl,
	retryAuthorization,
	startAuthorizationByNickname,
	startAuthorizationRegistration,
	verifyTwoFactorAuthentication,
} from './ui_state';

type NuiMessage = {
	action?: string;
	state?: {
		lifecycle?: string;
		authorization?: string;
		authorizationFailure?: string;
	};
	data?: Record<string, unknown>;
	result?: Record<string, unknown>;
};

/** Реєструє Alpine-стан і дії feature авторизації. */
export const registerAuthorizationFeature = (): void => {
	Alpine.data('authorizationFeature', () => ({
		authorization: createAuthorizationUiState(),

		init() {
			window.addEventListener('message', (event: MessageEvent<NuiMessage>) => {
				if (event.data.action === 'playerStateChanged') {
					applyAuthorizationPlayerState(this.authorization, event.data.state ?? null);
					return;
				}

				handleAuthorizationMessage(this.authorization, event.data);
			});
		},

		async startByNickname() {
			await startAuthorizationByNickname(this.authorization);
		},

		async startRegistration() {
			await startAuthorizationRegistration(this.authorization);
		},

		async retryAuthorization() {
			await retryAuthorization(this.authorization);
		},

		async verifyTwoFactorAuthentication() {
			await verifyTwoFactorAuthentication(this.authorization);
		},

		openAuthorizationUrl() {
			openAuthorizationUrl(this.authorization);
		},
	}));
};
