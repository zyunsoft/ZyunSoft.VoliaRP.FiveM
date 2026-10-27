/** Presentation geometry only; menu state and actions stay in ContextMenuSession. */
export interface RadialSlot {
	path: string;
	clip: string;
	style: string;
	contentStyle: string;
	transform: string;
}
const layouts = new Map<number, readonly RadialSlot[]>();
const point = (radius: number, degrees: number) => {
	const radians = (degrees * Math.PI) / 180;
	return [50 + radius * Math.cos(radians), 50 + radius * Math.sin(radians)] as const;
};
const pair = (value: readonly number[]) => value.map((n) => n.toFixed(3)).join(' ');
export function radialLayout(count: number): readonly RadialSlot[] {
	if (count < 1 || count > 10) return [];
	const cached = layouts.get(count);
	if (cached) return cached;
	const span = 360 / Math.max(4, count) - 3;
	const result = Array.from({ length: count }, (_, index) => {
		const angle = -90 + (index * 360) / count;
		const start = angle - span / 2,
			end = angle + span / 2;
		// Trim the arc ends and join them to the radial edges with rounded inner fillets.
		const corner = 2;
		const outerInset = ((corner / 49) * 180) / Math.PI,
			innerInset = ((corner / 28) * 180) / Math.PI;
		const path = [
			`M ${pair(point(49, start + outerInset))}`,
			`A 49 49 0 0 1 ${pair(point(49, end - outerInset))}`,
			`Q ${pair(point(49, end))} ${pair(point(49 - corner, end))}`,
			`L ${pair(point(28 + corner, end))}`,
			`Q ${pair(point(28, end))} ${pair(point(28, end - innerInset))}`,
			`A 28 28 0 0 0 ${pair(point(28, start + innerInset))}`,
			`Q ${pair(point(28, start))} ${pair(point(28 + corner, start))}`,
			`L ${pair(point(49 - corner, start))}`,
			`Q ${pair(point(49, start))} ${pair(point(49, start + outerInset))} Z`,
		].join(' ');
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
		return {
			path,
			clip: `polygon(${polygon.map(([x, y]) => `${(((x - minX) / width) * 100).toFixed(3)}% ${(((y - minY) / height) * 100).toFixed(3)}%`).join(',')})`,
			style: `left:${minX}%;top:${minY}%;width:${width}%;height:${height}%;`,
			contentStyle: `left:${((left - minX) / width) * 100}%;top:${((top - minY) / height) * 100}%;`,
			transform: `scale(${100 / width} ${100 / height}) translate(${-minX} ${-minY})`,
		};
	});
	layouts.set(count, result);
	return result;
}
