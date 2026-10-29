import Alpine from 'alpinejs';
import { registerContextMenuStrip } from './context-menu-strip';
import type { UiModule, UiModuleContext } from '../../core/ui-module';
import { ContextMenuSession } from '../../core/context-menu/session';
import template from './context-menu.njk?template';
import { radialLayout } from './radial-layout';

interface Snapshot {
	menuId: string;
	allowed: boolean;
	toggleKey: string;
	activateKey?: string;
	validateBeforeAction?: boolean;
	context?: Readonly<Record<string, unknown>>;
}
function panel(context: UiModuleContext) {
	let root: HTMLElement | null = null;
	let disposed = false;
	let closing = false;
	let validateBeforeAction = false;
	let instanceId: string | undefined;
	let nextRepeat = 0,
		nextWheel = 0,
		lastWheelDirection = 0,
		wheelDelta = 0;
	let input: 'keyboard' | 'pointer' = 'pointer';
	let pointerX = -1,
		pointerY = -1;
	const releases: (() => void)[] = [];
	const animations = new Set<Animation>();
	const session = Alpine.reactive(
		new ContextMenuSession(
			context.contextMenus,
			context.settings,
			(message) => context.notifications.error(message),
			async (menuContext) => {
				if (!validateBeforeAction || !context.nui.isGame) return true;
				const result = await context.nui.post<{ allowed?: boolean }>('context-menu-validate', { menuId: menuContext.menuId });
				if (result.ok && result.allowed === true) return true;
				if (current()) close();
				return false;
			},
		),
	);
	const reducedMotion = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;
	const current = () => !disposed && context.overlays.current?.instanceId === instanceId;
	const animate = (target: HTMLElement | null | undefined, frames: Keyframe[], duration = 190) => {
		if (!target || reducedMotion()) return;
		const running = target.getAnimations();
		if (running.length > 0) {
			const currentStyle = getComputedStyle(target);
			frames = [{ ...frames[0], transform: currentStyle.transform, opacity: currentStyle.opacity }, ...frames.slice(1)];
		}
		for (const animation of running) animation.cancel();
		const animation = target.animate(frames, { duration, easing: 'cubic-bezier(0.2, 0.75, 0.25, 1)' });
		animations.add(animation);
		void animation.finished.then(
			() => animations.delete(animation),
			() => animations.delete(animation),
		);
		return animation;
	};
	const finishClose = () => {
		if (current()) context.overlays.closeByDefinition('context-menu');
	};
	const close = () => {
		if (closing || !current()) return;
		closing = true;
		if (root) root.inert = true;
		const animation = animate(
			root?.querySelector<HTMLElement>('[data-radial-shell]'),
			[
				{ opacity: 1, transform: 'scale(1)' },
				{ opacity: 0, transform: 'scale(0.95)' },
			],
			130,
		);
		if (animation) void animation.finished.then(finishClose, () => {});
		else finishClose();
	};
	const focusSelected = () => {
		void Alpine.nextTick(() => {
			if (!current() || closing) return;
			root?.querySelector<HTMLElement>('[data-context-selected="true"]')?.focus({ preventScroll: true });
		});
	};
	const transition = (kind: 'inside' | 'outside' | 'page', direction = 1) => {
		void Alpine.nextTick(() => {
			if (!current() || closing) return;
			const transform = kind === 'inside' ? 'scale(0.97)' : kind === 'outside' ? 'scale(1.03)' : `rotate(${direction * 4}deg) scale(0.98)`;
			animate(root?.querySelector<HTMLElement>('[data-radial-level]'), [
				{ opacity: 1, transform },
				{ opacity: 1, transform: 'rotate(0) scale(1)' },
			]);
		});
	};
	const refresh = () => {
		if (!current() || closing || !session.context) return;
		if (!context.contextMenus.available(session.context)) {
			finishClose();
			return;
		}
		session.refresh();
		if (input === 'keyboard') focusSelected();
	};
	const changePage = (direction: number) => {
		if (!current() || closing) return false;
		const previous = session.pageNumber;
		session.page(direction);
		if (session.pageNumber === previous) return false;
		transition('page', direction);
		focusSelected();
		return true;
	};
	const moveSelection = (direction: number) => {
		if (!current() || closing) return false;
		const previousPage = session.pageNumber,
			previousKey = session.level?.selectedKey;
		session.move(direction);
		if (session.pageNumber !== previousPage) transition('page', direction);
		focusSelected();
		return session.level?.selectedKey !== previousKey;
	};
	return {
		session,
		toggleKey: 'M',
		get showToggleKey() {
			return this.toggleKey.toUpperCase() !== this.keys.activate.toUpperCase();
		},
		keys: {
			previousSlot: 'A',
			nextSlot: 'D',
			activate: 'E',
			back: 'S',
			previousPage: 'Q',
			nextPage: 'W',
			favorite: 'F',
		},
		keyLabel(key: string) {
			return (
				(
					{
						ArrowLeft: '←',
						ArrowRight: '→',
						ArrowUp: '↑',
						ArrowDown: '↓',
						Backspace: '⌫',
						Enter: '↵',
						PageUp: 'PgUp',
						PageDown: 'PgDn',
					} as Record<string, string>
				)[key] ?? key
			);
		},
		get layout() {
			return radialLayout(session.visibleRows.length);
		},
		mount(element: HTMLElement) {
			root = element;
			instanceId = context.overlays.current?.instanceId;
			const data = context.overlays.current?.data as Partial<Snapshot> | undefined;
			if (
				!data?.menuId ||
				!session.open(
					data.menuId,
					typeof data.context === 'object' && data.context !== null && !Array.isArray(data.context) ? data.context : {},
				)
			) {
				finishClose();
				return;
			}
			this.toggleKey =
				typeof data.toggleKey === 'string' && data.toggleKey.length > 0 && data.toggleKey.length <= 32 ? data.toggleKey : 'M';
			validateBeforeAction = data.validateBeforeAction === true;
			const toggle = this.toggleKey.toUpperCase();
			const activate =
				typeof data.activateKey === 'string' && data.activateKey.length > 0 && data.activateKey.length <= 32 ? data.activateKey : 'E';
			const reserved = new Set([toggle, activate.toUpperCase(), 'ESCAPE']);
			const choose = (...candidates: string[]) => candidates.find((candidate) => !reserved.has(candidate.toUpperCase()))!;
			this.keys = {
				previousSlot: choose('A', 'ArrowLeft', 'Home'),
				nextSlot: choose('D', 'ArrowRight', 'End'),
				activate,
				back: choose('S', 'Backspace', 'ArrowDown'),
				previousPage: choose('Q', 'PageUp', '['),
				nextPage: choose('W', 'PageDown', ']'),
				favorite: choose('F', 'G', 'F2'),
			};
			releases.push(context.contextMenus.subscribe(refresh), context.settings.subscribe(refresh));
			const mouseBack = (event: MouseEvent) => {
				if (event.button !== 2 || !current() || closing) return;
				event.preventDefault();
				event.stopPropagation();
				this.back();
			};
			const suppressContextMenu = (event: MouseEvent) => {
				if (!current()) return;
				event.preventDefault();
				event.stopPropagation();
			};
			window.addEventListener('mousedown', mouseBack, true);
			window.addEventListener('contextmenu', suppressContextMenu, true);
			releases.push(
				() => window.removeEventListener('mousedown', mouseBack, true),
				() => window.removeEventListener('contextmenu', suppressContextMenu, true),
			);

			const registered = new Set<string>();
			const key = (name: string, action: () => void, repeat = false, respectButton = false) => {
				const normalized = name.toUpperCase();
				if (registered.has(normalized)) return;
				registered.add(normalized);
				releases.push(
					context.keyboard.subscribe(
						name,
						(event) => {
							const button = event.target instanceof Element ? event.target.closest('button') : null;
							if (respectButton && button && button.getAttribute('role') !== 'menuitem') return false;
							if (event.repeat && (!repeat || performance.now() < nextRepeat)) return;
							nextRepeat = performance.now() + (event.repeat ? 110 : 250);
							input = 'keyboard';
							action();
						},
						{ priority: 70, allowInteractiveElement: true, stopPropagation: true, when: () => current() && !closing },
					),
				);
			};
			key('Escape', close);
			key(
				this.keys.activate,
				() => {
					void this.activate();
				},
				false,
				this.keys.activate === 'Enter',
			);
			if (this.showToggleKey) key(this.toggleKey, close);
			for (const [index, number] of ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'].entries())
				key(number, () => {
					const row = session.visibleRows[index];
					if (!row) return;
					session.select(row.key);
					focusSelected();
				});
			key(
				this.keys.previousSlot,
				() => {
					moveSelection(-1);
				},
				true,
			);
			key(
				this.keys.nextSlot,
				() => {
					moveSelection(1);
				},
				true,
			);
			key(
				'ArrowLeft',
				() => {
					moveSelection(-1);
				},
				true,
			);
			key(
				'ArrowRight',
				() => {
					moveSelection(1);
				},
				true,
			);
			key(
				'Enter',
				() => {
					void this.activate();
				},
				false,
				true,
			);
			key(this.keys.previousPage, () => {
				changePage(-1);
			});
			key(this.keys.nextPage, () => {
				changePage(1);
			});
			key('PageUp', () => {
				changePage(-1);
			});
			key('PageDown', () => {
				changePage(1);
			});
			key(this.keys.back, () => this.back());
			key('Backspace', () => this.back());
			key(this.keys.favorite, () => {
				void session.toggleFavorite();
			});
			animate(
				root.querySelector<HTMLElement>('[data-radial-shell]'),
				[
					{ opacity: 0, transform: 'scale(0.93)' },
					{ opacity: 1, transform: 'scale(1)' },
				],
				220,
			);
			focusSelected();
		},
		point(event: PointerEvent) {
			if (closing || !current()) return;
			if (event.clientX === pointerX && event.clientY === pointerY && input === 'keyboard') return;
			pointerX = event.clientX;
			pointerY = event.clientY;
			input = 'pointer';
			const key = (event.target as Element).closest<HTMLElement>('[data-context-key]')?.dataset.contextKey;
			if (key) session.select(key);
		},
		wheel(event: WheelEvent) {
			event.preventDefault();
			event.stopPropagation();
			if (closing || !current()) return;
			const now = performance.now();
			let delta = event.deltaY;
			if (event.deltaMode === 1) delta *= 16;
			else if (event.deltaMode === 2) delta *= root?.clientHeight ?? window.innerHeight;
			if (!delta) return;
			const direction = Math.sign(delta);
			if (now < nextWheel && direction === lastWheelDirection) {
				wheelDelta = 0;
				return;
			}
			if (wheelDelta && direction !== Math.sign(wheelDelta)) wheelDelta = 0;
			wheelDelta += delta;
			if (Math.abs(wheelDelta) < 45) return;
			wheelDelta = 0;
			if (moveSelection(direction)) {
				lastWheelDirection = direction;
				nextWheel = now + 90;
			}
		},
		page: changePage,
		async activate(key = session.level?.selectedKey) {
			if (closing || !current()) return;
			const depth = session.depth;
			await session.activate(key);
			if (session.depth > depth) transition('inside');
			focusSelected();
		},
		back() {
			if (closing || !current() || session.depth <= 1) return;
			if (session.back()) {
				transition('outside');
				focusSelected();
			}
		},
		close,
		destroy() {
			disposed = true;
			for (const release of releases.splice(0)) release();
			for (const animation of animations) animation.cancel();
			animations.clear();
			session.close();
			root = null;
		},
	};
}
export const contextMenuModule: UiModule = {
	id: 'context-menus',
	register(context) {
		registerContextMenuStrip(context);
		context.overlays.register({
			id: 'context-menu',
			screens: ['game'],
			template,
			presentation: 'floating',
			exclusive: true,
			focus: true,
			hideRadar: false,
			hudVisibility: 'all',
			closeOnEscape: true,
			closeOnBackdrop: false,
		});
		context.data('contextMenuPanel', () => panel(context));
		context.nui.on('ui:context-menu', (message) => {
			if ((message.payload as { presentation?: string })?.presentation === 'strip') return;
			const snapshot = message.payload as Snapshot | null;
			if (!snapshot || typeof snapshot.menuId !== 'string') return;
			const current = context.overlays.current;
			const sameMenu = current?.definitionId === 'context-menu' && (current.data as { menuId?: string })?.menuId === snapshot.menuId;
			if (snapshot.allowed !== true) {
				if (sameMenu) context.overlays.closeByDefinition('context-menu');
				return;
			}
			const data =
				typeof snapshot.context === 'object' && snapshot.context !== null && !Array.isArray(snapshot.context) ? snapshot.context : {};
			if (!context.contextMenus.available({ menuId: snapshot.menuId, data })) return;
			if (current !== null) {
				if (sameMenu) context.overlays.closeByDefinition('context-menu');
				return;
			}
			context.overlays.open('context-menu', snapshot);
		});
	},
};
