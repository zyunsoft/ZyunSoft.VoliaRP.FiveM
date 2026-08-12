import { sendServerRequest } from '../../shared/transport/request_client';

type AuthorizationMessage = {
	action?: string;
	data?: Record<string, unknown>;
	result?: Record<string, unknown>;
};

export type AuthorizationUiState = {
	view: 'checking' | 'form' | 'pending' | 'sessionTerminated';
	message: string;
	accountNotFound: boolean;
	retryAvailable: boolean;
	loading: boolean;
	nickname: string;
	authorizationUrl: string;
};

type AuthorizationPlayerState = {
	lifecycle?: string;
	authorization?: string;
	authorizationFailure?: string;
};

type RequestResult = {
	action?: string;
	success?: boolean;
	message?: string;
};

export const createAuthorizationUiState = (): AuthorizationUiState => ({
	view: 'checking',
	message: 'Перевіряємо збережений вхід…',
	accountNotFound: false,
	retryAvailable: false,
	loading: false,
	nickname: '',
	authorizationUrl: ''
});

export const applyAuthorizationPlayerState = (state: AuthorizationUiState, playerState: AuthorizationPlayerState | null): void => {
	if (playerState?.lifecycle !== 'guest') return;

	state.retryAvailable = false;
	if (playerState.authorization === 'session_terminated') {
		state.view = 'sessionTerminated';
		state.authorizationUrl = '';
		state.message = 'Ваш вхід завершено, авторизуйтеся знову, щоб продовжити';
		state.retryAvailable = true;
		return;
	}

	if (playerState.authorization === 'pending') {
		state.view = 'pending';
		return;
	}

	if (playerState.authorization === 'required') {
		state.view = 'checking';
		state.authorizationUrl = '';
		state.message = 'Перевіряємо збережений вхід…';
		return;
	}

	state.view = 'form';
	switch (playerState.authorizationFailure) {
		case 'cancelled':
			state.message = 'Ви скасували вхід, спробуйте ще раз, коли будете готові';
			state.authorizationUrl = '';
			state.retryAvailable = true;
			break;
		case 'expired':
			state.message = 'Посилання на вхід більше не дійсне, створіть нове';
			state.authorizationUrl = '';
			state.retryAvailable = true;
			break;
		case 'failed':
			state.message = 'Не вдалося завершити вхід, спробуйте ще раз';
			state.authorizationUrl = '';
			state.retryAvailable = true;
			break;
		default:
			if (playerState.authorization === 'required') state.message = 'Увійдіть, щоб продовжити гру';
	}
};

export const handleAuthorizationMessage = (state: AuthorizationUiState, message: AuthorizationMessage): boolean => {
	switch (message.action) {
		case 'authorizationFlowStarted':
			state.view = 'pending';
			state.authorizationUrl = typeof message.data?.authorizationUrl === 'string' ? message.data.authorizationUrl : '';
			state.message = 'Відкрийте сторінку у браузері та підтвердіть вхід';
			return true;
		case 'authorizationSessionCleared':
			state.view = 'form';
			state.authorizationUrl = '';
			state.loading = false;
			return true;
		case 'authorizationFailed':
			state.view = 'form';
			state.loading = false;
			state.message = 'Вхід не завершено, спробуйте ще раз';
			return true;
		case 'requestResult': {
			const result = message.result as RequestResult | undefined;
			if (result?.action?.startsWith('authorization.') !== true) return false;
			handleRequestResult(state, result);
			return true;
		}
		default:
			return false;
	}
};

export const startAuthorizationByNickname = async (state: AuthorizationUiState): Promise<void> => {
	if (!state.nickname) {
		state.message = 'Вкажіть нікнейм';
		return;
	}
	state.loading = true;
	await sendServerRequest('authorization.startByNickname', { nickname: state.nickname });
};

export const startAuthorizationRegistration = async (state: AuthorizationUiState): Promise<void> => {
	state.loading = true;
	await sendServerRequest('authorization.startRegistration');
};

export const retryAuthorization = async (state: AuthorizationUiState): Promise<void> => {
	state.loading = true;
	state.accountNotFound = false;
	state.retryAvailable = false;
	await sendServerRequest('authorization.startByIdentifiers');
};

export const openAuthorizationUrl = (state: AuthorizationUiState): void => {
	if (!state.authorizationUrl) return;
	const nativeWindow = window as Window & { invokeNative?: (name: string, ...arguments_: string[]) => void };
	if (typeof nativeWindow.invokeNative === 'function') {
		nativeWindow.invokeNative('openUrl', state.authorizationUrl);
		return;
	}
	window.open(state.authorizationUrl, '_blank', 'noopener,noreferrer');
};

const handleRequestResult = (state: AuthorizationUiState, result?: RequestResult): void => {
	if (result?.action === 'authorization.resumeSession') {
		if (result.success === true) {
			state.loading = false;
			return;
		}

		// Bootstrap автоматично запускає новий flow. Не показуємо форму
		// між перевіркою збереженої сесії та новою авторизацією.
		state.view = 'checking';
		state.loading = true;
		state.message = 'Збережений вхід недійсний. Готуємо нову авторизацію…';
		return;
	}

	if (result?.success === true) return;
	state.loading = false;
	state.view = 'form';
	state.accountNotFound = true;
	state.message = result?.message || 'Не вдалося розпочати вхід, спробуйте ще раз';
};
