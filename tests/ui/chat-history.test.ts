import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
	ChatHistory,
	ChatVirtualWindow,
	isChatHistoryItem,
	isChatRollbackEvent,
	isSuccessfulChatAcknowledgement,
	isSuccessfulChatRollbackAcknowledgement,
	isRecipientChatMessage,
	type RecipientChatMessage,
} from '../../src/UI/screens/hud/chat/chat-history';
import { chatContract } from '../../src/UI/screens/hud/chat/chat-presentation';

test('personal feedback remains ordered between server messages and uses the shared bounded history', () => {
	const history = new ChatHistory(3);
	history.upsert(message(10));
	const notice = history.addNotice('Знімок збережено.', 'Зйомка сценаріїв', '12:34:57');
	assert.ok(isChatHistoryItem(notice));
	assert.equal(notice.type, 'system');
	assert.equal(notice.canRollback, false);
	history.upsert(message(11));
	assert.deepEqual(
		history.all().map((item) => item.text),
		['Повідомлення 10', 'Знімок збережено.', 'Повідомлення 11'],
	);
	history.upsert(message(12));
	assert.equal(history.length, 3);
	assert.equal(history.getByMessageId('session:10'), undefined);
});

const message = (sequence: number, overrides: Partial<RecipientChatMessage> = {}): RecipientChatMessage => ({
	messageId: `session:${sequence}`,
	sequence,
	serverTime: '12:34:56',
	type: 'ic',
	text: `Повідомлення ${sequence}`,
	author: { playerId: 1, displayName: 'Ігор Буревій' },
	metadata: {},
	canRollback: false,
	rollbackRemainingMs: 0,
	rollbackStatus: 'active',
	...overrides,
});

test('перевірка вхідного повідомлення контролює ідентифікатори, послідовність, час, приватність автора та метадані типу', () => {
	assert.equal(isRecipientChatMessage(message(1)), true);
	assert.equal(isRecipientChatMessage(message(1, { messageId: 'bad id' })), false);
	assert.equal(isRecipientChatMessage(message(-1)), false);
	assert.equal(isRecipientChatMessage(message(1, { serverTime: '25:90:00' })), false);
	assert.equal(isRecipientChatMessage({ ...message(1), author: { playerId: 1, displayName: 'Ігор', firstName: 'Hidden' } }), false);
	assert.equal(isRecipientChatMessage({ ...message(1), internalAuthorCharacterId: 'private-id' }), false);
	assert.equal(isRecipientChatMessage(message(1, { type: 'try', metadata: { result: 'success' } })), true);
	assert.equal(isRecipientChatMessage(message(1, { type: 'try', metadata: { result: 'pending' as never } })), false);
	assert.equal(isRecipientChatMessage(message(1, { type: 'try', metadata: {} })), false);
	assert.equal(
		isRecipientChatMessage(message(1, { canRollback: true, rollbackRemainingMs: chatContract.rollback.windowSeconds * 1000 + 1 })),
		false,
	);
	assert.equal(isRecipientChatMessage(message(1, { type: 'system' })), true, 'Отримані серверні типи повідомлень можна відображати');
});

test('успішне підтвердження має відповідати спільній моделі й містити канонічне повідомлення отримувача', () => {
	const acknowledgement = {
		ok: true,
		requestId: 'request-1',
		characterId: 'character-1',
		serverSessionId: 'chat-session-1',
		operationId: 'request-1',
		message: message(1),
	};
	assert.equal(isSuccessfulChatAcknowledgement(acknowledgement), true);
	assert.equal(isSuccessfulChatAcknowledgement({ ...acknowledgement, requestId: 'invalid id' }), false);
	assert.equal(isSuccessfulChatAcknowledgement({ ...acknowledgement, privateAuthorName: 'hidden' }), false);
	assert.equal(isSuccessfulChatAcknowledgement({ ...acknowledgement, message: { ...message(1), sequence: -1 } }), false);
});

test('підтвердження зберігає ключ інтерфейсу, замінює канонічні поля та усуває пізні дублікати', () => {
	const history = new ChatHistory();
	const optimistic = history.addOptimistic('request-1', 'ic', 'чернетка', '12:00:00');
	assert.equal(isChatHistoryItem(optimistic), true);
	assert.equal(isChatHistoryItem({ ...optimistic, privateAuthorName: 'leak' }), false);
	const canonical = message(1, { text: 'Серверний текст.' });
	const accepted = history.upsert(canonical, 'request-1');
	assert.equal(accepted.added, false);
	assert.equal(accepted.item, optimistic);
	assert.equal(accepted.item.uiKey, 'chat:request-1');
	assert.equal(accepted.item.messageId, canonical.messageId);
	assert.equal(accepted.item.text, 'Серверний текст.');
	assert.equal(accepted.item.delivery, 'accepted');
	assert.deepEqual(history.upsert(canonical, 'request-1'), { item: optimistic, added: false, moved: false, changed: false });
	assert.equal(history.length, 1);
});

