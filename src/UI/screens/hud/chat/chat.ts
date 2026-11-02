import { ChatTransientFeed } from './chat-transient';
import Alpine from 'alpinejs';
import ukrainianEmojiI18n from '@emoji-mart/data/i18n/uk.json';

import type { UiModuleContext } from '../../../core/ui-module';
import type { UiModule } from '../../../core/ui-module';
import type { UiOverlayManager } from '../../../core/ui-overlay-manager';
import {
	chatContract,
	chatMessageTypes,
	chatTypeIcon,
	chatTypeLabel,
	defaultChatMessageType,
	isPlayerChatMessageType,
	type ChatMessageType,
	type PlayerChatMessageType,
} from './chat-presentation';
import {
	ChatHistory,
	ChatVirtualWindow,
	isChatRollbackEvent,
	isSuccessfulChatAcknowledgement,
	isSuccessfulChatRollbackAcknowledgement,
	isRecipientChatMessage,
	type RecipientChatMessage,
	type ChatHistoryItem,
	type DeliveryState,
} from './chat-history';
import hudTemplate from './chat-hud.njk?template';

export type { ChatMessageType } from './chat-presentation';

interface ChatAnchor {
	uiKey: string;
	offset: number;
}

interface ChatStore {
	messages: ChatHistoryItem[];
	types: readonly PlayerChatMessageType[];
	maximumMessageLength: number;
	characterId: string | null;
	serverSessionId: string | null;
	composerOpen: boolean;
	transientEnabled: boolean;
	transientMode: boolean;
	previewMessages: ChatHistoryItem[];
	serverRoleplayVisible: boolean;
	setRoleplayVisibility(visible: boolean): void;
	transientMessages: ChatHistoryItem[];
	configureTransient(enabled: boolean, seconds: number): void;
	followLatest: boolean;
	newMessages: number;
	rollbackClock: number;
	topSpacer: number;
	bottomSpacer: number;
	historyLength: number;
	canSend: boolean;
	ownAuthor: ChatHistoryItem['author'] | null;
	setContext(characterId: unknown, serverSessionId: unknown, author?: unknown): void;
	attachHistory(element: HTMLElement | null): void;
	dispose(): void;
	markScrollIntent(event: Event): void;
	trackHistory(event: Event): void;
	observeMessage(element: HTMLElement): void;
	indexOf(uiKey: string): number;
	scrollToLatest(): void;
	appendDemo(type: PlayerChatMessageType, text: string): void;
	appendOptimistic(requestId: string, type: PlayerChatMessageType, text: string): void;
	setDelivery(requestId: string, state: DeliveryState): void;
	discardRejected(requestId: string): void;
	accept(message: unknown, requestId: string, characterId: unknown, serverSessionId: unknown): boolean;
	isAcceptedRequest(requestId: string): boolean;
	receive(payload: unknown): string | undefined;
	notice(text: string, title: string): string | undefined;
	markRolledBack(payload: unknown): boolean;
	label(type: ChatMessageType): string;
	icon(type: ChatMessageType): string;
}

interface ChatComposerController {
	type: PlayerChatMessageType;
	text: string;
	sendState: 'idle' | 'sending' | 'pending' | 'error';
	input: HTMLInputElement | null;
	emojiPickerEnabled: boolean;
	emojiPickerOpen: boolean;
	emojiPickerLoading: boolean;
	emojiPickerHost: HTMLElement | null;
	emojiPickerSelectionStart: number;
	emojiPickerSelectionEnd: number;
	characterCount(): number;
	initialize(form: HTMLElement): void;
	initializeComposer(form: HTMLElement): void;
	limitText(event: Event): void;
	preserveEmojiSelection(event: Event): void;
	toggleEmojiPicker(): Promise<void>;
	closeEmojiPicker(): void;
	closeEmojiPickerOutside(event: Event): void;
	updateEmojiPickerAccent(): void;
	insertEmoji(emoji: string): void;
	close(): void;
	selectType(type: PlayerChatMessageType): void;
	confirmReceived(requestId: string): void;
	resetForContext(): void;
	rollbackPendingMessageId: string | null;
	rollbackMessage(message: ChatHistoryItem): Promise<void>;
	sending: boolean;
	send(event: SubmitEvent): Promise<void>;
}

const maximumMessageLength = chatContract.limits.maximumLength;
const maximumHistory = chatContract.limits.maximumHistory;
const historyBottomTolerance = 20;
const requestIdPattern = new RegExp(chatContract.schema.requestIdPattern);
const characterIdPattern = new RegExp(chatContract.schema.characterIdPattern);
const recipientEnvelopeFields = new Set<string>(chatContract.models.recipientEnvelope);

interface EmojiPickerAssets {
	Picker: new (options: Record<string, unknown>) => HTMLElement;
	data: unknown;
}

let emojiPickerAssets: Promise<EmojiPickerAssets> | undefined;

const loadEmojiPickerAssets = (): Promise<EmojiPickerAssets> => {
	if (!emojiPickerAssets) {
		emojiPickerAssets = Promise.all([import('emoji-mart'), import('@emoji-mart/data')])
			.then(([emojiMart, emojiData]) => ({
				Picker: emojiMart.Picker as unknown as EmojiPickerAssets['Picker'],
				data: (emojiData as unknown as { default: unknown }).default,
			}))
			.catch((error: unknown) => {
				emojiPickerAssets = undefined;
				throw error;
			});
	}
	return emojiPickerAssets;
};

// Тимчасово дозволяємо всім; під'єднаємо VIP-перевірку, коли вона з'явиться.
const canUseChatEmojiPicker = (): boolean => true;

const chatEmojiPickerI18n = {
	...ukrainianEmojiI18n,
	categories: {
		...ukrainianEmojiI18n.categories,
		custom: 'Власні',
		flags: 'Прапори',
	},
};

const countCharacters = (text: string): number => Array.from(text).length;

const shouldAutoCloseAfterSend = (): boolean =>
	(Alpine.store('playerSettings') as { chatAutoCloseAfterSend?: unknown } | undefined)?.chatAutoCloseAfterSend === true;

