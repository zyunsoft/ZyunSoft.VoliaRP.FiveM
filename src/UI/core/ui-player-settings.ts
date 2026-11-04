import type { NuiBridge } from './nui-bridge';
import type { UiNotificationManager } from './ui-notification-manager';
import { defaultHudPanel, readHudPanel, type HudPanelSettings } from './ui-hud-panel';

export interface PlayerSettingValues {
	hudReferencePanel: HudPanelSettings;
	hudPanelBackgroundEnabled: boolean;
	speedometerStyle: 'dial' | 'rectangular';
	compassEnabled: boolean;
	compassAddressEnabled: boolean;
	chatAutoCloseAfterSend: boolean;
	chatServerRoleplayEnabled: boolean;
	chatTransientEnabled: boolean;
	chatTransientDurationSeconds: number;
	contextMenuFavorites: string[];
}
export type PlayerSettingName = keyof PlayerSettingValues;
export const favoriteSettingLimit = 128;
export const chatTransientDuration = { minimum: 3, maximum: 60, default: 10 } as const;
export function normalizeFavoriteIds(value: unknown): string[] {
	if (!Array.isArray(value)) return [];
	return [...new Set(value.filter((id): id is string => typeof id === 'string' && /^[a-zA-Z0-9_.:-]{1,96}$/.test(id)))].slice(
		0,
		favoriteSettingLimit,
	);
}
export interface PlayerSettingsStore extends PlayerSettingValues {
	loaded: boolean;
	pending: PlayerSettingName[];
	applySnapshot(value: unknown): void;
	isUpdating(name: PlayerSettingName): boolean;
	set<K extends PlayerSettingName>(name: K, value: PlayerSettingValues[K], optimistic?: boolean): Promise<boolean>;
	subscribe(listener: () => void): () => void;
}

export function settingValuesEqual(left: unknown, right: unknown): boolean {
	if (left === right) return true;
	if (!left || !right || typeof left !== 'object' || typeof right !== 'object' || Array.isArray(left) !== Array.isArray(right))
		return false;
	const a = left as Record<string, unknown>,
		b = right as Record<string, unknown>;
	return (
		Object.keys(a).length === Object.keys(b).length &&
		Object.keys(a).every((key) => Object.hasOwn(b, key) && settingValuesEqual(a[key], b[key]))
	);
}

/** The same confirmed user snapshot serves every feature and the OOC settings form. */
export function createPlayerSettingsStore(bridge: Pick<NuiBridge, 'post'>, notifications: UiNotificationManager): PlayerSettingsStore {
	const listeners = new Set<() => void>();
	let revision = 0;
	const notify = () => {
		for (const listener of listeners) listener();
	};
	return {
		hudReferencePanel: defaultHudPanel(),
		hudPanelBackgroundEnabled: true,
		speedometerStyle: 'dial',
		compassEnabled: true,
		compassAddressEnabled: false,
		chatAutoCloseAfterSend: false,
		chatServerRoleplayEnabled: true,
		chatTransientEnabled: false,
		chatTransientDurationSeconds: chatTransientDuration.default,
		contextMenuFavorites: [],
		loaded: false,
		pending: [],
		applySnapshot(value) {
			if (typeof value !== 'object' || value === null || Array.isArray(value)) return;
			const settings = value as Record<string, unknown>;
			const panel = readHudPanel(settings.hudReferencePanel);
			this.hudReferencePanel = panel ?? defaultHudPanel();
			if (settings.speedometerStyle === 'dial' || settings.speedometerStyle === 'rectangular')
				this.speedometerStyle = settings.speedometerStyle;
			if (typeof settings.compassAddressEnabled === 'boolean') this.compassAddressEnabled = settings.compassAddressEnabled;
			if (typeof settings.compassEnabled === 'boolean') this.compassEnabled = settings.compassEnabled;
			if (typeof settings.hudPanelBackgroundEnabled === 'boolean') this.hudPanelBackgroundEnabled = settings.hudPanelBackgroundEnabled;
			if (typeof settings.chatAutoCloseAfterSend === 'boolean') this.chatAutoCloseAfterSend = settings.chatAutoCloseAfterSend;
			if (typeof settings.chatServerRoleplayEnabled === 'boolean') this.chatServerRoleplayEnabled = settings.chatServerRoleplayEnabled;
			if (typeof settings.chatTransientEnabled === 'boolean') this.chatTransientEnabled = settings.chatTransientEnabled;
			if (
				Number.isInteger(settings.chatTransientDurationSeconds) &&
				(settings.chatTransientDurationSeconds as number) >= chatTransientDuration.minimum &&
				(settings.chatTransientDurationSeconds as number) <= chatTransientDuration.maximum
			)
				this.chatTransientDurationSeconds = settings.chatTransientDurationSeconds as number;
			this.contextMenuFavorites = normalizeFavoriteIds(settings.contextMenuFavorites);
			this.loaded = true;
			revision++;
			notify();
		},
		isUpdating() {
			return this.pending.length > 0;
		},
		async set(name, value, optimistic = false) {
			if (this.pending.length > 0) return false;
			const previous = this[name];
			const startedRevision = revision;
			this.pending = [name];
			if (optimistic) Object.assign(this, { [name]: value });
			notify();
			try {
				const response = await bridge.post<{ settings?: unknown }>('player-setting-update', { settingName: name, value });
				const settings = response.settings as Record<string, unknown> | undefined;
				if (response.ok === true && settings && settingValuesEqual(settings[name], value)) {
					// A broadcast may already contain a newer snapshot than this reply.
					if (revision === startedRevision) this.applySnapshot(settings);
					return true;
				}
				if (optimistic && revision === startedRevision) Object.assign(this, { [name]: previous });
				if (!response.cancelled && (!response.operationId || response.ok !== false))
					notifications.error(response.error ?? 'Не вдалося зберегти налаштування.', { title: 'Налаштування' });
				return false;
			} catch {
				if (optimistic && revision === startedRevision) Object.assign(this, { [name]: previous });
				notifications.error('Не вдалося зберегти налаштування. Спробуйте ще раз.', { title: 'Налаштування' });
				return false;
			} finally {
				this.pending = [];
				notify();
			}
		},
		subscribe(listener) {
			listeners.add(listener);
			return () => listeners.delete(listener);
		},
	};
}
