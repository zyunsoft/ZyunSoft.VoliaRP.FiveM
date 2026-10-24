import type { UiModule } from '../../../core/ui-module';
import template from './address.njk?template';
// Лише відображення: вимірює переповнення, не визначає адресу або геометрію радара.
function createAddressTicker() {
	let resize: ResizeObserver | null = null;
	let mutations: MutationObserver | null = null;
	let frame: number | null = null;
	const animations = new Map<HTMLElement, { animation: Animation; distance: number; text: string }>();
	return {
		mount(root: HTMLElement) {
			const update = () => {
				frame = null;
				for (const text of root.querySelectorAll<HTMLElement>('[data-address-ticker]')) {
					const distance = Math.max(0, text.scrollWidth - (text.parentElement?.clientWidth ?? 0));
					const previous = animations.get(text);
					if (previous?.distance === distance && previous.text === text.textContent) continue;
					previous?.animation.cancel();
					animations.delete(text);
					if (distance <= 1) continue;
					const travel = distance / 22;
					const duration = travel * 2 + 4;
					const animation = text.animate(
						[
							{ transform: 'translateX(0)', offset: 0 },
							{ transform: 'translateX(0)', offset: 2 / duration },
							{ transform: `translateX(-${distance}px)`, offset: (2 + travel) / duration },
							{ transform: `translateX(-${distance}px)`, offset: (4 + travel) / duration },
							{ transform: 'translateX(0)', offset: 1 },
						],
						{ duration: duration * 1000, iterations: Infinity, easing: 'linear' },
					);
					animations.set(text, { animation, distance, text: text.textContent ?? '' });
				}
			};
			const schedule = () => {
				if (frame === null) frame = requestAnimationFrame(update);
			};
			resize = new ResizeObserver(schedule);
			resize.observe(root);
			for (const text of root.querySelectorAll<HTMLElement>('[data-address-ticker]')) resize.observe(text);
			mutations = new MutationObserver(schedule);
			mutations.observe(root, { subtree: true, childList: true, characterData: true });
			schedule();
		},
		destroy() {
			resize?.disconnect();
			mutations?.disconnect();
			if (frame !== null) cancelAnimationFrame(frame);
			for (const { animation } of animations.values()) animation.cancel();
			animations.clear();
		},
	};
}

export const addressModule: UiModule = {
	id: 'address',
	register(context) {
		context.data('addressTicker', createAddressTicker);
		context.hudComponents.register({ id: 'address', region: 'radar-top', order: 10, template });
	},
};
