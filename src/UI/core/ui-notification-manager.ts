export type UiNotificationType = 'success' | 'info' | 'warning' | 'error' | (string & {});

export interface UiNotificationAction {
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

	private nextId = 0;

	push(input: UiNotificationInput): string {
		const duplicate = this.snapshot().find(
			(notification) =>
				notification.type === input.type &&
				notification.title === input.title &&
				notification.message === input.message &&
				notification.action === undefined &&
				input.action === undefined,
		);
		if (duplicate !== undefined) return duplicate.id;

		const id = `notification:${++this.nextId}`;
		const durationMs = input.durationMs ?? UiNotificationManager.defaultDurationMs;
		this.notifications.push({ id, ...input, durationMs });
		this.notify();

		if (durationMs > 0) {
			this.timers.set(
				id,
				setTimeout(() => this.dismiss(id), durationMs),
			);
		}

		return id;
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

		const timer = this.timers.get(id);
		if (timer !== undefined) {
			clearTimeout(timer);
			this.timers.delete(id);
		}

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
