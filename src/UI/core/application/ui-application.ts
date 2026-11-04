import { UiLoadingState, UiLoadingOverlayController } from '../ui-loading-state';
import { ContextMenuRegistry } from '../context-menu/registry';
import { createPlayerSettingsStore, type PlayerSettingsStore } from '../ui-player-settings';
import Alpine from 'alpinejs';

import { NuiBridge, type UiPageContext } from '../nui-bridge';
import { UiModuleScope } from '../ui-module-scope';
import { hudRegions } from '../ui-hud-component-manager';
import type { UiModule, UiModuleContext } from '../ui-module';
import { UiKeyboardManager } from '../ui-keyboard-manager';
import { UiHudComponentManager, type UiHudComponentDefinition } from '../ui-hud-component-manager';
import { UiHudManager, type HudState } from '../ui-hud-manager';
import { UiNotificationManager } from '../ui-notification-manager';
import { UiConfirmationManager } from '../ui-confirmation-manager';
import { UiOverlayManager, type UiHudVisibility } from '../ui-overlay-manager';
import { UiScreenManager } from '../ui-screen-manager';
import { uiContracts, type NuiResponse } from '../ui-contracts';
import confirmationTemplate from './confirmation.njk?template';

interface NotificationPalette {
	surface: string;
	accent: string;
	background: string;
	border: string;
}

const notificationPalettes: Record<string, NotificationPalette> = {
	info: {
		surface: 'rgb(12 31 47 / var(--ui-panel-opacity))',
		accent: '#7dd3fc',
		background: 'rgba(56, 189, 248, 0.15)',
		border: 'rgba(125, 211, 252, 0.5)',
	},
	success: {
		surface: 'rgb(10 39 30 / var(--ui-panel-opacity))',
		accent: '#6ee7b7',
		background: 'rgba(52, 211, 153, 0.16)',
		border: 'rgba(110, 231, 183, 0.5)',
	},
	warning: {
		surface: 'rgb(48 34 10 / var(--ui-panel-opacity))',
		accent: '#fbbf24',
		background: 'rgba(251, 191, 36, 0.16)',
		border: 'rgba(251, 191, 36, 0.55)',
	},
	error: {
		surface: 'rgb(49 15 25 / var(--ui-panel-opacity))',
		accent: '#fb7185',
		background: 'rgba(251, 113, 133, 0.17)',
		border: 'rgba(251, 113, 133, 0.6)',
	},
};

export class UiApplication {
	readonly contextMenus = new ContextMenuRegistry();
	readonly loading = new UiLoadingState();
	readonly settings: PlayerSettingsStore;
	private readonly unsubscribeSettings: () => void;
	readonly screens = new UiScreenManager();

	readonly hud = new UiHudManager();

	readonly hudComponents = new UiHudComponentManager();

	readonly overlays = new UiOverlayManager();

	readonly confirmations = new UiConfirmationManager(this.overlays, confirmationTemplate);

	readonly notifications = new UiNotificationManager();

	readonly keyboard = new UiKeyboardManager();

	private readonly modules = new Map<string, { module: UiModule; scope: UiModuleScope; context: UiModuleContext; initialized: boolean }>();
	private initialized = false;
	private disposed = false;
	private readonly unsubscribeScreen: () => void;

	private readonly unsubscribeEscape: () => void;

	private readonly unsubscribeScreenErrors: () => void;

	private readonly unsubscribeNuiErrors: () => void;
	private readonly unsubscribeResults: () => void;
	private readonly feedback = new Set<string>();
	private notifyResult(endpoint: string, response: NuiResponse): void {
		if (response.cancelled) return;
		const key = response.operationId ? `${response.operationId}:${response.pending ? 'pending' : 'finished'}` : undefined;
		if (key && this.feedback.has(key)) return;
		if (key) {
			this.feedback.add(key);
			if (this.feedback.size > 1024) this.feedback.delete(this.feedback.values().next().value!);
		}
		if (response.cooldown && response.ok === false) {
			this.notifications.warning('Зачекайте перед наступною дією.', { title: 'Дія недоступна' });
			return;
		}
		const title = (uiContracts.feedbackTitles as Record<string, string>)[endpoint];
		if (response.ok === false) {
			const message = response.error ?? 'Не вдалося виконати дію. Спробуйте ще раз.';
			if (response.pending) this.notifications.warning(message, { title });
			else this.notifications.error(message, { title: title ?? 'Помилка' });
		} else if (response.ok === true) {
			const message = (uiContracts.feedback as Record<string, string>)[endpoint];
			if (message) this.notifications.success(message, { title });
		}
	}

