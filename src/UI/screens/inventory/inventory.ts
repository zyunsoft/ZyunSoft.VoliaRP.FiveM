import type { UiModule, UiModuleContext } from '../../core/ui-module';
import { CameraControls } from '../../core/camera-controls';
import { uiContracts } from '../../core/ui-contracts';
import { inventoryView, type InventorySlotView, type InventoryView } from './inventory-model';
import template from './inventory.njk?template';

function controller(context: UiModuleContext) {
	// Request cancellation belongs to this mounted overlay, not to the whole game screen.
	let request: AbortController | null = null;
	let disposed = false;
	let generation = 0;
	const viewId = crypto.randomUUID();
	let portrait: HTMLElement | null = null;
	let observer: ResizeObserver | null = null;
	let observation: AbortController | null = null;
	let frame: number | null = null;
	let busy = false,
		dirty = false;
	let lastBounds = '';
	const lifecycle = new AbortController();
	let previewReady = false;
	let orbitTimer: ReturnType<typeof setTimeout> | null = null;
	let orbitPending = 0,
		orbitBusy = false;
	const canRotate = () => !disposed && previewReady && context.overlays.current?.definitionId === 'inventory';
	const queueOrbit = (deltaX: number) => {
		if (!canRotate()) return;
		orbitPending = Math.max(-200, Math.min(200, orbitPending + deltaX));
		if (orbitTimer !== null || orbitBusy) return;
		orbitTimer = setTimeout(async () => {
			orbitTimer = null;
			if (!canRotate()) {
				orbitPending = 0;
				return;
			}
			const delta = orbitPending;
			orbitPending = 0;
			if (delta === 0) return;
			orbitBusy = true;
			try {
				await context.nui.post('inventory-preview-rotate', { viewId, deltaX: delta }, lifecycle.signal);
			} finally {
				orbitBusy = false;
				if (orbitPending !== 0) queueOrbit(0);
			}
		}, 33);
	};
	const rotation = new CameraControls({
		initialFocus: 'body',
		focusCycle: ['body'],
		canControl: canRotate,
		onOrbit: (deltaX) => queueOrbit(deltaX),
		onFocus: () => {},
		onZoom: () => {},
		onReset: () => {},
	});
	return {
		state: null as InventoryView | null,
		selected: null as InventorySlotView | null,
		loading: true,
		error: '',
		previewError: '',
		startRotation(event: PointerEvent) {
			if (canRotate() && !(event.target as Element).closest('button')) rotation.startDrag(event);
		},
		moveRotation(event: PointerEvent) {
			if (canRotate()) rotation.moveDrag(event);
		},
		endRotation(event: PointerEvent) {
			rotation.endDrag(event);
		},
		rotate(deltaX: number) {
			queueOrbit(deltaX);
		},
		mountPreview(element: HTMLElement) {
			portrait = element;
			observation?.abort();
			observation = new AbortController();
			const schedule = () => {
				if (frame === null)
					frame = requestAnimationFrame(() => {
						frame = null;
						void this.refreshPreview();
					});
			};
			observer?.disconnect();
			observer = new ResizeObserver(schedule);
			observer.observe(element);
			element.closest('.volia-inventory')?.addEventListener('scroll', schedule, { capture: true, signal: observation.signal });
			schedule();
		},
		async refreshPreview() {
			if (disposed || !portrait?.isConnected || !this.state) return;
			if (!context.nui.isGame) {
				this.previewError = 'Ігровий рендер доступний у FiveM.';
				return;
			}
			if (busy) {
				dirty = true;
				return;
			}
			const rect = portrait.getBoundingClientRect();
			const left = Math.max(0, rect.left),
				top = Math.max(0, rect.top);
			const width = Math.max(0, Math.min(innerWidth, rect.right) - left),
				height = Math.max(0, Math.min(innerHeight, rect.bottom) - top);
			const bounds = {
				x: left / innerWidth,
				y: top / innerHeight,
				width: width / innerWidth,
				height: height / innerHeight,
				aspect: innerWidth / innerHeight,
			};
			const enabled = width > 30 && height > 80;
			const fingerprint = JSON.stringify({ enabled, bounds });
			if (fingerprint === lastBounds && !this.previewError) return;
			busy = true;
			dirty = false;
			try {
				const result = await context.nui.post('inventory-preview', { viewId, enabled, bounds }, lifecycle.signal);
				if (disposed) return;
				previewReady = enabled && result.ok === true;
				this.previewError = result.ok ? '' : result.error || 'Не вдалося відкрити рендер персонажа.';
				if (result.ok) lastBounds = fingerprint;
			} finally {
				busy = false;
				if (dirty && !disposed) void this.refreshPreview();
			}
		},
		init() {
			void this.load();
		},
		destroy() {
			disposed = true;
			generation++;
			request?.abort();
			observer?.disconnect();
			observation?.abort();
			lifecycle.abort();
			rotation.destroy();
			previewReady = false;
			orbitPending = 0;
			if (orbitTimer !== null) clearTimeout(orbitTimer);
			if (frame !== null) cancelAnimationFrame(frame);
			context.nui.abandonPending('inventory-state');
			context.nui.abandonPending('inventory-preview');
			context.nui.abandonPending('inventory-preview-rotate');
			void context.nui.post('inventory-preview', { viewId, enabled: false });
		},
		close() {
			context.overlays.closeByDefinition('inventory');
		},
		select(slot: InventorySlotView) {
			if (!slot.locked) this.selected = slot;
		},
		async load() {
			request?.abort();
			context.nui.abandonPending('inventory-state');
			request = new AbortController();
			const current = ++generation;
			this.loading = true;
			previewReady = false;
			this.error = '';
			this.state = null;
			this.selected = null;
			try {
				const response = await context.nui.post<{ state?: unknown }>('inventory-state', { requestId: crypto.randomUUID() }, request.signal);
				if (disposed || current !== generation || response.cancelled) return;
				if (!response.ok) throw new Error(response.error || 'Не вдалося завантажити інвентар.');
				this.state = inventoryView(response.state);
				this.selected = this.state.clothing.find((slot) => slot.item !== null) ?? this.state.pockets[0] ?? null;
			} catch (error) {
				if (!disposed && current === generation) this.error = error instanceof Error ? error.message : 'Не вдалося завантажити інвентар.';
			} finally {
				if (!disposed && current === generation) this.loading = false;
			}
		},
	};
}
export const inventoryModule: UiModule = {
	id: 'inventory',
	register(context) {
		context.data('inventory', () => controller(context));
		context.overlays.register({
			id: 'inventory',
			screens: ['game'],
			template,
			presentation: 'floating',
			exclusive: true,
			focus: true,
			hideRadar: true,
			hideHudPanelBackground: true,
			hudVisibility: 'persistent-only',
			closeOnBackdrop: false,
			closeOnEscape: true,
		});
		// GTA's key mapping opens it; NUI owns keys while focused (including focused slot buttons).
		if (context.nui.isGame)
			context.keyboard.subscribe(
				uiContracts.keyBindings.find((binding) => binding.command === 'volia_inventory')!.key,
				(event) => {
					if (event.repeat) return;
					context.overlays.closeByDefinition('inventory');
				},
				{ priority: 50, allowInteractiveElement: true, when: () => context.overlays.current?.definitionId === 'inventory' },
			);
	},
};
