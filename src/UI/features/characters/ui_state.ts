import { sendServerRequest } from '../../shared/transport/request_client';

export type CharacterData = {
	name?: {
		firstName?: string;
		currentSurname?: string;
	};
	model?: {
		id?: string;
		gender?: number;
	};
};

export type CharacterSummary = {
	id: number;
	data: CharacterData;
};

export type CharacterDraftSummary = {
	id: number;
	characterId?: number | null;
	data: CharacterData;
	version: number;
	expiresAt?: string;
};

type CharacterSelectionPayload = {
	status?: 'empty' | 'draft' | 'ready';
	character?: CharacterSummary | null;
	draft?: CharacterDraftSummary | null;
};

type CharacterMessage = {
	action?: string;
	data?: CharacterSelectionPayload;
	result?: {
		action?: string;
		success?: boolean;
		message?: string;
		data?: CharacterSelectionPayload;
	};
};

export type CharacterSelectionUiState = {
	status: 'loading' | 'empty' | 'draft' | 'ready' | 'error';
	character: CharacterSummary | null;
	draft: CharacterDraftSummary | null;
	message: string;
	error: boolean;
	loading: boolean;
	gender: number | null;
};

export const createCharacterSelectionUiState = (): CharacterSelectionUiState => ({
	status: 'loading',
	character: null,
	draft: null,
	message: 'Перевіряємо стан персонажа…',
	error: false,
	loading: true,
	gender: null,
});

export const handleCharacterMessage = (
	state: CharacterSelectionUiState,
	message: CharacterMessage,
): boolean => {
	if (message.action === 'characterSelectionChanged') {
		applySelection(state, message.data);
		return true;
	}

	if (message.action !== 'requestResult' || !message.result?.action?.startsWith('character.')) return false;
	const result = message.result;
	if (result.success === true) {
		state.loading = false;
		state.error = false;
		if (result.data) applySelection(state, result.data);
		return true;
	}

	state.loading = false;
	state.status = 'error';
	state.error = true;
	state.message = result.message || 'Не вдалося отримати стан персонажа';
	return true;
};

export const requestCharacterSelection = async (): Promise<void> => {
	await sendServerRequest('character.getSelection');
};

export const startCharacterDraft = async (state: CharacterSelectionUiState, gender?: number): Promise<void> => {
	if (gender !== 1 && gender !== 2) {
		state.error = true;
		state.message = 'Оберіть стать персонажа';
		return;
	}
	state.gender = gender;
	state.loading = true;
	state.error = false;
	state.message = 'Готуємо редактор персонажа…';
	await sendServerRequest('character.startDraft', { gender });
};

export const restartCharacterDraft = async (state: CharacterSelectionUiState): Promise<void> => {
	state.loading = true;
	state.error = false;
	state.message = 'Повертаємося до вибору статі…';
	await sendServerRequest('character.restartDraft');
};

export const selectCharacter = async (state: CharacterSelectionUiState): Promise<void> => {
	if (!state.character) return;
	state.loading = true;
	state.error = false;
	await sendServerRequest('character.select', { characterId: state.character.id });
};

const applySelection = (state: CharacterSelectionUiState, payload?: CharacterSelectionPayload): void => {
	const status = payload?.status;
	state.status = status === 'empty' || status === 'draft' || status === 'ready' ? status : 'error';
	state.character = payload?.character ?? null;
	state.draft = payload?.draft ?? null;
	state.gender = payload?.draft?.data.model?.gender ?? payload?.character?.data.model?.gender ?? null;
	state.loading = false;
	state.error = state.status === 'error';
	state.message = state.error
		? 'Не вдалося отримати стан персонажа'
		: state.status === 'draft'
			? ''
		: state.status === 'ready'
			? 'Персонаж готовий до гри'
			: '';
};
