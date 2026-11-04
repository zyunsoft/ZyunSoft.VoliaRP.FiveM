import contracts from '../../../txData/server/resources/volia/shared/ui/contracts.json';

export const uiContracts = contracts;
export type UiScreenId = keyof typeof contracts.screens;
export const isUiScreenId = (id: unknown): id is UiScreenId => typeof id === 'string' && Object.hasOwn(contracts.screens, id);

export interface NuiMessage {
	type: string;
	payload?: unknown;
	visible?: boolean;
	active?: boolean;
	revision?: number;
}
export interface NuiResponse {
	ok?: boolean;
	pending?: boolean;
	operationId?: string;
	transportFailure?: boolean;
	unknown?: boolean;
	error?: string;
	errorCode?: string;
	cancelled?: boolean;
	cooldown?: boolean;
}
