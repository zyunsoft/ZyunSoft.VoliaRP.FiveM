import { test, type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { NuiBridge } from '../../src/UI/core/nui-bridge';
import { uiContracts } from '../../src/UI/core/ui-contracts';

const flush = async (): Promise<void> => {
	for (let i = 0; i < 15; i++) await Promise.resolve();
};
const setup = (t: TestContext) => {
	t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: 1000000 });
	t.mock.method(globalThis, 'fetch');
	Object.assign(globalThis, { window: new EventTarget(), GetParentResourceName: () => 'volia' });
	const bridge = new NuiBridge();
	t.after(() => {
		bridge.destroy();
		delete (globalThis as Record<string, unknown>).GetParentResourceName;
	});
	return bridge;
};

test('a slow server action polls the same identity without optimistic success', async (t) => {
	const bridge = setup(t);
	const ids = new Set<string>();
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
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

test('an expired UI wait retains identity; retry recovers the actual result', async (t) => {
	const bridge = setup(t);
	const old = uiContracts.transport.operationWaitMs;
	uiContracts.transport.operationWaitMs = 1000;
	t.after(() => {
		uiContracts.transport.operationWaitMs = old;
	});
	const ids = new Set<string>();
	let complete = false;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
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

test('lost exchanges retry without duplication; late result survives a screen abort', async (t) => {
	const bridge = setup(t);
	t.mock.method(console, 'error', () => {});
	let id = '';
	let attempts = 0;
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
		id = JSON.parse(String(options?.body)).__operation.id;
		if (++attempts === 1) throw new Error('lost response');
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

test('retries preserve the original command when the calling form changes', async (t) => {
	const bridge = setup(t);
	const bodies: { appearance: { width: number } }[] = [];
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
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

test('page context is ordered and retries retain the accepted page revision', async (t) => {
	const bridge = setup(t);
	bridge.dispatch({ type: 'ui:screen', revision: 5, payload: { id: 'character-creation', data: {} } });
	bridge.dispatch({ type: 'ui:screen', revision: 4, payload: { id: 'game', data: {} } });
	assert.deepEqual(bridge.pageContext, { id: 'character-creation', revision: 5 });
	const bodies: { __page: { id: string; revision: number } }[] = [];
	t.mock.method(globalThis, 'fetch', async (_url, options) => {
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
