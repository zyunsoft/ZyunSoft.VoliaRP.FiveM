import './chat.css';
import Alpine from 'alpinejs';

import { uiContracts } from '../../../core/ui-contracts';
import type { UiModuleContext } from '../../../core/ui-module';
import type { UiModule } from '../../../core/ui-module';
import type { UiOverlayManager } from '../../../core/ui-overlay-manager';
import {
	chatComposerStyle,
	chatMessageStyle,
	chatMessageTypes,
	chatTypeBadgeStyle,
	chatTypeLabel,
	chatTypeOptionStyle,
	defaultChatMessageType,
	formatChatMessageText,
	type ChatMessageType,
} from './chat-presentation';
import hudTemplate from './chat-hud.njk?template';

export type { ChatMessageType } from './chat-presentation';

interface ChatMessage {
	id: number | string;
	time: string;
	senderId: number;
	type: ChatMessageType;
	sender: string;
	text: string;
}

interface ChatStore {
	messages: ChatMessage[];
	types: readonly ChatMessageType[];
	maximumMessageLength: number;
	composerOpen: boolean;
	appendDemo(type: ChatMessageType, text: string): void;
	receive(payload: unknown): void;
	messageStyle(type: ChatMessageType): string;
	formatMessageText(type: ChatMessageType, text: string): string;
	label(type: ChatMessageType): string;
	badgeStyle(type: ChatMessageType): string;
	optionStyle(type: ChatMessageType, selected: boolean): string;
	composerStyle(type: ChatMessageType): string;
}

interface ChatComposerController {
	type: ChatMessageType;
	text: string;
	followLatest: boolean;
	history: HTMLElement | null;
	input: HTMLInputElement | null;
	characterCount(): number;
	initialize(form: HTMLElement): void;
	initializeComposer(form: HTMLElement): void;
	limitText(event: Event): void;
	trackHistory(event: Event): void;
	scrollToLatest(): void;
	close(): void;
	selectType(type: ChatMessageType): void;
	sending: boolean;
	send(event: SubmitEvent): Promise<void>;
}

const maximumHistory = uiContracts.chat.maximumHistory;
const maximumMessageLength = uiContracts.chat.maximumLength;

const countCharacters = (text: string): number => Array.from(text).length;

const formatMessageTime = (date: Date): string =>
	`${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}:${date.getSeconds().toString().padStart(2, '0')}`;

const demoMessages: ChatMessage[] = [
	{
		id: 1,
		time: '22:33:00',
		senderId: 22,
		type: 'me',
		sender: 'Zephyr Pekrasnyi',
		text: 'відкрив двері.',
	},
	{
		id: 2,
		time: '22:33:01',
		senderId: 22,
		type: 'me',
		sender: 'Zephyr Pekrasnyi',
		text: 'зачинив двері.',
	},
	{
		id: 3,
		time: '22:33:02',
		senderId: 11,
		type: 'do',
		sender: 'Громадянка',
		text: 'На бланку інформація: вміст генетичного профілю не збігається з ДНК-профілем підозрюваного. Дата: 2026.07.31.',
	},
	{
		id: 4,
		time: '22:33:04',
		senderId: 8,
		type: 'try',
		sender: 'Ігор Буревій',
		text: 'спробував підняти предмет.',
	},
	{
		id: 5,
		time: '22:33:08',
		senderId: 8,
		type: 'ic',
		sender: 'Ігор Буревій',
		text: 'Вітаю, як справи?',
	},
];

