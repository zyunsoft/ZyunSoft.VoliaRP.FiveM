import contract from '../../../../../txData/server/resources/volia/shared/player/chat-message-types.json';
import { isChatMessageType, type ChatMessageType, type PlayerChatMessageType } from './chat-presentation';

export type DeliveryState = (typeof contract.models.uiDeliveryStates)[number];
export type ChatRollbackStatus = 'active' | 'rolledBack';

export interface RecipientChatMessage {
	messageId: string;
	serverRoleplay?: true;
	sequence: number;
	serverTime: string;
	type: ChatMessageType;
	text: string;
	author: { playerId: number; displayName: string };
	metadata?: Record<string, unknown>;
	canRollback: boolean;
	rollbackRemainingMs: number;
	rollbackStatus: ChatRollbackStatus;
}

export interface ChatHistoryItem {
	uiKey: string;
	serverRoleplay?: true;
	messageId?: string;
	sequence?: number;
	requestId?: string;
	serverTime: string;
	author: { playerId: number | null; displayName: string };
	text: string;
	type: ChatMessageType;
	metadata?: Record<string, unknown>;
	canRollback: boolean;
	rollbackDeadline: number;
	rollbackStatus: ChatRollbackStatus;
	rolledBackAt?: number;
	delivery: DeliveryState;
	optimistic: boolean;
	order: number;
}

const messageId = new RegExp(contract.schema.messageIdPattern);
const serverTime = new RegExp(contract.schema.timePattern);
const maximumLength = contract.limits.maximumLength;
const recipientMessageFields = new Set<string>(contract.models.recipientMessage);
const recipientAuthorFields = new Set<string>(contract.models.recipientAuthorSignature);
const acknowledgementFields = new Set<string>(contract.models.acknowledgement);
const uiMessageFields = new Set<string>(contract.models.uiMessage);
const uiMessageRequired = contract.required.uiMessage;
const uiDeliveryStates: readonly string[] = contract.models.uiDeliveryStates;
const acknowledgementSuccessRequired = contract.required.acknowledgementSuccess;
const requestId = new RegExp(contract.schema.requestIdPattern);
const characterId = new RegExp(contract.schema.characterIdPattern);
const rollbackMessageId = new RegExp(contract.schema.messageIdPattern);

export interface ChatRollbackEvent {
	messageId: string;
	status: 'rolledBack';
	rolledBackAt: number;
	serverSessionId: string;
}

export interface ChatRollbackAcknowledgement {
	ok: true;
	requestId: string;
	characterId: string;
	serverSessionId: string;
	messageId: string;
	rolledBackAt: number;
	operationId: string;
}

const rollbackEventFields = new Set<string>(contract.models.rollbackEvent);
const rollbackEventRequired = contract.required.rollbackEvent;
const rollbackAcknowledgementFields = new Set<string>(contract.models.rollbackAcknowledgement);
const rollbackAcknowledgementRequired = contract.required.rollbackAcknowledgement;

export const isChatRollbackEvent = (value: unknown, serverSessionId: string): value is ChatRollbackEvent => {
	if (typeof value !== 'object' || value === null || Array.isArray(value)) return false;
	const event = value as Partial<ChatRollbackEvent>;
	return (
		!Object.keys(value).some((key) => !rollbackEventFields.has(key)) &&
		rollbackEventRequired.every((key) => Object.hasOwn(value, key)) &&
		typeof event.messageId === 'string' &&
		rollbackMessageId.test(event.messageId) &&
		event.status === 'rolledBack' &&
		Number.isSafeInteger(event.rolledBackAt) &&
		(event.rolledBackAt ?? -1) >= 0 &&
		event.serverSessionId === serverSessionId
	);
};

