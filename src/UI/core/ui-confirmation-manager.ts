import type { UiOverlayManager } from './ui-overlay-manager';

export interface UiConfirmationOptions {
	title: string;
	message: string;
	confirmLabel?: string;
	cancelLabel?: string;
	tone?: 'default' | 'danger';
}

interface PendingConfirmation {
	options: UiConfirmationOptions;
	resolve: (confirmed: boolean) => void;
}

interface ActiveConfirmation extends PendingConfirmation {
	instanceId: string;
}

const confirmationOverlayId = 'ui-confirmation';

/** Shared confirmation dialogs use the same overlay stack and focus handling as every other modal. */
export class UiConfirmationManager {
	private readonly queue: PendingConfirmation[] = [];
	private active: ActiveConfirmation | null = null;
	private opening = false;
	private disposed = false;
	private readonly unregisterOverlay: () => void;
	private readonly unsubscribeOverlays: () => void;

	constructor(
		private readonly overlays: UiOverlayManager,
		template: string,
	) {
		this.unregisterOverlay = overlays.register({
			id: confirmationOverlayId,
			template,
			presentation: 'dialog',
			allowOverExclusive: true,
			focus: true,
			hudVisibility: 'all',
			closeOnBackdrop: true,
			closeOnEscape: true,
		});
		this.unsubscribeOverlays = overlays.subscribe((stack) => {
			if (this.active !== null && !stack.some((overlay) => overlay.instanceId === this.active?.instanceId)) {
				const dismissed = this.active;
				this.active = null;
				dismissed.resolve(false);
			}
			if (!this.opening) this.openNext();
		});
	}

	confirm(options: UiConfirmationOptions): Promise<boolean> {
		if (this.disposed) return Promise.resolve(false);
		return new Promise((resolve) => {
			this.queue.push({ options, resolve });
			this.openNext();
		});
	}

	resolve(instanceId: string, confirmed: boolean): void {
		if (this.active?.instanceId !== instanceId) return;

		const completed = this.active;
		this.active = null;
		this.overlays.close(instanceId);
		completed.resolve(confirmed);
		this.openNext();
	}

	destroy(): void {
		if (this.disposed) return;
		this.disposed = true;
		this.unsubscribeOverlays();
		this.overlays.closeByDefinition(confirmationOverlayId);
		this.unregisterOverlay();
		this.active?.resolve(false);
		this.active = null;
		for (const pending of this.queue.splice(0)) pending.resolve(false);
	}

	private openNext(): void {
		if (this.disposed || this.opening || this.active !== null || this.queue.length === 0) return;

		const pending = this.queue.shift()!;
		this.opening = true;
		const instanceId = this.overlays.open(confirmationOverlayId, pending.options);
		this.opening = false;

		if (instanceId === null) {
			this.queue.unshift(pending);
			return;
		}

		this.active = { ...pending, instanceId };
	}
}
