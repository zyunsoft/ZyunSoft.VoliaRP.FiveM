import { isUiScreenId, type UiScreenId } from './ui-contracts';

export interface UiScreenDefinition {
	id: UiScreenId;
	template: string;
	onState?: (state: unknown) => void;
	onClose?: () => void;
}

export interface UiScreenState extends UiScreenDefinition {
	actionPending: boolean;
	data: unknown;
}

type ScreenListener = (screen: UiScreenState | null) => void;

export class UiScreenManager {
	private readonly definitions = new Map<UiScreenId, UiScreenDefinition>();

	private readonly listeners = new Set<ScreenListener>();

	private activeScreen: UiScreenDefinition | null = null;

	private actionPendingState = false;

	private activeScreenData: unknown;

	private errorHandler: ((message: string) => void) | null = null;

	register(definition: UiScreenDefinition): () => void {
		if (!isUiScreenId(definition.id)) throw new Error(`Unknown UI screen contract '${definition.id}'.`);
		if (this.definitions.has(definition.id)) {
			throw new Error(`UI screen '${definition.id}' is already registered.`);
		}

		this.definitions.set(definition.id, definition);
		return () => {
			if (this.definitions.get(definition.id) !== definition) return;
			if (this.activeScreen === definition) this.deactivateFromServer();
			this.definitions.delete(definition.id);
		};
	}

	get registeredIds(): readonly UiScreenId[] {
		return [...this.definitions.keys()];
	}

	onError(handler: (message: string) => void): () => void {
		this.errorHandler = handler;
		return () => {
			if (this.errorHandler === handler) this.errorHandler = null;
		};
	}

	private activateFromServer(id: UiScreenId, state?: unknown): void {
		const definition = this.definitions.get(id);
		if (definition === undefined) {
			throw new Error(`UI screen '${id}' is not registered.`);
		}
		if (this.activeScreen?.id !== id) {
			this.closeActiveScreen();
		}
		this.actionPendingState = false;
		this.activeScreenData = state;

		this.activeScreen = definition;
		definition.onState?.(state);
		this.notify();
	}

	applyServerState(state: unknown): void {
		if (state === null || state === undefined) {
			this.deactivateFromServer();
			return;
		}

		if (typeof state !== 'object' || !('id' in state) || !isUiScreenId(state.id)) {
			throw new TypeError('Server UI state must contain a screen id.');
		}

		if (!('data' in state) || typeof state.data !== 'object' || state.data === null || Array.isArray(state.data))
			throw new TypeError('Screen data must be an object.');
		this.activateFromServer(state.id, state.data);
	}

	private deactivateFromServer(): void {
		if (this.activeScreen === null) {
			return;
		}

		this.closeActiveScreen();
		this.actionPendingState = false;
		this.activeScreen = null;
		this.activeScreenData = undefined;
		this.notify();
	}

	beginAction(): boolean {
		if (this.activeScreen === null || this.actionPendingState) {
			return false;
		}

		this.actionPendingState = true;
		this.notify();
		return true;
	}

	finishAction(): void {
		if (!this.actionPendingState) {
			return;
		}

		this.actionPendingState = false;
		this.notify();
	}

	private closeActiveScreen(): void {
		try {
			this.activeScreen?.onClose?.();
		} catch (error: unknown) {
			console.error(`Failed to close UI screen '${this.activeScreen?.id ?? 'none'}'.`, error);
			this.errorHandler?.('Не вдалося завершити поточний екран інтерфейсу.');
		}
	}

	get current(): UiScreenState | null {
		return this.activeScreen === null
			? null
			: { ...this.activeScreen, actionPending: this.actionPendingState, data: this.activeScreenData };
	}

	get actionPending(): boolean {
		return this.actionPendingState;
	}

	subscribe(listener: ScreenListener): () => void {
		this.listeners.add(listener);
		listener(this.current);

		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		for (const listener of this.listeners) {
			listener(this.current);
		}
	}
}
