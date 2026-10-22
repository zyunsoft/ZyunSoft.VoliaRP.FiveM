import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
	chatMessageTypes,
	chatTypeIcon,
	chatTypeLabel,
	defaultChatMessageType,
	isChatMessageType,
	isPlayerChatMessageType,
} from '../../src/UI/screens/hud/chat/chat-presentation';
import definitions from '../../txData/server/resources/volia/shared/player/chat-message-types.json';

test('типи повідомлень чату беруться зі спільного каталогу відображення', () => {
	assert.deepEqual(chatMessageTypes, ['ic', 'me', 'do', 'try', 'ooc']);
	assert.equal(defaultChatMessageType, 'ic');
	assert.deepEqual(chatMessageTypes.map(chatTypeIcon), [
		'lucide:message-square-text',
		'lucide:user-round-pen',
		'lucide:eye',
		'lucide:dices',
		'lucide:messages-square',
	]);
	assert.deepEqual(chatMessageTypes.map(chatTypeLabel), ['IC', 'ME', 'DO', 'TRY', 'OOC']);
	assert.equal(chatMessageTypes.includes('system'), false, 'Серверні типи не відображаються у формі гравця');
	assert.equal(isChatMessageType('system'), true, 'Серверні типи повідомлень можна показувати в історії');
	assert.equal(isPlayerChatMessageType('system'), false, 'Гравець не може вибрати серверний тип повідомлення');
});

test('правила форматування зберігаються у спільному каталозі типів для виконання на сервері', () => {
	assert.deepEqual(
		definitions.types.map(({ id, formatting }) => [id, formatting.case, formatting.ending]),
		[
			['ic', 'preserve', 'preserve'],
			['me', 'lower-first', 'period'],
			['do', 'upper-first', 'period'],
			['try', 'lower-first', 'period'],
			['ooc', 'preserve', 'preserve'],
			['system', 'preserve', 'preserve'],
		],
	);
	const system = definitions.types.find(({ id }) => id === 'system');
	assert.equal(system?.source, 'server');
	assert.equal(system?.send, false);
	assert.deepEqual(definitions.models.uiDeliveryStates, ['pending', 'accepted', 'failed', 'unknown']);
});
