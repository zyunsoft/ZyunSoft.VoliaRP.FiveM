import { sendServerRequest } from '../../shared/transport/request_client';

type AuthorizationMessage = {
	action?: string;
	data?: Record<string, unknown>;
	result?: Record<string, unknown>;
};

export type AuthorizationUiState = {
	view: 'checking' | 'form' | 'accountNotFound' | 'pending' | 'twoFactorAuthentication' | 'sessionTerminated';
	message: string;
	error: boolean;
	accountNotFound: boolean;
	retryAvailable: boolean;
	loading: boolean;
	nickname: string;
	authorizationUrl: string;
	twoFactorAuthenticationCode: string;
	twoFactorAuthenticationRemainingAttempts: number | null;
	twoFactorAuthenticationLocked: boolean;
	sessionTerminatedLocked: boolean;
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
	data?: Record<string, unknown>;
};

const isMissingAuthorizationSession = (result?: RequestResult): boolean => {
	const code = typeof result?.data?.code === 'string' ? result.data.code : '';

	return code === 'authorization_session_not_found'
		|| code === 'authorization_session_invalid'
		|| code === 'authorization_session_terminated';
};

const showSessionTerminated = (state: AuthorizationUiState): void => {
	state.sessionTerminatedLocked = true;
	state.view = 'sessionTerminated';
	state.loading = false;
	state.error = true;
	state.retryAvailable = true;
	state.authorizationUrl = '';
	state.twoFactorAuthenticationCode = '';
	state.twoFactorAuthenticationRemainingAttempts = null;
	state.twoFactorAuthenticationLocked = false;
	state.message = 'Сесію авторизації завершено. Авторизуйтеся знову, щоб продовжити.';
};

export const createAuthorizationUiState = (): AuthorizationUiState => ({
	view: 'checking',
	message: 'Перевіряємо збережений вхід…',
	error: false,
	accountNotFound: false,
	retryAvailable: false,
	loading: false,
	nickname: '',
	authorizationUrl: '',
	twoFactorAuthenticationCode: '',
	twoFactorAuthenticationRemainingAttempts: null,
	twoFactorAuthenticationLocked: false,
	sessionTerminatedLocked: false,
});

export const applyAuthorizationPlayerState = (state: AuthorizationUiState, playerState: AuthorizationPlayerState | null): void => {
	if (state.sessionTerminatedLocked) return;

	if (playerState?.lifecycle === 'authenticating' && playerState.authorization === 'two_factor_required') {
		state.view = 'twoFactorAuthentication';
		state.message = 'Введіть код із застосунку-автентифікатора';
		state.error = false;
		return;
	}

	if (playerState?.lifecycle !== 'guest') return;

	state.retryAvailable = false;
	if (playerState.authorization === 'session_terminated') {
		showSessionTerminated(state);
		return;
	}

	if (playerState.authorization === 'pending') {
		state.view = 'pending';
		state.error = false;
		return;
	}

	if (playerState.authorization === 'required') {
		state.view = 'checking';
		state.authorizationUrl = '';
		state.message = 'Перевіряємо збережений вхід…';
		state.error = false;
		return;
	}

	if (playerState.authorization === 'denied' && playerState.authorizationFailure === 'none') {
		state.view = 'accountNotFound';
		state.accountNotFound = true;
		state.authorizationUrl = '';
		state.loading = false;
		state.message = 'Не знайдено прив’язаний обліковий запис. Введіть nickname або створіть новий.';
		state.error = true;
		return;
	}

	state.view = 'form';
	switch (playerState.authorizationFailure) {
		case 'cancelled':
			state.message = 'Ви скасували вхід, спробуйте ще раз, коли будете готові';
			state.error = true;
			state.authorizationUrl = '';
			state.retryAvailable = true;
			break;
		case 'expired':
			state.message = 'Посилання на вхід більше не дійсне, створіть нове';
			state.error = true;
			state.authorizationUrl = '';
			state.retryAvailable = true;
			break;
		case 'failed':
			state.message = 'Не вдалося завершити вхід, спробуйте ще раз';
			state.error = true;
			state.authorizationUrl = '';
			state.retryAvailable = true;
			break;
		default:
			if (playerState.authorization === 'required') state.message = 'Увійдіть, щоб продовжити гру';
	}
};

