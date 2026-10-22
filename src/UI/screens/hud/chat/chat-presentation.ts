import definitions from '../../../../../txData/server/resources/volia/shared/player/chat-message-types.json';

type TextCase = 'preserve' | 'upper-first' | 'lower-first';

interface ChatMessageTypeDefinition {
	id: string;
	label: string;
	default?: boolean;
	accentRgb: string;
	textColor: string;
	surfaceRgb: string;
	surfaceAlpha: string;
	textCase: TextCase;
	appendPeriod: boolean;
}

export type ChatMessageType = string;

const messageTypes = definitions as ChatMessageTypeDefinition[];
const defaultType = messageTypes.find((definition) => definition.default) ?? messageTypes[0]!;

export const chatMessageTypes = messageTypes.map(({ id }) => id);
export const defaultChatMessageType = defaultType.id;

const definitionFor = (type: ChatMessageType): ChatMessageTypeDefinition =>
	messageTypes.find((definition) => definition.id === type) ?? defaultType;

export const chatTypeLabel = (type: ChatMessageType): string =>
	messageTypes.find((definition) => definition.id === type)?.label ?? type.toLocaleUpperCase('uk-UA');

export const chatTypeBadgeStyle = (type: ChatMessageType): string => {
	const definition = definitionFor(type);
	return `background-image: linear-gradient(135deg, rgb(${definition.accentRgb} / 48%), rgb(${definition.accentRgb} / 28%)); color: ${definition.textColor};`;
};

export const chatMessageStyle = (type: ChatMessageType): string => {
	const definition = definitionFor(type);
	return `background-color: rgb(${definition.surfaceRgb} / ${definition.surfaceAlpha}); border-color: rgb(${definition.accentRgb} / 24%); color: ${definition.textColor};`;
};

export const chatTypeOptionStyle = (type: ChatMessageType, selected: boolean): string => {
	const definition = definitionFor(type);
	const alpha = selected ? '30%' : '12%';
	const borderAlpha = selected ? '70%' : '35%';
	const textAlpha = selected ? '100%' : '92%';
	const selectedShadow = selected ? ` box-shadow: 0 0 12px rgb(${definition.accentRgb} / 8%);` : '';
	return `border-color: rgb(${definition.accentRgb} / ${borderAlpha}); background-color: rgb(20 31 47 / 98%); background-image: linear-gradient(135deg, rgb(${definition.accentRgb} / ${alpha}), rgb(${definition.accentRgb} / 10%)); color: color-mix(in srgb, ${definition.textColor} ${textAlpha}, transparent);${selectedShadow}`;
};

export const chatComposerStyle = (type: ChatMessageType): string => `--chat-accent-rgb: ${definitionFor(type).accentRgb};`;

export const formatChatMessageText = (type: ChatMessageType, rawText: string): string => {
	const definition = definitionFor(type);
	let text = rawText.trim();
	if (text === '') return text;

	if (definition.textCase !== 'preserve') {
		const characters = Array.from(text);
		const index = characters.findIndex((character) => character.toLocaleUpperCase() !== character.toLocaleLowerCase());
		if (index >= 0) {
			characters[index] =
				definition.textCase === 'upper-first'
					? characters[index]!.toLocaleUpperCase('uk-UA')
					: characters[index]!.toLocaleLowerCase('uk-UA');
			text = characters.join('');
		}
	}

	if (definition.appendPeriod) text = `${text.replace(/[.!?…]+$/u, '').trimEnd()}.`;
	return text;
};
