import Alpine from 'alpinejs';

import { sendServerRequest } from '../../shared/transport/request_client';
import { subscribeNuiMessages } from '../../shared/transport/nui_messages';
import { subscribePlayerState } from '../../shared/state/player_state';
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
	data?: Record<string, unknown>;
	result?: Record<string, unknown>;
};

/** Реєструє Alpine-стан і дії feature авторизації. */
export const registerAuthorizationFeature = (): void => {
	Alpine.data('authorizationFeature', () => ({
		authorization: createAuthorizationUiState(),
		unsubscribeNuiMessages: null as (() => void) | null,
		unsubscribePlayerState: null as (() => void) | null,
		stopSnapshotRetry: null as (() => void) | null,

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

			this.unsubscribeNuiMessages?.();
			this.unsubscribeNuiMessages = subscribeNuiMessages<NuiMessage>((message) => {
				handleAuthorizationMessage(this.authorization, message);
			});
			this.unsubscribePlayerState?.();
			this.unsubscribePlayerState = subscribePlayerState((state) => {
				stopSnapshotRetry();
				applyAuthorizationPlayerState(this.authorization, state);
			});

			this.stopSnapshotRetry = stopSnapshotRetry;
			(this as { retryConnection: () => void }).retryConnection = startSnapshotRetry;
			startSnapshotRetry();
		},

		destroy() {
			this.stopSnapshotRetry?.();
			this.stopSnapshotRetry = null;
			this.unsubscribeNuiMessages?.();
			this.unsubscribeNuiMessages = null;
			this.unsubscribePlayerState?.();
			this.unsubscribePlayerState = null;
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
