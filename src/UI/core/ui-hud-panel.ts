import { uiContracts } from './ui-contracts';

export const panelLimits = uiContracts.hudPanel;
export type PanelLayout = Record<keyof typeof panelLimits.layout, number>;
export type PanelViewport = Record<keyof typeof panelLimits.viewport, number>;
export interface PanelSource {
	kind: string;
	[key: string]: unknown;
}
export interface HudPanelSettings {
	enabled: boolean;
	source: PanelSource;
	layout: PanelLayout;
	viewport: PanelViewport;
}

export function defaultHudPanel(): HudPanelSettings {
	return {
		enabled: false,
		source: { kind: 'web', url: '' },
		layout: Object.fromEntries(Object.entries(panelLimits.layout).map(([key, value]) => [key, value.default])) as PanelLayout,
		viewport: Object.fromEntries(Object.entries(panelLimits.viewport).map(([key, value]) => [key, value.default])) as PanelViewport,
	};
}

/** Content providers own validation/rendering; the panel owns clipping and placement. */
export interface PanelSourceProvider {
	validate(source: PanelSource): boolean;
	ready(source: PanelSource): boolean;
	create(source: PanelSource): HTMLElement;
}
const providers = new Map<string, PanelSourceProvider>();
export function registerPanelSource(kind: string, provider: PanelSourceProvider): () => void {
	if (providers.has(kind)) throw new Error(`Duplicate HUD panel source: ${kind}`);
	providers.set(kind, provider);
	return () => {
		if (providers.get(kind) === provider) providers.delete(kind);
	};
}
export function panelSource(source: PanelSource) {
	return providers.get(source.kind);
}
export function validPanelSource(source: PanelSource): boolean {
	return panelSource(source)?.validate(source) === true;
}
export function readHudPanel(value: unknown): HudPanelSettings | null {
	if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
	const config = value as HudPanelSettings;
	if (typeof config.enabled !== 'boolean' || !config.source || typeof config.source !== 'object' || Array.isArray(config.source))
		return null;
	if (!validPanelSource(config.source)) return null;
	if (config.enabled && !panelSource(config.source)?.ready(config.source)) return null;
	for (const group of ['layout', 'viewport'] as const) {
		const values = config[group];
		if (!values || typeof values !== 'object' || Array.isArray(values)) return null;
		for (const [key, limits] of Object.entries(panelLimits[group])) {
			const number = (values as Record<string, number>)[key];
			if (!Number.isInteger(number) || number < limits.min || number > limits.max) return null;
		}
		if (Object.keys(values).length !== Object.keys(panelLimits[group]).length) return null;
	}
	if (Object.keys(config).some((key) => !['enabled', 'source', 'layout', 'viewport'].includes(key))) return null;
	return JSON.parse(JSON.stringify(config)) as HudPanelSettings;
}
export function panelBox(layout: PanelLayout) {
	return {
		left: `${((100 - layout.width) * layout.x) / 100}%`,
		top: `${((100 - layout.height) * layout.y) / 100}%`,
		width: `${layout.width}%`,
		height: `${layout.height}%`,
		opacity: String(layout.opacity / 100),
	};
}
export function viewportStyle(viewport: PanelViewport, width: number, height: number) {
	const scale = viewport.zoom / 100;
	// Expand the render surface to cover the selected crop, including small screens/zoom.
	const canvasWidth = Math.max(viewport.canvasWidth, width / scale);
	const canvasHeight = Math.max(viewport.canvasHeight, height / scale);
	const x = Math.min(viewport.offsetX, Math.max(0, canvasWidth - width / scale));
	const y = Math.min(viewport.offsetY, Math.max(0, canvasHeight - height / scale));
	return { width: `${canvasWidth}px`, height: `${canvasHeight}px`, transform: `scale(${scale}) translate(${-x}px, ${-y}px)` };
}
