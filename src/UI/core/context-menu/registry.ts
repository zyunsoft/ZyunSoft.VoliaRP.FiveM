export interface ContextMenuContext {
	menuId: string;
	data: Readonly<Record<string, unknown>>;
}
export type ContextMenuPolicy = (context: ContextMenuContext) => boolean | { visible: boolean; enabled: boolean };
type Condition = boolean | ((context: ContextMenuContext) => boolean);
interface Entry {
	id: string;
	menuId: string;
	parentId?: string;
	label: string | ((context: ContextMenuContext) => string);
	shortLabel?: string;
	description?: string | ((context: ContextMenuContext) => string);
	icon?: string;
	groupId?: string;
	order?: number;
	visible?: Condition;
	enabled?: Condition;
	policy?: string;
}
export interface ContextMenuDefinition {
	id: string;
	label: string;
	title?: (context: ContextMenuContext) => string;
	favorites?: boolean;
	policy?: string;
}
export interface ContextCategory extends Entry {
	kind: 'category';
}
export interface ContextGroup extends Entry {
	kind: 'group';
}
export interface ContextAction extends Entry {
	kind: 'action';
	favoritable?: boolean;
	favoriteLabel?: string;
	run(context: ContextMenuContext): void | Promise<void>;
}
export type ContextEntry = ContextCategory | ContextGroup | ContextAction;
export interface ContextMenuRow {
	key: string;
	id: string;
	kind: ContextEntry['kind'];
	label: string;
	shortLabel?: string;
	description?: string;
	groupLabel?: string;
	icon: string;
	enabled: boolean;
	favoritable: boolean;
	favorite: boolean;
}
const validId = (id: string) => /^[a-zA-Z0-9_.:-]{1,96}$/.test(id);
const order = (a: { id: string; order?: number }, b: { id: string; order?: number }) =>
	(a.order ?? 0) - (b.order ?? 0) || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0);

