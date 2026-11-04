import { UiModuleScope } from './ui-module-scope';
import { isUiScreenId, type UiScreenId } from './ui-contracts';

export interface UiScreenLifecycle {
	readonly signal: AbortSignal;
	own(dispose: () => void): void;
	isCurrent(): boolean;
}

export interface UiScreenDefinition {
	id: UiScreenId;
	template: string;
	title?: string;
	onActivate?: (lifecycle: UiScreenLifecycle) => void | Promise<void>;
	onState?: (state: unknown, lifecycle: UiScreenLifecycle) => void;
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
	private activeAction: object | null = null;

	private activeScreenData: unknown;
	private pageScope: UiModuleScope | null = null;
	private lifecycle: UiScreenLifecycle | null = null;
	private activating: Promise<void> | null = null;
	get signal(): AbortSignal | undefined {
		return this.pageScope?.controller.signal;
	}

	private errorHandler: ((message: string) => void) | null = null;

	register(definition: UiScreenDefinition): () => void {
		if (!isUiScreenId(definition.id)) throw new Error(`Невідомий контракт екрана UI '${definition.id}'.`);
		if (this.definitions.has(definition.id)) {
			throw new Error(`Екран UI '${definition.id}' уже зареєстровано.`);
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

	private activateFromServer(id: UiScreenId, state?: unknown): void | Promise<void> {
		const definition = this.definitions.get(id);
		if (definition === undefined) {
			throw new Error(`Екран UI '${id}' не зареєстровано.`);
		}
		const entering = this.activeScreen !== definition;
		if (entering) {
			this.closeActiveScreen();
			this.actionPendingState = false;
		}
		this.activeScreenData = state;
		this.activeScreen = definition;
		if (entering) {
			const scope = new UiModuleScope((message) => this.errorHandler?.(message));
			this.pageScope = scope;
			this.lifecycle = {
				signal: scope.controller.signal,
				own: (dispose) => {
					scope.own(dispose);
				},
				isCurrent: () => this.pageScope === scope && !scope.controller.signal.aborted,
			};
		}
		const lifecycle = this.lifecycle!;
		const finish = () => {
			if (!lifecycle.isCurrent()) return;
			definition.onState?.(this.activeScreenData, lifecycle);
			this.notify();
		};
		try {
			if (!entering && this.activating) return this.activating;
			const activation = entering ? definition.onActivate?.(lifecycle) : undefined;
			if (activation) {
				let aborted!: () => void;
				const cancelled = new Promise<void>((resolve) => {
					aborted = () => resolve();
					if (lifecycle.signal.aborted) aborted();
					else lifecycle.signal.addEventListener('abort', aborted, { once: true });
				});
				const pending = Promise.race([activation, cancelled])
					.then(finish)
					.catch((error) => {
						if (!lifecycle.isCurrent()) return;
						this.deactivateFromServer();
						throw error;
					})
					.finally(() => {
						lifecycle.signal.removeEventListener('abort', aborted);
						if (this.activating === pending) this.activating = null;
					});
				this.activating = pending;
				return pending;
			}
			finish();
		} catch (error) {
			if (!lifecycle.isCurrent()) return;
			this.deactivateFromServer();
			throw error;
		}
	}

	applyServerState(state: unknown): void | Promise<void> {
		if (state === null || state === undefined) {
			this.deactivateFromServer();
			return;
		}

		if (typeof state !== 'object' || !('id' in state) || !isUiScreenId(state.id)) {
			throw new TypeError('Стан UI від сервера має містити ідентифікатор екрана.');
		}

		if (!('data' in state) || typeof state.data !== 'object' || state.data === null || Array.isArray(state.data))
			throw new TypeError('Дані екрана мають бути об’єктом.');
		return this.activateFromServer(state.id, state.data);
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

	beginAction(): (() => void) | null {
		if (this.activeScreen === null || this.actionPendingState) return null;
		const token = {};
		const scope = this.pageScope;
		this.activeAction = token;
		this.actionPendingState = true;
		this.notify();
		return () => {
			if (this.activeAction !== token || this.pageScope !== scope) return;
			this.activeAction = null;
			this.actionPendingState = false;
			this.notify();
		};
	}

	private closeActiveScreen(): void {
		const scope = this.pageScope;
		this.activeAction = null;
		this.activating = null;
		this.pageScope = null;
		this.lifecycle = null;
		scope?.destroy();
		try {
			this.activeScreen?.onClose?.();
		} catch (error: unknown) {
			console.error(`Не вдалося закрити екран UI '${this.activeScreen?.id ?? 'немає'}'.`, error);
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