	private async post<T extends object = NuiResponse>(
		endpoint: string,
		payload?: unknown,
		signal?: AbortSignal,
		page?: UiPageContext,
		onOperationId?: (id: string) => void,
	): Promise<T & NuiResponse> {
		const response = await this.bridge.post<T>(endpoint, payload, signal, page, onOperationId);
		this.notifyResult(endpoint, response);
		return response;
	}

	constructor(
		modules: readonly UiModule[] = [],
		readonly bridge: NuiBridge = new NuiBridge(),
	) {
		this.settings = Alpine.reactive(createPlayerSettingsStore({ post: (...args) => this.post(...args) }, this.notifications));
		this.unsubscribeSettings = bridge.on('ui:user-settings', (message) => this.settings.applySnapshot(message.payload));
		this.unsubscribeScreen = this.screens.subscribe((screen) => this.overlays.setScreen(screen?.id ?? null));
		const reportError = (message: string): void => {
			this.notifications.error(message, { title: 'Інтерфейс' });
		};
		this.unsubscribeScreenErrors = this.screens.onError(reportError);
		this.unsubscribeNuiErrors = this.bridge.onError(reportError);
		this.unsubscribeResults = this.bridge.onOperationResult((endpoint, response) => this.notifyResult(endpoint, response));
		this.unsubscribeEscape = this.keyboard.subscribe('Escape', () => this.overlays.handleEscape(), {
			allowInteractiveElement: true,
		});

		try {
			for (const module of modules) this.registerModule(module);
		} catch (error: unknown) {
			this.destroy();
			throw error;
		}
	}

	registerModule(module: UiModule): void {
		if (this.disposed) throw new Error('Застосунок UI вже завершив роботу.');
		if (this.modules.has(module.id)) {
			throw new Error(`Модуль UI '${module.id}' уже зареєстровано.`);
		}

		const application = this;
		const scope = new UiModuleScope((message) => this.notifications.error(message, { title: 'Інтерфейс' }));
		const own = <T extends () => void>(dispose: T): T => scope.own(dispose);
		const screens = this.screens;
		const pageIds = new Set<string>();
		try {
			const context: UiModuleContext = {
				scope,
				settings: this.settings,
				contextMenus: {
					registerPolicy: (id, policy) => own(this.contextMenus.registerPolicy(id, policy)),
					available: (context) => this.contextMenus.available(context),
					invalidate: () => this.contextMenus.invalidate(),
					registerMenu: (definition) => own(this.contextMenus.registerMenu(definition)),
					register: (definition) => own(this.contextMenus.register(definition)),
					subscribe: (listener) => own(this.contextMenus.subscribe(listener)),
					menu: (id) => this.contextMenus.menu(id),
					state: (id, context) => this.contextMenus.state(id, context),
					rows: (context, parentId, favorites) => this.contextMenus.rows(context, parentId, favorites),
					canFavorite: (id, context) => this.contextMenus.canFavorite(id, context),
					label: (id, context) => this.contextMenus.label(id, context),
					execute: (id, context) => this.contextMenus.execute(id, context),
				},
				hudComponents: { register: (definition) => own(this.hudComponents.register(definition)) },
				screens: {
					register: (definition) => {
						pageIds.add(definition.id);
						return own(screens.register(definition));
					},
					get current() {
						return screens.current;
					},
					get actionPending() {
						return screens.actionPending;
					},
					beginAction: () => screens.beginAction(),
				},
				overlays: {
					register: (definition) => own(this.overlays.register(definition)),
					subscribe: (listener) => own(this.overlays.subscribe(listener)),
					open: (id, data) => this.overlays.open(id, data),
					toggle: (id, data) => this.overlays.toggle(id, data),
					closeByDefinition: (id) => this.overlays.closeByDefinition(id),
					setPresentation: (id, presentation) => this.overlays.setPresentation(id, presentation),
					get current() {
						return application.overlays.current;
					},
				},
				confirmations: this.confirmations,
				notifications: this.notifications,
				keyboard: { subscribe: (key, handler, options) => own(this.keyboard.subscribe(key, handler, options)) },
				nui: {
					isGame: this.bridge.isGame,
					abandonPending: (endpoint) => this.bridge.abandonPending(endpoint),
					post: async <T extends object = NuiResponse>(
						endpoint: string,
						payload?: unknown,
						signal?: AbortSignal,
						page?: UiPageContext,
						onOperationId?: (id: string) => void,
					) => {
						const signals = [
							scope.controller.signal,
							...(signal ? [signal] : []),
							...(screens.current && pageIds.has(screens.current.id) && screens.signal ? [screens.signal] : []),
						];
						const controller = new AbortController();
						const abort = () => controller.abort();
						for (const source of signals) {
							if (source.aborted) abort();
							else source.addEventListener('abort', abort, { once: true });
						}
						try {
							const response = await this.post<T>(
								endpoint,
								payload,
								controller.signal,
								page ?? (screens.current && pageIds.has(screens.current.id) ? this.bridge.pageContext : undefined),
								onOperationId,
							);
							return response;
						} finally {
							for (const source of signals) source.removeEventListener('abort', abort);
						}
					},
					on: (type, handler) => own(this.bridge.on(type, handler)),
				},
				data: (name, provider) => {
					let factory: (() => object) | undefined = provider;
					Alpine.data(name, () => factory?.() ?? {});
					own(() => {
						factory = undefined;
					});
				},
				store: (name, value) => {
					Alpine.store(name, value);
					const instance = Alpine.store(name);
					own(() => {
						void Alpine.nextTick(() => {
							if (Alpine.store(name) === instance) Alpine.store(name, {});
						});
					});
				},
			};
			module.register(context);
			this.modules.set(module.id, { module, scope, context, initialized: this.initialized });
			if (this.initialized) module.initialize?.(context);
		} catch (error: unknown) {
			this.modules.delete(module.id);
			scope.destroy();
			throw error;
		}
	}