export const handleAuthorizationMessage = (state: AuthorizationUiState, message: AuthorizationMessage): boolean => {
	if (state.sessionTerminatedLocked) {
		return true;
	}

	switch (message.action) {
		case 'authorizationFlowStarted':
			state.view = 'pending';
			state.accountNotFound = false;
			state.retryAvailable = false;
			state.authorizationUrl = typeof message.data?.authorizationUrl === 'string' ? message.data.authorizationUrl : '';
			state.message = 'Відкрийте сторінку у браузері та підтвердіть вхід';
			state.error = false;
			return true;
		case 'authorizationSessionCleared':
			showSessionTerminated(state);
			return true;
		case 'authorizationTwoFactorRequired':
			state.view = 'twoFactorAuthentication';
			state.loading = false;
			state.twoFactorAuthenticationCode = '';
			state.twoFactorAuthenticationRemainingAttempts =
				typeof message.data?.remainingAttempts === 'number' ? message.data.remainingAttempts : null;
			state.twoFactorAuthenticationLocked = message.data?.status === 'locked';
			state.message = state.twoFactorAuthenticationLocked
				? 'Кількість спроб вичерпано. З’єднання із сервером буде завершено.'
				: 'Введіть код із застосунку-автентифікатора';
			state.error = state.twoFactorAuthenticationLocked;
			return true;
		case 'authorizationFailed':
			state.view = 'form';
			state.loading = false;
			state.message = 'Вхід не завершено, спробуйте ще раз';
			state.error = true;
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
		state.error = true;
		return;
	}
	state.loading = true;
	state.error = false;
	await sendServerRequest('authorization.startByNickname', { nickname: state.nickname });
};

export const startAuthorizationRegistration = async (state: AuthorizationUiState): Promise<void> => {
	state.loading = true;
	state.error = false;
	await sendServerRequest('authorization.startRegistration');
};

export const retryAuthorization = async (state: AuthorizationUiState): Promise<void> => {
	state.sessionTerminatedLocked = false;
	state.loading = true;
	state.accountNotFound = false;
	state.retryAvailable = false;
	state.error = false;
	await sendServerRequest('authorization.startByIdentifiers');
};

export const verifyTwoFactorAuthentication = async (state: AuthorizationUiState): Promise<void> => {
	if (!/^\d{6}$/.test(state.twoFactorAuthenticationCode)) {
		state.message = 'Введіть шестизначний код';
		state.error = true;
		return;
	}

	state.loading = true;
	state.error = false;
	await sendServerRequest('authorization.verifyTwoFactorAuthentication', {
		code: state.twoFactorAuthenticationCode,
	});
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
	if (isMissingAuthorizationSession(result)) {
		showSessionTerminated(state);
		return;
	}

	if (result?.action === 'authorization.verifyTwoFactorAuthentication') {
		state.loading = false;
		state.twoFactorAuthenticationCode = '';
		if (typeof result.data?.remainingAttempts === 'number') {
			state.twoFactorAuthenticationRemainingAttempts = result.data.remainingAttempts;
		}
		if (result.data?.status === 'locked') {
			state.twoFactorAuthenticationLocked = true;
			state.message = 'Кількість спроб вичерпано. З’єднання із сервером буде завершено.';
			state.error = true;
			return;
		}
		if (result.success === true) {
			state.view = 'checking';
			state.message = 'Двоетапну перевірку пройдено';
			state.error = false;
			return;
		}
		state.message = result.message || 'Код не підходить';
		state.error = true;
		return;
	}

	if (result?.action === 'authorization.resumeSession') {
		if (result.success === true) {
			state.loading = false;
			state.error = false;
			return;
		}

		// Bootstrap автоматично запускає новий flow. Не показуємо форму
		// між перевіркою збереженої сесії та новою авторизацією.
		state.view = 'checking';
		state.loading = true;
		state.message = 'Збережений вхід недійсний. Готуємо нову авторизацію…';
		state.error = true;
		return;
	}

	if (result?.success === true) return;
	state.loading = false;
	const accountNotFound = result?.data?.code === 'authorization_user_not_found'
		|| result?.data?.code === 'authorization_identifiers_not_linked';
	state.view = accountNotFound ? 'accountNotFound' : 'form';
	state.accountNotFound = accountNotFound;
	state.authorizationUrl = '';
	state.retryAvailable = !accountNotFound;
	state.message = result?.message || 'Не вдалося розпочати вхід, спробуйте ще раз';
	state.error = true;
};
