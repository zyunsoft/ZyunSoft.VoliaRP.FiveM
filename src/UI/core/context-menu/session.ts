import type { ContextMenuRegistry, ContextMenuContext, ContextMenuRow } from './registry';
import { favoriteSettingLimit, type PlayerSettingsStore } from '../ui-player-settings';

type Registry = Pick<ContextMenuRegistry, 'available' | 'rows' | 'state' | 'menu' | 'execute' | 'canFavorite'>;
interface Level {
	parentId?: string;
	selectedKey: string;
	pageIndex: number;
}
export class ContextMenuSession {
	pageSize = 10;
	wrap = true;
	private items: ContextMenuRow[] = [];
	context: ContextMenuContext | null = null;
	levels: Level[] = [];
	rows: ContextMenuRow[] = [];
	visibleRows: ContextMenuRow[] = [];
	busy = false;
	private revision = 0;
	constructor(
		private readonly registry: Registry,
		readonly settings: PlayerSettingsStore,
		private readonly report: (message: string) => void,
		private readonly validate: (context: ContextMenuContext) => Promise<boolean> = async () => true,
	) {}
	get favoritesEnabled() {
		return this.context !== null && this.registry.menu(this.context.menuId)?.favorites === true;
	}
	get level() {
		return this.levels.at(-1);
	}
	get selected() {
		return this.items.find((row) => row.key === this.level?.selectedKey);
	}
	get pageCount() {
		return Math.max(1, Math.ceil(this.items.length / this.pageSize));
	}
	get pageNumber() {
		return (this.level?.pageIndex ?? 0) + 1;
	}
	get depth() {
		return this.levels.length;
	}
	get breadcrumbs() {
		if (!this.context) return [];
		return [this.menuTitle, ...this.levels.slice(1).map((level) => this.registry.state(level.parentId!, this.context!)?.entry.label ?? '')];
	}
	private get menuTitle() {
		if (!this.context) return '';
		const menu = this.registry.menu(this.context.menuId);
		try {
			return menu?.title?.(this.context) || menu?.label || '';
		} catch {
			return menu?.label || '';
		}
	}
	get title() {
		if (!this.context) return '';
		return this.level?.parentId ? (this.registry.state(this.level.parentId, this.context)?.entry.label ?? '') : this.menuTitle;
	}
	open(menuId: string, data: Readonly<Record<string, unknown>> = {}) {
		if (!this.registry.available({ menuId, data })) return false;
		this.revision++;
		this.context = { menuId, data };
		this.levels = [{ selectedKey: '', pageIndex: 0 }];
		this.busy = false;
		this.refresh();
		return true;
	}
	close() {
		this.revision++;
		this.context = null;
		this.levels = [];
		this.rows = [];
		this.items = [];
		this.visibleRows = [];
		this.busy = false;
	}
	refresh() {
		if (!this.context) return;
		while (this.levels.length > 1 && !this.registry.state(this.level!.parentId!, this.context)?.enabled) this.levels.pop();
		const previousRows = this.rows;
		const previousIndex = previousRows.findIndex((row) => row.key === this.level?.selectedKey);
		this.rows = this.registry.rows(this.context, this.level?.parentId, this.settings.contextMenuFavorites);
		this.items = this.rows.filter((row) => row.kind !== 'group');
		if (!this.rows.some((row) => row.key === this.level?.selectedKey && row.kind !== 'group') && this.level) {
			const availableKeys = new Set(this.rows.filter((row) => row.kind !== 'group' && row.enabled).map((row) => row.key));
			const previousAvailable = previousRows
				.slice(0, Math.max(0, previousIndex))
				.reverse()
				.find((row) => availableKeys.has(row.key));
			this.level.selectedKey = previousAvailable?.key ?? this.items.find((row) => row.enabled)?.key ?? this.items[0]?.key ?? '';
		}
		this.updateVisibleRows();
	}
	private updateVisibleRows() {
		const level = this.level;
		if (!level) {
			this.visibleRows = [];
			return;
		}
		const selectedIndex = this.items.findIndex((row) => row.key === level.selectedKey);
		if (selectedIndex >= 0) level.pageIndex = Math.floor(selectedIndex / this.pageSize);
		level.pageIndex = Math.max(0, Math.min(this.pageCount - 1, level.pageIndex));
		const start = level.pageIndex * this.pageSize;
		this.visibleRows = this.items.slice(start, start + this.pageSize);
	}
	select(key: string) {
		if (this.level?.selectedKey === key) return;
		const row = this.items.find((row) => row.key === key);
		if (this.level && row) {
			this.level.selectedKey = key;
			this.updateVisibleRows();
		}
	}
	selectVisible(index: number) {
		const row = this.visibleRows[index];
		if (row) this.select(row.key);
	}
	move(delta: number) {
		const level = this.level;
		if (!level || delta === 0 || !this.items.length) return;
		const index = this.items.findIndex((row) => row.key === level.selectedKey);
		for (let offset = 1; offset <= this.items.length; offset++) {
			const candidate = index + Math.sign(delta) * offset;
			if (!this.wrap && (candidate < 0 || candidate >= this.items.length)) return;
			const next = (candidate + this.items.length) % this.items.length;
			if (!this.items[next]?.enabled) continue;
			this.select(this.items[next]!.key);
			return;
		}
	}
	page(delta: number) {
		const level = this.level;
		if (!level || delta === 0) return;
		const next = Math.max(0, Math.min(this.pageCount - 1, level.pageIndex + Math.sign(delta)));
		if (next === level.pageIndex) return;
		level.pageIndex = next;
		const start = next * this.pageSize;
		const pageRows = this.items.slice(start, start + this.pageSize);
		level.selectedKey = pageRows.find((row) => row.enabled)?.key ?? pageRows[0]?.key ?? '';
		this.updateVisibleRows();
	}
	back() {
		if (this.levels.length <= 1) return false;
		this.levels.pop();
		this.refresh();
		return true;
	}
	async activate(key = this.level?.selectedKey) {
		if (!this.context || this.busy) return;
		this.refresh();
		const row = this.rows.find((row) => row.key === key);
		if (!row?.enabled || row.kind === 'group') return;
		this.select(row.key);
		const state = this.registry.state(row.id, this.context);
		if (!state?.enabled) return;
		const menuContext = this.context;
		const revision = this.revision;
		this.busy = true;
		try {
			if (!(await this.validate(menuContext)) || revision !== this.revision || this.context !== menuContext) return;
			this.refresh();
			const current = this.rows.find((item) => item.key === row.key);
			const updatedState = this.registry.state(row.id, menuContext);
			if (!current?.enabled || !updatedState?.enabled) return;
			if (updatedState.entry.kind === 'category') {
				this.levels.push({ parentId: row.id, selectedKey: '', pageIndex: 0 });
				return;
			}
			await this.registry.execute(row.id, menuContext);
		} catch {
			if (revision === this.revision) this.report('Не вдалося виконати дію. Спробуйте ще раз.');
		} finally {
			if (revision === this.revision) {
				this.busy = false;
				this.refresh();
			}
		}
	}
	async toggleFavorite(id = this.selected?.id) {
		if (
			!id ||
			!this.context ||
			!this.settings.loaded ||
			this.settings.isUpdating('contextMenuFavorites') ||
			!this.registry.canFavorite(id, this.context)
		)
			return;
		const previous = this.settings.contextMenuFavorites;
		if (!previous.includes(id) && previous.length >= favoriteSettingLimit) {
			this.report('Досягнуто ліміту обраних дій.');
			return;
		}
		const ids = previous.includes(id) ? previous.filter((value) => value !== id) : [...previous, id];
		await this.settings.set('contextMenuFavorites', ids, true);
		this.refresh();
	}
}