test('відкат зберігає запис і його порядок, а повторне підтвердження не повертає звичайний стан', () => {
	const history = new ChatHistory();
	const original = message(1, { canRollback: true, rollbackRemainingMs: chatContract.rollback.windowSeconds * 1000 });
	const { item } = history.upsert(original, undefined, 10_000);
	const stableKey = item.uiKey;
	const stableSequence = item.sequence;
	assert.equal(history.markRolledBack(original.messageId, 1_900_000_000_000), item);
	assert.equal(item.rollbackStatus, 'rolledBack');
	assert.equal(item.rolledBackAt, 1_900_000_000_000);
	assert.equal(item.text, original.text);
	assert.deepEqual(
		history.all().map(({ uiKey, sequence }) => [uiKey, sequence]),
		[[stableKey, stableSequence]],
	);
	assert.equal(history.markRolledBack(original.messageId, 1_900_000_000_000), item, 'Повторна подія не створює інший запис');
	assert.equal(history.upsert(original).changed, false, 'Пізнє серверне підтвердження не скидає відкат і не перемальовує історію');
	assert.equal(item.rollbackStatus, 'rolledBack');
	assert.equal(item.rolledBackAt, 1_900_000_000_000);
});

test('відкат оновлює повідомлення поза видимим DOM-вікном у великій історії', () => {
	const history = new ChatHistory(5000);
	for (let sequence = 1; sequence <= 5000; sequence++) history.upsert(message(sequence));
	const target = history.all()[0]!;
	assert.equal(history.markRolledBack(target.messageId!, 1_900_000_000_000), target);
	assert.equal(target.rollbackStatus, 'rolledBack');
	assert.equal(history.all()[0]?.sequence, 1);
	assert.equal(history.all().at(-1)?.sequence, 5000);
});

test('контракт події відкату відсікає зайві поля й застарілу сесію', () => {
	const event = { messageId: 'session:1', status: 'rolledBack', rolledBackAt: 1_900_000_000_000, serverSessionId: 'session' };
	assert.equal(isChatRollbackEvent(event, 'session'), true);
	assert.equal(isChatRollbackEvent(event, 'old-session'), false);
	assert.equal(isChatRollbackEvent({ ...event, text: 'секрет' }, 'session'), false);
	assert.equal(isChatRollbackEvent({ ...event, status: 'active' }, 'session'), false);
});

test('успішне підтвердження відкату звіряє ідентифікатор операції та не приймає невідповідні дані', () => {
	const acknowledgement = {
		ok: true,
		requestId: 'rollback-1',
		characterId: 'character-1',
		serverSessionId: 'session',
		messageId: 'session:1',
		rolledBackAt: 1_900_000_000_000,
		operationId: 'rollback-1',
	};
	assert.equal(isSuccessfulChatRollbackAcknowledgement(acknowledgement), true);
	assert.equal(isSuccessfulChatRollbackAcknowledgement({ ...acknowledgement, operationId: 'other' }), false);
	assert.equal(isSuccessfulChatRollbackAcknowledgement({ ...acknowledgement, messageId: 'invalid id' }), false);
	assert.equal(isSuccessfulChatRollbackAcknowledgement({ ...acknowledgement, extra: 'дані' }), false);
});

test('пізні повідомлення вставляються в серверному порядку зі збереженням ключів очікування інтерфейсу', () => {
	const history = new ChatHistory(20);
	history.upsert(message(2));
	const optimistic = history.addOptimistic('late-ack', 'me', 'відчиняє двері.', '12:34:00');
	history.upsert(message(4));
	history.upsert(message(1));
	history.upsert(message(3), 'late-ack');
	assert.deepEqual(
		history.all().map(({ sequence }) => sequence),
		[1, 2, 3, 4],
	);
	assert.equal(history.all()[2]?.uiKey, optimistic.uiKey);
	assert.equal(history.all()[2]?.delivery, 'accepted');
});

test('відхилена спроба вилучається з історії та індексів перед повторним надсиланням', () => {
	const history = new ChatHistory(10);
	const item = history.addOptimistic('request-old', 'try', 'піднімає предмет.', '12:00:00');
	assert.equal(history.setDelivery('request-old', 'failed'), true);
	assert.equal(history.discardFailedOptimistic('request-old'), true);
	assert.equal(history.length, 0);
	assert.equal(history.getByKey(item.uiKey), undefined);
	assert.equal(history.getByRequestId('request-old'), undefined);
	const retry = history.addOptimistic('request-new', 'try', 'піднімає предмет.', '12:00:01');
	assert.equal(retry.requestId, 'request-new');
	assert.notEqual(retry.uiKey, item.uiKey);
	assert.equal(retry.delivery, 'pending');
});

