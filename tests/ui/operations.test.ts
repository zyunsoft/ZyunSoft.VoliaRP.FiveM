import { test, type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { NuiBridge } from '../../src/UI/core/nui-bridge';
import { uiContracts } from '../../src/UI/core/ui-contracts';

const flush = async (): Promise<void> => {
	for (let i = 0; i < 60; i++) await Promise.resolve();
};
const setup = (t: TestContext) => {
	t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: 1000000 });
	t.mock.method(globalThis, 'fetch');
	t.mock.method(performance, 'now', () => Date.now());
	Object.assign(globalThis, { window: new EventTarget(), GetParentResourceName: () => 'volia' });
	const bridge = new NuiBridge();
	t.after(() => {
		bridge.destroy();
		delete (globalThis as Record<string, unknown>).GetParentResourceName;
	});
	return bridge;
};

test('скасування під час спільної синхронізації часу завершує лише свого отримувача', async (t) => {
	const bridge = setup(t);
	let resolveClock!: (response: Response) => void;
	let clockCalls = 0;
	const commands: string[] = [];
	t.mock.method(globalThis, 'fetch', async (url) => {
		if (String(url).endsWith('/ui-operation-clock')) {
			clockCalls++;
			return new Promise<Response>((resolve) => {
				resolveClock = resolve;
			});
		}
		commands.push(String(url));
		return Response.json({ ok: true });
	});
	const controller = new AbortController();
	const cancelled = bridge.post('character-selection-play', {}, controller.signal);
	const surviving = bridge.post('chat-send', { text: 'test' });
	await flush();
	controller.abort();
	assert.deepEqual(await cancelled, { ok: false, cancelled: true });
	assert.equal(commands.length, 0);
	resolveClock(Response.json({ ok: true, epochMs: 1000000 }));
	assert.equal((await surviving).ok, true);
	assert.equal(clockCalls, 1);
	assert.deepEqual(commands, ['https://volia/chat-send']);
});

test('рейтліміт завершує очікування одразу після toast без наступного опитування', async (t) => {
	const bridge = setup(t);
	let id = '';
	let attempts = 0;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		id = JSON.parse(String(options?.body)).__operation.id;
		attempts++;
		return Response.json({ pending: true });
	});
	const order: string[] = [];
	bridge.onOperationResult(() => order.push('toast'));
	const action = bridge.post('chat-send', { text: 'test' }).then((result) => {
		order.push('close');
		return result;
	});
	await flush();
	bridge.dispatch({
		type: 'ui:operation-result',
		payload: { id, name: 'chat-send', result: { ok: false, errorCode: 'rate_limited' } },
	});
	await flush();
	assert.deepEqual(order, ['toast', 'close']);
	assert.equal((await action).errorCode, 'rate_limited');
	assert.equal(attempts, 1);
});

test('подія рейтліміту завершує запит із завислою HTTP-відповіддю', async (t) => {
	const bridge = setup(t);
	let id = '';
	let fetchSignal: AbortSignal | undefined;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		id = JSON.parse(String(options?.body)).__operation.id;
		fetchSignal = options?.signal as AbortSignal;
		return new Promise<Response>((_resolve, reject) => {
			fetchSignal!.addEventListener('abort', () => reject(new Error('aborted')), { once: true });
		});
	});
	let completed = false;
	const action = bridge.post('chat-send', { text: 'test' }).then((result) => {
		completed = true;
		return result;
	});
	await flush();
	bridge.dispatch({
		type: 'ui:operation-result',
		payload: { id, name: 'chat-send', result: { ok: false, errorCode: 'rate_limited' } },
	});
	await flush();
	assert.equal(completed, true);
	assert.equal((await action).errorCode, 'rate_limited');
	assert.equal(fetchSignal?.aborted, true);
});

test('повільна серверна дія опитує той самий запит без передчасного успіху', async (t) => {
	const bridge = setup(t);
	const ids = new Set<string>();
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		const body = JSON.parse(String(options?.body));
		ids.add(body.__operation.id);
		return Response.json(Date.now() < 1035000 ? { pending: true } : { ok: true });
	});
	let settled = false;
	const action = bridge.post('character-creation-complete', { firstName: 'Тарас' }).then((result) => {
		settled = true;
		return result;
	});
	await flush();
	assert.equal(settled, false);
	for (let i = 0; i < 70; i++) {
		t.mock.timers.tick(500);
		await flush();
	}
	assert.equal((await action).ok, true);
	assert.equal(ids.size, 1);
});

