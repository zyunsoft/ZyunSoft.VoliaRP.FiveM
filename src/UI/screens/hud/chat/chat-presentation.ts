import chatContract from '../../../../../txData/server/resources/volia/shared/player/chat-message-types.json';

type ContractMessageType = (typeof chatContract.types)[number];

export type ChatMessageType = ContractMessageType['id'];
export type PlayerChatMessageType = Extract<ContractMessageType, { source: 'player'; send: true }>['id'];

interface ChatMessageTypeDefinition {
	id: ChatMessageType;
	label: string;
	icon: string;
	default?: boolean;
	source: 'player' | 'server';
	send: boolean;
	serverProcessing?: string | null;
	allowRollback: boolean;
	rollbackDelivery: 'global' | 'recipients' | 'disabled';
	metadata: Record<string, readonly string[]>;
}

export type ChatTryResult = 'success' | 'failure';

const messageTypes = chatContract.types as ChatMessageTypeDefinition[];
const playerMessageTypes = messageTypes.filter((definition) => definition.source === 'player' && definition.send);
const defaultType = playerMessageTypes.find((definition) => definition.default) ?? playerMessageTypes[0]!;

export const chatMessageTypes: readonly PlayerChatMessageType[] = playerMessageTypes.map(({ id }) => id as PlayerChatMessageType);
export const defaultChatMessageType = defaultType.id as PlayerChatMessageType;

export const isChatMessageType = (type: unknown): type is ChatMessageType => messageTypes.some((definition) => definition.id === type);

export const isPlayerChatMessageType = (type: unknown): type is PlayerChatMessageType =>
	playerMessageTypes.some((definition) => definition.id === type);

export const isChatTryResult = (result: unknown): result is ChatTryResult => result === 'success' || result === 'failure';

const definitionFor = (type: ChatMessageType): ChatMessageTypeDefinition =>
	messageTypes.find((definition) => definition.id === type) ?? defaultType;

export const chatTypeLabel = (type: ChatMessageType): string =>
	messageTypes.find((definition) => definition.id === type)?.label ?? type.toLocaleUpperCase('uk-UA');

export const chatTypeIcon = (type: ChatMessageType): string => definitionFor(type).icon;
export { chatContract };