const formatMessageTime = (date: Date): string =>
	`${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}:${date.getSeconds().toString().padStart(2, '0')}`;

const now = (): string => formatMessageTime(new Date());

const demoMessages: RecipientChatMessage[] = [
	{
		messageId: 'demo:1',
		sequence: 1,
		serverTime: '22:33:00',
		type: 'me',
		author: { playerId: 22, displayName: 'Zephyr Pekrasnyi' },
		text: 'відкрив двері.',
		canRollback: false,
		rollbackRemainingMs: 0,
		rollbackStatus: 'active',
	},
	{
		messageId: 'demo:2',
		sequence: 2,
		serverTime: '22:33:01',
		type: 'me',
		author: { playerId: 22, displayName: 'Zephyr Pekrasnyi' },
		text: 'зачинив двері.',
		canRollback: false,
		rollbackRemainingMs: 0,
		rollbackStatus: 'active',
	},
	{
		messageId: 'demo:3',
		sequence: 3,
		serverTime: '22:33:02',
		type: 'do',
		author: { playerId: 11, displayName: 'Громадянка' },
		text: 'На бланку інформація: вміст генетичного профілю не збігається з ДНК-профілем підозрюваного. Дата: 2026.07.31.',
		canRollback: false,
		rollbackRemainingMs: 0,
		rollbackStatus: 'active',
	},
	{
		messageId: 'demo:4',
		sequence: 4,
		serverTime: '22:33:04',
		type: 'try',
		author: { playerId: 8, displayName: 'Ігор Буревій' },
		text: 'спробував підняти предмет.',
		metadata: { result: 'success' },
		canRollback: false,
		rollbackRemainingMs: 0,
		rollbackStatus: 'active',
	},
	{
		messageId: 'demo:5',
		sequence: 5,
		serverTime: '22:33:08',
		type: 'ic',
		author: { playerId: 8, displayName: 'Ігор Буревій' },
		text: 'Вітаю, як справи?',
		canRollback: false,
		rollbackRemainingMs: 0,
		rollbackStatus: 'active',
	},
];