const chatStore: ChatStore = {
	messages: [],
	types: chatMessageTypes,
	maximumMessageLength,
	composerOpen: false,
	appendDemo(type, text) {
		const id = this.messages.reduce((latest, message) => Math.max(latest, typeof message.id === 'number' ? message.id : 0), 0) + 1;
		this.messages.push({
			id,
			time: formatMessageTime(new Date()),
			senderId: 8,
			type,
			sender: 'Ігор Буревій',
			text,
		});
		if (this.messages.length > maximumHistory) {
			this.messages.splice(0, this.messages.length - maximumHistory);
		}
	},
	receive(payload) {
		const values = Array.isArray(payload) ? payload : [payload];
		for (const value of values) {
			const message = value as ChatMessage;
			if (
				!message ||
				typeof message.id !== 'string' ||
				typeof message.text !== 'string' ||
				typeof message.sender !== 'string' ||
				typeof message.time !== 'string' ||
				!Number.isInteger(message.senderId) ||
				!chatMessageTypes.includes(message.type) ||
				this.messages.some((entry) => entry.id === message.id)
			)
				continue;
			this.messages.push(message);
		}
		if (this.messages.length > maximumHistory) this.messages.splice(0, this.messages.length - maximumHistory);
	},
	messageStyle(type) {
		return chatMessageStyle(type);
	},
	formatMessageText(type, text) {
		return formatChatMessageText(type, text);
	},
	label(type) {
		return chatTypeLabel(type);
	},
	badgeStyle(type) {
		return chatTypeBadgeStyle(type);
	},
	optionStyle(type, selected) {
		return chatTypeOptionStyle(type, selected);
	},
	composerStyle(type) {
		return chatComposerStyle(type);
	},
};

const createChatComposer = (
	overlays: Pick<UiOverlayManager, 'closeByDefinition'>,
	nui: UiModuleContext['nui'],
): ChatComposerController => ({
	type: defaultChatMessageType,
	sending: false,
	text: '',
	followLatest: true,
	history: null,
	input: null,
	characterCount() {
		return countCharacters(this.text);
	},
	initialize(form) {
		this.history = form.querySelector<HTMLElement>('[data-chat-history]');
	},
	initializeComposer(form) {
		this.input = form.querySelector<HTMLInputElement>('[data-chat-composer-input]');
		requestAnimationFrame(() => {
			this.scrollToLatest();
		});
	},
	limitText(event) {
		const input = event.currentTarget;
		if (!(input instanceof HTMLInputElement)) return;

		const characters = Array.from(input.value);
		if (characters.length > maximumMessageLength) {
			this.text = characters.slice(0, maximumMessageLength).join('');
			input.value = this.text;
		}
	},
	trackHistory(event) {
		const element = event.currentTarget;
		if (!(element instanceof HTMLElement)) return;

		this.history = element;
		this.followLatest = element.scrollHeight - element.scrollTop - element.clientHeight <= 32;
	},
	scrollToLatest() {
		if (this.history === null) return;
		this.history.scrollTop = this.history.scrollHeight;
		this.followLatest = true;
	},
	close() {
		overlays.closeByDefinition('chat-composer');
	},
	selectType(type) {
		if (chatMessageTypes.includes(type)) this.type = type;
		this.input?.focus({ preventScroll: true });
	},
	async send(event) {
		event.preventDefault();
		const text = this.text.trim();
		if (text === '' || this.sending) return;
		if (!nui.isGame) {
			(Alpine.store('chat') as ChatStore).appendDemo(this.type, text);
			this.text = '';
			return;
		}
		this.sending = true;
		try {
			const result = await nui.post('chat-send', { type: this.type, text });
			if (result.ok === true && this.text.trim() === text) this.text = '';
			this.followLatest = true;
		} finally {
			this.sending = false;
		}
	},
});

export const chatModule: UiModule = {
	id: 'chat',
	register(context) {
		context.hudComponents.register({ id: 'chat', region: 'top-left', order: 0, template: hudTemplate });
		context.store('chat', { ...chatStore, messages: context.nui.isGame ? [] : [...demoMessages] });
		context.nui.on('chat:message', (message) => (Alpine.store('chat') as ChatStore).receive(message.payload));
		context.data('chatComposer', () => createChatComposer(context.overlays, context.nui));
		context.overlays.subscribe((overlays) => {
			(Alpine.store('chat') as ChatStore).composerOpen = overlays.some((overlay) => overlay.definitionId === 'chat-composer');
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
