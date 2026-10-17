export type UiKeyboardHandler = (event: KeyboardEvent) => boolean | void;

export type UiKeyboardCombination = string | readonly string[];

export interface UiKeyboardSubscriptionOptions {
	priority?: number;
	preventDefault?: boolean;
	stopPropagation?: boolean;
	allowInteractiveElement?: boolean;
	when?: () => boolean;
}

interface UiKeyboardSubscription extends UiKeyboardSubscriptionOptions {
	id: number;
	keys: readonly string[];
	handler: UiKeyboardHandler;
}

export class UiKeyboardManager {
	private readonly subscriptions = new Map<number, UiKeyboardSubscription>();

	private nextId = 0;

	private readonly onKeydown = (event: KeyboardEvent): void => {
		const targetIsInteractive = this.isInteractiveElement(event.target);
		const subscriptions = [...this.subscriptions.values()]
			.filter((subscription) => this.matches(subscription.keys, event))
			.filter((subscription) => subscription.allowInteractiveElement || !targetIsInteractive)
			.filter((subscription) => subscription.when === undefined || subscription.when())
			.sort((left, right) => (right.priority ?? 0) - (left.priority ?? 0));

		for (const subscription of subscriptions) {
			if (subscription.handler(event) === false) {
				continue;
			}

			if (subscription.preventDefault !== false) {
				event.preventDefault();
			}

			if (subscription.stopPropagation === true) {
				event.stopPropagation();
			}

			break;
		}
	};

	constructor() {
		window.addEventListener('keydown', this.onKeydown);
	}

	subscribe(combination: UiKeyboardCombination, handler: UiKeyboardHandler, options: UiKeyboardSubscriptionOptions = {}): () => void {
		const id = ++this.nextId;
		const keys = typeof combination === 'string' ? combination.split('+').map((key) => key.trim()) : combination;
		this.subscriptions.set(id, { id, keys, handler, ...options });

		return () => this.subscriptions.delete(id);
	}

	destroy(): void {
		window.removeEventListener('keydown', this.onKeydown);
		this.subscriptions.clear();
	}

	private isInteractiveElement(target: EventTarget | null): boolean {
		return target instanceof Element && target.closest('button, input, textarea, select, a, [contenteditable="true"]') !== null;
	}

	private matches(keys: readonly string[], event: KeyboardEvent): boolean {
		const normalizedKeys = keys.map((key) => this.normalizeKey(key));
		const mainKey = normalizedKeys.find((key) => !this.isModifier(key));

		if (mainKey === undefined || !this.matchesMainKey(mainKey, event)) {
			return false;
		}

		return (
			event.ctrlKey === normalizedKeys.includes('control') &&
			event.shiftKey === normalizedKeys.includes('shift') &&
			event.altKey === normalizedKeys.includes('alt') &&
			event.metaKey === normalizedKeys.includes('meta')
		);
	}

	private isModifier(key: string): boolean {
		return key === 'control' || key === 'shift' || key === 'alt' || key === 'meta';
	}

	private normalizeKey(key: string): string {
		switch (key.toLowerCase()) {
			case 'ctrl':
			case 'control':
				return 'control';
			case 'esc':
				return 'escape';
			case 'return':
				return 'enter';
			case 'cmd':
			case 'command':
			case 'win':
				return 'meta';
			default:
				return key.toLowerCase();
		}
	}

	private matchesMainKey(key: string, event: KeyboardEvent): boolean {
		if (this.normalizeKey(event.key) === key) return true;
		return /^[a-z]$/.test(key) && event.code.toLowerCase() === `key${key}`;
	}
}
