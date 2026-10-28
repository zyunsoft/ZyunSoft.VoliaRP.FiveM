import type { NuiBridge } from './nui-bridge';
import type { UiNotificationManager } from './ui-notification-manager';

export interface PlayerSettingValues {
	hudPanelBackgroundEnabled: boolean;
	chatAutoCloseAfterSend: boolean;
	contextMenuFavorites: string[];
}
export type PlayerSettingName = keyof PlayerSettingValues;
export const favoriteSettingLimit = 128;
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

/** The same confirmed user snapshot serves every feature and the OOC settings form. */
export function createPlayerSettingsStore(bridge: Pick<NuiBridge, 'post'>, notifications: UiNotificationManager): PlayerSettingsStore {
	const listeners = new Set<() => void>();
	let revision = 0;
	const notify = () => {
		for (const listener of listeners) listener();
	};
	return {
		hudPanelBackgroundEnabled: true,
		chatAutoCloseAfterSend: false,
		contextMenuFavorites: [],
		loaded: false,
		pending: [],
		applySnapshot(value) {
			if (typeof value !== 'object' || value === null || Array.isArray(value)) return;
			const settings = value as Record<string, unknown>;
			if (typeof settings.hudPanelBackgroundEnabled === 'boolean') this.hudPanelBackgroundEnabled = settings.hudPanelBackgroundEnabled;
			if (typeof settings.chatAutoCloseAfterSend === 'boolean') this.chatAutoCloseAfterSend = settings.chatAutoCloseAfterSend;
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
				if (response.ok === true && settings && JSON.stringify(settings[name]) === JSON.stringify(value)) {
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