export const isSuccessfulChatRollbackAcknowledgement = (value: unknown): value is ChatRollbackAcknowledgement => {
	if (typeof value !== 'object' || value === null || Array.isArray(value)) return false;
	const acknowledgement = value as Record<string, unknown>;
	return (
		!Object.keys(acknowledgement).some((key) => key !== 'operationId' && !rollbackAcknowledgementFields.has(key)) &&
		rollbackAcknowledgementRequired.every((key) => Object.hasOwn(acknowledgement, key)) &&
		acknowledgement.ok === true &&
		typeof acknowledgement.requestId === 'string' &&
		requestId.test(acknowledgement.requestId) &&
		typeof acknowledgement.characterId === 'string' &&
		characterId.test(acknowledgement.characterId) &&
		typeof acknowledgement.serverSessionId === 'string' &&
		requestId.test(acknowledgement.serverSessionId) &&
		typeof acknowledgement.operationId === 'string' &&
		requestId.test(acknowledgement.operationId) &&
		acknowledgement.operationId === acknowledgement.requestId &&
		typeof acknowledgement.messageId === 'string' &&
		rollbackMessageId.test(acknowledgement.messageId) &&
		Number.isSafeInteger(acknowledgement.rolledBackAt) &&
		(acknowledgement.rolledBackAt as number) >= 0
	);
};

export const isRecipientChatMessage = (value: unknown): value is RecipientChatMessage => {
	if (typeof value !== 'object' || value === null || Array.isArray(value)) return false;
	const item = value as Partial<RecipientChatMessage>;
	if (Object.keys(value).some((key) => !recipientMessageFields.has(key))) return false;
	if (
		typeof item.messageId !== 'string' ||
		!messageId.test(item.messageId) ||
		!Number.isSafeInteger(item.sequence) ||
		(item.sequence ?? -1) < 0 ||
		typeof item.serverTime !== 'string' ||
		!serverTime.test(item.serverTime) ||
		!isChatMessageType(item.type) ||
		(item.serverRoleplay !== undefined && item.serverRoleplay !== true) ||
		typeof item.canRollback !== 'boolean' ||
		!Number.isSafeInteger(item.rollbackRemainingMs) ||
		(item.rollbackRemainingMs ?? -1) < 0 ||
		(item.rollbackRemainingMs ?? Number.MAX_SAFE_INTEGER) > contract.rollback.windowSeconds * 1000 ||
		(item.rollbackStatus !== 'active' && item.rollbackStatus !== 'rolledBack') ||
		typeof item.text !== 'string' ||
		Array.from(item.text).length < 1 ||
		Array.from(item.text).length > maximumLength ||
		typeof item.author !== 'object' ||
		item.author === null ||
		Array.isArray(item.author) ||
		!Number.isSafeInteger(item.author.playerId) ||
		(item.author.playerId ?? -1) < 0 ||
		typeof item.author.displayName !== 'string' ||
		item.author.displayName.length < 1 ||
		item.author.displayName.length > 96
	)
		return false;
	if (Object.keys(item.author).some((key) => !recipientAuthorFields.has(key))) return false;

	const definition = contract.types.find(({ id }) => id === item.type)!;
	const metadataSchema = definition.metadata as Record<string, readonly unknown[]>;
	if (item.metadata === undefined) return Object.keys(metadataSchema).length === 0;
	if (typeof item.metadata !== 'object' || item.metadata === null || Array.isArray(item.metadata)) return false;
	const keys = Object.keys(item.metadata);
	if (keys.length !== Object.keys(metadataSchema).length || keys.some((key) => !Object.hasOwn(metadataSchema, key))) return false;
	return Object.entries(metadataSchema).every(([key, allowedValues]) => allowedValues.includes(item.metadata![key]));
};

