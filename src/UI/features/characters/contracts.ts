/** DTO-контракти feature персонажів. Тут немає UI-стану чи side effects. */
export type NumericCharacterValue = number | { value?: number } | null | undefined;

export type CharacterHairData = {
	style?: NumericCharacterValue;
	color?: NumericCharacterValue;
	highlight?: NumericCharacterValue;
	eyebrowStyle?: NumericCharacterValue;
	eyebrowColor?: NumericCharacterValue;
	beardStyle?: NumericCharacterValue;
	beardColor?: NumericCharacterValue;
	beardOpacity?: NumericCharacterValue;
};

export type CharacterFaceData = {
	headBlend?: Record<string, NumericCharacterValue>;
	features?: Record<string, NumericCharacterValue>;
	eyeColor?: NumericCharacterValue;
};

export type CharacterData = {
	name?: {
		firstName?: string;
		birthSurname?: string;
		currentSurname?: string;
		surnameOrigin?: number;
	};
	model?: {
		id?: string;
		gender?: number;
	};
	appearance?: {
		face?: CharacterFaceData;
		hair?: CharacterHairData;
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

export type CharacterSelectionPayload = {
	status?: 'empty' | 'draft' | 'ready';
	character?: CharacterSummary | null;
	draft?: CharacterDraftSummary | null;
};

export type CharacterMessage = {
	action?: string;
	data?: CharacterSelectionPayload & { message?: string };
	result?: {
		action?: string;
		success?: boolean;
		message?: string;
		data?: CharacterSelectionPayload & { code?: string };
	};
};
