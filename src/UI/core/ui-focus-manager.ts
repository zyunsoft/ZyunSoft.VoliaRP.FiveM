import Alpine from 'alpinejs';
import { uiContracts } from './ui-contracts';
import type { UiScreenManager } from './ui-screen-manager';
import type { UiOverlayManager } from './ui-overlay-manager';
import type { UiKeyboardManager } from './ui-keyboard-manager';
import { UiModuleScope } from './ui-module-scope';

/** DOM focus belongs to the active UI surface; FiveM focus is synchronized separately. */
export class UiFocusManager {
	private readonly scope = new UiModuleScope();
	private root: HTMLElement | null = null;
	private current: string | null = null;
	private revision = 0;
	private readonly openers = new Map<string, HTMLElement>();
	constructor(
		private readonly host: HTMLElement,
		screens: UiScreenManager,
		overlays: UiOverlayManager,
		keyboard: UiKeyboardManager,
	) {
		const sync = (): void => {
			const stack = overlays.snapshot();
			const top = stack.at(-1);
			if (top?.instanceId === this.current && top.focus && this.root?.isConnected) return;
			const revision = ++this.revision;
			const opener =
				this.current !== null && !stack.some((item) => item.instanceId === this.current) ? this.openers.get(this.current) : undefined;
			for (const entry of stack) {
				if (!this.openers.has(entry.instanceId) && document.activeElement instanceof HTMLElement)
					this.openers.set(entry.instanceId, document.activeElement);
			}
			for (const id of this.openers.keys()) if (!stack.some((entry) => entry.instanceId === id)) this.openers.delete(id);
			this.current = top?.instanceId ?? null;
			this.root = null;
			void Alpine.nextTick(() => {
				if (revision !== this.revision || this.scope.controller.signal.aborted) return;
				const screen = screens.current;
				this.root = top?.focus
					? this.host.querySelector<HTMLElement>(`[data-ui-focus="${CSS.escape(top.definitionId)}"]`)
					: screen !== null && uiContracts.screens[screen.id].focus
						? this.host.querySelector<HTMLElement>('#active-screen')
						: null;
				if (this.root === null) {
					if (opener?.isConnected) opener.focus({ preventScroll: true });
					return;
				}
				// Nested Alpine components populate their controls after mounting.
				requestAnimationFrame(() => {
					if (revision !== this.revision || this.scope.controller.signal.aborted || !this.root) return;
					const initial =
						opener?.isConnected && this.root.contains(opener)
							? opener
							: (this.root.querySelector<HTMLElement>('[data-ui-autofocus]') ?? this.controls()[0]);
					initial?.focus({ preventScroll: true });
				});
			});
		};
		this.scope.own(screens.subscribe(sync));
		this.scope.own(overlays.subscribe(sync));
		for (const key of ['Tab', 'Shift+Tab'])
			this.scope.own(
				keyboard.subscribe(
					key,
					(event) => {
						const controls = this.controls();
						if (controls.length === 0) return false;
						const index = controls.indexOf(document.activeElement as HTMLElement);
						controls[
							index < 0
								? event.shiftKey
									? controls.length - 1
									: 0
								: (index + (event.shiftKey ? -1 : 1) + controls.length) % controls.length
						]?.focus({ preventScroll: true });
					},
					{ priority: 100, allowInteractiveElement: true, when: () => this.root !== null },
				),
			);
	}
	private controls(): HTMLElement[] {
		const modal = [...(this.root?.querySelectorAll<HTMLElement>('[role="dialog"][aria-modal="true"]') ?? [])]
			.filter((element) => element.getClientRects().length > 0)
			.at(-1);
		return [...((modal ?? this.root)?.querySelectorAll<HTMLElement>('button, input, select, textarea, a[href], [tabindex]') ?? [])].filter(
			(element) => element.tabIndex >= 0 && !element.matches(':disabled') && element.getClientRects().length > 0,
		);
	}
	destroy(): void {
		this.revision++;
		this.scope.destroy();
		this.root = null;
		this.openers.clear();
	}
}