export const isSuccessfulChatAcknowledgement = (
	value: unknown,
): value is {
	ok: true;
	requestId: string;
	characterId: string;
	serverSessionId: string;
	message: RecipientChatMessage;
	operationId?: string;
} => {
	if (typeof value !== 'object' || value === null || Array.isArray(value)) return false;
	const acknowledgement = value as Record<string, unknown>;
	return (
		!Object.keys(acknowledgement).some((key) => !acknowledgementFields.has(key)) &&
		acknowledgementSuccessRequired.every((key) => Object.hasOwn(acknowledgement, key)) &&
		acknowledgement.ok === true &&
		typeof acknowledgement.requestId === 'string' &&
		requestId.test(acknowledgement.requestId) &&
		typeof acknowledgement.characterId === 'string' &&
		characterId.test(acknowledgement.characterId) &&
		typeof acknowledgement.serverSessionId === 'string' &&
		requestId.test(acknowledgement.serverSessionId) &&
		(acknowledgement.operationId === undefined ||
			(typeof acknowledgement.operationId === 'string' && requestId.test(acknowledgement.operationId))) &&
		isRecipientChatMessage(acknowledgement.message)
	);
};

export const isChatHistoryItem = (value: unknown): value is ChatHistoryItem => {
	if (typeof value !== 'object' || value === null || Array.isArray(value)) return false;
	const item = value as Partial<ChatHistoryItem>;
	if (
		Object.keys(value).some((key) => !uiMessageFields.has(key)) ||
		!uiMessageRequired.every((key) => Object.hasOwn(value, key)) ||
		typeof item.uiKey !== 'string' ||
		item.uiKey.length < 1 ||
		typeof item.serverTime !== 'string' ||
		!serverTime.test(item.serverTime) ||
		!isChatMessageType(item.type) ||
		(item.serverRoleplay !== undefined && item.serverRoleplay !== true) ||
		typeof item.canRollback !== 'boolean' ||
		!Number.isSafeInteger(item.rollbackDeadline) ||
		(item.rollbackDeadline ?? -1) < 0 ||
		(item.rollbackStatus !== 'active' && item.rollbackStatus !== 'rolledBack') ||
		typeof item.text !== 'string' ||
		Array.from(item.text).length < 1 ||
		Array.from(item.text).length > maximumLength ||
		typeof item.delivery !== 'string' ||
		!uiDeliveryStates.includes(item.delivery) ||
		typeof item.optimistic !== 'boolean' ||
		!Number.isSafeInteger(item.order) ||
		(item.order ?? -1) < 0 ||
		typeof item.author !== 'object' ||
		item.author === null ||
		Array.isArray(item.author) ||
		(item.author.playerId !== null && (!Number.isSafeInteger(item.author.playerId) || item.author.playerId < 0)) ||
		typeof item.author.displayName !== 'string' ||
		item.author.displayName.length < 1 ||
		item.author.displayName.length > 96
	)
		return false;
	if (item.messageId !== undefined && (typeof item.messageId !== 'string' || !messageId.test(item.messageId))) return false;
	if (item.sequence !== undefined && (!Number.isSafeInteger(item.sequence) || item.sequence < 0)) return false;
	if (item.requestId !== undefined && (typeof item.requestId !== 'string' || !requestId.test(item.requestId))) return false;
	if (item.metadata !== undefined && (typeof item.metadata !== 'object' || item.metadata === null || Array.isArray(item.metadata)))
		return false;
	if (item.rolledBackAt !== undefined && (!Number.isSafeInteger(item.rolledBackAt) || item.rolledBackAt < 0)) return false;
	return true;
};

const compareOrder = (left: ChatHistoryItem, right: ChatHistoryItem): number => {
	if (left.sequence !== undefined && right.sequence !== undefined) return left.sequence - right.sequence || left.order - right.order;
	if (left.sequence !== undefined) return -1;
	if (right.sequence !== undefined) return 1;
	return left.order - right.order;
};

export class ChatHistory {
	private readonly items: ChatHistoryItem[] = [];
	private readonly byUiKey = new Map<string, ChatHistoryItem>();
	private readonly byMessageId = new Map<string, ChatHistoryItem>();
	private readonly byRequestId = new Map<string, ChatHistoryItem>();
	private readonly limit: number;
	private nextOrder = 0;
	private evictions = 0;
	private filteredItems: readonly ChatHistoryItem[] | null = null;

	constructor(limit = contract.limits.maximumHistory) {
		if (!Number.isSafeInteger(limit) || limit < 1) throw new RangeError('Розмір історії чату має бути додатним цілим числом.');
		this.limit = limit;
	}

