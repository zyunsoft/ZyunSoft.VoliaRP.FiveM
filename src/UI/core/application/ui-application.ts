import Alpine from 'alpinejs';

import type { UiModule } from '../ui-module';
import { UiKeyboardManager } from '../ui-keyboard-manager';
import { UiHudManager, type HudState } from '../ui-hud-manager';
import { UiNotificationManager } from '../ui-notification-manager';
import { UiOverlayManager, type UiHudVisibility } from '../ui-overlay-manager';
import { UiScreenManager } from '../ui-screen-manager';

interface NotificationPalette {
	accent: string;
	background: string;
	border: string;
}

const notificationPalettes: Record<string, NotificationPalette> = {
	info: { accent: '#5ee9b5', background: 'rgba(94, 233, 181, 0.12)', border: 'rgba(94, 233, 181, 0.42)' },
	success: { accent: '#6ee7b7', background: 'rgba(110, 231, 183, 0.15)', border: 'rgba(110, 231, 183, 0.42)' },
	warning: { accent: '#fde047', background: 'rgba(253, 224, 71, 0.15)', border: 'rgba(253, 224, 71, 0.42)' },
	error: { accent: '#f87171', background: 'rgba(248, 113, 113, 0.15)', border: 'rgba(248, 113, 113, 0.52)' },
};

export class UiApplication {
	readonly screens = new UiScreenManager();

	readonly hud = new UiHudManager();

	readonly overlays = new UiOverlayManager();

	readonly notifications = new UiNotificationManager();

	readonly keyboard = new UiKeyboardManager();

	private readonly modules = new Set<string>();

	private readonly unsubscribeEscape: () => void;

	constructor(modules: readonly UiModule[] = []) {
		this.unsubscribeEscape = this.keyboard.subscribe('Escape', () => this.overlays.closeTopOnEscape(), { allowInteractiveElement: true });

		for (const module of modules) {
			this.registerModule(module);
		}
	}

	registerModule(module: UiModule): void {
		if (this.modules.has(module.id)) {
			throw new Error(`UI module '${module.id}' is already registered.`);
		}

		module.register({
			screens: this.screens,
			overlays: this.overlays,
			notifications: this.notifications,
			keyboard: this.keyboard,
		});
		this.modules.add(module.id);
	}

	destroy(): void {
		this.unsubscribeEscape();
		this.keyboard.destroy();
	}

	createController(): UiApplicationController {
		return new UiApplicationController(this);
	}
}

export class UiApplicationController {
	screenActionPending = false;

	hud: HudState;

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

	init(): void {
		this.unsubscribeScreen = this.application.screens.subscribe((screen) => {
			this.screenActionPending = screen?.actionPending ?? false;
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
}

export function registerUiApplication(application: UiApplication): void {
	Alpine.data('uiApplication', () => application.createController());
}