/** Features own definitions and handlers. Views contain only references to those definitions. */
export class ContextMenuRegistry {
	private readonly policies = new Map<string, ContextMenuPolicy>();
	private readonly menus = new Map<string, ContextMenuDefinition>();
	private readonly entries = new Map<string, ContextEntry>();
	private readonly listeners = new Set<() => void>();
	registerPolicy(id: string, policy: ContextMenuPolicy): () => void {
		if (!validId(id) || this.policies.has(id)) throw new Error(`Конфлікт ID політики: ${id}`);
		this.policies.set(id, policy);
		this.notify();
		return () => {
			if (this.policies.get(id) === policy) {
				this.policies.delete(id);
				this.notify();
			}
		};
	}
	private permission(id: string | undefined, context: ContextMenuContext): { visible: boolean; enabled: boolean } {
		if (!id) return { visible: true, enabled: true };
		try {
			const value = this.policies.get(id)?.(context);
			return typeof value === 'object' && value !== null
				? { visible: value.visible === true, enabled: value.enabled === true }
				: { visible: value === true, enabled: value === true };
		} catch {
			return { visible: false, enabled: false };
		}
	}
	available(context: ContextMenuContext) {
		const menu = this.menu(context.menuId);
		const access = this.permission(menu?.policy, context);
		return menu !== undefined && access.visible && access.enabled;
	}
	registerMenu(definition: ContextMenuDefinition): () => void {
		if (!validId(definition.id) || this.menus.has(definition.id)) throw new Error(`Конфлікт ID меню: ${definition.id}`);
		const entry = Object.freeze({ ...definition });
		this.menus.set(entry.id, entry);
		this.notify();
		return () => {
			if (this.menus.get(entry.id) === entry) {
				this.menus.delete(entry.id);
				this.notify();
			}
		};
	}
	register(definition: ContextEntry): () => void {
		if (!validId(definition.id) || !validId(definition.menuId) || this.entries.has(definition.id))
			throw new Error(`Конфлікт ID пункту меню: ${definition.id}`);
		if (
			(definition.parentId && !validId(definition.parentId)) ||
			(definition.groupId && !validId(definition.groupId)) ||
			(definition.kind === 'group' && definition.groupId)
		)
			throw new Error('Некоректне посилання пункту меню');
		if (definition.order !== undefined && !Number.isFinite(definition.order)) throw new Error('Некоректний порядок пункту меню');
		if (definition.kind === 'action' && typeof definition.run !== 'function') throw new Error('Дія меню потребує обробника');
		const entry = Object.freeze({ ...definition });
		this.entries.set(entry.id, entry);
		try {
			for (const node of this.entries.values()) {
				const seen = new Set([node.id]);
				let parentId = node.parentId;
				while (parentId) {
					if (seen.has(parentId)) throw new Error('Цикл у дереві контекстного меню');
					seen.add(parentId);
					const parent = this.entries.get(parentId);
					if (!parent) break;
					if (parent.kind !== 'category' || parent.menuId !== node.menuId) throw new Error('Некоректна батьківська категорія');
					parentId = parent.parentId;
				}
				if (node.groupId) {
					const group = this.entries.get(node.groupId);
					if (group && (group.kind !== 'group' || group.menuId !== node.menuId || group.parentId !== node.parentId))
						throw new Error('Некоректна група пункту');
				}
			}
		} catch (error) {
			this.entries.delete(entry.id);
			throw error;
		}
		this.notify();
		return () => {
			if (this.entries.get(entry.id) === entry) {
				this.entries.delete(entry.id);
				this.notify();
			}
		};
	}
	invalidate() {
		this.notify();
	}
	menu(id: string) {
		return this.menus.get(id);
	}
	subscribe(listener: () => void) {
		this.listeners.add(listener);
		return () => this.listeners.delete(listener);
	}
	private notify() {
		for (const listener of this.listeners) listener();
	}
	private condition(value: Condition | undefined, context: ContextMenuContext): boolean {
		try {
			return typeof value === 'function' ? value(context) === true : value !== false;
		} catch {
			return false;
		}
	}
	private chain(id: string, context: ContextMenuContext): ContextEntry[] | null {
		if (!this.available(context)) return null;
		const chain: ContextEntry[] = [];
		let node = this.entries.get(id);
		if (!node || node.menuId !== context.menuId) return null;
		while (node) {
			if (!this.permission(node.policy, context).visible || !this.condition(node.visible, context)) return null;
			chain.push(node);
			if (node.groupId) {
				const group = this.entries.get(node.groupId);
				if (!group || !this.permission(group.policy, context).visible || !this.condition(group.visible, context)) return null;
				chain.push(group);
			}
			if (!node.parentId) break;
			node = this.entries.get(node.parentId);
			if (!node || node.kind !== 'category') return null;
		}
		return chain;
	}
	state(id: string, context: ContextMenuContext): { entry: ContextEntry; enabled: boolean } | null {
		const chain = this.chain(id, context);
		if (!chain) return null;
		const entry = chain[0]!;
		return {
			entry,
			enabled: chain.every((node) => this.permission(node.policy, context).enabled && this.condition(node.enabled, context)),
		};
	}
	canFavorite(id: string, context: ContextMenuContext): boolean {
		const state = this.state(id, context);
		return this.menu(context.menuId)?.favorites === true && state?.entry.kind === 'action' && state.entry.favoritable === true;
	}
	label(id: string, context: ContextMenuContext): string {
		const entry = this.state(id, context)?.entry;
		try {
			return typeof entry?.label === 'function' ? entry.label(context) : (entry?.label ?? '');
		} catch {
			return '';
		}
	}
	private description(entry: ContextEntry, context: ContextMenuContext): string | undefined {
		try {
			return typeof entry.description === 'function' ? entry.description(context) : entry.description;
		} catch {
			return undefined;
		}
	}
	rows(context: ContextMenuContext, parentId: string | undefined, favorites: readonly string[]): ContextMenuRow[] {
		const row = (id: string, favorite = false): ContextMenuRow | null => {
			const state = this.state(id, context);
			if (!state) return null;
			const entry = state.entry;
			return {
				key: `${favorite ? 'favorite' : 'item'}:${id}`,
				id,
				kind: entry.kind,
				label: favorite && entry.kind === 'action' ? (entry.favoriteLabel ?? this.label(id, context)) : this.label(id, context),
				shortLabel: entry.shortLabel,
				description: this.description(entry, context),
				groupLabel: favorite ? 'Обране' : entry.groupId ? this.label(entry.groupId, context) : undefined,
				icon: entry.icon ?? (entry.kind === 'category' ? 'lucide:folder' : 'lucide:circle'),
				enabled: state.enabled,
				favoritable: this.canFavorite(id, context),
				favorite: favorites.includes(id),
			};
		};
		const children = [...this.entries.values()]
			.filter((entry) => entry.menuId === context.menuId && entry.parentId === parentId)
			.sort(order);
		const rows: ContextMenuRow[] = [];
		if (!parentId && this.menu(context.menuId)?.favorites) {
			const shortcuts = [...new Set(favorites)]
				.filter((id) => this.canFavorite(id, context))
				.map((id) => row(id, true))
				.filter((entry): entry is ContextMenuRow => entry !== null);
			if (shortcuts.length)
				rows.push(
					{
						key: 'favorites-heading',
						id: '',
						kind: 'group',
						label: 'Обране',
						icon: '',
						enabled: false,
						favoritable: false,
						favorite: false,
					},
					...shortcuts,
				);
		}
		for (const entry of children.filter((item) => !item.groupId)) {
			const value = row(entry.id);
			if (!value) continue;
			if (entry.kind !== 'group') {
				rows.push(value);
				continue;
			}
			const items = children
				.filter((child) => child.kind !== 'group' && child.groupId === entry.id)
				.map((child) => row(child.id))
				.filter((child): child is ContextMenuRow => child !== null);
			if (items.length) rows.push(value, ...items);
		}
		return rows;
	}
	async execute(id: string, context: ContextMenuContext): Promise<boolean> {
		const state = this.state(id, context);
		if (!state?.enabled || state.entry.kind !== 'action') return false;
		await state.entry.run(context);
		return true;
	}
}
