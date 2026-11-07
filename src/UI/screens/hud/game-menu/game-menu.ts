import { chatTransientDuration } from '../../../core/ui-player-settings';
import { uiContracts } from '../../../core/ui-contracts';
import Alpine from 'alpinejs';

import type { UiModule, UiModuleContext } from '../../../core/ui-module';
import template from './game-menu.njk?template';
import { getTwoFactor } from '../../../features/two-factor/two-factor';

type GameMenuTab = 'settings' | 'help' | 'groups';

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

const ukrainianLocationOrder = new Intl.Collator('uk', { sensitivity: 'base' });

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
	chatTransientDuration: typeof chatTransientDuration;
	menuKey: string;
	activeTab: GameMenuTab;
	init(): void;
	close(): void;
	setActiveTab(tab: GameMenuTab): void;
	returning: boolean;
	returnToSelection(): Promise<void>;
}

const createGameMenuController = (context: UiModuleContext): GameMenuController => ({
	chatTransientDuration,
	activeTab: 'settings',
	returning: false,
	menuKey: uiContracts.keyBindings.find((binding) => binding.overlay === 'game-menu')!.key,
	init() {
		getAirAlertSettingsStore().request();
		void getTwoFactor().refresh();
	},
	close() {
		context.overlays.closeByDefinition('game-menu');
	},
	async returnToSelection() {
		if (this.returning) return;
		this.returning = true;
		try {
			const confirmed = await context.confirmations.confirm({
				title: 'Повернутися до вибору персонажа?',
				message: 'Поточний стан і позицію персонажа буде збережено.',
				confirmLabel: 'Повернутися',
				cancelLabel: 'Залишитися',
			});
			if (!confirmed || context.screens.current?.id !== 'game') return;
			const result = await context.nui.post('character-selection-return');
			if (result.ok) this.close();
		} finally {
			this.returning = false;
		}
	},
	setActiveTab(tab) {
		this.activeTab = tab;
		if (tab === 'groups') void (Alpine.store('groups') as {refresh(): Promise<void>}).refresh();
	},
});

export const gameMenuModule: UiModule = {
	id: 'game-menu',
	register(context) {
		context.store('airAlertSettings', createAirAlertSettingsStore(context.nui));
		context.nui.on('ui:air-alert:settings', (message) => getAirAlertSettingsStore().applySnapshot(message.payload));
		context.data('gameMenu', () => createGameMenuController(context));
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
			hideHudPanelBackground: true,
			exclusive: true,
			focus: true,
			hideRadar: true,
			hudVisibility: 'persistent-only',
			closeOnBackdrop: false,
			closeOnEscape: true,
		});
	},
};
