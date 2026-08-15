import Alpine from 'alpinejs';

import { sendServerRequest } from '../../shared/transport/request_client';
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
			let snapshotRetryTimer: number | null = null;
			let snapshotRetryDeadline = 0;

			const stopSnapshotRetry = (): void => {
				if (snapshotRetryTimer === null) return;
				window.clearInterval(snapshotRetryTimer);
				snapshotRetryTimer = null;
			};

			const startSnapshotRetry = (): void => {
				stopSnapshotRetry();
				this.authorization.view = 'checking';
				this.authorization.loading = false;
				this.authorization.retryAvailable = false;
				this.authorization.error = false;
				this.authorization.message = 'Перевіряємо збережений вхід…';
				snapshotRetryDeadline = Date.now() + 15000;

				const requestSnapshot = (): void => {
					void sendServerRequest('state.requestSnapshot').catch(() => undefined);
				};

				requestSnapshot();
				snapshotRetryTimer = window.setInterval(() => {
					if (Date.now() >= snapshotRetryDeadline) {
						stopSnapshotRetry();
						this.authorization.retryAvailable = true;
						this.authorization.error = true;
						this.authorization.message = 'Не вдалося отримати стан гри. Спробуйте підключитися ще раз.';
						return;
					}

					requestSnapshot();
				}, 2000);
			};

			window.addEventListener('message', (event: MessageEvent<NuiMessage>) => {
				if (event.data.action === 'playerStateChanged') {
					stopSnapshotRetry();
					applyAuthorizationPlayerState(this.authorization, event.data.state ?? null);
					return;
				}

				handleAuthorizationMessage(this.authorization, event.data);
			});

			(this as { retryConnection: () => void }).retryConnection = startSnapshotRetry;
			startSnapshotRetry();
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

		retryConnection() {
			// Перевизначається в init, щоб таймер залишався приватним для цього UI.
		},

		async verifyTwoFactorAuthentication() {
			await verifyTwoFactorAuthentication(this.authorization);
		},

		openAuthorizationUrl() {
			openAuthorizationUrl(this.authorization);
		},
	}));
};