	get length(): number {
		return this.items.length;
	}

	get evictedCount(): number {
		return this.evictions;
	}

	all(): readonly ChatHistoryItem[] {
		return this.items;
	}

	/** Filtering changes the view; the bounded archive always keeps every delivered message. */
	visible(includeServerRoleplay: boolean): readonly ChatHistoryItem[] {
		if (includeServerRoleplay) return this.items;
		return (this.filteredItems ??= this.items.filter((item) => !item.serverRoleplay));
	}

	getByRequestId(requestId: string): ChatHistoryItem | undefined {
		return this.byRequestId.get(requestId);
	}

	getByMessageId(messageId: string): ChatHistoryItem | undefined {
		return this.byMessageId.get(messageId);
	}

	getByKey(uiKey: string): ChatHistoryItem | undefined {
		return this.byUiKey.get(uiKey);
	}

	indexOfKey(uiKey: string): number {
		const item = this.byUiKey.get(uiKey);
		if (!item) return -1;
		let low = 0;
		let high = this.items.length - 1;
		while (low <= high) {
			const middle = (low + high) >>> 1;
			const compared = compareOrder(this.items[middle]!, item);
			if (compared === 0) return middle;
			if (compared < 0) low = middle + 1;
			else high = middle - 1;
		}
		return -1;
	}

	addNotice(text: string, title: string, localTime: string, author?: RecipientChatMessage['author']): ChatHistoryItem {
		const order = this.nextOrder++;
		const item: ChatHistoryItem = {
			uiKey: `notice:${order}`,
			sequence: this.items.reduce((latest, item) => Math.max(latest, item.sequence ?? 0), 0),
			serverTime: localTime,
			author: author ? { ...author } : { playerId: 0, displayName: title },
			text,
			type: 'system',
			canRollback: false,
			rollbackDeadline: 0,
			rollbackStatus: 'active',
			delivery: 'accepted',
			optimistic: false,
			order,
		};
		this.insert(item);
		this.byUiKey.set(item.uiKey, item);
		this.trim();
		return item;
	}

	addOptimistic(requestId: string, type: PlayerChatMessageType, text: string, localTime: string): ChatHistoryItem {
		const found = this.byRequestId.get(requestId);
		if (found) return found;

		const item: ChatHistoryItem = {
			uiKey: `chat:${requestId}`,
			requestId,
			serverTime: localTime,
			author: { playerId: null, displayName: 'Ви' },
			text,
			type,
			canRollback: false,
			rollbackDeadline: 0,
			rollbackStatus: 'active',
			delivery: 'pending',
			optimistic: true,
			order: this.nextOrder++,
		};
		this.insert(item);
		this.byUiKey.set(item.uiKey, item);
		this.byRequestId.set(requestId, item);
		this.trim();
		return item;
	}