const createChatStore = (isGame: boolean): ChatStore => {
	const history = new ChatHistory(maximumHistory);
	const virtualWindow = new ChatVirtualWindow();
	let historyElement: HTMLElement | null = null;
	let resizeObserver: ResizeObserver | null = null;
	let resizeFrame = 0;
	const pendingResizeEntries = new Map<HTMLElement, ResizeObserverEntry>();
	const pendingRollbacks = new Map<string, { rolledBackAt: number; receivedAt: number }>();
	let mutationObserver: MutationObserver | null = null;
	let programmaticScroll = false;
	let programmaticScrollTimer = 0;
	let userScrollIntent = false;
	let userScrollIntentTimer = 0;
	let disposed = false;
	let rollbackClockTimer = 0;
	const pendingRenderFrames = new Set<number>();
	let demoSequence = 5;
	let renderedKeys: string[] = [];
	const unreadKeys = new Set<string>();
	let filterViewport: { anchor: ChatAnchor | null; followLatest: boolean } | null = null;

	const store: ChatStore = {
		messages: [],
		types: chatMessageTypes,
		maximumMessageLength,
		characterId: isGame ? null : 'demo-character',
		serverSessionId: isGame ? null : 'demo-session',
		ownAuthor: null,
		composerOpen: false,
		transientEnabled: false,
		transientMessages: [],
		serverRoleplayVisible: true,
		get previewMessages() {
			return this.transientMessages.filter((item) => this.serverRoleplayVisible || !item.serverRoleplay);
		},
		setRoleplayVisibility(visible) {
			if (this.serverRoleplayVisible === visible) return;
			const following = filterViewport?.followLatest ?? this.followLatest;
			const previousAnchor = filterViewport?.anchor;
			const viewport = {
				anchor: following
					? null
					: previousAnchor && (visible || !history.getByKey(previousAnchor.uiKey)?.serverRoleplay)
						? previousAnchor
						: captureAnchor(visible, true),
				followLatest: following,
			};
			filterViewport = viewport;
			this.serverRoleplayVisible = visible;
			refreshWindow(true);
			afterRender(() => {
				if (filterViewport !== viewport) return;
				restoreFilterViewport();
				afterRender(() => {
					if (filterViewport !== viewport) return;
					restoreFilterViewport();
					filterViewport = null;
					refreshWindow();
				});
			});
		},
		get transientMode() {
			return this.transientEnabled && !this.composerOpen;
		},
		configureTransient(enabled, seconds) {
			this.transientEnabled = enabled;
			transientFeed.configure(enabled, seconds);
		},
		followLatest: true,
		newMessages: 0,
		rollbackClock: Math.ceil(performance.now()),
		topSpacer: 0,
		bottomSpacer: 0,
		historyLength: 0,
		canSend: !isGame,
		dispose() {
			disposed = true;
			filterViewport = null;
			unreadKeys.clear();
			transientFeed.dispose();
			if (rollbackClockTimer) window.clearInterval(rollbackClockTimer);
			rollbackClockTimer = 0;
			pendingRollbacks.clear();
			resizeObserver?.disconnect();
			resizeObserver = null;
			mutationObserver?.disconnect();
			mutationObserver = null;
			pendingResizeEntries.clear();
			if (resizeFrame) cancelAnimationFrame(resizeFrame);
			resizeFrame = 0;
			for (const frame of pendingRenderFrames) cancelAnimationFrame(frame);
			pendingRenderFrames.clear();
			if (programmaticScrollTimer) window.clearTimeout(programmaticScrollTimer);
			if (userScrollIntentTimer) window.clearTimeout(userScrollIntentTimer);
			programmaticScrollTimer = 0;
			userScrollIntentTimer = 0;
			historyElement = null;
		},
		setContext(characterId, serverSessionId, author) {
			const validCharacter = typeof characterId === 'string' && characterIdPattern.test(characterId) ? characterId : null;
			const validSession = typeof serverSessionId === 'string' && requestIdPattern.test(serverSessionId) ? serverSessionId : null;
			const signature = author as { playerId?: unknown; displayName?: unknown } | undefined;
			this.ownAuthor =
				validCharacter &&
				signature &&
				Number.isSafeInteger(signature.playerId) &&
				(signature.playerId as number) > 0 &&
				typeof signature.displayName === 'string' &&
				signature.displayName.length > 0 &&
				signature.displayName.length <= 96
					? { playerId: signature.playerId as number, displayName: signature.displayName }
					: null;
			if (validCharacter === this.characterId && validSession === this.serverSessionId) return;
			this.characterId = validCharacter;
			this.serverSessionId = validSession;
			this.canSend = !isGame || (validCharacter !== null && validSession !== null);
			history.clear();
			filterViewport = null;
			unreadKeys.clear();
			transientFeed.clear();
			virtualWindow.sync(history.visible(state().serverRoleplayVisible));
			this.messages = [];
			renderedKeys = [];
			this.historyLength = 0;
			this.topSpacer = 0;
			this.bottomSpacer = 0;
			this.newMessages = 0;
			pendingRollbacks.clear();
			this.followLatest = true;
			if (historyElement) setScrollTop(0);
		},
		attachHistory(element) {
			if (element === historyElement) return;
			resizeObserver?.disconnect();
			pendingResizeEntries.clear();
			if (resizeFrame) cancelAnimationFrame(resizeFrame);
			resizeFrame = 0;
			mutationObserver?.disconnect();
			historyElement = element;
			if (!element) return;
			resizeObserver =
				typeof ResizeObserver === 'undefined'
					? null
					: new ResizeObserver((entries) => {
							for (const entry of entries) pendingResizeEntries.set(entry.target as HTMLElement, entry);
							if (resizeFrame) return;
							resizeFrame = requestAnimationFrame(() => {
								resizeFrame = 0;
								const anchor = this.followLatest ? null : captureAnchor();
								const anchorIndex = anchor ? virtualWindow.indexOfKey(anchor.uiKey) : -1;
								let beforeAnchorDelta = 0;
								let changed = false;
								for (const row of pendingResizeEntries.keys()) {
									const index = virtualWindow.indexOfKey(row.dataset.chatUiKey ?? '');
									const delta = virtualWindow.measure(index, row.getBoundingClientRect().height);
									changed ||= delta !== 0;
									if (index >= 0 && anchorIndex > index) beforeAnchorDelta += delta;
								}
								pendingResizeEntries.clear();
								if (!changed) return;
								if (beforeAnchorDelta !== 0 && historyElement && !this.followLatest && !filterViewport)
									setScrollTop(historyElement.scrollTop + beforeAnchorDelta);
								refreshWindow();
								if (this.followLatest)
									afterRender(() => {
										if (this.followLatest && historyElement) setScrollTop(historyElement.scrollHeight);
									});
							});
						});
			mutationObserver =
				typeof MutationObserver === 'undefined'
					? null
					: new MutationObserver((records) => {
							for (const record of records) {
								for (const node of record.addedNodes) observeTree(node, true);
								for (const node of record.removedNodes) observeTree(node, false);
							}
						});
			mutationObserver?.observe(element, { childList: true, subtree: true });
			observeTree(element, true);
			refreshWindow();
			afterRender(() => {
				refreshWindow();
				if (this.followLatest) setScrollTop(element.scrollHeight);
			});
		},
		markScrollIntent(event) {
			if (event instanceof WheelEvent && event.deltaY === 0) return;
			if (event instanceof PointerEvent && event.buttons === 0) return;
			if (event instanceof KeyboardEvent && !['ArrowUp', 'ArrowDown', 'PageUp', 'PageDown', 'Home', 'End', ' '].includes(event.key)) return;
			userScrollIntent = true;
			if (userScrollIntentTimer) window.clearTimeout(userScrollIntentTimer);
			userScrollIntentTimer = window.setTimeout(() => {
				userScrollIntent = false;
				userScrollIntentTimer = 0;
			}, 250);
		},
		trackHistory(event) {
			const element = event.currentTarget;
			if (!(element instanceof HTMLElement)) return;
			historyElement = element;
			refreshWindow();
			const fromUser = userScrollIntent;
			userScrollIntent = false;
			if (userScrollIntentTimer) window.clearTimeout(userScrollIntentTimer);
			userScrollIntentTimer = 0;
			// Shrinking the filtered list can clamp scrollTop before the anchor is restored.
			if (filterViewport) {
				if (!fromUser) return;
				filterViewport = null;
			}
			const remaining = element.scrollHeight - element.scrollTop - element.clientHeight;
			if (remaining <= historyBottomTolerance) {
				this.followLatest = true;
				unreadKeys.clear();
				this.newMessages = 0;
				return;
			}
			if (!fromUser && programmaticScroll) return;
			// Інерційні scroll-події можуть прийти вже після завершення жесту.
			if (!fromUser && remaining > historyBottomTolerance) return;
			programmaticScroll = false;
			this.followLatest = remaining <= historyBottomTolerance;
			if (this.followLatest) {
				unreadKeys.clear();
				this.newMessages = 0;
			}
		},
		observeMessage(element) {
			if (historyElement?.contains(element)) resizeObserver?.observe(element);
		},
		indexOf(uiKey) {
			return virtualWindow.indexOfKey(uiKey);
		},
		scrollToLatest() {
			filterViewport = null;
			this.followLatest = true;
			unreadKeys.clear();
			this.newMessages = 0;
			refreshWindow();
			if (historyElement) setScrollTop(historyElement.scrollHeight);
		},
		appendDemo(type, text) {
			const id = ++demoSequence;
			const message: RecipientChatMessage = {
				messageId: `demo:${id}`,
				sequence: id,
				serverTime: now(),
				type,
				text,
				author: { playerId: 8, displayName: 'Ігор Буревій' },
				canRollback: false,
				rollbackRemainingMs: 0,
				rollbackStatus: 'active',
				...(type === 'try' ? { metadata: { result: Math.random() < 0.5 ? ('success' as const) : ('failure' as const) } } : {}),
			};
			applyMessages([message]);
		},
		notice(text, title) {
			if (disposed || !this.characterId || !this.serverSessionId) return undefined;
			const anchor = this.followLatest ? null : captureAnchor();
			const item = history.addNotice(
				text,
				title,
				now(),
				this.ownAuthor && this.ownAuthor.playerId !== null
					? { playerId: this.ownAuthor.playerId, displayName: this.ownAuthor.displayName }
					: undefined,
			);
			transientFeed.push(item);
			virtualWindow.sync(history.visible(state().serverRoleplayVisible));
			this.historyLength = history.length;
			if (!this.followLatest) unreadKeys.add(item.uiKey);
			refreshWindow(true);
			afterRender(() => finishMutation(anchor));
			return item.uiKey;
		},
		appendOptimistic(requestId, type, text) {
			if (!requestIdPattern.test(requestId)) return;
			const anchor = this.followLatest ? null : captureAnchor();
			const existing = history.getByRequestId(requestId);
			const item = history.addOptimistic(requestId, type, text, now());
			transientFeed.push(item);
			virtualWindow.sync(history.visible(state().serverRoleplayVisible));
			this.historyLength = history.length;
			if (!this.followLatest && !existing) unreadKeys.add(item.uiKey);
			refreshWindow(true);
			afterRender(() => finishMutation(anchor));
		},
		setDelivery(requestId, state) {
			if (!history.setDelivery(requestId, state)) return;
			refreshWindow(true);
		},
		discardRejected(requestId) {
			const anchor = this.followLatest ? null : captureAnchor();
			const key = history.getByRequestId(requestId)?.uiKey;
			if (!history.setDelivery(requestId, 'failed') || !history.discardFailedOptimistic(requestId)) return;
			if (key) transientFeed.remove(key);
			virtualWindow.sync(history.visible(state().serverRoleplayVisible));
			this.historyLength = history.length;
			refreshWindow(true);
			afterRender(() => finishMutation(anchor));
		},
		isAcceptedRequest(requestId) {
			return history.getByRequestId(requestId)?.delivery === 'accepted';
		},
		accept(message, requestId, characterId, serverSessionId) {
			if (
				!requestIdPattern.test(requestId) ||
				characterId !== this.characterId ||
				serverSessionId !== this.serverSessionId ||
				!isRecipientChatMessage(message)
			)
				return false;
			applyMessages([message], requestId);
			const accepted = history.getByRequestId(requestId);
			return accepted?.delivery === 'accepted' && accepted.messageId === message.messageId;
		},
		receive(payload) {
			if (typeof payload !== 'object' || payload === null || Array.isArray(payload)) return undefined;
			const envelope = payload as {
				recipientCharacterId?: unknown;
				serverSessionId?: unknown;
				requestId?: unknown;
				message?: unknown;
				messages?: unknown;
				history?: unknown;
			};
			if (
				envelope.recipientCharacterId !== this.characterId ||
				envelope.serverSessionId !== this.serverSessionId ||
				(envelope.requestId !== undefined && (typeof envelope.requestId !== 'string' || !requestIdPattern.test(envelope.requestId))) ||
				Object.keys(envelope).some((key) => !recipientEnvelopeFields.has(key))
			)
				return undefined;
			if (Array.isArray(envelope.messages) && envelope.history === true && envelope.message === undefined) {
				if (!envelope.messages.every(isRecipientChatMessage)) return undefined;
				applyMessages(envelope.messages, undefined, false);
				return undefined;
			}
			if (envelope.messages !== undefined || envelope.history !== undefined || !isRecipientChatMessage(envelope.message)) return undefined;
			const requestId = envelope.requestId as string | undefined;
			applyMessages([envelope.message], requestId);
			return requestId && this.isAcceptedRequest(requestId) ? requestId : undefined;
		},
		markRolledBack(payload) {
			if (!this.serverSessionId || !isChatRollbackEvent(payload, this.serverSessionId)) return false;
			prunePendingRollbacks();
			const item = history.markRolledBack(payload.messageId, payload.rolledBackAt);
			if (!item) {
				pendingRollbacks.delete(payload.messageId);
				pendingRollbacks.set(payload.messageId, { rolledBackAt: payload.rolledBackAt, receivedAt: performance.now() });
				while (pendingRollbacks.size > chatContract.rollback.maximumPendingEvents) {
					const oldest = pendingRollbacks.keys().next().value as string | undefined;
					if (oldest === undefined) break;
					pendingRollbacks.delete(oldest);
				}
				return false;
			}
			const visible = this.messages.find((message) => message.uiKey === item.uiKey);
			if (visible) {
				visible.rollbackStatus = 'rolledBack';
				visible.rolledBackAt = item.rolledBackAt;
			}
			refreshWindow(true);
			return true;
		},
		label(type) {
			return chatTypeLabel(type);
		},
		icon(type) {
			return chatTypeIcon(type);
		},
	};
	const prunePendingRollbacks = (): void => {
		const now = performance.now();
		for (const [id, update] of pendingRollbacks) {
			if (now - update.receivedAt > chatContract.rollback.pendingEventTtlMs) pendingRollbacks.delete(id);
		}
	};
	const state = (): ChatStore => (Alpine.store('chat') as ChatStore | undefined) ?? store;
	const transientFeed = new ChatTransientFeed((items) => {
		state().transientMessages = items;
	});

	const applyMessages = (incoming: readonly RecipientChatMessage[], requestId?: string, countAsNew = true): { changed: boolean } => {
		const current = state();
		current.rollbackClock = Math.ceil(performance.now());
		const anchor = current.followLatest ? null : captureAnchor();
		let changed = false;
		for (let index = 0; index < incoming.length; index++) {
			const message = incoming[index]!;
			const existingMessage = history.getByMessageId(message.messageId);
			const rollbackDeadline =
				existingMessage?.rollbackDeadline ??
				(message.canRollback && message.rollbackStatus === 'active' ? Math.ceil(performance.now() + message.rollbackRemainingMs) : 0);
			const result = history.upsert(message, index === 0 ? requestId : undefined, rollbackDeadline);
			prunePendingRollbacks();
			const pendingRollback = pendingRollbacks.get(message.messageId);
			if (pendingRollback) {
				history.markRolledBack(message.messageId, pendingRollback.rolledBackAt);
				pendingRollbacks.delete(message.messageId);
			}
			if (result.added) {
				if (countAsNew && !current.followLatest) unreadKeys.add(result.item.uiKey);
				if (countAsNew && (current.serverRoleplayVisible || !result.item.serverRoleplay)) transientFeed.push(result.item);
			}
			changed ||= result.changed;
		}
		if (!changed) return { changed: false };
		virtualWindow.sync(history.visible(state().serverRoleplayVisible));
		current.historyLength = history.length;
		refreshWindow(true);
		afterRender(() => finishMutation(anchor));
		return { changed: true };
	};

	const captureAnchor = (includeServerRoleplay = true, preferFullyVisible = false): ChatAnchor | null => {
		if (!historyElement) return null;
		const viewport = historyElement.getBoundingClientRect();
		const style = getComputedStyle(historyElement);
		const contentTop = viewport.top + historyElement.clientTop + (Number.parseFloat(style.paddingTop) || 0);
		const contentBottom =
			viewport.top + historyElement.clientTop + historyElement.clientHeight - (Number.parseFloat(style.paddingBottom) || 0);
		const rows = Array.from(historyElement.querySelectorAll<HTMLElement>('[data-chat-ui-key]'));
		const inViewport = rows.filter((candidate) => {
			const bounds = candidate.getBoundingClientRect();
			return bounds.bottom > contentTop && bounds.top < contentBottom;
		});
		const eligible = inViewport.filter(
			(candidate) => includeServerRoleplay || !history.getByKey(candidate.dataset.chatUiKey ?? '')?.serverRoleplay,
		);
		const row =
			(preferFullyVisible ? eligible.find((candidate) => candidate.getBoundingClientRect().top >= contentTop) : undefined) ?? eligible[0];
		if (row?.dataset.chatUiKey) return { uiKey: row.dataset.chatUiKey, offset: row.getBoundingClientRect().top - contentTop };
		// The viewport may contain only automatic RP. Keep the closest surviving row.
		const origin = history.indexOfKey(inViewport[0]?.dataset.chatUiKey ?? '');
		const all = history.all();
		for (let distance = 1; origin >= 0 && distance < all.length; distance++) {
			for (const index of [origin + distance, origin - distance]) {
				const item = all[index];
				if (item && !item.serverRoleplay) return { uiKey: item.uiKey, offset: 0 };
			}
		}
		return null;
	};

	const filteredScrollTop = (): number => {
		if (filterViewport?.followLatest) return virtualWindow.totalHeight;
		const anchor = filterViewport?.anchor;
		const index = anchor ? virtualWindow.indexOfKey(anchor.uiKey) : -1;
		return index >= 0 ? Math.max(0, virtualWindow.prefix(index) - anchor!.offset) : 0;
	};

	const restoreFilterViewport = (): void => {
		if (!filterViewport) return;
		state().followLatest = filterViewport.followLatest;
		setScrollTop(filteredScrollTop());
	};

	const setScrollTop = (top: number): void => {
		if (!historyElement) return;
		programmaticScroll = true;
		if (programmaticScrollTimer) window.clearTimeout(programmaticScrollTimer);
		historyElement.scrollTop = Math.max(0, top);
		programmaticScrollTimer = window.setTimeout(() => {
			programmaticScroll = false;
			programmaticScrollTimer = 0;
		}, 120);
	};

	const afterRender = (callback: () => void): void => {
		void Alpine.nextTick(() => {
			if (disposed) return;
			let frame = 0;
			frame = requestAnimationFrame(() => {
				pendingRenderFrames.delete(frame);
				if (!disposed) callback();
			});
			pendingRenderFrames.add(frame);
		});
	};

	const refreshWindow = (force = false): void => {
		if (force) transientFeed.refresh();
		const current = state();
		virtualWindow.sync(history.visible(state().serverRoleplayVisible));
		current.historyLength = history.length;
		if (force) {
			let unread = 0;
			for (const key of unreadKeys) {
				const item = history.getByKey(key);
				if (!item) unreadKeys.delete(key);
				else if (current.serverRoleplayVisible || !item.serverRoleplay) unread++;
			}
			current.newMessages = unread;
		}

		const scrollTop = filterViewport ? filteredScrollTop() : (historyElement?.scrollTop ?? virtualWindow.totalHeight);
		const range = virtualWindow.range(scrollTop, historyElement?.clientHeight ?? 480);
		const visible = history
			.visible(current.serverRoleplayVisible)
			.slice(range.start, range.end)
			.map((item) => ({
				...item,
				author: { ...item.author },
				...(item.metadata ? { metadata: { ...item.metadata } } : {}),
			}));
		const keys = visible.map(({ uiKey }) => uiKey);
		if (force || keys.length !== renderedKeys.length || keys.some((key, index) => key !== renderedKeys[index])) {
			current.messages = visible;
			renderedKeys = keys;
		}
		if (current.topSpacer !== range.top) current.topSpacer = range.top;
		if (current.bottomSpacer !== range.bottom) current.bottomSpacer = range.bottom;
	};

	const finishMutation = (anchor: ChatAnchor | null): void => {
		refreshWindow(true);
		void Alpine.nextTick(() =>
			requestAnimationFrame(() => {
				if (!historyElement || filterViewport) return;
				const current = state();
				if (current.followLatest) {
					setScrollTop(historyElement.scrollHeight);
					unreadKeys.clear();
					current.newMessages = 0;
					return;
				}
				if (!anchor) return;
				const index = virtualWindow.indexOfKey(anchor.uiKey);
				if (index >= 0) setScrollTop(virtualWindow.prefix(index) - anchor.offset);
			}),
		);
	};

	const observeTree = (node: Node, observe: boolean): void => {
		if (!(node instanceof HTMLElement)) return;
		if (node.matches('[data-chat-ui-key]')) {
			if (observe) resizeObserver?.observe(node);
			else resizeObserver?.unobserve(node);
		}
		for (const row of node.querySelectorAll<HTMLElement>('[data-chat-ui-key]')) {
			if (observe) resizeObserver?.observe(row);
			else resizeObserver?.unobserve(row);
		}
	};

	if (!isGame) {
		for (const message of demoMessages) history.upsert(message);
		virtualWindow.sync(history.visible(state().serverRoleplayVisible));
		refreshWindow();
	}
	rollbackClockTimer = window.setInterval(() => {
		if (!disposed) {
			state().rollbackClock = Math.ceil(performance.now());
			prunePendingRollbacks();
		}
	}, 250);
	return store;
};

