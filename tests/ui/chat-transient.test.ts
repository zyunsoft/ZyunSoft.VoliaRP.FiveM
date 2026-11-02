import { test } from 'node:test';
import assert from 'node:assert/strict';
import { ChatTransientFeed } from '../../src/UI/screens/hud/chat/chat-transient';
import { ChatHistory, type ChatHistoryItem } from '../../src/UI/screens/hud/chat/chat-history';

test('live messages expire independently without deleting the archive or restarting on duplicate delivery', (t) => {
	t.mock.timers.enable({ apis: ['setTimeout'] });
	let now = 0,
		visible: ChatHistoryItem[] = [];
	t.mock.method(performance, 'now', () => now);
	const history = new ChatHistory(5000);
	const feed = new ChatTransientFeed((items) => {
		visible = items;
	});
	t.after(() => feed.dispose());
	feed.configure(true, 3);
	const a = history.addNotice('A', 'System', '12:00:00');
	const b = history.addNotice('B', 'System', '12:00:01');
	feed.push(a);
	now = 1500;
	t.mock.timers.tick(1500);
	feed.push(b);
	now = 2500;
	t.mock.timers.tick(1000);
	feed.push(a);
	now = 3001;
	t.mock.timers.tick(501);
	assert.deepEqual(
		visible.map((item) => item.text),
		['B'],
	);
	now = 4501;
	t.mock.timers.tick(1500);
	assert.deepEqual(visible, []);
	assert.equal(history.length, 2);
});

test('live feed is bounded and resetting settings or character cannot revive old messages', (t) => {
	t.mock.timers.enable({ apis: ['setTimeout'] });
	let visible: ChatHistoryItem[] = [];
	const history = new ChatHistory(5000);
	const feed = new ChatTransientFeed((items) => {
		visible = items;
	});
	t.after(() => feed.dispose());
	feed.configure(true, 10);
	for (let i = 0; i < 100; i++) feed.push(history.addNotice(String(i), 'System', '12:00:00'));
	assert.equal(visible.length, 32);
	assert.equal(visible[0]!.text, '68');
	assert.equal(visible.at(-1)!.text, '99');
	feed.clear();
	assert.deepEqual(visible, []);
	feed.configure(false, 10);
	feed.push(history.all()[0]!);
	feed.configure(true, 10);
	assert.deepEqual(visible, []);
	feed.dispose();
	t.mock.timers.tick(60_000);
	assert.deepEqual(visible, []);
});

test('acknowledgement and rollback update a live message without replacing its lifetime', (t) => {
	t.mock.timers.enable({ apis: ['setTimeout'] });
	let now = 0,
		visible: ChatHistoryItem[] = [];
	t.mock.method(performance, 'now', () => now);
	const history = new ChatHistory(5000);
	const feed = new ChatTransientFeed((items) => {
		visible = items;
	});
	t.after(() => feed.dispose());
	feed.configure(true, 3);
	const item = history.addOptimistic('pending:1', 'ic', 'Message', '12:00:00');
	feed.push(item);
	now = 2000;
	t.mock.timers.tick(2000);
	item.delivery = 'accepted';
	item.rollbackStatus = 'rolledBack';
	feed.refresh();
	assert.equal(visible[0]!.delivery, 'accepted');
	assert.equal(visible[0]!.rollbackStatus, 'rolledBack');
	now = 3001;
	t.mock.timers.tick(1001);
	assert.deepEqual(visible, []);
});