	upsert(
		message: RecipientChatMessage,
		requestId?: string,
		rollbackDeadline = 0,
	): { item: ChatHistoryItem; added: boolean; moved: boolean; changed: boolean } {
		let item = requestId ? this.byRequestId.get(requestId) : undefined;
		item ??= this.byMessageId.get(message.messageId);
		if (!item) {
			item = {
				uiKey: requestId ? `chat:${requestId}` : `message:${message.messageId}`,
				order: this.nextOrder++,
				serverTime: message.serverTime,
				author: message.author,
				text: message.text,
				type: message.type,
				...(message.serverRoleplay ? { serverRoleplay: true as const } : {}),
				canRollback: message.canRollback,
				rollbackDeadline,
				rollbackStatus: message.rollbackStatus,
				...(message.metadata ? { metadata: message.metadata } : {}),
				messageId: message.messageId,
				sequence: message.sequence,
				...(requestId ? { requestId } : {}),
				delivery: 'accepted',
				optimistic: false,
			};
			this.insert(item);
			this.byUiKey.set(item.uiKey, item);
			this.byMessageId.set(message.messageId, item);
			if (requestId) this.byRequestId.set(requestId, item);
			this.trim();
			return { item, added: true, moved: false, changed: true };
		}

		const previousIndex = this.items.indexOf(item);
		const unchanged =
			item.messageId === message.messageId &&
			item.serverRoleplay === message.serverRoleplay &&
			item.sequence === message.sequence &&
			item.serverTime === message.serverTime &&
			item.type === message.type &&
			item.text === message.text &&
			item.author.playerId === message.author.playerId &&
			item.author.displayName === message.author.displayName &&
			item.metadata?.result === message.metadata?.result &&
			(item.rollbackStatus === 'rolledBack' || item.rollbackStatus === message.rollbackStatus) &&
			(item.rollbackStatus === 'rolledBack' || item.canRollback === message.canRollback) &&
			(item.rollbackStatus === 'rolledBack' || item.rollbackDeadline === rollbackDeadline) &&
			item.delivery === 'accepted' &&
			(!requestId || item.requestId === requestId);
		if (unchanged) return { item, added: false, moved: false, changed: false };
		if (previousIndex >= 0) this.items.splice(previousIndex, 1);
		if (item.messageId && item.messageId !== message.messageId) this.byMessageId.delete(item.messageId);
		item.messageId = message.messageId;
		item.sequence = message.sequence;
		item.serverTime = message.serverTime;
		item.author = message.author;
		item.text = message.text;
		item.type = message.type;
		item.serverRoleplay = message.serverRoleplay;
		item.metadata = message.metadata;
		if (item.rollbackStatus !== 'rolledBack') {
			item.canRollback = message.canRollback;
			item.rollbackDeadline = rollbackDeadline;
			item.rollbackStatus = message.rollbackStatus;
		}
		item.delivery = 'accepted';
		item.optimistic = false;
		if (requestId) item.requestId = requestId;
		this.insert(item);
		this.byMessageId.set(message.messageId, item);
		if (item.requestId) this.byRequestId.set(item.requestId, item);
		this.trim();
		return { item, added: false, moved: previousIndex !== this.items.indexOf(item), changed: true };
	}

	setDelivery(requestId: string, delivery: DeliveryState): boolean {
		const item = this.byRequestId.get(requestId);
		if (!item || item.delivery === 'accepted') return false;
		item.delivery = delivery;
		return true;
	}

	discardFailedOptimistic(requestId: string): boolean {
		const item = this.byRequestId.get(requestId);
		if (!item || item.delivery !== 'failed' || !item.optimistic || item.messageId !== undefined) return false;
		const index = this.items.indexOf(item);
		if (index < 0) return false;
		this.items.splice(index, 1);
		this.filteredItems = null;
		this.byUiKey.delete(item.uiKey);
		this.byRequestId.delete(requestId);
		return true;
	}

	markRolledBack(messageId: string, rolledBackAt: number): ChatHistoryItem | undefined {
		const item = this.byMessageId.get(messageId);
		if (!item) return undefined;
		if (item.rollbackStatus !== 'rolledBack') {
			item.rollbackStatus = 'rolledBack';
			item.rolledBackAt = rolledBackAt;
		} else if (item.rolledBackAt === undefined || rolledBackAt < item.rolledBackAt) {
			item.rolledBackAt = rolledBackAt;
		}
		return item;
	}

	clear(): void {
		this.items.length = 0;
		this.filteredItems = null;
		this.byUiKey.clear();
		this.byMessageId.clear();
		this.byRequestId.clear();
		this.nextOrder = 0;
		this.evictions = 0;
	}

	private insert(item: ChatHistoryItem): void {
		this.filteredItems = null;
		if (!isChatHistoryItem(item)) throw new TypeError('Елемент історії чату не відповідає спільній моделі UI.');
		let low = 0;
		let high = this.items.length;
		while (low < high) {
			const middle = (low + high) >>> 1;
			if (compareOrder(this.items[middle]!, item) <= 0) low = middle + 1;
			else high = middle;
		}
		this.items.splice(low, 0, item);
	}

