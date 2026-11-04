import type { UiModule, UiModuleContext } from '../../../core/ui-module';
import { uiContracts } from '../../../core/ui-contracts';
import { compassTicks, directionLabel, headingDelta, normalizeHeading } from './compass-math';
import template from './compass.njk?template';

function createCompass(context: UiModuleContext) {
	let root: HTMLElement | null = null;
	let tape: HTMLElement | null = null;
	let label: HTMLElement | null = null;
	const unsubscribers: (() => void)[] = [];
	let requested = false;
	let paused = false;
	let screenVisible = true;
	let frame: number | null = null;
	let target: number | null = null;
	let current: number | null = null;
	let lastTime = 0;
	let active = false;
	const stop = () => {
		if (frame !== null) cancelAnimationFrame(frame);
		frame = null;
		lastTime = 0;
	};
	const applyActive = () => {
		const next = uiContracts.hud.compass.enabled && requested && !paused && screenVisible && !document.hidden;
		if (active === next) return;
		active = next;
		if (!active) {
			stop();
			current = target = null;
			if (label) label.textContent = '—';
		}
		root?.setAttribute('data-compass-active', String(active));
	};

	const draw = () => {
		if (current === null || !tape || !label) return;
		tape.style.transform = `translate3d(${-((normalizeHeading(current) + 360) * 3)}px,0,0)`;
		const degrees = Math.round(normalizeHeading(current)) % 360;
		const text = `${directionLabel(degrees)} ${String(degrees).padStart(3, '0')}°`;
		if (label.textContent !== text) label.textContent = text;
	};
	const tick = (time: number) => {
		frame = null;
		if (!active || target === null || current === null) return;
		const delta = headingDelta(current, target);
		const dt = lastTime ? Math.min(100, time - lastTime) : 16;
		lastTime = time;
		current = normalizeHeading(current + delta * (1 - Math.exp(-dt / 35)));
		if (Math.abs(delta) < 0.01) current = target;
		draw();
		if (current !== target) frame = requestAnimationFrame(tick);
		else lastTime = 0;
	};
	return {
		enabled: uiContracts.hud.compass.enabled,
		ticks: compassTicks,
		mount(element: HTMLElement) {
			root = element;
			tape = element.querySelector('[data-compass-tape]');
			label = element.querySelector('[data-compass-heading]');
			const shape = element.querySelector('[data-compass-backdrop-shape]');
			const backdrop = element.querySelector('.ui-compass-backdrop');
			const resize = new ResizeObserver(() => {
				const width = element.clientWidth;
				const height = backdrop ? Number.parseFloat(getComputedStyle(backdrop).height) : 0;
				if (!width || !height || !shape) return;
				const shoulder = height * 0.64;
				const left = (width - 140) / 2;
				const right = width - left;
				const join = Math.max(0, Math.min(10, left - 14));
				shape.setAttribute(
					'd',
					[
						'M 14 0',
						`H ${width - 14}`,
						`Q ${width} 0 ${width} 14`,
						`V ${shoulder - 14}`,
						`Q ${width} ${shoulder} ${width - 14} ${shoulder}`,
						`H ${right + join}`,
						`Q ${right} ${shoulder} ${right} ${shoulder + join}`,
						`V ${height - 12}`,
						`Q ${right} ${height} ${right - 12} ${height}`,
						`H ${left + 12}`,
						`Q ${left} ${height} ${left} ${height - 12}`,
						`V ${shoulder + join}`,
						`Q ${left} ${shoulder} ${left - join} ${shoulder}`,
						'H 14',
						`Q 0 ${shoulder} 0 ${shoulder - 14}`,
						'V 14 Q 0 0 14 0 Z',
					].join(' '),
				);
			});
			resize.observe(element);
			unsubscribers.push(() => resize.disconnect());
			unsubscribers.push(
				context.nui.on('ui:compass', (message) => {
					const value = message.payload as { heading?: unknown } | null;
					if (!active || typeof value?.heading !== 'number' || !Number.isFinite(value.heading)) return;
					target = normalizeHeading(value.heading);
					if (current === null) {
						current = target;
						draw();
					} else if (frame === null) frame = requestAnimationFrame(tick);
				}),
			);
			unsubscribers.push(
				context.nui.on('ui:pause-state', (message) => {
					paused = message.active === true;
					applyActive();
				}),
			);
			unsubscribers.push(
				context.nui.on('ui:screen', (message) => {
					screenVisible = message.visible !== false;
					applyActive();
				}),
			);
			document.addEventListener('visibilitychange', applyActive);
			unsubscribers.push(() => document.removeEventListener('visibilitychange', applyActive));
		},
		setActive(value: boolean) {
			requested = value;
			applyActive();
		},
		destroy() {
			active = false;
			stop();
			for (const unsubscribe of unsubscribers) unsubscribe();
			unsubscribers.length = 0;
			root = tape = label = null;
		},
	};
}

export const compassModule: UiModule = {
	id: 'compass',
	register(context) {
		context.data('hudCompass', () => createCompass(context));
		context.hudComponents.register({ id: 'compass', region: 'top-center', order: 0, template });
	},
};
