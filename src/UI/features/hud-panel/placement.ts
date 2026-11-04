import { panelLimits, type PanelLayout } from '../../core/ui-hud-panel';

export interface PlacementGesture {
	id: number;
	x: number;
	y: number;
	width: number;
	height: number;
	layout: PanelLayout;
	edge: string;
}
const clamp = (value: number, min: number, max: number) => Math.max(min, Math.min(max, value));

/** Work in viewport percentages; stored x/y describe the remaining free space. */
export function placementLayout(start: PlacementGesture, clientX: number, clientY: number): PanelLayout {
	const layout = { ...start.layout };
	let left = ((100 - layout.width) * layout.x) / 100;
	let top = ((100 - layout.height) * layout.y) / 100;
	const right = left + layout.width,
		bottom = top + layout.height;
	const dx = ((clientX - start.x) / start.width) * 100;
	const dy = ((clientY - start.y) / start.height) * 100;
	if (!start.edge) {
		left = clamp(left + dx, 0, 100 - layout.width);
		top = clamp(top + dy, 0, 100 - layout.height);
	} else {
		if (start.edge.includes('e')) layout.width = Math.round(clamp(layout.width + dx, panelLimits.layout.width.min, 100 - left));
		if (start.edge.includes('s')) layout.height = Math.round(clamp(layout.height + dy, panelLimits.layout.height.min, 100 - top));
		if (start.edge.includes('w')) {
			layout.width = Math.round(clamp(layout.width - dx, panelLimits.layout.width.min, right));
			left = right - layout.width;
		}
		if (start.edge.includes('n')) {
			layout.height = Math.round(clamp(layout.height - dy, panelLimits.layout.height.min, bottom));
			top = bottom - layout.height;
		}
	}
	layout.x = layout.width === 100 ? 0 : Math.round(clamp((left / (100 - layout.width)) * 100, 0, 100));
	layout.y = layout.height === 100 ? 0 : Math.round(clamp((top / (100 - layout.height)) * 100, 0, 100));
	return layout;
}
