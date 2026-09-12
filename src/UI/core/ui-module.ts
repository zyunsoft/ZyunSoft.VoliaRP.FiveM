import type { UiNotificationManager } from './ui-notification-manager';
import type { UiOverlayManager } from './ui-overlay-manager';
import type { UiScreenManager } from './ui-screen-manager';

export interface UiModuleContext {
	screens: UiScreenManager;
	overlays: UiOverlayManager;
	notifications: UiNotificationManager;
}

export interface UiModule {
	id: string;
	register(context: UiModuleContext): void;
}
