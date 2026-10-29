import type { UiHudManager } from '../ui-hud-manager';
import type { UiOverlayManager } from '../ui-overlay-manager';

/** Компонування областей; вміст компонентів і бізнес-стан тут не визначаються. */
export class UiHudLayout {
	private frame: number | null = null;
	private readonly observer: ResizeObserver;
	private readonly unsubscribe: () => void;
	private readonly abort = new AbortController();
	private destroyed = false;
	private readonly unsubscribeOverlays: () => void;
	private radarRestoreUntil = 0;
	private radarRestoreTimer: ReturnType<typeof setTimeout> | undefined;
	private menuOpen = false;
	private radarTopBounds: DOMRect | null = null;
	private radarRailBounds: DOMRect | null = null;
	constructor(
		private readonly host: HTMLElement,
		private readonly hud: UiHudManager,
		overlays: UiOverlayManager,
	) {
		this.unsubscribeOverlays = overlays.subscribe((stack) => {
			const next = stack.some((overlay) => overlay.definitionId === 'game-menu');
			if (this.menuOpen && !next) {
				this.radarRestoreUntil = performance.now() + 300;
				clearTimeout(this.radarRestoreTimer);
				this.radarRestoreTimer = setTimeout(this.schedule, 300);
			}
			this.menuOpen = next;
			this.schedule();
		});
		this.observer = new ResizeObserver(this.schedule);
		const observe = () => {
			for (const element of host.querySelectorAll<HTMLElement>('#persistent-hud-layer section, .ui-hud-region'))
				this.observer.observe(element);
			this.schedule();
		};
		this.mutations = new MutationObserver((records) => {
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
				this.radarRestoreUntil = 0;
				this.radarTopBounds = this.radarRailBounds = null;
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
		// Прихований HUD має нульові розміри; зберігаємо його останнє видиме компонування.
		const gameplayHud = this.host.querySelector<HTMLElement>('#hud-layer');
		if (gameplayHud && (gameplayHud.getClientRects().length === 0 || getComputedStyle(gameplayHud).visibility === 'hidden')) {
			this.set('--ui-notification-bottom', 0);
			return;
		}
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
		const restoringRadar = radar && !radar.visible && (this.menuOpen || performance.now() < this.radarRestoreUntil);
		const occupiedTop = radar?.visible ? radarTop?.getBoundingClientRect() : restoringRadar ? this.radarTopBounds : null;
		const occupiedRail = radar?.visible ? rail?.getBoundingClientRect() : restoringRadar ? this.radarRailBounds : null;
		if (occupiedTop && occupiedTop.height > 0) this.radarTopBounds = occupiedTop;
		if (occupiedRail && occupiedRail.height > 0) this.radarRailBounds = occupiedRail;
		const vehicleRegion = this.host.querySelector<HTMLElement>('[data-hud-region="bottom-right"]');
		const vehicleBounds = vehicleRegion && vehicleRegion.offsetHeight > 0 ? vehicleRegion.getBoundingClientRect() : null;
		const notificationGap = vehicleRegion ? parseFloat(getComputedStyle(vehicleRegion).rowGap) || gap : gap;
		this.set('--ui-notification-bottom', vehicleBounds && vehicleBounds.width > 0 ? h - vehicleBounds.top + notificationGap : 0);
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
		this.set(
			'--ui-lower-bottom',
			lowerCompact
				? h - Math.min(occupiedTop?.top ?? h - edge, vehicleBounds?.top ?? h - edge) + gap
				: Math.max(edge, ((1 - safeZone) * h) / 2),
		);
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
		if (radar && (radar.visible || restoringRadar) && bottom - y < formHeight + gap + 64) {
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
		this.unsubscribeOverlays();
		clearTimeout(this.radarRestoreTimer);
		this.abort.abort();
	}
}
