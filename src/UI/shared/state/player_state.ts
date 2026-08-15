import { subscribeNuiMessages } from '../transport/nui_messages';

export type PlayerState = {
	readonly source: number;
	readonly revision: number;
	readonly sessionGeneration: number;
	readonly lifecycle: string;
	readonly authorization: string;
	readonly authorizationFailure?: string;
	readonly character: {
		readonly status: string;
		readonly draftId?: number | null;
		readonly draftVersion?: number | null;
		readonly gender?: number | null;
	};
};

type PlayerStateListener = (state: PlayerState) => void;

const listeners = new Set<PlayerStateListener>();
let currentState: PlayerState | null = null;
let unsubscribeNuiMessages: (() => void) | null = null;

const isPlayerState = (value: unknown): value is PlayerState => {
	if (typeof value !== 'object' || value === null) return false;
	const state = value as Partial<PlayerState>;
	return (
		typeof state.source === 'number' &&
		typeof state.revision === 'number' &&
		typeof state.sessionGeneration === 'number' &&
		typeof state.lifecycle === 'string' &&
		typeof state.authorization === 'string' &&
		typeof state.character === 'object' &&
		state.character !== null &&
		typeof state.character.status === 'string'
	);
};

const acceptSnapshot = (state: PlayerState): boolean => {
	if (currentState !== null) {
		if (state.sessionGeneration < currentState.sessionGeneration) return false;
		if (state.sessionGeneration === currentState.sessionGeneration && state.revision <= currentState.revision) return false;
	}
	currentState = Object.freeze({
		...state,
		character: Object.freeze({ ...state.character }),
	});
	return true;
};

const start = (): void => {
	if (unsubscribeNuiMessages !== null) return;
	unsubscribeNuiMessages = subscribeNuiMessages((message) => {
		if (message.action !== 'playerStateChanged' || !isPlayerState(message.state)) return;
		if (!acceptSnapshot(message.state)) return;
		for (const listener of [...listeners]) listener(currentState!);
	});
};

const stop = (): void => {
	if (listeners.size > 0) return;
	unsubscribeNuiMessages?.();
	unsubscribeNuiMessages = null;
};

/** Підписка лише на нові revision canonical player state. */
export const subscribePlayerState = (listener: PlayerStateListener): (() => void) => {
	listeners.add(listener);
	start();
	if (currentState !== null) listener(currentState);

	let active = true;
	return () => {
		if (!active) return;
		active = false;
		listeners.delete(listener);
		stop();
	};
};