test('після завершення очікування UI зберігає ідентифікатор, а повтор отримує фактичний результат', async (t) => {
	const bridge = setup(t);
	const old = uiContracts.transport.operationWaitMs;
	uiContracts.transport.operationWaitMs = 1000;
	t.after(() => {
		uiContracts.transport.operationWaitMs = old;
	});
	const ids = new Set<string>();
	let complete = false;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		ids.add(JSON.parse(String(options?.body)).__operation.id);
		return Response.json(complete ? { ok: false, error: 'Сервер відхилив дію.' } : { pending: true });
	});
	const action = bridge.post('character-selection-play', { characterId: 'one' });
	await flush();
	t.mock.timers.tick(500);
	await flush();
	t.mock.timers.tick(500);
	await flush();
	assert.equal((await action).pending, true);
	assert.equal((await bridge.post('character-selection-play', { characterId: 'two' })).pending, true);
	complete = true;
	const response = await bridge.post('character-selection-play', { characterId: 'one' });
	assert.equal(response.error, 'Сервер відхилив дію.');
	assert.equal(ids.size, 1);
});

test('невідомий результат чату зберігає ідентифікатор запиту до повтору або явного скасування', async (t) => {
	const bridge = setup(t);
	const calls = new Map<string, string[]>();
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		const body = JSON.parse(String(options?.body));
		const text = body.text as string;
		const ids = calls.get(text) ?? [];
		ids.push(body.__operation.id);
		calls.set(text, ids);
		if (text === 'same') return Response.json(ids.length === 1 ? { ok: false, unknown: true } : { ok: true });
		if (text === 'different') return Response.json({ ok: false, unknown: true });
		return Response.json({ ok: true });
	});

	const first = await bridge.post('chat-send', { text: 'same' });
	assert.equal(first.unknown, true);
	const retry = await bridge.post('chat-send', { text: 'same' });
	assert.equal(retry.ok, true);
	assert.equal(calls.get('same')?.length, 2);
	assert.equal(new Set(calls.get('same')).size, 1);

	const uncertain = await bridge.post('chat-send', { text: 'different' });
	assert.equal(uncertain.unknown, true);
	assert.equal(bridge.abandonPending('chat-send'), true);
	const next = await bridge.post('chat-send', { text: 'new message' });
	assert.equal(next.ok, true);
	assert.notEqual(calls.get('different')?.[0], calls.get('new message')?.[0]);
});

test('повтор після втрати відповіді не дублює дію, а пізній результат зберігається після закриття екрана', async (t) => {
	const bridge = setup(t);
	t.mock.method(console, 'error', () => {});
	let id = '';
	let attempts = 0;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		id = JSON.parse(String(options?.body)).__operation.id;
		if (++attempts === 1) throw new Error('Відповідь не отримано');
		return Response.json({ pending: true });
	});
	const abort = new AbortController();
	const action = bridge.post('character-creation-complete', { firstName: 'Тарас' }, abort.signal);
	await flush();
	t.mock.timers.tick(500);
	await flush();
	assert.equal(attempts, 2);
	abort.abort();
	await flush();
	assert.equal((await action).cancelled, true);
	const results: unknown[] = [];
	bridge.onOperationResult((name, result) => results.push({ name, result }));
	const result = { type: 'ui:operation-result', payload: { id, name: 'character-creation-complete', result: { ok: true } } };
	bridge.dispatch(result);
	bridge.dispatch(result);
	assert.equal(results.length, 1);
	assert.equal((await bridge.post('character-creation-complete', { firstName: 'Тарас' })).ok, true);
	assert.equal(attempts, 2);
});

test('повтор надсилає початкову команду, навіть якщо форма змінилася', async (t) => {
	const bridge = setup(t);
	const bodies: { appearance: { width: number } }[] = [];
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		bodies.push(JSON.parse(String(options?.body)));
		return Response.json(bodies.length < 2 ? { pending: true } : { ok: true });
	});
	const form = { appearance: { width: 0.1 } };
	const action = bridge.post('character-creation-complete', form);
	await flush();
	form.appearance.width = 0.9;
	t.mock.timers.tick(500);
	await flush();
	assert.equal((await action).ok, true);
	assert.deepEqual(
		bodies.map((body) => body.appearance.width),
		[0.1, 0.1],
	);
});