test('історія обмежена налаштованим розміром і швидко обробляє 10 000 упорядкованих записів', (context) => {
	const bounded = new ChatHistory(5000);
	for (let sequence = 1; sequence <= 5200; sequence++) bounded.upsert(message(sequence));
	assert.equal(bounded.length, 5000);
	assert.equal(bounded.evictedCount, 200);
	assert.equal(bounded.all()[0]?.sequence, 201);
	assert.equal(bounded.all().at(-1)?.sequence, 5200);

	const large = new ChatHistory(10000);
	const start = performance.now();
	for (let sequence = 1; sequence <= 10000; sequence++) large.upsert(message(sequence));
	const elapsed = performance.now() - start;
	assert.equal(large.length, 10000);
	assert.equal(large.all()[0]?.sequence, 1);
	assert.equal(large.all().at(-1)?.sequence, 10000);
	context.diagnostic(`10,000 canonical messages inserted in ${elapsed.toFixed(1)} ms`);
});

test('віртуальне вікно змінної висоти відповідає розміру області перегляду й зберігає зсуви', () => {
	const history = new ChatHistory(10000);
	for (let sequence = 1; sequence <= 10000; sequence++) history.upsert(message(sequence));
	const window = new ChatVirtualWindow(chatContract.limits.estimatedMessageHeight, chatContract.limits.messageGap);
	window.sync(history.all());
	const before = window.range(500_000, 600, 5);
	assert.ok(before.end - before.start < 30);
	const measuredIndex = Math.floor(history.length / 2);
	const previousTotal = window.totalHeight;
	const delta = window.measure(measuredIndex, 220);
	assert.ok(delta > 100);
	assert.equal(window.totalHeight, previousTotal + delta);
	const after = window.range(500_000, 600, 5);
	assert.ok(after.end - after.start < 30);
	assert.equal(after.top, window.prefix(after.start));
	assert.equal(after.bottom, window.totalHeight - window.prefix(after.end));
});

test('серверне підтвердження повторного надсилання створює лише канонічний рядок', () => {
	const history = new ChatHistory();
	const original = history.addOptimistic('first', 'ic', 'Повтор', '12:00:00');
	history.setDelivery('first', 'failed');
	assert.equal(history.discardFailedOptimistic('first'), true);
	const retry = history.addOptimistic('retry', 'ic', 'Повтор', '12:00:01');
	assert.notEqual(retry.uiKey, original.uiKey);
	assert.equal(history.getByRequestId('first'), undefined);
	const canonical = message(1, { text: 'Повтор' });
	history.upsert(canonical, 'retry');
	assert.equal(history.getByRequestId('retry')?.delivery, 'accepted');
	assert.equal(history.getByRequestId('retry')?.messageId, canonical.messageId);
	assert.equal(history.length, 1);
});

test('automatic RP filtering retains the archive and gives virtualization a contiguous visible index', () => {
	const history = new ChatHistory(4);
	history.upsert(message(1, { type: 'me' }));
	const automatic = message(2, { type: 'me', serverRoleplay: true });
	assert.equal(isRecipientChatMessage(automatic), true);
	assert.equal(isRecipientChatMessage({ ...automatic, serverRoleplay: false }), false);
	history.upsert(automatic);
	history.upsert(message(3, { type: 'do' }));
	assert.deepEqual(
		history.visible(false).map((item) => item.sequence),
		[1, 3],
	);
	assert.equal(history.visible(false), history.visible(false), 'Unchanged filtered views are cached');
	assert.equal(history.length, 3);
	assert.equal(history.visible(true).length, 3);
	const window = new ChatVirtualWindow();
	window.sync(history.visible(false));
	assert.equal(window.indexOfKey('message:session:2'), -1);
	assert.equal(window.indexOfKey('message:session:3'), 1);
	history.markRolledBack('session:3', 10);
	assert.equal(history.visible(false)[1]?.rollbackStatus, 'rolledBack');
	history.upsert(message(4));
	history.upsert(message(5, { serverRoleplay: true }));
	assert.deepEqual(
		history.visible(false).map((item) => item.sequence),
		[3, 4],
	);
	assert.deepEqual(
		history.visible(true).map((item) => item.sequence),
		[2, 3, 4, 5],
	);
	history.clear();
	assert.equal(history.visible(false).length, 0);
});