	private trim(): void {
		while (this.items.length > this.limit) {
			const removed = this.items.shift()!;
			this.byUiKey.delete(removed.uiKey);
			if (removed.messageId) this.byMessageId.delete(removed.messageId);
			if (removed.requestId) this.byRequestId.delete(removed.requestId);
			this.evictions++;
		}
	}
}

export interface ChatWindowRange {
	start: number;
	end: number;
	top: number;
	bottom: number;
}

/** Індекс списку зі змінною висотою. DOM-вузли створюються лише для виміряних або видимих повідомлень. */
export class ChatVirtualWindow {
	private keys: string[] = [];
	private indexByKey = new Map<string, number>();
	private heights: number[] = [];
	private tree: number[] = [0];
	private readonly knownHeights = new Map<string, number>();
	private readonly estimate: number;

	constructor(
		estimate = contract.limits.estimatedMessageHeight,
		private readonly gap = contract.limits.messageGap,
	) {
		this.estimate = estimate + gap;
	}

	sync(items: readonly ChatHistoryItem[]): void {
		let same = items.length === this.keys.length;
		if (same)
			for (let index = 0; index < items.length; index++)
				if (items[index]!.uiKey !== this.keys[index]) {
					same = false;
					break;
				}
		if (same) return;
		this.keys = items.map(({ uiKey }) => uiKey);
		this.indexByKey = new Map(this.keys.map((key, index) => [key, index]));
		this.heights = this.keys.map((key) => this.knownHeights.get(key) ?? this.estimate);
		this.tree = new Array(this.heights.length + 1).fill(0);
		for (let index = 0; index < this.heights.length; index++) this.add(index, this.heights[index]!);
		const retained = new Set(this.keys);
		for (const key of this.knownHeights.keys()) if (!retained.has(key)) this.knownHeights.delete(key);
	}

	get totalHeight(): number {
		return this.prefix(this.heights.length);
	}

	prefix(endExclusive: number): number {
		let sum = 0;
		for (let index = Math.min(Math.max(endExclusive, 0), this.heights.length); index > 0; index -= index & -index) sum += this.tree[index]!;
		return sum;
	}

	indexOfKey(key: string): number {
		return this.indexByKey.get(key) ?? -1;
	}

	measure(index: number, height: number): number {
		if (index < 0 || index >= this.heights.length || !Number.isFinite(height) || height <= 0) return 0;
		const next = height + this.gap;
		const delta = next - this.heights[index]!;
		if (Math.abs(delta) < 0.5) return 0;
		this.heights[index] = next;
		this.knownHeights.set(this.keys[index]!, next);
		this.add(index, delta);
		return delta;
	}

	range(scrollTop: number, viewportHeight: number, overscan = contract.limits.virtualOverscan): ChatWindowRange {
		const length = this.heights.length;
		if (!length) return { start: 0, end: 0, top: 0, bottom: 0 };
		const safeScrollTop = Math.max(0, Math.min(scrollTop, this.totalHeight));
		const first = this.indexAt(safeScrollTop);
		const last = this.indexAt(safeScrollTop + Math.max(0, viewportHeight));
		const start = Math.max(0, first - overscan);
		const end = Math.min(length, last + overscan + 1);
		return { start, end, top: this.prefix(start), bottom: Math.max(0, this.totalHeight - this.prefix(end)) };
	}

	private add(index: number, delta: number): void {
		for (let cursor = index + 1; cursor < this.tree.length; cursor += cursor & -cursor) this.tree[cursor] += delta;
	}

	private indexAt(position: number): number {
		let index = 0;
		let accumulated = 0;
		let bit = 1;
		while (bit << 1 < this.tree.length) bit <<= 1;
		for (; bit; bit >>= 1) {
			const next = index + bit;
			if (next < this.tree.length && accumulated + this.tree[next]! <= position) {
				index = next;
				accumulated += this.tree[next]!;
			}
		}
		return Math.min(index, this.heights.length - 1);
	}
}