const createChatComposer = (
	overlays: Pick<UiOverlayManager, 'closeByDefinition'>,
	nui: UiModuleContext['nui'],
	notifications: UiModuleContext['notifications'],
	registerController: (controller: ChatComposerController) => void,
): ChatComposerController => {
	let generation = 0;
	let pendingRequestId: string | undefined;
	let pendingText: string | undefined;
	let pendingAbortController: AbortController | undefined;
	let rollbackGeneration = 0;
	let pendingRollbackAbortController: AbortController | undefined;
	let composerForm: HTMLElement | null = null;
	return {
		type: defaultChatMessageType,
		sending: false,
		sendState: 'idle',
		rollbackPendingMessageId: null,
		text: '',
		input: null,
		emojiPickerEnabled: canUseChatEmojiPicker(),
		emojiPickerOpen: false,
		emojiPickerLoading: false,
		emojiPickerHost: null,
		emojiPickerSelectionStart: 0,
		emojiPickerSelectionEnd: 0,
		characterCount() {
			return countCharacters(this.text);
		},
		initialize(form) {
			registerController(this);
			(Alpine.store('chat') as ChatStore).attachHistory(form.querySelector<HTMLElement>('[data-chat-history]'));
		},
		initializeComposer(form) {
			registerController(this);
			composerForm = form;
			this.input = form.querySelector<HTMLInputElement>('[data-chat-composer-input]');
			this.emojiPickerHost = form.querySelector<HTMLElement>('[data-chat-emoji-picker-host]');
		},
		limitText(event) {
			if (this.sendState === 'error') this.sendState = 'idle';
			const input = event.currentTarget;
			if (!(input instanceof HTMLInputElement)) return;
			const characters = Array.from(input.value);
			if (characters.length > maximumMessageLength) {
				this.text = characters.slice(0, maximumMessageLength).join('');
				input.value = this.text;
			}
		},
		preserveEmojiSelection(event) {
			event.preventDefault();
		},
		async toggleEmojiPicker() {
			if (!canUseChatEmojiPicker() || !this.emojiPickerEnabled || this.sending || this.sendState === 'pending') return;
			if (this.emojiPickerOpen) {
				this.closeEmojiPicker();
				return;
			}
			this.emojiPickerSelectionStart = this.input?.selectionStart ?? this.text.length;
			this.emojiPickerSelectionEnd = this.input?.selectionEnd ?? this.emojiPickerSelectionStart;
			this.emojiPickerOpen = true;
			this.emojiPickerLoading = true;
			try {
				const { Picker, data } = await loadEmojiPickerAssets();
				if (!this.emojiPickerOpen || !this.emojiPickerHost) return;
				if (!this.emojiPickerHost.querySelector('em-emoji-picker')) {
					const picker = new Picker({
						data,
						i18n: chatEmojiPickerI18n,
						locale: 'uk',
						theme: 'dark',
						set: 'native',
						dynamicWidth: true,
						maxFrequentRows: 2,
						emojiSize: 22,
						previewPosition: 'none',
						skinTonePosition: 'none',
						onEmojiSelect: (selection: { native?: unknown }) => {
							if (typeof selection.native === 'string') this.insertEmoji(selection.native);
						},
					});
					this.emojiPickerHost.append(picker);
					const layoutStyle = document.createElement('style');
					layoutStyle.textContent =
						'#root { display: flex; flex-direction: column; height: 100%; overflow: hidden; background-color: transparent; } #nav { flex: 0 0 auto; } .scroll { flex: 1 1 0%; min-height: 0; overscroll-behavior: contain; }';
					picker.shadowRoot?.append(layoutStyle);
				}
				this.updateEmojiPickerAccent();
			} catch {
				this.emojiPickerOpen = false;
				notifications.error('Не вдалося завантажити вибір емодзі. Спробуйте ще раз.', { title: 'Чат' });
			} finally {
				this.emojiPickerLoading = false;
			}
		},
		closeEmojiPicker() {
			this.emojiPickerOpen = false;
			this.emojiPickerLoading = false;
		},
		closeEmojiPickerOutside(event) {
			if (!this.emojiPickerOpen || !(event.target instanceof Element)) return;
			if (event.target.closest('[data-chat-emoji-picker], [data-chat-emoji-toggle]')) return;
			this.closeEmojiPicker();
		},
		updateEmojiPickerAccent() {
			const picker = this.emojiPickerHost?.querySelector<HTMLElement>('em-emoji-picker');
			if (!picker || !composerForm) return;
			const accent = getComputedStyle(composerForm).getPropertyValue('--chat-accent-rgb').trim();
			if (accent) picker.style.setProperty('--rgb-accent', accent.split(/\s+/).join(', '));
			const field = composerForm.querySelector<HTMLElement>('.chat-composer-field');
			if (field) {
				const availableHeight = Math.max(180, window.innerHeight - field.getBoundingClientRect().bottom - 20);
				picker.style.height = `${Math.min(435, availableHeight)}px`;
			}
		},
		insertEmoji(emoji) {
			const input = this.input;
			if (!input || emoji.length === 0) return;
			const start = Math.max(0, Math.min(this.emojiPickerSelectionStart, this.text.length));
			const end = Math.max(start, Math.min(this.emojiPickerSelectionEnd, this.text.length));
			const nextText = `${this.text.slice(0, start)}${emoji}${this.text.slice(end)}`;
			if (countCharacters(nextText) > maximumMessageLength) {
				notifications.warning('Досягнуто максимальної довжини повідомлення.', { title: 'Чат' });
				return;
			}
			this.text = nextText;
			input.value = nextText;
			input.dispatchEvent(new Event('input', { bubbles: true }));
			const cursor = start + emoji.length;
			input.focus({ preventScroll: true });
			input.setSelectionRange(cursor, cursor);
			this.closeEmojiPicker();
		},
		close() {
			overlays.closeByDefinition('chat-composer');
		},
		selectType(type) {
			if (isPlayerChatMessageType(type)) {
				this.type = type;
				if (this.sendState === 'error') this.sendState = 'idle';
				void Alpine.nextTick(() => this.updateEmojiPickerAccent());
			}
			this.input?.focus({ preventScroll: true });
		},
		confirmReceived(requestId) {
			if (pendingRequestId !== requestId) return;
			generation++;
			pendingAbortController?.abort();
			pendingAbortController = undefined;
			nui.abandonPending('chat-send');
			if (this.text === pendingText) this.text = '';
			pendingRequestId = undefined;
			pendingText = undefined;
			this.sending = false;
			this.sendState = 'idle';
			if (shouldAutoCloseAfterSend()) this.close();
		},
		resetForContext() {
			this.closeEmojiPicker();
			generation++;
			rollbackGeneration++;
			pendingAbortController?.abort();
			pendingRollbackAbortController?.abort();
			nui.abandonPending('chat-rollback');
			pendingAbortController = undefined;
			pendingRollbackAbortController = undefined;
			this.rollbackPendingMessageId = null;
			pendingRequestId = undefined;
			pendingText = undefined;
			this.text = '';
			this.sending = false;
			this.sendState = 'idle';
		},
		async rollbackMessage(message) {
			const store = Alpine.store('chat') as ChatStore;
			if (
				!message.canRollback ||
				message.rollbackStatus !== 'active' ||
				!message.messageId ||
				message.rollbackDeadline <= store.rollbackClock ||
				this.rollbackPendingMessageId !== null
			)
				return;
			if (!store.characterId || !store.serverSessionId) {
				notifications.error('Чат не має підтвердженого контексту персонажа.', { title: 'Чат' });
				return;
			}
			const messageId = message.messageId;
			const requestCharacterId = store.characterId;
			const requestServerSessionId = store.serverSessionId;
			const ownGeneration = ++rollbackGeneration;
			const abortController = new AbortController();
			pendingRollbackAbortController = abortController;
			this.rollbackPendingMessageId = messageId;
			let operationId: string | undefined;
			const showError = (reason: unknown): void => {
				const detail = typeof reason === 'string' && reason.length > 0 ? reason : 'Не вдалося відкотити повідомлення.';
				notifications.error(detail, { title: 'Чат' });
			};
			try {
				const submit = () =>
					nui.post<{
						requestId?: string;
						characterId?: string;
						serverSessionId?: string;
						messageId?: string;
						rolledBackAt?: number;
						unknown?: boolean;
					}>(
						'chat-rollback',
						{ messageId, characterId: requestCharacterId, serverSessionId: requestServerSessionId },
						abortController.signal,
						undefined,
						(id) => {
							operationId = id;
						},
					);
				let result = await submit();
				while (rollbackGeneration === ownGeneration && !abortController.signal.aborted && (result.pending || result.transportFailure)) {
					result = await submit();
				}
				if (
					rollbackGeneration !== ownGeneration ||
					abortController.signal.aborted ||
					store.characterId !== requestCharacterId ||
					store.serverSessionId !== requestServerSessionId
				)
					return;
				if (
					result.ok === true &&
					isSuccessfulChatRollbackAcknowledgement(result) &&
					operationId !== undefined &&
					result.operationId === operationId &&
					result.requestId === operationId &&
					result.messageId === messageId &&
					result.characterId === requestCharacterId &&
					result.serverSessionId === requestServerSessionId
				) {
					store.markRolledBack({
						messageId,
						status: chatContract.rollback.status,
						rolledBackAt: result.rolledBackAt,
						serverSessionId: requestServerSessionId,
					});
				} else if (result.ok === true) {
					showError('Сервер не підтвердив відкат повідомлення.');
				}
			} catch (error: unknown) {
				if (rollbackGeneration === ownGeneration && !abortController.signal.aborted)
					showError(error instanceof Error ? error.message : undefined);
			} finally {
				if (rollbackGeneration === ownGeneration) {
					pendingRollbackAbortController = undefined;
					this.rollbackPendingMessageId = null;
				}
			}
		},
		async send(event) {
			event.preventDefault();
			const text = this.text;
			if (text.trim() === '' || this.sending || this.sendState === 'pending' || pendingRequestId !== undefined) return;
			this.closeEmojiPicker();
			const store = Alpine.store('chat') as ChatStore;
			if (!nui.isGame) {
				store.appendDemo(this.type, text);
				this.text = '';
				this.sendState = 'idle';
				return;
			}
			if (!store.characterId || !store.serverSessionId) {
				this.sendState = 'error';
				notifications.error('Чат ще не отримав підтверджений контекст персонажа. Спробуйте ще раз.', { title: 'Чат' });
				return;
			}
			const requestCharacterId = store.characterId;
			const requestServerSessionId = store.serverSessionId;
			const requestType = this.type;
			const ownGeneration = ++generation;
			const abortController = new AbortController();
			pendingAbortController = abortController;
			this.sending = true;
			this.sendState = 'sending';
			let operationId: string | undefined;
			try {
				const submit = () =>
					nui.post<{
						message?: unknown;
						requestId?: string;
						characterId?: string;
						serverSessionId?: string;
						unknown?: boolean;
					}>(
						'chat-send',
						{
							type: requestType,
							text,
							characterId: requestCharacterId,
							serverSessionId: requestServerSessionId,
						},
						abortController.signal,
						undefined,
						(id) => {
							operationId = id;
							pendingRequestId = id;
							pendingText = text;
							if (store.characterId === requestCharacterId && store.serverSessionId === requestServerSessionId)
								store.appendOptimistic(id, requestType, text);
						},
					);
				let result = await submit();
				while (generation === ownGeneration && !abortController.signal.aborted && (result.pending || result.transportFailure)) {
					this.sendState = 'pending';
					if (operationId) store.setDelivery(operationId, 'pending');
					result = await submit();
				}
				if (generation !== ownGeneration || store.characterId !== requestCharacterId || store.serverSessionId !== requestServerSessionId)
					return;
				if (result.ok === true) {
					const confirmedId = operationId ?? result.operationId;
					const acknowledgedRequestId = result.requestId ?? confirmedId;
					if (
						!confirmedId ||
						!isSuccessfulChatAcknowledgement(result) ||
						result.operationId !== confirmedId ||
						result.requestId !== confirmedId ||
						acknowledgedRequestId !== confirmedId ||
						result.characterId !== requestCharacterId ||
						result.serverSessionId !== requestServerSessionId ||
						!store.accept(result.message, confirmedId, result.characterId, result.serverSessionId)
					) {
						if (confirmedId && store.isAcceptedRequest(confirmedId)) {
							this.confirmReceived(confirmedId);
							this.sendState = 'idle';
							return;
						}
						if (confirmedId) store.setDelivery(confirmedId, 'unknown');
						this.sendState = 'pending';
						notifications.error('Сервер не підтвердив остаточну версію повідомлення.', { title: 'Чат' });
						return;
					}
					if (this.text === text) this.text = '';
					pendingRequestId = undefined;
					pendingText = undefined;
					pendingAbortController = undefined;
					this.sendState = 'idle';
					if (shouldAutoCloseAfterSend()) this.close();
				} else if (result.pending || result.transportFailure || result.unknown) {
					if (operationId && store.isAcceptedRequest(operationId)) {
						this.confirmReceived(operationId);
						this.sendState = 'idle';
					} else {
						if (operationId) store.setDelivery(operationId, result.unknown ? 'unknown' : 'pending');
						this.sendState = 'pending';
					}
				} else {
					if (operationId && store.isAcceptedRequest(operationId)) {
						this.confirmReceived(operationId);
						this.sendState = 'idle';
					} else {
						if (operationId) store.discardRejected(operationId);
						if (pendingRequestId === operationId) {
							pendingRequestId = undefined;
							pendingText = undefined;
							pendingAbortController = undefined;
						}
						this.sendState = result.cancelled ? 'idle' : 'error';
						if (result.errorCode === chatContract.errorCodes.rateLimited) {
							this.sendState = 'idle';
							this.close();
						}
					}
				}
			} catch (error: unknown) {
				if (generation !== ownGeneration) return;
				if (operationId && store.isAcceptedRequest(operationId)) {
					this.confirmReceived(operationId);
					this.sendState = 'idle';
				} else {
					if (operationId) store.setDelivery(operationId, 'unknown');
					this.sendState = 'pending';
					notifications.error(error instanceof Error ? error.message : 'Результат надсилання невідомий. Перевірте чат перед повтором.', {
						title: 'Чат',
					});
				}
			} finally {
				if (generation === ownGeneration) this.sending = false;
			}
		},
	};
};

