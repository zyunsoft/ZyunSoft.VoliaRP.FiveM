import Alpine from 'alpinejs';
import type { UiModule } from '../../core/ui-module';
import markersTemplate from './markers.njk?template';
interface Member {
	id: string;
	name: string;
	publicId?: number;
	owner: boolean;
	online: boolean;
}
interface Group {
	id: string;
	kind: string;
	name: string;
	own: boolean;
	canManage: boolean;
	color: string;
	members: Member[];
}
interface Marker {
	id: string;
	kind: 'member' | 'ping';
	publicId: number;
	color: string;
	distance: number;
	x: number;
	y: number;
	onScreen: boolean;
	compass: boolean;
	delta: number;
}
export interface GroupsStore {
	groups: Group[];
	markers: Marker[];
	busy: boolean;
	dragging: string | null;
	error: string;
	receive(value: unknown): void;
	refresh(): Promise<void>;
	save(): Promise<void>;
	color(id: string, color: string): Promise<void>;
	move(id: string, to: string): Promise<void>;
	remove(group: Group, member?: Member): Promise<void>;
}
export const groupsModule: UiModule = {
	id: 'groups',
	register(context) {
		let lifecycle = 0;
		let requestSequence = 0;
		const store: GroupsStore = {
			groups: [],
			markers: [],
			busy: false,
			dragging: null,
			error: '',
			receive(value) {
				const groups = (value as { groups?: unknown } | null)?.groups;
				if (!Array.isArray(groups)) return;
				this.groups = groups.filter(
					(g): g is Group =>
						typeof g?.id === 'string' && typeof g.name === 'string' && /^#[0-9a-f]{6}$/i.test(g.color) && Array.isArray(g.members),
				);
			},
			async refresh() {
				const epoch = lifecycle,
					request = ++requestSequence;
				const response = await context.nui.post<{ state?: unknown }>('groups-snapshot');
				if (epoch !== lifecycle || request !== requestSequence) return;
				if (response.ok) {
					this.error = '';
					this.receive(response.state);
				} else this.error = response.error || 'Не вдалося завантажити групи.';
			},
			async save() {
				if (this.busy) return;
				this.busy = true;
				this.error = '';
				const epoch = lifecycle,
					request = ++requestSequence;
				try {
					const response = await context.nui.post<{ state?: unknown }>('groups-preferences', {
						order: this.groups.map((g) => g.id),
						colors: Object.fromEntries(this.groups.map((g) => [g.id, g.color])),
					});
					if (epoch !== lifecycle || request !== requestSequence) return;
					if (response.ok) this.receive(response.state);
					else {
						const error = response.error || 'Не вдалося зберегти налаштування.';
						await this.refresh();
						if (epoch === lifecycle) this.error = error;
					}
				} finally {
					if (epoch === lifecycle) this.busy = false;
				}
			},
			async color(id, color) {
				if (this.busy || !/^#[0-9a-f]{6}$/i.test(color)) return;
				const group = this.groups.find((g) => g.id === id);
				if (!group) return;
				group.color = color;
				await this.save();
			},
			async move(id, to) {
				this.dragging = null;
				if (this.busy || id === to) return;
				const from = this.groups.findIndex((g) => g.id === id),
					target = this.groups.findIndex((g) => g.id === to);
				if (from < 0 || target < 0) return;
				const [item] = this.groups.splice(from, 1);
				this.groups.splice(target, 0, item!);
				await this.save();
			},
			async remove(group, member) {
				if (this.busy) return;
				const epoch = lifecycle;
				const confirmed = await context.confirmations.confirm({
					title: member ? 'Видалити учасника?' : 'Залишити групу?',
					message: member ? member.name : group.name,
					confirmLabel: member ? 'Видалити' : 'Залишити',
					cancelLabel: 'Скасувати',
				});
				if (!confirmed || epoch !== lifecycle || this.busy || !this.groups.some((g) => g.id === group.id)) return;
				this.busy = true;
				this.error = '';
				const request = ++requestSequence;
				try {
					const response = await context.nui.post<{ state?: unknown }>('groups-remove', {
						groupId: group.id,
						memberId: member?.id,
						leave: !member,
					});
					if (epoch !== lifecycle || request !== requestSequence) return;
					if (response.ok) this.receive(response.state);
					else this.error = response.error || 'Не вдалося змінити склад групи.';
				} finally {
					if (epoch === lifecycle) this.busy = false;
				}
			},
		};
		context.store('groups', store);
		const get = () => Alpine.store('groups') as GroupsStore;
		const reset = () => {
			lifecycle++;
			requestSequence++;
			Object.assign(get(), { groups: [], markers: [], busy: false, dragging: null, error: '' });
		};
		context.nui.on('ui:groups', (message) => {
			const value = message.payload as { characterId?: string; groups?: unknown[] } | null;
			if (!value?.characterId && value?.groups?.length === 0) reset();
			else get().receive(message.payload);
		});
		context.nui.on('ui:group-markers', (message) => {
			const markers = (message.payload as { markers?: unknown } | null)?.markers;
			if (!Array.isArray(markers)) return;
			const current = get().markers;
			const existing = new Map(current.map((marker) => [marker.id, marker]));
			const next: Marker[] = [];
			for (const value of markers) {
				if (
					!value ||
					typeof value.id !== 'string' ||
					!/^#[0-9a-f]{6}$/i.test(value.color) ||
					!Number.isFinite(value.x) ||
					!Number.isFinite(value.y)
				)
					continue;
				const previous = existing.get(value.id);
				if (previous) {
					for (const field of ['kind', 'publicId', 'color', 'distance', 'x', 'y', 'onScreen', 'compass', 'delta'] as const)
						if (previous[field] !== value[field]) Object.assign(previous, { [field]: value[field] });
					next.push(previous);
				} else next.push(value as Marker);
			}
			// Camera frames update only position bindings; keep keyed rows and their other bindings intact.
			if (next.length !== current.length || next.some((marker, index) => marker.id !== current[index]?.id)) get().markers = next;
		});
		context.nui.on('ui:screen', (message) => {
			const id = (message.payload as { id?: string } | undefined)?.id;
			if (id && id !== 'game') reset();
		});
		context.contextMenus.register({
			id: 'target.player.group-invite',
			menuId: 'target-player',
			kind: 'action',
			label: 'Запросити до групи',
			icon: 'lucide:user-plus',
			order: 30,
			policy: 'target-player.access',
			visible: ({ data }) => (data.injury as { phase?: string } | undefined)?.phase !== 'knocked',
			run: async ({ data }) => {
				await context.nui.post('groups-invite', { playerServerId: data.playerServerId });
			},
		});
		context.hudComponents.register({ id: 'group-markers', region: 'foreground', order: 5, template: markersTemplate });
	},
};
