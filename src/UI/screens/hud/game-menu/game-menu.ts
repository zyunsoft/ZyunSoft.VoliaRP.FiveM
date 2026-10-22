import { uiContracts } from '../../../core/ui-contracts';
import './game-menu.css';
import Alpine from 'alpinejs';

import type { UiModule, UiModuleContext } from '../../../core/ui-module';
import template from './game-menu.njk?template';

type GameMenuTab = 'settings' | 'help';

interface AirAlertSettingsStore {
	locations: string[];
	loaded: boolean;
	selectedLocationName: string | null;
	applySnapshot(value: unknown): void;
	request(): void;
	selectLocation(locationName: string | null): Promise<boolean>;
}

interface AirAlertSelectionResponse {
	selectedLocationName?: unknown;
}

type PlayerSettingName = 'hudPanelBackgroundEnabled' | 'chatAutoCloseAfterSend';

interface PlayerSettingsStore {
	hudPanelBackgroundEnabled: boolean;
	chatAutoCloseAfterSend: boolean;
	loaded: boolean;
	pending: PlayerSettingName[];
	applySnapshot(value: unknown): void;
	isUpdating(name: PlayerSettingName): boolean;
	set(name: PlayerSettingName, value: boolean): Promise<void>;
}

const ukrainianLocationOrder = new Intl.Collator('uk', { sensitivity: 'base' });

const createPlayerSettingsStore = (
	bridge: UiModuleContext['nui'],
	notifications: UiModuleContext['notifications'],
): PlayerSettingsStore => ({
	hudPanelBackgroundEnabled: true,
	chatAutoCloseAfterSend: false,
	loaded: false,
	pending: [],
	applySnapshot(value) {
		if (typeof value !== 'object' || value === null || Array.isArray(value)) return;
		const settings = value as Record<string, unknown>;
		if (typeof settings.hudPanelBackgroundEnabled === 'boolean') {
			this.hudPanelBackgroundEnabled = settings.hudPanelBackgroundEnabled;
		}
		if (typeof settings.chatAutoCloseAfterSend === 'boolean') {
			this.chatAutoCloseAfterSend = settings.chatAutoCloseAfterSend;
		}
		this.loaded = true;
	},
	isUpdating(_name) {
		return this.pending.length > 0;
	},
	async set(name, value) {
		if (this.pending.length > 0) return;
		this.pending.push(name);
		try {
			const response = await bridge.post<{ settings?: unknown }>('player-setting-update', { settingName: name, value });
			const settings = response.settings as Record<string, unknown> | undefined;
			if (response.ok === true && settings && typeof settings[name] === 'boolean') {
				this.applySnapshot(settings);
				return;
			}
			notifications.error(response.error ?? 'Не вдалося зберегти налаштування.', { title: 'Налаштування' });
		} catch {
			notifications.error('Не вдалося зберегти налаштування. Спробуйте ще раз.', { title: 'Налаштування' });
		} finally {
			this.pending = this.pending.filter((pendingName) => pendingName !== name);
		}
	},
});

const getPlayerSettingsStore = (): PlayerSettingsStore => Alpine.store('playerSettings') as PlayerSettingsStore;

const createAirAlertSettingsStore = (bridge: UiModuleContext['nui']): AirAlertSettingsStore => ({
	locations: [],
	loaded: false,
	selectedLocationName: null,
	applySnapshot(value) {
		if (typeof value !== 'object' || value === null) return;
		const snapshot = value as { locations?: unknown; loaded?: unknown; selectedLocationName?: unknown };
		if (!Array.isArray(snapshot.locations) || snapshot.locations.some((name) => typeof name !== 'string')) return;

		this.locations = [...(snapshot.locations as string[])].sort((first, second) => ukrainianLocationOrder.compare(first, second));
		this.loaded = snapshot.loaded === true;
		this.selectedLocationName = typeof snapshot.selectedLocationName === 'string' ? snapshot.selectedLocationName : null;
		if (this.loaded && this.selectedLocationName !== null && !this.locations.includes(this.selectedLocationName)) {
			this.selectedLocationName = null;
		}
	},
	request() {
		void bridge.post<AirAlertSelectionResponse>('air-alert-settings-request');
	},
	async selectLocation(locationName) {
		if (locationName !== null && !this.locations.includes(locationName)) return false;

		const response = await bridge.post<AirAlertSelectionResponse>('air-alert-location-select', { locationName: locationName ?? '' });
		if (response?.ok !== true) return false;

		this.selectedLocationName = typeof response.selectedLocationName === 'string' ? response.selectedLocationName : null;
		return true;
	},
});

const getAirAlertSettingsStore = (): AirAlertSettingsStore => Alpine.store('airAlertSettings') as AirAlertSettingsStore;

interface AirAlertLocationSelectController {
	search: string;
	isOpen: boolean;
	outsideClickController: AbortController | null;
	get selectedLabel(): string;
	get filteredLocations(): string[];
	initialize(element: HTMLElement): void;
	destroy(): void;
	toggle(): void;
	close(): void;
	select(locationName: string | null): void;
}

interface GameMenuController {
	menuKey: string;
	activeTab: GameMenuTab;
	init(): void;
	close(): void;
	setActiveTab(tab: GameMenuTab): void;
}

const createGameMenuController = (close: () => void): GameMenuController => ({
	activeTab: 'settings',
	menuKey: uiContracts.keyBindings.find((binding) => binding.overlay === 'game-menu')!.key,
	init() {
		getAirAlertSettingsStore().request();
	},
	close,
	setActiveTab(tab) {
		this.activeTab = tab;
	},
});

export const gameMenuModule: UiModule = {
	id: 'game-menu',
	register(context) {
		context.store('airAlertSettings', createAirAlertSettingsStore(context.nui));
		context.store('playerSettings', createPlayerSettingsStore(context.nui, context.notifications));
		context.nui.on('ui:air-alert:settings', (message) => getAirAlertSettingsStore().applySnapshot(message.payload));
		context.nui.on('ui:user-settings', (message) => getPlayerSettingsStore().applySnapshot(message.payload));
		context.data('gameMenu', () => createGameMenuController(() => context.overlays.closeByDefinition('game-menu')));
		context.data('airAlertLocationSelect', (): AirAlertLocationSelectController => ({
			search: '',
			isOpen: false,
			outsideClickController: null,
			initialize(element) {
				this.outsideClickController = new AbortController();
				document.addEventListener(
					'pointerdown',
					(event) => {
						if (event.target instanceof Node && !element.contains(event.target)) this.close();
					},
					{ signal: this.outsideClickController.signal },
				);
			},
			destroy() {
				this.outsideClickController?.abort();
				this.outsideClickController = null;
			},
			get selectedLabel() {
				return getAirAlertSettingsStore().selectedLocationName ?? 'Не вибрано — без сповіщень';
			},
			get filteredLocations() {
				if (!this.isOpen) return [];

				const query = this.search.trim().toLocaleLowerCase('uk');
				return getAirAlertSettingsStore().locations.filter((name) => name.toLocaleLowerCase('uk').includes(query));
			},
			toggle() {
				this.isOpen = !this.isOpen;
				if (this.isOpen) this.search = '';
			},
			close() {
				this.isOpen = false;
			},
			select(locationName) {
				this.close();
				void getAirAlertSettingsStore().selectLocation(locationName);
			},
		}));

		context.overlays.register({
			id: 'game-menu',
			screens: ['game'],
			template,
			presentation: 'subpage',
			exclusive: true,
			focus: true,
			hideRadar: true,
			hudVisibility: 'persistent-only',
			closeOnBackdrop: false,
			closeOnEscape: true,
		});
	},
};
