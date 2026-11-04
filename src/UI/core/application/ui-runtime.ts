import { UiHudLayout } from './ui-hud-layout';
import { UiFocusManager } from '../ui-focus-manager';
import Alpine from 'alpinejs';
import { uiContracts, type NuiMessage } from '../ui-contracts';
import type { UiApplication } from './ui-application';
import { UiModuleScope } from '../ui-module-scope';

/** Owns DOM mounting and the application connection to FiveM. */
export class UiRuntime {
	private readonly scope: UiModuleScope;
	private screenVisible: boolean;
	private paused = false;
	private renderedId: string | null = null;
	private renderedTemplate: string | null = null;
	private latestInteractionRevision = 0;
	private interactionQueue: Promise<void> = Promise.resolve();
	private interactionRetry: ReturnType<typeof setTimeout> | undefined;
	private screenMessage: NuiMessage | null = null;
	private failedRevision: number | undefined;
	private lastScreenRevision = -1;
	private acknowledgement = 0;
	private disposed = false;
	private connected = false;
	private lastInteraction = '';
	private bootFailed = false;
	private recoveryFocus = false;
	private recoveryNotification: string | null = null;
	private readonly sessionId = crypto.randomUUID();

	constructor(
		private readonly application: UiApplication,
		private readonly host: HTMLElement,
		private readonly screenHost: HTMLElement,
	) {
		this.scope = new UiModuleScope((message) => this.application.notifications.error(message, { title: 'Інтерфейс' }));
		const bridge = application.bridge;
		window.addEventListener('pagehide', () => this.destroy(), { once: true, signal: this.scope.controller.signal });
		document.addEventListener('visibilitychange', () => this.syncInteraction(), { signal: this.scope.controller.signal });
		this.screenVisible = !bridge.isGame;
		this.scope.own(bridge.on('ui:screen', (message) => this.applyScreen(message)));
		this.scope.own(
			bridge.on('ui:pause-state', (message) => {
				this.paused = message.active === true;
				this.syncVisibility();
			}),
		);
		this.scope.own(
			bridge.on('ui:overlay-close', (message) => {
				const payload = message.payload as { id?: unknown } | null;
				if (typeof payload?.id === 'string') application.overlays.closeByDefinition(payload.id);
			}),
		);
		this.scope.own(bridge.on('ui:hud', (message) => application.hud.update(message.payload)));
		this.scope.own(application.hud.subscribe(() => this.syncInteraction()));
		this.scope.own(
			bridge.on('ui:overlay-toggle', (message) => {
				const payload = message.payload;
				if (typeof payload === 'object' && payload !== null && 'id' in payload && typeof payload.id === 'string')
					application.overlays.toggle(payload.id);
			}),
		);
		this.scope.own(
			bridge.on('ui:notification', (message) => {
				const value = message.payload as { type?: unknown; title?: unknown; message?: unknown; retryScreen?: unknown } | null;
				if (typeof value !== 'object' || value === null || typeof value.message !== 'string' || value.message.trim() === '') return;
				const type = value.type === 'error' || value.type === 'warning' || value.type === 'success' ? value.type : 'info';
				application.notifications.push({
					type,
					message: value.message,
					...(typeof value.title === 'string' ? { title: value.title } : {}),
					...(typeof value.retryScreen === 'string'
						? {
								action: {
									key: `screen-retry:${value.retryScreen}`,
									label: 'Спробувати знову',
									run: async () => {
										if (application.screens.current?.id === value.retryScreen)
											await bridge.post('ui-screen-retry', { screenId: value.retryScreen, sessionId: this.sessionId });
									},
								},
							}
						: {}),
				});
			}),
		);
		this.scope.own(
			application.screens.subscribe((screen) => {
				const id = screen?.id ?? null;
				const template = screen?.template ?? null;
				if (this.renderedId === id && this.renderedTemplate === template) return;
				Alpine.destroyTree(screenHost);
				screenHost.replaceChildren();
				if (template !== null) {
					screenHost.innerHTML = template;
					Alpine.initTree(screenHost);
				}
				this.renderedId = id;
				this.renderedTemplate = template;
			}),
		);
		this.scope.own(application.overlays.subscribe(() => this.syncInteraction()));
		const focus = new UiFocusManager(host, application.screens, application.overlays, application.keyboard);
		this.scope.own(() => focus.destroy());
		// Preview uses the same binding definitions; FiveM owns bindings inside the game.
		if (!bridge.isGame) {
			for (const binding of uiContracts.keyBindings) {
				if (binding.overlay === undefined) continue;
				this.scope.own(
					application.keyboard.subscribe(binding.key, () => application.overlays.toggle(binding.overlay), {
						when: () =>
							application.screens.current?.id === binding.screen &&
							(application.overlays.current === null || application.overlays.current.definitionId === binding.overlay),
					}),
				);
			}
			application.screens.applyServerState({ id: 'game', data: {} });
			application.hud.update({
				visible: true,
				radarLayout: {
					left: 0.05,
					top: 0.774,
					right: 0.191,
					bottom: 0.95,
					width: 0.141,
					height: 0.176,
					mode: 'normal',
				},
			});
		}
		const layout = new UiHudLayout(host, application.hud);
		this.scope.own(() => layout.destroy());
		this.syncVisibility();
	}

