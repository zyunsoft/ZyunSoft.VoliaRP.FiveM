import type { UiHudManager } from '../ui-hud-manager';

/** Компонування областей; вміст компонентів і бізнес-стан тут не визначаються. */
export class UiHudLayout {
	private frame: number | null = null;
	private readonly observer: ResizeObserver;
	private readonly unsubscribe: () => void;
	private readonly abort = new AbortController();
	private destroyed = false;
	constructor(
		private readonly host: HTMLElement,
		private readonly hud: UiHudManager,
	) {
		this.observer = new ResizeObserver(this.schedule);
		const observe = () => {
			for (const element of host.querySelectorAll<HTMLElement>('#persistent-hud-layer section, .ui-hud-region'))
				this.observer.observe(element);
			const layer = host.querySelector('#hud-layer');
			if (layer) this.mutations.observe(layer, { attributes: true, attributeFilter: ['style'] });
			this.schedule();
		};
		this.mutations = new MutationObserver((records) => {
			if (records.some((record) => record.type === 'attributes' && (record.target as HTMLElement).id === 'hud-layer')) this.schedule();
			if (
				records.some((record) =>
					[...record.addedNodes].some(
						(node) => node instanceof HTMLElement && (node.matches('.ui-hud-region') || node.querySelector('.ui-hud-region')),
					),
				)
			)
				observe();
		});
		this.mutations.observe(host, { childList: true, subtree: true });
		observe();
		window.addEventListener(
			'resize',
			() => {
				this.schedule();
			},
			{ signal: this.abort.signal },
		);
		this.unsubscribe = hud.subscribe(this.schedule);
	}
	private readonly mutations: MutationObserver;
	private readonly schedule = () => {
		if (this.destroyed || this.frame !== null) return;
		this.frame = requestAnimationFrame(() => {
			this.frame = null;
			this.layout();
		});
	};
	private set(name: string, value: number) {
		const next = `${Math.round(value * 100) / 100}px`;
		if (this.host.style.getPropertyValue(name) !== next) this.host.style.setProperty(name, next);
	}
	private layout() {
		const w = window.innerWidth,
			h = window.innerHeight;
		const safeZone = this.hud.snapshot().radarLayout?.safeZone ?? 1;
		this.set('--ui-safe-x', ((1 - safeZone) * w) / 2);
		this.set('--ui-safe-y', ((1 - safeZone) * h) / 2);

		const header = this.host.querySelector<HTMLElement>('#persistent-hud-layer section');
		if (!header) return;
		const headerStyle = getComputedStyle(header);
		const edge = parseFloat(headerStyle.right) || 12;
		const gap = parseFloat(headerStyle.columnGap) || 8;
		const bounds = header.getBoundingClientRect();
		this.set('--ui-persistent-width', bounds.width);
		this.set('--ui-persistent-height', bounds.height);
		const panel = this.host.querySelector<HTMLElement>('[data-hud-region="top-center"]');
		const panelHeight = panel?.offsetHeight || 56;
		const available = Math.max(0, (bounds.left - w / 2 - gap) * 2);
		const compassWidth = Math.min(600, w - Math.max(edge * 2, 64));
		const stacked = available < compassWidth;
		const compassTop = stacked ? bounds.bottom + gap : bounds.top;
		this.set('--ui-compass-width', compassWidth);
		this.set('--ui-compass-top', compassTop);
		const topBottom = Math.max(bounds.bottom, compassTop + panelHeight);
		this.set('--ui-top-hud-bottom', topBottom);
		const radar = this.hud.snapshot().radarLayout;
		const radarTop = this.host.querySelector<HTMLElement>('[data-hud-region="radar-top"]');
		const rail = this.host.querySelector<HTMLElement>('[data-hud-region="radar-right"]');
		// Native radar visibility changes during menus; its reserved geometry stays stable.
		// Radar regions retain layout while hidden, so no timeout or stale bounds are needed.
		const occupiedRail = radar && rail?.offsetHeight ? rail.getBoundingClientRect() : null;
		// Needs/effects can be taller than the native radar on short screens.
		this.set('--ui-radar-stack-top', Math.min((radar?.top ?? 1) * h, occupiedRail?.top ?? h));
		const occupiedTop = radar && radarTop?.offsetHeight ? radarTop.getBoundingClientRect() : null;
		const vehicleRegion = this.host.querySelector<HTMLElement>('[data-hud-region="bottom-right"]');
		const vehicleBounds = vehicleRegion && vehicleRegion.offsetHeight > 0 ? vehicleRegion.getBoundingClientRect() : null;
		const notificationGap = vehicleRegion ? parseFloat(getComputedStyle(vehicleRegion).rowGap) || gap : gap;
		const visibleVehicle = vehicleRegion && getComputedStyle(vehicleRegion).visibility === 'visible';
		this.set(
			'--ui-notification-bottom',
			visibleVehicle && vehicleBounds && vehicleBounds.width > 0 ? h - vehicleBounds.top + notificationGap : 0,
		);
		const leftEdge = Math.max(occupiedRail?.right ?? edge, occupiedTop?.right ?? edge) + gap;
		const rightEdge = vehicleBounds && vehicleBounds.width > 0 ? vehicleBounds.left - gap : w - edge;
		const lowerCompact = rightEdge - leftEdge < 280;
		const lowerWidth = Math.min(1120, lowerCompact ? w - edge * 2 : rightEdge - leftEdge);
		this.host.dataset.lowerHudMode = lowerCompact ? 'compact' : 'default';
		// On short screens, two adjacent panels leave the upper HUD readable.
		const stripVisible = (this.host.querySelector<HTMLElement>('.ui-menu-strip-host')?.offsetHeight ?? 0) > 0;
		const requestVisible = (this.host.querySelector<HTMLElement>('.ui-request-host')?.offsetHeight ?? 0) > 0;
		this.host.dataset.lowerHudColumns = lowerCompact && w >= 700 && stripVisible && requestVisible ? 'true' : 'false';
		this.set('--ui-lower-left', lowerCompact ? edge : leftEdge + (rightEdge - leftEdge - lowerWidth) / 2);
		this.set('--ui-lower-width', lowerWidth);
		const lowerBottom = lowerCompact
			? h - Math.min(occupiedTop?.top ?? h - edge, vehicleBounds?.top ?? h - edge) + gap
			: Math.max(edge, ((1 - safeZone) * h) / 2);
		this.set('--ui-lower-bottom', lowerBottom);
		this.set('--ui-lower-available-height', Math.max(0, h - lowerBottom - topBottom - gap));
		const compact = getComputedStyle(this.host).getPropertyValue('--ui-layout-compact').trim() === '1';
		this.host.dataset.statusMode = radar && radar.height * h < 240 ? 'compact' : 'default';
		this.host.dataset.hudMode = compact ? 'compact' : 'default';
		const leftSlot = w / 2 - compassWidth / 2 - gap - edge;
		let x = edge,
			y = leftSlot >= 280 ? edge : topBottom + gap;
		let width = Math.min(900, leftSlot >= 280 ? leftSlot : w - edge * 2);
		let bottom = occupiedTop ? occupiedTop.top - gap : h - edge;
		const form = this.host.querySelector<HTMLElement>('[data-hud-region="top-left"] [data-hud-fixed]');
		const formHeight = form?.offsetHeight || 0;
		const chat = this.host.querySelector<HTMLElement>('[data-hud-region="top-left"] .chat-hud');
		this.host.dataset.chatMode = (chat?.offsetWidth ?? 780) < 480 ? 'compact' : 'default';
		// За великої мапи чат використовує вільну праву область, а не перекриває мапу.
		if (radar && bottom - y < formHeight + gap + 64) {
			const rightStart = Math.max(occupiedTop?.right ?? 0, occupiedRail?.right ?? radar.right * w) + gap;
			if (w - edge - rightStart >= 240) {
				x = rightStart;
				width = Math.min(900, w - edge - x);
				y = topBottom + gap;
				bottom = h - edge;
			}
		}
		if (width < 240) {
			width = Math.min(900, w - edge * 2);
			y = topBottom + gap;
		}
		// Якщо чат перейшов праворуч, залишаємо місце для vehicle HUD унизу.
		if (vehicleBounds && x + Math.min(width, chat?.offsetWidth ?? width) > vehicleBounds.left)
			bottom = Math.min(bottom, vehicleBounds.top - gap);
		this.set('--ui-chat-left', x);
		this.set('--ui-chat-top', y);
		this.set('--ui-chat-history-bleed', x === edge && leftSlot >= 280 ? y : 0);
		this.set('--ui-chat-width', width);
		this.set('--ui-chat-history-height', Math.max(40, bottom - y - formHeight - gap));
		this.set('--ui-radar-top-available', Math.max(180, w - Math.max(edge, (radar?.left ?? 0) * w) - edge));
	}
	destroy() {
		this.destroyed = true;
		if (this.frame !== null) cancelAnimationFrame(this.frame);
		this.observer.disconnect();
		this.mutations.disconnect();
		this.unsubscribe();
		this.abort.abort();
	}
}
