import Alpine from 'alpinejs';
import { settingValuesEqual } from '../../core/ui-player-settings';
import type { UiModule } from '../../core/ui-module';
import {
	defaultHudPanel,
	panelBox,
	panelLimits,
	panelSource,
	readHudPanel,
	registerPanelSource,
	viewportStyle,
	type HudPanelSettings,
	type PanelSource,
} from '../../core/ui-hud-panel';
import { webPanelSource } from './web-source';
import template from './hud-panel.njk?template';
import { placementLayout, type PlacementGesture } from './placement';

interface PanelStore {
	editing: boolean;
	visible: boolean;
	key: string;
	readonly config: HudPanelSettings;
	readonly render: boolean;
}
const store = () => Alpine.store('hudPanel') as PanelStore;
const copy = (value: HudPanelSettings): HudPanelSettings => JSON.parse(JSON.stringify(value));
export const hudPanelModule: UiModule = {
	id: 'hud-panel',
	register(context) {
		context.scope.own(registerPanelSource('web', webPanelSource));
		context.store('hudPanel', {
			visible: true,
			editing: false,
			key: 'Caps Lock',
			get config() {
				return context.settings.hudReferencePanel;
			},
			get render() {
				const value = this.config;
				return !this.editing && this.visible && value.enabled && panelSource(value.source)?.ready(value.source) === true;
			},
		} satisfies PanelStore);
		context.nui.on('ui:hud-panel-control', (message) => {
			const state = message.payload as { visible?: unknown; key?: unknown } | undefined;
			if (typeof state?.visible === 'boolean') store().visible = state.visible;
			if (typeof state?.key === 'string' && state.key) store().key = state.key;
		});
		// Browser-only preview uses the same store. FiveM owns the actual configurable binding.
		if (!context.nui.isGame)
			context.keyboard.subscribe(
				'CapsLock',
				(event) => {
					if (!event.repeat) store().visible = !store().visible;
				},
				{ when: () => context.screens.current?.id === 'game' && context.overlays.current === null },
			);
		context.data('hudPanelView', () => {
			let host: HTMLElement | null = null;
			let content: HTMLElement | null = null;
			let sourceValue: PanelSource | null = null;
			let observer: ResizeObserver | undefined;
			let current: HudPanelSettings | null = null;
			return {
				box: panelBox,
				mount(element: HTMLElement) {
					host = element;
					observer = new ResizeObserver(() => {
						if (current) this.update(current);
					});
					observer.observe(element);
				},
				update(config: HudPanelSettings) {
					current = config;
					if (!host) return;
					if (!settingValuesEqual(config.source, sourceValue)) {
						const provider = panelSource(config.source);
						host.replaceChildren();
						content = null;
						sourceValue = { ...config.source };
						if (provider?.validate(config.source) && provider.ready(config.source)) {
							content = provider.create(config.source);
							host.append(content);
						}
					}
					if (content) Object.assign(content.style, viewportStyle(config.viewport, host.clientWidth, host.clientHeight));
				},
				destroy() {
					observer?.disconnect();
					host?.replaceChildren();
					content = null;
					host = null;
				},
			};
		});
		context.data('hudPanelEditor', () => {
			let disposed = false;
			let unsubscribe: (() => void) | undefined;
			let unsubscribeEscape: (() => void) | undefined;
			let previousDraft: HudPanelSettings | null = null;
			let restorePresentation: (() => void) | undefined;
			let previousFocus: HTMLElement | null = null;
			let gesture: PlacementGesture | null = null;
			let capture: HTMLElement | null = null;
			return {
				draft: defaultHudPanel(),
				editing: false,
				error: '',
				saved: false,
				dirty: false,
				loadedSource: null as PanelSource | null,
				saving: false,
				viewportFields: [
					{ key: 'zoom', label: 'Масштаб вмісту', unit: '%' },
					{ key: 'canvasWidth', label: 'Ширина сторінки', unit: 'px' },
					{ key: 'canvasHeight', label: 'Висота сторінки', unit: 'px' },
				],
				limits: panelLimits,
				init() {
					unsubscribeEscape = context.keyboard.subscribe('Escape', () => this.finishPlacement(false), {
						when: () => this.editing,
						priority: 100,
						allowInteractiveElement: true,
					});
					const initial = copy(Alpine.raw(context.settings).hudReferencePanel);
					this.draft = initial;
					if (initial.source.url) this.loadedSource = { ...initial.source };
					unsubscribe = context.settings.subscribe(() => {
						if (!this.dirty && !this.saving && !this.editing) {
							this.draft = copy(context.settings.hudReferencePanel);
							this.loadedSource = panelSource(this.draft.source)?.ready(this.draft.source) ? { ...this.draft.source } : null;
						}
					});
				},
				placementBox() {
					const { opacity, ...box } = panelBox(this.draft.layout);
					return box;
				},
				startPlacement() {
					if (this.saving || !context.settings.loaded) return;
					this.loadPreview();
					if (this.error) return;
					previousDraft = copy(this.draft);
					const overlay = context.overlays.current;
					if (!overlay || overlay.definitionId !== 'game-menu') return;
					const previous = {
						presentation: overlay.presentation,
						hideRadar: overlay.hideRadar,
						hudVisibility: overlay.hudVisibility,
						hideHudPanelBackground: overlay.hideHudPanelBackground,
					};
					restorePresentation = () => context.overlays.setPresentation(overlay.instanceId, previous);
					context.overlays.setPresentation(overlay.instanceId, {
						presentation: 'floating',
						hideRadar: false,
						hudVisibility: 'all',
						hideHudPanelBackground: false,
					});
					previousFocus = document.activeElement as HTMLElement;
					this.editing = true;
					store().editing = true;
					void Alpine.nextTick(() => {
						if (this.editing) document.querySelector<HTMLElement>('.ui-hud-panel-done')?.focus();
					});
				},
				finishPlacement(accept: boolean) {
					if (!this.editing || this.saving) return;
					if (gesture && capture?.hasPointerCapture(gesture.id)) capture.releasePointerCapture(gesture.id);
					gesture = null;
					capture = null;
					if (!accept && previousDraft) this.draft = previousDraft;
					restorePresentation?.();
					restorePresentation = undefined;
					this.editing = false;
					store().editing = false;
					if (accept) this.dirty = false;
					previousDraft = null;
					void Alpine.nextTick(() => {
						if (!this.editing && previousFocus?.isConnected) previousFocus.focus();
					});
				},
				beginPlacement(event: PointerEvent) {
					if (this.saving || event.button !== 0 || gesture || (event.target as HTMLElement).closest('.ui-hud-panel-scroll')) return;
					event.preventDefault();
					capture = event.currentTarget as HTMLElement;
					gesture = {
						id: event.pointerId,
						x: event.clientX,
						y: event.clientY,
						width: window.innerWidth,
						height: window.innerHeight,
						layout: { ...this.draft.layout },
						edge: (event.target as HTMLElement).closest<HTMLElement>('[data-resize]')?.dataset.resize ?? '',
					};
					capture.setPointerCapture(event.pointerId);
				},
				movePlacement(event: PointerEvent) {
					if (!gesture || gesture.id !== event.pointerId) return;
					this.draft.layout = placementLayout(gesture, event.clientX, event.clientY);
				},
				endPlacement(event: PointerEvent, cancel = false) {
					if (!gesture || gesture.id !== event.pointerId) return;
					if (cancel) this.draft.layout = gesture.layout;
					gesture = null;
					if (capture?.hasPointerCapture(event.pointerId)) capture.releasePointerCapture(event.pointerId);
					capture = null;
				},

				loadPreview() {
					this.draft.source.url = String(this.draft.source.url ?? '').trim();
					if (!webPanelSource.validate(this.draft.source) || !webPanelSource.ready(this.draft.source)) {
						this.error = 'Вкажіть повне HTTPS-посилання.';
						return;
					}
					this.loadedSource = { ...this.draft.source };
					this.error = '';
				},
				rememberScroll(position: { x: number; y: number } | null) {
					if (!position || this.saving || !context.settings.loaded) return;
					if (position.x === this.draft.viewport.offsetX && position.y === this.draft.viewport.offsetY) return;
					this.draft.viewport.offsetX = position.x;
					this.draft.viewport.offsetY = position.y;
					this.changed();
				},
				changed() {
					this.dirty = true;
					this.saved = false;
					this.error = '';
				},
				resetLayout() {
					const value = defaultHudPanel();
					this.draft.layout = value.layout;
					this.draft.viewport = value.viewport;
					this.changed();
				},
				async toggleEnabled() {
					if (this.saving) return;
					// Disabling the saved panel must not depend on an unfinished URL edit.
					const config = copy(this.draft.enabled ? context.settings.hudReferencePanel : this.draft);
					config.enabled = !this.draft.enabled;
					if (await this.save(config)) this.draft = copy(context.settings.hudReferencePanel);
				},
				async savePlacement() {
					const enabled = this.draft.enabled;
					this.draft.enabled = true;
					if (await this.save()) {
						if (disposed) return;
						this.draft = copy(context.settings.hudReferencePanel);
						store().visible = true;
						this.finishPlacement(true);
					} else this.draft.enabled = enabled;
				},
				async save(candidate?: HudPanelSettings) {
					if (this.saving) return false;
					const value = candidate ?? this.draft;
					value.source.url = typeof value.source.url === 'string' ? value.source.url.trim() : '';
					const config = readHudPanel(value);
					if (!config || (config.enabled && !config.source.url)) {
						this.error = 'Для ввімкненої панелі потрібне повне HTTPS-посилання. Перевірте також параметри.';
						return false;
					}
					this.saving = true;
					try {
						if (await context.settings.set('hudReferencePanel', config)) {
							this.dirty = false;
							this.saved = true;
							this.error = '';
							this.loadedSource = panelSource(config.source)?.ready(config.source) ? { ...config.source } : null;
							return true;
						}
						this.error = 'Не вдалося зберегти панель. Спробуйте ще раз.';
						return false;
					} finally {
						this.saving = false;
						if (!this.dirty && !this.editing) this.draft = copy(context.settings.hudReferencePanel);
					}
				},
				destroy() {
					disposed = true;
					unsubscribe?.();
					unsubscribeEscape?.();
					store().editing = false;
					gesture = null;
					capture = null;
					restorePresentation?.();
				},
			};
		});
		context.data('hudPanelScrollPreview', () => {
			let host: HTMLElement | null = null,
				surface: HTMLElement | null = null,
				content: HTMLElement | null = null;
			let sourceValue: PanelSource | null = null,
				current: HudPanelSettings | null = null;
			let observer: ResizeObserver | undefined;
			let scale = 1,
				appliedX = 0,
				appliedY = 0;
			const refresh = () => {
				if (current) update(current, current.source);
			};
			const update = (config: HudPanelSettings, source: PanelSource) => {
				current = readHudPanel({ ...config, enabled: false, source });
				if (!current || !host || !surface) return;
				if (!settingValuesEqual(source, sourceValue)) {
					surface.replaceChildren();
					content = panelSource(source)?.create(source) ?? null;
					if (content) surface.append(content);
					sourceValue = { ...source };
				}
				host.style.width = '100%';
				host.style.height = '100%';
				scale = current.viewport.zoom / 100;
				const style = viewportStyle(current.viewport, host.clientWidth, host.clientHeight);
				Object.assign(surface.style, { width: `${parseFloat(style.width) * scale}px`, height: `${parseFloat(style.height) * scale}px` });
				if (content) Object.assign(content.style, style, { transform: `scale(${scale})` });
				host.scrollLeft = current.viewport.offsetX * scale;
				host.scrollTop = current.viewport.offsetY * scale;
				// Resize/restore scroll events must never turn a saved setting into an edit.
				appliedX = host.scrollLeft;
				appliedY = host.scrollTop;
				host.dataset.contentScale = String(scale);
			};
			return {
				mount(element: HTMLElement) {
					host = element;
					surface = element.firstElementChild as HTMLElement;
					observer = new ResizeObserver(refresh);
					observer.observe(element.parentElement!);
					window.addEventListener('resize', refresh);
				},
				update,
				position() {
					if (!host || !current || (host.scrollLeft === appliedX && host.scrollTop === appliedY)) return null;
					appliedX = host.scrollLeft;
					appliedY = host.scrollTop;
					return {
						x: Math.max(0, Math.min(panelLimits.viewport.offsetX.max, Math.round(appliedX / scale))),
						y: Math.max(0, Math.min(panelLimits.viewport.offsetY.max, Math.round(appliedY / scale))),
					};
				},
				destroy() {
					observer?.disconnect();
					window.removeEventListener('resize', refresh);
					surface?.replaceChildren();
					host = null;
					surface = null;
					content = null;
				},
			};
		});
		context.hudComponents.register({ id: 'hud-panel', region: 'foreground', template });
	},
};