	initialize(): void {
		if (this.disposed) throw new Error('Застосунок UI вже завершив роботу.');
		if (this.initialized) return;
		this.initialized = true;
		try {
			for (const entry of this.modules.values()) {
				if (entry.initialized) continue;
				entry.initialized = true;
				entry.module.initialize?.(entry.context);
			}
		} catch (error: unknown) {
			this.destroy();
			throw error;
		}
	}

	unregisterModule(id: string): void {
		const entry = this.modules.get(id);
		if (entry === undefined) return;
		this.modules.delete(id);
		entry.scope.destroy();
	}

	get interactionState(): { focus: boolean; hideRadar: boolean; overlayId: string | null; contextMenuId: string | null } {
		const overlays = this.overlays.runtimeState;
		return {
			focus: overlays.focus,
			hideRadar: overlays.hideRadar,
			overlayId: this.overlays.current?.definitionId ?? null,
			contextMenuId:
				this.overlays.current?.definitionId === 'context-menu'
					? ((this.overlays.current.data as { menuId?: string })?.menuId ?? null)
					: null,
		};
	}

	destroy(): void {
		if (this.disposed) return;
		this.disposed = true;
		for (const id of [...this.modules.keys()].reverse()) this.unregisterModule(id);
		this.unsubscribeScreen();
		this.unsubscribeSettings();
		this.unsubscribeEscape();
		this.unsubscribeScreenErrors();
		this.unsubscribeNuiErrors();
		this.unsubscribeResults();
		this.keyboard.destroy();
		this.confirmations.destroy();
		this.notifications.clear();
		this.loading.clear();
	}

	createController(): UiApplicationController {
		return new UiApplicationController(this);
	}
}

export class UiApplicationController {
	screenActionPending = false;
	pageTitle = '';
	gameplayHud = false;

	hud: HudState;

	readonly hudRegions = hudRegions;

	overlays: ReturnType<UiOverlayManager['snapshot']> = [];

	hudVisibility: UiHudVisibility;

	notifications: ReturnType<UiNotificationManager['snapshot']> = [];

	pendingNotificationCount = 0;

	private readonly application: UiApplication;

	private unsubscribeScreen?: () => void;

	private unsubscribeHud?: () => void;

	private unsubscribeOverlays?: () => void;

	private unsubscribeNotifications?: () => void;

	constructor(application: UiApplication) {
		this.application = application;
		this.hud = application.hud.snapshot();
		this.overlays = [...application.overlays.snapshot()];
		this.hudVisibility = application.overlays.runtimeState.hudVisibility;
		this.notifications = [...application.notifications.snapshot()];
		this.pendingNotificationCount = application.notifications.pendingCount();
	}