	async start(): Promise<void> {
		this.bootFailed = false;
		this.recoveryFocus = false;
		this.application.bridge.start();
		this.application.initialize();
		const response = await this.application.bridge.post('ui-ready', {
			version: uiContracts.version,
			sessionId: this.sessionId,
			screenIds: this.application.screens.registeredIds,
		});
		if (this.disposed) return;
		this.connected = true;
		this.lastInteraction = '';
		if (response.ok === false) {
			this.bootFailed = true;
			this.showError(response.error ?? 'Несумісна версія інтерфейсу');
			void this.application.bridge.post('ui-screen-error', {
				sessionId: this.sessionId,
				bootFailure: true,
				fallbackDisplayed: true,
				error: response.error,
			});
		} else this.syncInteraction();
	}

	private syncInteraction(): void {
		if (!this.connected || this.disposed) return;
		const screen = this.application.screens.current;
		const state = {
			...this.application.interactionState,
			sessionId: this.sessionId,
			gameplayHudVisible:
				this.screenVisible &&
				!document.hidden &&
				!this.paused &&
				screen !== null &&
				uiContracts.screens[screen.id].gameplayHud &&
				this.application.hud.snapshot().visible &&
				this.application.overlays.runtimeState.hudVisibility === 'all',
		};
		if (this.recoveryFocus) {
			state.focus = true;
			state.hideRadar = true;
		}
		const serialized = JSON.stringify(state);
		if (serialized === this.lastInteraction) return;
		this.lastInteraction = serialized;
		const revision = ++this.latestInteractionRevision;
		clearTimeout(this.interactionRetry);
		this.interactionRetry = undefined;
		this.queueInteraction(revision, state);
	}

	private queueInteraction(revision: number, state: object, retryDelay = 500): void {
		this.interactionQueue = this.interactionQueue.then(async () => {
			if (this.disposed || revision !== this.latestInteractionRevision) return;
			let failed = false;
			try {
				const response = await this.application.bridge.post('ui-interaction-state', state, this.scope.controller.signal);
				failed = response.transportFailure === true;
			} catch (error) {
				console.error('Не вдалося доставити стан введення UI.', error);
				failed = true;
			}
			if (!failed || this.disposed || revision !== this.latestInteractionRevision) return;
			// Focus/HUD snapshots are idempotent. Retry only the latest revision;
			// a lost close acknowledgement must not leave gameplay controls locked.
			this.interactionRetry = setTimeout(() => {
				this.interactionRetry = undefined;
				this.queueInteraction(revision, state, Math.min(retryDelay * 2, 5000));
			}, retryDelay);
		});
	}

	private syncVisibility(): void {
		this.host.style.visibility = this.screenVisible && !this.paused ? 'visible' : 'hidden';
		this.syncInteraction();
	}

	private async applyScreen(message: NuiMessage): Promise<void> {
		if (message.revision !== undefined) {
			if (message.revision < this.lastScreenRevision) return;
			this.lastScreenRevision = message.revision;
		}
		this.screenMessage = message;
		this.screenVisible = message.visible !== false;
		this.syncVisibility();
		if (this.bootFailed) return;
		if (message.revision !== undefined && message.revision === this.failedRevision) return;
		const payload = message.payload;
		const id = typeof payload === 'object' && payload !== null && 'id' in payload ? payload.id : null;
		try {
			const activation = this.application.screens.applyServerState(payload);
			if (activation) await activation;
			if (this.disposed || this.screenMessage !== message) return;
			this.failedRevision = undefined;
			this.recoveryFocus = false;
			this.clearRecoveryNotification();
			this.syncInteraction();
			cancelAnimationFrame(this.acknowledgement);
			this.acknowledgement = requestAnimationFrame(() => {
				this.acknowledgement = requestAnimationFrame(() => {
					if (this.scope.controller.signal.aborted || this.screenMessage !== message || typeof id !== 'string') return;
					void this.application.bridge.post('ui-screen-displayed', { screenId: id, revision: message.revision, sessionId: this.sessionId });
				});
			});
		} catch (error: unknown) {
			if (this.disposed || this.screenMessage !== message) return;
			this.failedRevision = message.revision;
			this.showError(error instanceof Error ? error.message : String(error));
			void this.application.bridge.post('ui-screen-error', {
				screenId: id,
				revision: message.revision,
				error: String(error),
				fallbackDisplayed: true,
				sessionId: this.sessionId,
			});
		}
	}

	private showError(message: string): void {
		this.recoveryFocus = true;
		this.syncInteraction();
		this.application.overlays.closeAll();
		this.clearRecoveryNotification();
		let notificationId = '';
		notificationId = this.application.notifications.error(`Не вдалося відкрити інтерфейс: ${message}`, {
			title: 'Інтерфейс',
			durationMs: 0,
			action: {
				key: 'interface-recovery',
				label: 'Спробувати знову',
				run: () => {
					this.application.notifications.dismiss(notificationId);
					this.recoveryNotification = null;
					this.failedRevision = undefined;
					this.renderedId = null;
					this.renderedTemplate = null;
					if (this.bootFailed) void this.start();
					else if (this.screenMessage !== null) this.applyScreen(this.screenMessage);
					else void this.start();
				},
			},
		});
		this.recoveryNotification = notificationId;
	}

	private clearRecoveryNotification(): void {
		if (this.recoveryNotification === null) return;
		this.application.notifications.dismiss(this.recoveryNotification);
		this.recoveryNotification = null;
	}

	destroy(): void {
		if (this.disposed) return;
		this.disposed = true;
		this.latestInteractionRevision++;
		clearTimeout(this.interactionRetry);
		cancelAnimationFrame(this.acknowledgement);
		this.scope.destroy();
		Alpine.destroyTree(this.host);
		this.application.destroy();
		if (this.connected) {
			void this.application.bridge
				.post('ui-interaction-state', { focus: false, hideRadar: false, sessionId: this.sessionId })
				.finally(() => this.application.bridge.destroy());
		} else this.application.bridge.destroy();
	}
}