test('застарілий контекст чату звільняє свою невідому операцію, не розблоковуючи іншу дію', async (t) => {
	const bridge = setup(t);
	const ids: string[] = [];
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		const body = JSON.parse(String(options?.body));
		ids.push(body.__operation.id);
		return Response.json(ids.length === 1 ? { pending: true } : { ok: true, message: {} });
	});
	const oldOperation = bridge.post('chat-send', { text: 'old', characterId: 'character-a' });
	await flush();
	assert.equal(bridge.abandonPending('chat-send'), true);
	assert.equal((await oldOperation).cancelled, true);
	const currentOperation = await bridge.post('chat-send', { text: 'new', characterId: 'character-b' });
	assert.equal(currentOperation.ok, true);
	assert.equal(ids.length, 2);
	assert.notEqual(ids[0], ids[1]);
});

test('контекст сторінки впорядкований, а повтор зберігає підтверджену версію сторінки', async (t) => {
	const bridge = setup(t);
	bridge.dispatch({ type: 'ui:screen', revision: 5, payload: { id: 'character-creation', data: {} } });
	bridge.dispatch({ type: 'ui:screen', revision: 4, payload: { id: 'game', data: {} } });
	assert.deepEqual(bridge.pageContext, { id: 'character-creation', revision: 5 });
	const bodies: { __page: { id: string; revision: number } }[] = [];
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		bodies.push(JSON.parse(String(options?.body)));
		return Response.json(bodies.length < 2 ? { pending: true } : { ok: true });
	});
	const action = bridge.post('character-creation-complete', {}, undefined, bridge.pageContext);
	await flush();
	bridge.dispatch({ type: 'ui:screen', revision: 6, payload: { id: 'game', data: {} } });
	t.mock.timers.tick(500);
	await flush();
	assert.equal((await action).ok, true);
	assert.deepEqual(
		bodies.map((body) => body.__page.revision),
		[5, 5],
	);
});

test('невизначений результат зберігає дію до пізнього підтвердження', async (t) => {
	const bridge = setup(t);
	let id = '';
	let calls = 0;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		if (String(_url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		id = JSON.parse(String(options?.body)).__operation.id;
		calls++;
		return Response.json({ pending: true });
	});
	const action = bridge.post('character-selection-play', { characterId: 'one' });
	await flush();
	bridge.dispatch({
		type: 'ui:operation-result',
		payload: { id, name: 'character-selection-play', result: { ok: false, pending: true, unknown: true } },
	});
	await flush();
	assert.equal((await action).unknown, true);
	assert.equal((await bridge.post('character-selection-play', { characterId: 'two' })).pending, true);
	bridge.dispatch({ type: 'ui:operation-result', payload: { id, name: 'character-selection-play', result: { ok: true } } });
	assert.equal((await bridge.post('character-selection-play', { characterId: 'one' })).ok, true);
	assert.equal(calls, 1);
});

test('час запитів походить від гри незалежно від годинника клієнта', async (t) => {
	const bridge = setup(t);
	let stamped = 0,
		clockCalls = 0;
	t.mock.method(globalThis, 'fetch', async (url, options) => {
		if (String(url).endsWith('/ui-operation-clock')) {
			clockCalls++;
			return Response.json({ ok: true, epochMs: 9000000000 });
		}
		stamped = JSON.parse(String(options?.body)).__operation.createdAt;
		return Response.json({ ok: true });
	});
	assert.equal((await bridge.post('character-selection-play', { characterId: 'a' })).ok, true);
	assert.equal(stamped, 9000000000);
	t.mock.timers.tick(500);
	await bridge.post('character-selection-play', { characterId: 'b' });
	assert.equal(stamped, 9000000500);
	assert.equal(clockCalls, 1, 'A shared clock is sampled once per NUI session');
});

test('скасоване підтвердження не блокує наступне підтвердження', async (t) => {
	const bridge = setup(t);
	const ids: string[] = [];
	t.mock.method(globalThis, 'fetch', async (url, options) => {
		if (String(url).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: 1000000 });
		ids.push(JSON.parse(String(options?.body)).__operation.id);
		return Response.json(ids.length === 1 ? { ok: false, cancelled: true } : { ok: true });
	});
	assert.equal((await bridge.post('operator-recreate-confirm')).cancelled, true);
	assert.equal((await bridge.post('operator-recreate-confirm')).ok, true);
	assert.notEqual(ids[0], ids[1]);
});