	mountOverlay(element: HTMLElement, template: string): void {
		element.innerHTML = template;
		Alpine.initTree(element);
	}

	init(): void {
		this.unsubscribeScreen = this.application.screens.subscribe((screen) => {
			this.screenActionPending = screen?.actionPending ?? false;
			this.pageTitle = screen?.title ?? '';
			this.gameplayHud = screen !== null && uiContracts.screens[screen.id].gameplayHud;
		});
		this.unsubscribeHud = this.application.hud.subscribe((state) => {
			this.hud = state;
		});
		this.unsubscribeOverlays = this.application.overlays.subscribe((overlays) => {
			this.overlays = [...overlays];
			this.hudVisibility = this.application.overlays.runtimeState.hudVisibility;
		});
		this.unsubscribeNotifications = this.application.notifications.subscribe((notifications) => {
			this.notifications = [...notifications];
			this.pendingNotificationCount = this.application.notifications.pendingCount();
		});
	}

	destroy(): void {
		this.unsubscribeScreen?.();
		this.unsubscribeHud?.();
		this.unsubscribeOverlays?.();
		this.unsubscribeNotifications?.();
	}

	closeOverlay(instanceId?: string): void {
		this.application.overlays.close(instanceId);
	}

	resolveConfirmation(instanceId: string, confirmed: boolean): void {
		this.application.confirmations.resolve(instanceId, confirmed);
	}

	dismissNotification(id: string): void {
		this.application.notifications.dismiss(id);
	}

	notificationIcon(type: string): string {
		switch (type) {
			case 'success':
				return 'lucide:circle-check';
			case 'warning':
				return 'lucide:triangle-alert';
			case 'error':
				return 'lucide:circle-x';
			default:
				return 'lucide:info';
		}
	}

	notificationPalette(type: string): NotificationPalette {
		return notificationPalettes[type] ?? notificationPalettes.info!;
	}

	notificationQueueLabel(): string {
		const count = this.pendingNotificationCount;
		const lastTwoDigits = count % 100;
		const lastDigit = count % 10;

		if (lastDigit === 1 && lastTwoDigits !== 11) {
			return `ЩЕ ${count} СПОВІЩЕННЯ`;
		}

		if (lastDigit >= 2 && lastDigit <= 4 && (lastTwoDigits < 12 || lastTwoDigits > 14)) {
			return `ЩЕ ${count} СПОВІЩЕННЯ`;
		}

		return `ЩЕ ${count} СПОВІЩЕНЬ`;
	}

	radarLayoutStyle(): Record<string, string> {
		const layout = this.hud.radarLayout;
		if (layout === null) return {};
		return {
			'--ui-radar-left': `${layout.left * 100}%`,
			'--ui-radar-top': `${layout.top * 100}%`,
			'--ui-radar-right': `${layout.right * 100}%`,
			'--ui-radar-bottom': `${layout.bottom * 100}%`,
			'--ui-radar-width': `${layout.width * 100}%`,
			'--ui-radar-height': `${layout.height * 100}vh`,
		};
	}
}

/** Відокремлює відображення HUD від сторонніх оновлень стану застосунку. */
class UiHudRegionController {
	components: readonly UiHudComponentDefinition[];
	private unsubscribe?: () => void;

	constructor(
		private readonly manager: UiHudComponentManager,
		private readonly region: string,
	) {
		this.components = this.snapshot();
	}

	init(): void {
		this.unsubscribe = this.manager.subscribe((all) => {
			const next = all.filter((component) => component.region === this.region);
			if (next.length === this.components.length && next.every((component, index) => component === this.components[index])) return;
			this.components = next;
		});
	}

	destroy(): void {
		this.unsubscribe?.();
		this.unsubscribe = undefined;
	}

	mountComponent(element: HTMLElement, template: string): void {
		element.innerHTML = template;
		Alpine.initTree(element);
	}

	private snapshot(): readonly UiHudComponentDefinition[] {
		return this.manager.snapshot().filter((component) => component.region === this.region);
	}
}

export function registerUiApplication(application: UiApplication): void {
	Alpine.store('playerSettings', application.settings);
	Alpine.store('uiLoading', application.loading);
	Alpine.data('uiLoadingOverlay', () => new UiLoadingOverlayController(Alpine.store('uiLoading') as UiLoadingState));
	Alpine.data('uiApplication', () => application.createController());
	Alpine.data('uiHudRegion', (region: string) => new UiHudRegionController(application.hudComponents, region));
}
