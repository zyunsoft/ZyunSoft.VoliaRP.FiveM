import Alpine from 'alpinejs';

import type { UiModule } from '../../core/ui-module';
import template from './game-menu.njk?template';

type GameMenuTab = 'settings' | 'help';

interface AirAlertSettingsStore {
	locations: string[];
	loaded: boolean;
	selectedLocationName: string | null;
	error: string | null;
	applySnapshot(value: unknown): void;
	request(): void;
	selectLocation(locationName: string | null): Promise<boolean>;
}

interface NuiResponse {
	ok?: unknown;
	error?: unknown;
	selectedLocationName?: unknown;
}

const postNui = async (endpoint: string, payload: unknown = {}): Promise<NuiResponse | null> => {
	if (typeof GetParentResourceName !== 'function') return null;

	try {
		const response = await fetch(`https://${GetParentResourceName()}/${endpoint}`, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify(payload),
		});
		return (await response.json()) as NuiResponse;
	} catch (error: unknown) {
		console.error(`NUI callback '${endpoint}' failed.`, error);
		return null;
	}
};

const ukrainianLocationOrder = new Intl.Collator('uk', { sensitivity: 'base' });

const airAlertSettingsStore: AirAlertSettingsStore = {
	locations: [],
	loaded: false,
	selectedLocationName: null,
	error: null,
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
		this.error = null;
	},
	request() {
		void postNui('air-alert-settings-request');
	},
	async selectLocation(locationName) {
		if (locationName !== null && !this.locations.includes(locationName)) return false;

		const response = await postNui('air-alert-location-select', { locationName: locationName ?? '' });
		if (response?.ok !== true) {
			this.error = typeof response?.error === 'string' ? response.error : 'Не вдалося зберегти населений пункт';
			return false;
		}

		this.selectedLocationName = typeof response.selectedLocationName === 'string' ? response.selectedLocationName : null;
		this.error = null;
		return true;
	},
};

const getAirAlertSettingsStore = (): AirAlertSettingsStore =>
	(Alpine.store('airAlertSettings') as AirAlertSettingsStore | undefined) ?? airAlertSettingsStore;

const handleAirAlertSettingsMessage = (event: MessageEvent<{ type?: string; payload?: unknown }>): void => {
	if (event.data?.type === 'ui:air-alert:settings') {
		getAirAlertSettingsStore().applySnapshot(event.data.payload);
	}
};

window.addEventListener('message', handleAirAlertSettingsMessage);

interface AirAlertLocationSelectController {
	search: string;
	isOpen: boolean;
	outsideClickHandler: ((event: PointerEvent) => void) | null;
	get selectedLabel(): string;
	get filteredLocations(): string[];
	init(): void;
	destroy(): void;
	toggle(): void;
	close(): void;
	select(locationName: string | null): void;
}

interface GameMenuController {
	activeTab: GameMenuTab;
	init(): void;
	setActiveTab(tab: GameMenuTab): void;
}

const createGameMenuController = (): GameMenuController => ({
	activeTab: 'settings',
	init() {
		getAirAlertSettingsStore().request();
	},
	setActiveTab(tab) {
		this.activeTab = tab;
	},
});

export const gameMenuModule: UiModule = {
	id: 'game-menu',
	register(context) {
		Alpine.store('airAlertSettings', airAlertSettingsStore);
		Alpine.data('gameMenu', createGameMenuController);
		Alpine.data('airAlertLocationSelect', (): AirAlertLocationSelectController => ({
			search: '',
			isOpen: false,
			outsideClickHandler: null,
			init() {
				this.outsideClickHandler = (event) => {
					const selector = document.getElementById('air-alert-location-selector');
					if (selector !== null && !selector.contains(event.target as Node)) this.close();
				};
				document.addEventListener('pointerdown', this.outsideClickHandler);
			},
			destroy() {
				if (this.outsideClickHandler !== null) {
					document.removeEventListener('pointerdown', this.outsideClickHandler);
				}
			},
			get selectedLabel() {
				return getAirAlertSettingsStore().selectedLocationName ?? 'Не вибрано — без сповіщень';
			},
			get filteredLocations() {
				const query = this.search.trim().toLocaleLowerCase('uk');
				return getAirAlertSettingsStore().locations.filter((name) => name.toLocaleLowerCase('uk').includes(query));
			},
			toggle() {
				this.isOpen = !this.isOpen;
				if (this.isOpen) {
					this.search = '';
					window.setTimeout(() => {
						(document.getElementById('air-alert-location-search') as HTMLInputElement | null)?.focus();
					}, 0);
				}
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
			template,
			presentation: 'subpage',
			focus: true,
			hideRadar: true,
			hudVisibility: 'persistent-only',
			closeOnBackdrop: false,
			closeOnEscape: true,
		});
	},
};

declare function GetParentResourceName(): string;
