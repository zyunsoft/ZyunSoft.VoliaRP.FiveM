import Alpine from 'alpinejs';

import type { UiModule } from '../ui-module';
import { UiNotificationManager } from '../ui-notification-manager';
import { UiOverlayManager } from '../ui-overlay-manager';
import { UiScreenManager } from '../ui-screen-manager';

export class UiApplication {
	readonly screens = new UiScreenManager();

	readonly overlays = new UiOverlayManager();

	readonly notifications = new UiNotificationManager();

	private readonly modules = new Set<string>();

	constructor(modules: readonly UiModule[] = []) {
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
		});
		this.modules.add(module.id);
	}

	createController(): UiApplicationController {
		return new UiApplicationController(this);
	}
}

export class UiApplicationController {
	activeScreenTemplate = '';

	overlays: ReturnType<UiOverlayManager['snapshot']> = [];

	notifications: ReturnType<UiNotificationManager['snapshot']> = [];

	private readonly application: UiApplication;

	private unsubscribeScreen?: () => void;

	private unsubscribeOverlays?: () => void;

	private unsubscribeNotifications?: () => void;

	private readonly onKeydown = (event: KeyboardEvent): void => {
		if (event.key === 'Escape' && this.application.overlays.closeTopOnEscape()) {
			event.preventDefault();
		}
	};

	constructor(application: UiApplication) {
		this.application = application;
		this.overlays = [...application.overlays.snapshot()];
		this.notifications = [...application.notifications.snapshot()];
	}

	init(): void {
		this.unsubscribeScreen = this.application.screens.subscribe((screen) => {
			this.activeScreenTemplate = screen?.template ?? '';
		});
		this.unsubscribeOverlays = this.application.overlays.subscribe((overlays) => {
			this.overlays = [...overlays];
		});
		this.unsubscribeNotifications = this.application.notifications.subscribe((notifications) => {
			this.notifications = [...notifications];
		});
		window.addEventListener('keydown', this.onKeydown);
	}

	destroy(): void {
		this.unsubscribeScreen?.();
		this.unsubscribeOverlays?.();
		this.unsubscribeNotifications?.();
		window.removeEventListener('keydown', this.onKeydown);
	}

	closeOverlay(instanceId?: string): void {
		this.application.overlays.close(instanceId);
	}

	dismissNotification(id: string): void {
		this.application.notifications.dismiss(id);
	}
}

export function registerUiApplication(application: UiApplication): void {
	Alpine.data('uiApplication', () => application.createController());
}
