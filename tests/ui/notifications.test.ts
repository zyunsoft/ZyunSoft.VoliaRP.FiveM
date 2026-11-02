import assert from 'node:assert/strict';
import { test } from 'node:test';
import { UiNotificationManager } from '../../src/UI/core/ui-notification-manager';

test('feature feedback uses its registered destination without a duplicate toast and falls back after cleanup', () => {
	const manager = new UiNotificationManager();
	const messages: string[] = [];
	const dispose = manager.route((input) => {
		if (input.title !== 'Оператор') return undefined;
		messages.push(input.message);
		return 'notice:1';
	});
	assert.equal(manager.info('Межі зон увімкнено.', { title: 'Оператор' }), 'notice:1');
	assert.deepEqual(messages, ['Межі зон увімкнено.']);
	assert.equal(manager.snapshot().length, 0);
	dispose();
	manager.error('Дія недоступна.', { title: 'Оператор' });
	assert.equal(manager.snapshot().length, 1);
	manager.clear();
});

test('повторне повідомлення про затримку залишається одним тостом і поновлює його час', (t) => {
	t.mock.timers.enable({ apis: ['setTimeout'] });
	const manager = new UiNotificationManager();
	t.after(() => manager.clear());
	const options = { title: 'Дія недоступна', durationMs: 1000 };
	manager.warning('Зачекайте перед наступною дією.', options);
	t.mock.timers.tick(800);
	manager.warning('Зачекайте перед наступною дією.', options);
	assert.equal(manager.snapshot().length, 1);
	t.mock.timers.tick(200);
	assert.equal(manager.snapshot().length, 1);
	t.mock.timers.tick(800);
	assert.equal(manager.snapshot().length, 0);
});

test('однакові дії об’єднуються, оновлюють callback і починають таймер заново', (t) => {
	t.mock.timers.enable({ apis: ['setTimeout'] });
	const manager = new UiNotificationManager();
	t.after(() => manager.clear());
	const calls: string[] = [];
	manager.error('Помилка', { durationMs: 1000, action: { key: 'retry:game', label: 'Повторити', run: () => calls.push('old') } });
	t.mock.timers.tick(800);
	manager.error('Помилка', { durationMs: 1000, action: { key: 'retry:game', label: 'Повторити', run: () => calls.push('new') } });
	assert.equal(manager.snapshot().length, 1);
	manager.snapshot()[0]?.action?.run();
	assert.deepEqual(calls, ['new']);
	t.mock.timers.tick(200);
	assert.equal(manager.snapshot().length, 1);
	t.mock.timers.tick(800);
	assert.equal(manager.snapshot().length, 0);
});

test('різні цілі дій, заголовки та тости без дії залишаються окремими', (t) => {
	const manager = new UiNotificationManager();
	t.after(() => manager.clear());
	const action = (key: string) => ({ key, label: 'Повторити', run: () => {} });
	manager.error('Помилка', { action: action('retry:a') });
	manager.error('Помилка', { action: action('retry:b') });
	manager.error('Помилка', { title: 'Інший контекст', action: action('retry:a') });
	manager.error('Помилка');
	assert.equal(manager.snapshot().length, 4);
});

test('повтори об’єднуються також серед тостів поза видимою п’ятіркою', (t) => {
	const manager = new UiNotificationManager();
	t.after(() => manager.clear());
	const input = { type: 'error', message: 'Помилка', action: { key: 'retry:a', label: 'Повторити', run: () => {} } };
	manager.push(input);
	for (let index = 0; index < 6; index++) manager.info(`Повідомлення ${index}`);
	assert.equal(manager.pendingCount(), 2);
	manager.push(input);
	assert.equal(manager.pendingCount(), 2);
	assert.equal(manager.snapshot().at(-1)?.action?.key, 'retry:a');
});
