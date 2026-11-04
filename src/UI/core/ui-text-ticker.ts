import type { Alpine } from 'alpinejs';

/** A text-only binding: preserve the complete label and scroll only its overflow. */
export function registerTextTicker(alpine: Alpine) {
	alpine.directive('ticker', (element, { expression }, { evaluateLater, effect, cleanup }) => {
		const text = document.createElement('span');
		text.className = 'ui-text-ticker-content';
		element.classList.add('ui-text-ticker');
		element.replaceChildren(text);
		const read = evaluateLater(expression);
		const ownsTitle = !element.hasAttribute('title') && !element.hasAttribute(':title') && !element.hasAttribute('x-bind:title');
		const reduced = matchMedia('(prefers-reduced-motion: reduce)');
		let animation: Animation | undefined;
		let frame: number | undefined;
		let signature = '';
		let previous: { duration: number; travel: number; right: boolean; label: string } | undefined;
		let visible = true;
		let disposed = false;
		const update = () => {
			frame = undefined;
			const style = getComputedStyle(element);
			const width = element.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
			const distance = Math.max(0, text.scrollWidth - width);
			const next = `${width}:${distance}:${style.textAlign}:${text.textContent}:${reduced.matches}:${visible}`;
			if (signature === next) return;
			signature = next;
			const oldTime = Number(animation?.currentTime ?? 0) / 1000;
			const old = previous;
			animation?.cancel();
			animation = undefined;
			previous = undefined;
			element.dataset.textOverflow = String(width > 0 && distance > 1);
			if (width <= 0 || distance <= 1 || !visible || reduced.matches) return;
			const travel = distance / 22;
			const duration = travel * 2 + 4;
			const right = style.textAlign === 'right' || style.textAlign === 'end';
			const start = right ? -distance : 0;
			const end = right ? 0 : -distance;
			previous = { duration, travel, right, label: text.textContent ?? '' };
			animation = text.animate(
				[
					{ transform: `translateX(${start}px)`, offset: 0 },
					{ transform: `translateX(${start}px)`, offset: 2 / duration, easing: 'ease-in-out' },
					{ transform: `translateX(${end}px)`, offset: (2 + travel) / duration },
					{ transform: `translateX(${end}px)`, offset: (4 + travel) / duration, easing: 'ease-in-out' },
					{ transform: `translateX(${start}px)`, offset: 1 },
				],
				{ duration: duration * 1000, iterations: Infinity, easing: 'linear' },
			);
			// Keep the current leg and progress when the viewport changes. HUD layout
			// updates must not send a label back to its starting edge mid-sentence.
			if (old && old.label === previous.label && old.right === right) {
				const phase = oldTime % old.duration;
				const time =
					phase < 2
						? phase
						: phase < 2 + old.travel
							? 2 + ((phase - 2) / old.travel) * travel
							: phase < 4 + old.travel
								? 2 + travel + phase - 2 - old.travel
								: 4 + travel + ((phase - 4 - old.travel) / old.travel) * travel;
				animation.currentTime = time * 1000;
			}
		};
		const schedule = () => {
			if (!disposed && frame === undefined) frame = requestAnimationFrame(update);
		};
		const resize = new ResizeObserver(schedule);
		resize.observe(element);
		resize.observe(text);
		const intersection = new IntersectionObserver(([entry]) => {
			visible = entry.isIntersecting;
			schedule();
		});
		intersection.observe(element);
		reduced.addEventListener('change', schedule);
		effect(() =>
			read((value: unknown) => {
				const label = value == null ? '' : String(value);
				if (text.textContent !== label) text.textContent = label;
				if (ownsTitle) element.title = text.textContent;
				schedule();
			}),
		);
		cleanup(() => {
			disposed = true;
			resize.disconnect();
			intersection.disconnect();
			reduced.removeEventListener('change', schedule);
			if (frame !== undefined) cancelAnimationFrame(frame);
			animation?.cancel();
		});
	});
}
