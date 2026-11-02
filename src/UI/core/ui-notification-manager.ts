export type UiNotificationType = 'success' | 'info' | 'warning' | 'error' | (string & {});

export interface UiNotificationAction {
	/** Stable identity of the action and its target, independent of the callback instance. */
	key: string;
	label: string;
	run: () => void;
}

export interface UiNotificationInput {
	type: UiNotificationType;
	title?: string;
	message: string;
	durationMs?: number;
	dismissible?: boolean;
	action?: UiNotificationAction;
}

export interface UiNotification extends UiNotificationInput {
	id: string;
}

type NotificationListener = (notifications: readonly UiNotification[]) => void;

export class UiNotificationManager {
	private static readonly maxVisibleNotifications = 5;

	private static readonly defaultDurationMs = 5000;

	private readonly notifications: UiNotification[] = [];

	private readonly timers = new Map<string, ReturnType<typeof setTimeout>>();

	private readonly listeners = new Set<NotificationListener>();
	private readonly routes = new Set<(input: UiNotificationInput) => string | undefined>();

	private nextId = 0;

	/** A feature may deliver feedback through another shared surface; unavailable routes fall back to a toast. */
	route(deliver: (input: UiNotificationInput) => string | undefined): () => void {
		this.routes.add(deliver);
		return () => {
			this.routes.delete(deliver);
		};
	}

	push(input: UiNotificationInput): string {
		for (const deliver of this.routes) {
			const id = deliver(input);
			if (id !== undefined) return id;
		}
		const durationMs = input.durationMs ?? UiNotificationManager.defaultDurationMs;
		const duplicate = this.notifications.find(
			(notification) =>
				notification.type === input.type &&
				notification.message === input.message &&
				notification.title === input.title &&
				((notification.action === undefined && input.action === undefined) ||
					(input.action !== undefined && input.action.key.trim() !== '' && notification.action?.key === input.action.key)),
		);
		if (duplicate !== undefined) {
			const index = this.notifications.indexOf(duplicate);
			if (index >= 0) {
				this.clearDismissTimer(duplicate.id);
				this.notifications.splice(index, 1);
			}
			const id = `notification:${++this.nextId}`;
			this.notifications.push({ id, ...input, durationMs });
			this.notify();
			this.scheduleDismiss(id, durationMs);
			return id;
		}

		const id = `notification:${++this.nextId}`;
		this.notifications.push({ id, ...input, durationMs });
		this.notify();
		this.scheduleDismiss(id, durationMs);

		return id;
	}

	private scheduleDismiss(id: string, durationMs: number): void {
		this.clearDismissTimer(id);

		if (durationMs > 0)
			this.timers.set(
				id,
				setTimeout(() => this.dismiss(id), durationMs),
			);
	}

	private clearDismissTimer(id: string): void {
		const timer = this.timers.get(id);
		if (timer !== undefined) clearTimeout(timer);
		this.timers.delete(id);
	}

	success(message: string, options: Omit<UiNotificationInput, 'type' | 'message'> = {}): string {
		return this.push({ ...options, message, type: 'success' });
	}

	info(message: string, options: Omit<UiNotificationInput, 'type' | 'message'> = {}): string {
		return this.push({ ...options, message, type: 'info' });
	}

	warning(message: string, options: Omit<UiNotificationInput, 'type' | 'message'> = {}): string {
		return this.push({ ...options, message, type: 'warning' });
	}

	error(message: string, options: Omit<UiNotificationInput, 'type' | 'message'> = {}): string {
		return this.push({ ...options, message, type: 'error' });
	}

	dismiss(id: string): void {
		const index = this.notifications.findIndex((notification) => notification.id === id);
		if (index < 0) {
			return;
		}

		this.clearDismissTimer(id);

		this.notifications.splice(index, 1);
		this.notify();
	}

	clear(): void {
		for (const timer of this.timers.values()) {
			clearTimeout(timer);
		}

		this.timers.clear();
		this.notifications.length = 0;
		this.notify();
	}

	snapshot(): readonly UiNotification[] {
		return this.notifications.slice(-UiNotificationManager.maxVisibleNotifications);
	}

	pendingCount(): number {
		return Math.max(0, this.notifications.length - UiNotificationManager.maxVisibleNotifications);
	}

	subscribe(listener: NotificationListener): () => void {
		this.listeners.add(listener);
		listener(this.snapshot());

		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		const visibleNotifications = this.snapshot();

		for (const listener of this.listeners) {
			listener(visibleNotifications);
		}
	}
}
