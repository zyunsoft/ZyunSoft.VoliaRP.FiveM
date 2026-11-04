/** Presentation geometry only; menu state and actions stay in ContextMenuSession. */
export interface RadialSlot {
	path: string;
	clip: string;
	style: string;
	contentStyle: string;
	shortcutStyle: string;
	transform: string;
}
const layouts = new Map<number, readonly RadialSlot[]>();
const point = (radius: number, degrees: number) => {
	const radians = (degrees * Math.PI) / 180;
	return [50 + radius * Math.cos(radians), 50 + radius * Math.sin(radians)] as const;
};
const pair = (value: readonly number[]) => value.map((n) => n.toFixed(3)).join(' ');
type ArcPoint = (angle: number) => readonly number[];
function roundedSegment(
	outer: ArcPoint,
	inner: ArcPoint,
	outerRadii: readonly [number, number],
	innerRadii: readonly [number, number],
	start: number,
	end: number,
	corner: number,
): string {
	const inset = (radii: readonly [number, number], angle: number) => {
		const radians = (angle * Math.PI) / 180;
		return ((corner / Math.hypot(radii[0] * Math.sin(radians), radii[1] * Math.cos(radians))) * 180) / Math.PI;
	};
	const edge = (angle: number, innerCorner: boolean) => {
		const a = outer(angle),
			b = inner(angle);
		const trim = corner / Math.hypot(b[0]! - a[0]!, b[1]! - a[1]!);
		const fraction = innerCorner ? 1 - trim : trim;
		return a.map((value, index) => value + (b[index]! - value) * fraction);
	};
	const outerStart = outer(start + inset(outerRadii, start)),
		outerEnd = outer(end - inset(outerRadii, end));
	const innerStart = inner(start + inset(innerRadii, start)),
		innerEnd = inner(end - inset(innerRadii, end));
	return [
		`M ${pair(outerStart)}`,
		`A ${pair(outerRadii)} 0 0 1 ${pair(outerEnd)}`,
		`Q ${pair(outer(end))} ${pair(edge(end, false))}`,
		`L ${pair(edge(end, true))}`,
		`Q ${pair(inner(end))} ${pair(innerEnd)}`,
		`A ${pair(innerRadii)} 0 0 0 ${pair(innerStart)}`,
		`Q ${pair(inner(start))} ${pair(edge(start, true))}`,
		`L ${pair(edge(start, false))}`,
		`Q ${pair(outer(start))} ${pair(outerStart)} Z`,
	].join(' ');
}
export function radialLayout(count: number): readonly RadialSlot[] {
	if (count < 1 || count > 10) return [];
	const cached = layouts.get(count);
	if (cached) return cached;
	const span = 360 / Math.max(4, count) - 3;
	const result = Array.from({ length: count }, (_, index) => {
		const angle = -90 + (index * 360) / count;
		const start = angle - span / 2,
			end = angle + span / 2;
		// Rounded joins keep each radial sector inside its angular bounds.
		const path = roundedSegment(
			(angle) => point(49, angle),
			(angle) => point(28, angle),
			[49, 49],
			[28, 28],
			start,
			end,
			2,
		);
		const samples = Math.ceil(span / 4);
		const polygon = [
			...Array.from({ length: samples + 1 }, (_, step) => point(49, start + (span * step) / samples)),
			...Array.from({ length: samples + 1 }, (_, step) => point(28, end - (span * step) / samples)),
		];
		const minX = Math.min(...polygon.map(([x]) => x)),
			minY = Math.min(...polygon.map(([, y]) => y));
		const width = Math.max(...polygon.map(([x]) => x)) - minX,
			height = Math.max(...polygon.map(([, y]) => y)) - minY;
		const [left, top] = point(38.5, angle);
		const [keyLeft, keyTop] = point(45.5, angle + span / 2 - 7);
		return {
			path,
			clip: `polygon(${polygon.map(([x, y]) => `${(((x - minX) / width) * 100).toFixed(3)}% ${(((y - minY) / height) * 100).toFixed(3)}%`).join(',')})`,
			style: `left:${minX}%;top:${minY}%;width:${width}%;height:${height}%;`,
			contentStyle: `left:${((left - minX) / width) * 100}%;top:${((top - minY) / height) * 100}%;`,
			shortcutStyle: `left:${((keyLeft - minX) / width) * 100}%;top:${((keyTop - minY) / height) * 100}%;`,
			transform: `scale(${100 / width} ${100 / height}) translate(${-minX} ${-minY})`,
		};
	});
	layouts.set(count, result);
	return result;
}

const arcLayouts = new Map<number, readonly { path: string; contentStyle: string; shortcutStyle: string }[]>();

/** Equal-size cards follow a shallow arc; menu state stays in the shared session. */
export function vehicleArcLayout(count: number): readonly { path: string; contentStyle: string; shortcutStyle: string }[] {
	if (!Number.isInteger(count) || count < 1 || count > 5) return [];
	const cached = arcLayouts.get(count);
	if (cached) return cached;
	const width = 112,
		height = 120,
		radius = 14,
		step = 128;
	const slots = Array.from({ length: count }, (_, index) => {
		const offset = index - (count - 1) / 2;
		const x = 320 + offset * step;
		const top = 8 + offset * offset * 6;
		const left = x - width / 2,
			right = x + width / 2,
			bottom = top + height;
		return {
			path: [
				`M ${left + radius} ${top} H ${right - radius}`,
				`Q ${right} ${top} ${right} ${top + radius} V ${bottom - radius}`,
				`Q ${right} ${bottom} ${right - radius} ${bottom} H ${left + radius}`,
				`Q ${left} ${bottom} ${left} ${bottom - radius} V ${top + radius}`,
				`Q ${left} ${top} ${left + radius} ${top} Z`,
			].join(' '),
			contentStyle: `left:${(x / 640) * 100}%;top:${((top + height / 2) / 160) * 100}%;`,
			shortcutStyle: `left:${((right - 8) / 640) * 100}%;top:${((top + 8) / 160) * 100}%;`,
		};
	});
	arcLayouts.set(count, slots);
	return slots;
}
