import type { ContextMenuRegistry } from './context-menu/registry';
import type { PlayerSettingsStore } from './ui-player-settings';
import type { UiNotificationManager } from './ui-notification-manager';
import type { UiHudComponentManager } from './ui-hud-component-manager';
import type { UiOverlayManager } from './ui-overlay-manager';
import type { UiScreenManager } from './ui-screen-manager';
import type { NuiBridge } from './nui-bridge';
import type { UiModuleScope } from './ui-module-scope';
import type { UiKeyboardManager } from './ui-keyboard-manager';
import type { UiConfirmationManager } from './ui-confirmation-manager';

export interface UiModuleContext {
	contextMenus: Pick<
		ContextMenuRegistry,
		| 'registerPolicy'
		| 'available'
		| 'invalidate'
		| 'registerMenu'
		| 'register'
		| 'subscribe'
		| 'menu'
		| 'state'
		| 'rows'
		| 'canFavorite'
		| 'label'
		| 'execute'
	>;
	settings: PlayerSettingsStore;
	hudComponents: Pick<UiHudComponentManager, 'register'>;
	screens: Pick<UiScreenManager, 'register' | 'current' | 'beginAction' | 'actionPending'>;
	overlays: Pick<UiOverlayManager, 'register' | 'subscribe' | 'open' | 'toggle' | 'closeByDefinition' | 'current' | 'setPresentation'>;
	confirmations: Pick<UiConfirmationManager, 'confirm'>;
	notifications: UiNotificationManager;
	keyboard: Pick<UiKeyboardManager, 'subscribe'>;
	nui: Pick<NuiBridge, 'on' | 'post' | 'abandonPending' | 'isGame'>;
	scope: UiModuleScope;
	data<T extends object>(name: string, provider: () => T): void;
	store(name: string, value: object): void;
}

export interface UiModule {
	id: string;
	register(context: UiModuleContext): void;
	initialize?(context: UiModuleContext): void;
}