export const chatModule: UiModule = {
	id: 'chat',
	register(context) {
		context.hudComponents.register({ id: 'chat', region: 'top-left', order: 0, template: hudTemplate });
		const chat = createChatStore(context.nui.isGame);
		context.store('chat', chat);
		const syncTransientSettings = () => {
			(Alpine.store('chat') as ChatStore).setRoleplayVisibility(context.settings.chatServerRoleplayEnabled);
			(Alpine.store('chat') as ChatStore).configureTransient(
				context.settings.chatTransientEnabled,
				context.settings.chatTransientDurationSeconds,
			);
		};
		context.scope.own(context.settings.subscribe(syncTransientSettings));
		syncTransientSettings();
		context.scope.own(
			context.notifications.route((input) => {
				if (input.action || (input.title !== 'Оператор' && input.title !== 'Зйомка сценаріїв')) return undefined;
				return (Alpine.store('chat') as ChatStore).notice(input.message, input.title);
			}),
		);
		context.scope.own(() => chat.dispose());
		let composer: ChatComposerController | undefined;
		context.scope.own(() => composer?.resetForContext());
		context.nui.on('chat:message', (message) => {
			const requestId = (Alpine.store('chat') as ChatStore).receive(message.payload);
			if (requestId) composer?.confirmReceived(requestId);
		});
		context.nui.on('chat:message-rolled-back', (message) => {
			(Alpine.store('chat') as ChatStore).markRolledBack(message.payload);
		});
		context.nui.on('chat:context', (message) => {
			const chat = Alpine.store('chat') as ChatStore;
			const payload = message.payload as { characterId?: unknown; serverSessionId?: unknown; author?: unknown } | undefined;
			const nextCharacterId = typeof payload?.characterId === 'string' ? payload.characterId : null;
			const nextServerSessionId = typeof payload?.serverSessionId === 'string' ? payload.serverSessionId : null;
			const contextChanged = chat.characterId !== nextCharacterId || chat.serverSessionId !== nextServerSessionId;
			const contextWasKnown = chat.characterId !== null || chat.serverSessionId !== null;
			if (contextChanged) {
				context.nui.abandonPending('chat-send');
				context.nui.abandonPending('chat-rollback');
			}
			chat.setContext(nextCharacterId, nextServerSessionId, payload?.author);
			if (contextChanged && contextWasKnown) composer?.resetForContext();
		});
		context.data('chatComposer', () =>
			createChatComposer(context.overlays, context.nui, context.notifications, (controller) => (composer = controller)),
		);
		context.keyboard.subscribe(
			'Escape',
			() => {
				if (!composer?.emojiPickerOpen) return false;
				composer.closeEmojiPicker();
				return true;
			},
			{ priority: 100, allowInteractiveElement: true },
		);
		context.overlays.subscribe((overlays) => {
			const composerOpen = overlays.some((overlay) => overlay.definitionId === 'chat-composer');
			(Alpine.store('chat') as ChatStore).composerOpen = composerOpen;
			if (!composerOpen) composer?.closeEmojiPicker();
		});
		context.overlays.register({
			id: 'chat-composer',
			screens: ['game'],
			presentation: 'floating',
			focus: true,
			hudVisibility: 'all',
			closeOnBackdrop: false,
			closeOnEscape: true,
		});
	},
	initialize(context) {
		if (!context.nui.isGame) context.overlays.open('chat-composer');
	},
};
