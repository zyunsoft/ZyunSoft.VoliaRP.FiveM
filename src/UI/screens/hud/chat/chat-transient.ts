import { chatTransientDuration } from '../../../core/ui-player-settings';
import type { ChatHistoryItem } from './chat-history';

/** A bounded live feed; expiration changes presentation, never the chat archive. */
export class ChatTransientFeed {
	private readonly entries = new Map<string, { item: ChatHistoryItem; receivedAt: number }>();
	private timer: ReturnType<typeof setTimeout> | undefined;
	private enabled = false;
	private durationMs = chatTransientDuration.default * 1000;
	private disposed = false;
	private readonly limit = 32;

	constructor(private readonly publish: (items: ChatHistoryItem[]) => void) {}

	configure(enabled: boolean, seconds: number): void {
		if (this.disposed) return;
		const durationMs = Math.max(chatTransientDuration.minimum, Math.min(chatTransientDuration.maximum, seconds)) * 1000;
		if (this.enabled === enabled && this.durationMs === durationMs) return;
		if (this.enabled !== enabled) this.clear();
		this.enabled = enabled;
		this.durationMs = durationMs;
		this.refresh();
	}

	push(item: ChatHistoryItem): void {
		if (!this.enabled || this.disposed) return;
		// Acknowledgements and duplicate deliveries must not restart the lifetime.
		if (!this.entries.has(item.uiKey)) this.entries.set(item.uiKey, { item, receivedAt: performance.now() });
		while (this.entries.size > this.limit) this.entries.delete(this.entries.keys().next().value!);
		this.refresh();
	}

	remove(key: string): void {
		if (this.entries.delete(key)) this.refresh();
	}

	refresh(): void {
		if (this.disposed) return;
		clearTimeout(this.timer);
		this.timer = undefined;
		const now = performance.now();
		let nextExpiry = Infinity;
		for (const [key, entry] of this.entries) {
			const expiry = entry.receivedAt + this.durationMs;
			if (expiry <= now) this.entries.delete(key);
			else nextExpiry = Math.min(nextExpiry, expiry);
		}
		this.publish(
			[...this.entries.values()].map(({ item }) => ({
				...item,
				author: { ...item.author },
				...(item.metadata ? { metadata: { ...item.metadata } } : {}),
			})),
		);
		if (nextExpiry !== Infinity) this.timer = setTimeout(() => this.refresh(), Math.max(1, Math.ceil(nextExpiry - now)));
	}

	clear(): void {
		clearTimeout(this.timer);
		this.timer = undefined;
		this.entries.clear();
		this.publish([]);
	}

	dispose(): void {
		this.clear();
		this.disposed = true;
	}
}
