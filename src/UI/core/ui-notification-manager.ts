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
	private readonly notifications: UiNotification[] = [];

	private readonly timers = new Map<string, ReturnType<typeof setTimeout>>();

	private readonly listeners = new Set<NotificationListener>();

	private nextId = 0;

	push(input: UiNotificationInput): string {
		const id = `notification:${++this.nextId}`;
		this.notifications.push({ id, ...input });
		this.notify();

		const durationMs = input.durationMs ?? 4500;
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
		return this.notifications;
	}

	subscribe(listener: NotificationListener): () => void {
		this.listeners.add(listener);
		listener(this.notifications);

		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		for (const listener of this.listeners) {
			listener(this.notifications);
		}
	}
}
