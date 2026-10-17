export interface UiScreenDefinition {
	id: string;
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
	private readonly definitions = new Map<string, UiScreenDefinition>();

	private readonly listeners = new Set<ScreenListener>();

	private activeScreen: UiScreenDefinition | null = null;

	private actionPendingState = false;

	private activeScreenData: unknown;

	register(definition: UiScreenDefinition): void {
		if (this.definitions.has(definition.id)) {
			throw new Error(`UI screen '${definition.id}' is already registered.`);
		}

		this.definitions.set(definition.id, definition);
	}

	private activateFromServer(id: string, state?: unknown): void {
		const definition = this.definitions.get(id);
		if (definition === undefined) {
			throw new Error(`UI screen '${id}' is not registered.`);
		}
		if (this.activeScreen?.id !== id) {
			this.closeActiveScreen();
		}
		this.actionPendingState = false;
		this.activeScreenData = state;

		try {
			definition.onState?.(state);
		} catch (error: unknown) {
			console.error(`Failed to apply state for UI screen '${id}'.`, error);
		}
		this.activeScreen = definition;
		this.notify();
	}

	applyServerState(state: unknown): void {
		if (state === null || state === undefined) {
			this.deactivateFromServer();
			return;
		}

		if (typeof state !== 'object' || !('id' in state) || typeof state.id !== 'string') {
			throw new TypeError('Server UI state must contain a screen id.');
		}

		this.activateFromServer(state.id, 'data' in state ? state.data : undefined);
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
