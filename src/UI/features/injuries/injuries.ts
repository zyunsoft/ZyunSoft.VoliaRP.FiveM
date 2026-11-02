import Alpine from 'alpinejs';
import recoveryTemplate from './recovery-report.njk?template';
import type { UiModule } from '../../core/ui-module';
import template from './injuries.njk?template';
interface Damage {
	id: string;
	label: string;
	category?: string;
	healthDelta?: number;
	confidence: string;
	at?: number;
	armourDelta?: number;
	terminal?: boolean;
	attacker?: { label: string; publicId: number };
}
interface RecoveryNotice {
	id: string;
	reason: string;
	total?: number;
	cause: Damage;
	initialCause: Damage;
}
interface Snapshot {
	recoveryNotice?: RecoveryNotice;
	active: boolean;
	characterId?: string;
	version?: number;
	episodeId?: string;
	phase?: string;
	remainingMs?: number;
	maximumRemainingMs?: number;
	knockHealth?: number;
	knockMaximum?: number;
	durationMs?: number;
	cause?: Damage;
	history?: Damage[];
	historyTotal?: number;
	hold?: number;
	key?: string;
	resistKey?: string;
	interaction?: { action: string };
}
interface HistoryPage {
	id: string;
	items: Damage[];
	offset: number;
	nextOffset: number;
	total: number;
}
interface InjuryHud {
	state: Snapshot | null;
	history: Damage[];
	historyOffset: number;
	historyLoading: boolean;
	historyError: boolean;
	readonly hasOlder: boolean;
	damageIcon(item: Damage): string;
	update(state: Snapshot): void;
	loadOlder(): Promise<void>;
	scrollHistory(direction: number): void;
	mount(): void;
	destroy(): void;
}
export const injuriesModule: UiModule = {
	id: 'injuries',
	register(context) {
		// HUD pagination and the recovery report share one NUI operation.
		// Finish the current read before opening a page for another episode ID.
		let historyTail = Promise.resolve();
		const requestHistory = (payload: { id: string; offset?: number; before?: number }) => {
			const request = historyTail.then(() => context.nui.post<HistoryPage>('injury-history', payload));
			historyTail = request.then(
				() => undefined,
				() => undefined,
			);
			return request;
		};
		const report = Alpine.reactive({
			notice: null as RecoveryNotice | null,
			recovering: false,
			busy: false,
			history: [] as Damage[],
			historyOffset: 0,
			historyLoaded: false,
			historyLoading: false,
			historyError: false,
			historyErrorMessage: '',
			async loadMore() {
				if (
					!this.notice ||
					this.historyLoading ||
					this.historyError ||
					(this.historyLoaded && this.historyOffset >= (this.notice.total ?? 0))
				)
					return;
				const id = this.notice.id;
				this.historyLoading = true;
				try {
					const result = await requestHistory({
						id,
						offset: this.historyOffset,
					});
					if (this.notice?.id !== id) return;
					if (
						result.ok &&
						result.id === id &&
						Number.isInteger(result.total) &&
						result.total >= 0 &&
						(Array.isArray(result.items) || result.total === 0) &&
						Number.isInteger(result.nextOffset) &&
						result.nextOffset <= result.total &&
						(result.nextOffset > this.historyOffset || result.nextOffset === result.total)
					) {
						const known = new Set(this.history.map((item) => item.id));
						this.history.push(...(result.total === 0 ? [] : result.items).filter((item) => !known.has(item.id)));
						this.historyOffset = result.nextOffset;
						this.historyLoaded = true;
						this.notice = { ...this.notice!, total: result.total };
					} else {
						this.historyError = true;
						this.historyErrorMessage = result.error ?? 'Не вдалося отримати історію ушкоджень.';
					}
				} catch {
					if (this.notice?.id === id) {
						this.historyError = true;
						this.historyErrorMessage = 'Не вдалося отримати історію ушкоджень.';
					}
				} finally {
					if (this.notice?.id === id) this.historyLoading = false;
				}
			},
			retryHistory() {
				this.historyError = false;
				this.historyErrorMessage = '';
				void this.loadMore();
			},
			get outcomeLabel() {
				if (this.notice?.reason === 'timeout') return 'Час із тяжкими ушкодженнями вичерпано';
				if (this.notice?.reason === 'surrender') return 'Ви перестали триматися';
				return this.notice?.cause?.label ?? 'Тяжкі ушкодження';
			},
			get description() {
				return this.notice?.reason === 'timeout'
					? 'Завершився час перебування з тяжкими ушкодженнями.'
					: this.notice?.reason === 'damage'
						? 'Подальші ушкодження призвели до втрати свідомості.'
						: 'Ви втратили свідомість через тяжкі ушкодження.';
			},
			async close() {
				if (this.busy || this.recovering || !this.notice) return;
				this.busy = true;
				const id = this.notice.id;
				try {
					const result = await context.nui.post<{ state: Snapshot }>('injury-recovery-dismiss', { id });
					if (result.ok && this.notice?.id === id) {
						this.notice = null;
						context.overlays.closeByDefinition('injury-recovery');
					}
				} finally {
					this.busy = false;
				}
			},
		});
		context.store('injuryRecovery', report);
		context.overlays.register({
			id: 'injury-recovery',
			screens: ['game'],
			template: recoveryTemplate,
			presentation: 'subpage',
			exclusive: true,
			focus: true,
			hideRadar: true,
			hudVisibility: 'persistent-only',
			closeOnBackdrop: false,
			closeOnEscape: false,
		});
		const syncReport = () => {
			if (report.notice && context.screens.current?.id === 'game') context.overlays.open('injury-recovery');
		};
		const applyReport = (state: Snapshot) => {
			if (!state || typeof state.active !== 'boolean') return;
			const previous = report.notice?.id;
			report.recovering = state.active && state.phase === 'recovering';
			report.notice = !state.active || report.recovering ? (state.recoveryNotice ?? null) : null;
			if (previous !== report.notice?.id) {
				report.history = [];
				report.historyOffset = 0;
				report.historyLoaded = false;
				report.historyLoading = false;
				report.historyError = false;
				report.historyErrorMessage = '';
			}
			if (report.notice && (!report.historyLoaded || (report.historyOffset === 0 && (report.notice.total ?? 0) > 0)))
				void report.loadMore();
			if (report.notice) syncReport();
			else context.overlays.closeByDefinition('injury-recovery');
		};
		context.nui.on('ui:injury', (message) => applyReport(message.payload as Snapshot));
		context.overlays.subscribe(syncReport);
		context.keyboard.subscribe(
			'Escape',
			() => {
				void report.close();
			},
			{ priority: 100, allowInteractiveElement: true, when: () => context.overlays.current?.definitionId === 'injury-recovery' },
		);
		context.data('injuryHud', () => {
			let release: (() => void) | undefined;
			let releaseScroll: (() => void) | undefined;
			let disposed = false;
			let revision = 0;
			let scrollRevision = 0;
			const controller: Alpine.AlpineComponent<InjuryHud> = {
				damageIcon(item: Damage) {
					const icons: Record<string, string> = {
						vehicle: 'lucide:car',
						fall: 'lucide:arrow-down',
						explosion: 'lucide:zap',
						fire: 'lucide:flame',
						water: 'lucide:waves',
						weapon: 'lucide:crosshair',
						melee: 'lucide:hand',
						electric: 'lucide:zap',
						animal: 'lucide:paw-print',
						bleeding: 'lucide:droplet',
						exhaustion: 'lucide:battery-low',
						water_cannon: 'lucide:waves',
						gas: 'lucide:wind',
						impact: 'lucide:box',
						extinguisher: 'lucide:fire-extinguisher',
						sedative: 'lucide:syringe',
						vehicle_weapon: 'lucide:crosshair',
					};
					return icons[item.category ?? ''] ?? 'lucide:activity';
				},
				state: null as Snapshot | null,
				history: [] as Damage[],
				historyOffset: 0,
				historyLoading: false,
				historyError: false,
				get hasOlder() {
					return this.historyOffset > 0;
				},
				update(state: Snapshot) {
					if (!state || typeof state.active !== 'boolean') return;
					const reset = this.state?.episodeId !== state.episodeId;
					const list = this.$refs.history as HTMLElement | undefined;
					const atBottom = !list || list.scrollHeight - list.scrollTop - list.clientHeight < 24;
					if (reset) {
						this.history = [];
						this.historyLoading = false;
						this.historyError = false;
					}
					this.state = state;
					const recent = state.history ?? [];
					let added = false;
					if (reset || !this.history.length) {
						this.history = [...recent];
						added = recent.length > 0;
						this.historyOffset = Math.max(0, (state.historyTotal ?? recent.length) - recent.length);
					} else {
						const positions = new Map(this.history.map((item, index) => [item.id, index]));
						// Identity and evidence may be enriched without changing a damage ID.
						for (const item of recent) {
							const index = positions.get(item.id);
							if (index !== undefined && JSON.stringify(this.history[index]) !== JSON.stringify(item)) this.history[index] = item;
						}
						const incoming = recent.filter((item) => !positions.has(item.id));
						added = incoming.length > 0;
						this.history.push(...incoming);
					}
					const scrollVersion = scrollRevision;
					if ((reset || added) && atBottom && !this.historyLoading)
						this.$nextTick(() => {
							if (scrollVersion !== scrollRevision) return;
							const el = this.$refs.history as HTMLElement;
							if (el) el.scrollTop = el.scrollHeight;
						});
				},
				async loadOlder() {
					if (!this.state?.episodeId || !this.hasOlder || this.historyLoading) return;
					const id = this.state.episodeId;
					const before = this.historyOffset;
					this.historyLoading = true;
					this.historyError = false;
					try {
						const result = await requestHistory({ id, before });
						if (disposed || this.state?.episodeId !== id) return;
						if (!result.ok || !Array.isArray(result.items) || result.offset >= before) {
							this.historyError = true;
							return;
						}
						const el = this.$refs.history as HTMLElement;
						const height = el?.scrollHeight ?? 0;
						const top = el?.scrollTop ?? 0;
						const scrollVersion = scrollRevision;
						const known = new Set(this.history.map((item) => item.id));
						this.history = [...result.items.filter((item) => !known.has(item.id)), ...this.history];
						this.historyOffset = result.offset;
						this.$nextTick(() => {
							if (el && scrollVersion === scrollRevision) el.scrollTop = top + el.scrollHeight - height;
						});
					} finally {
						if (this.state?.episodeId === id) this.historyLoading = false;
					}
				},
				scrollHistory(direction: number) {
					const el = this.$refs.history as HTMLElement;
					if (!el || !Number.isFinite(direction)) return;
					scrollRevision++;
					if (direction < 0 && el.scrollTop <= 16) void this.loadOlder();
					el.scrollBy({ top: Math.sign(direction) * 64, behavior: 'auto' });
				},
				mount() {
					release = context.nui.on('ui:injury', (message) => {
						revision++;
						this.update(message.payload as Snapshot);
						if (this.state?.active) {
							context.overlays.closeByDefinition('context-menu');
						}
					});
					releaseScroll = context.nui.on('ui:injury-history-scroll', (message) =>
						this.scrollHistory((message.payload as { direction: number }).direction),
					);
					const requested = revision;
					void context.nui.post<{ state: Snapshot }>('injury-state').then((value) => {
						if (!disposed && revision === requested && value.ok) {
							this.update(value.state);
							applyReport(value.state);
						}
					});
				},
				destroy() {
					disposed = true;
					release?.();
					releaseScroll?.();
				},
			};
			return controller;
		});
		context.hudComponents.register({ id: 'injuries', region: 'bottom-right', order: 0, template });
		context.nui.on('ui:injury-interaction', (message) => {
			if ((message.payload as { active: boolean }).active) context.overlays.closeByDefinition('context-menu');
		});
		for (const [action, label, icon] of [['firstAid', 'Надати ПМД', 'lucide:heart-pulse']] as const) {
			context.contextMenus.register({
				id: `injuries.${action}`,
				menuId: 'target-player',
				kind: 'action',
				label,
				shortLabel: 'ПМД',
				description: 'Спробувати надати першу домедичну допомогу.',
				icon,
				order: action === 'firstAid' ? 0 : 1,
				visible: ({ data }) => (data.injury as { phase?: string } | undefined)?.phase === 'knocked',
				enabled: ({ data }) => (data.injury as Record<string, unknown> | undefined)?.[action] === true,
				run: async ({ data }) => {
					await context.nui.post('injury-interaction-start', {
						target: data.playerServerId,
						episodeId: (data.injury as { episodeId: string }).episodeId,
						action,
					});
				},
			});
		}
	},
};
