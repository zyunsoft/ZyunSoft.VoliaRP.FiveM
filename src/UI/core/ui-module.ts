import type { UiNotificationManager } from './ui-notification-manager';
import type { UiOverlayManager } from './ui-overlay-manager';
import type { UiScreenManager } from './ui-screen-manager';
import type { UiKeyboardManager } from './ui-keyboard-manager';

export interface UiModuleContext {
	screens: UiScreenManager;
	overlays: UiOverlayManager;
	notifications: UiNotificationManager;
	keyboard: UiKeyboardManager;
}

export interface UiModule {
	id: string;
	register(context: UiModuleContext): void;
}
