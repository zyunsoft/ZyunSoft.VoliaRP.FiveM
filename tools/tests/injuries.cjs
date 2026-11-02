const assert = require('node:assert/strict');
const fs = require('node:fs');
const { stripTypeScriptTypes } = require('node:module');
const source = fs
	.readFileSync('src/UI/features/injuries/injuries.ts', 'utf8')
	.replace(/^import .*;\n/gm, '')
	.replace(/^export /gm, '');
const moduleFactory = new Function(
	'Alpine',
	'template',
	'recoveryTemplate',
	stripTypeScriptTypes(source, { mode: 'transform' }) + ';return injuriesModule;',
);
const flush = () => new Promise((resolve) => setImmediate(resolve));
function fixture() {
	const handlers = new Map(),
		requests = [];
	let report, hud;
	const context = {
		store(_name, value) {
			report = value;
		},
		data(_name, factory) {
			hud = factory();
			hud.$refs = {};
			hud.$nextTick = (fn) => fn();
		},
		screens: { current: { id: 'game' } },
		overlays: { register() {}, subscribe() {}, open() {}, closeByDefinition() {} },
		keyboard: { subscribe() {} },
		hudComponents: { register() {} },
		contextMenus: { register() {} },
		nui: {
			on(name, handler) {
				handlers.set(name, handler);
				return () => {};
			},
			post(name, data) {
				return new Promise((resolve, reject) => requests.push({ name, data, resolve, reject }));
			},
		},
	};
	moduleFactory({ reactive: (value) => value }, '', '').register(context);
	return { report, hud, requests, apply: (state) => handlers.get('ui:injury')({ payload: state }) };
}
const damage = { id: 'damage', label: 'Падіння', confidence: 'server' };
const notice = { id: 'report', reason: 'damage', total: 1, cause: damage, initialCause: damage };
(async () => {
	{
		const s = fixture();
		s.hud.update({ active: true, episodeId: 'episode', history: [damage], historyTotal: 2 });
		const older = s.hud.loadOlder();
		await flush();
		s.apply({ active: true, phase: 'recovering', recoveryNotice: notice });
		await flush();
		assert.equal(s.requests.length, 1, 'The report waits for existing HUD pagination instead of colliding in NUI');
		s.requests[0].resolve({ ok: true, id: 'episode', items: [damage], offset: 0 });
		await older;
		await flush();
		assert.equal(s.requests.length, 2);
		assert.equal(s.requests[1].data.id, 'report');
		s.apply({ active: false, recoveryNotice: notice });
		s.requests[1].resolve({ ok: true, id: 'report', items: [damage], nextOffset: 1, total: 1 });
		await flush();
		assert.equal(s.report.history.length, 1);
		assert.equal(s.report.historyError, false);
		assert.equal(s.report.historyLoading, false);
	}
	{
		const s = fixture();
		s.apply({ active: false, recoveryNotice: notice });
		await flush();
		s.requests[0].resolve({ ok: true, id: 'report', items: {}, nextOffset: 0, total: 0 });
		await flush();
		assert.equal(s.report.historyError, false, 'A valid empty page is an empty state, not a failed request');
		assert.equal(s.report.notice.total, 0);
	}
	{
		const s = fixture();
		s.apply({ active: false, recoveryNotice: notice });
		await flush();
		s.requests[0].reject(new Error('network'));
		await flush();
		assert.equal(s.report.historyError, true);
		assert.equal(s.report.historyLoading, false);
		s.report.retryHistory();
		await flush();
		s.requests[1].resolve({ ok: true, id: 'report', items: [damage], nextOffset: 1, total: 1 });
		await flush();
		assert.equal(s.report.history.length, 1);
		assert.equal(s.report.historyError, false);
	}
	{
		const s = fixture();
		s.apply({ active: false, recoveryNotice: notice });
		await flush();
		s.apply({ active: false, recoveryNotice: { ...notice, id: 'next' } });
		s.requests[0].resolve({ ok: true, id: 'report', items: [damage], nextOffset: 1, total: 1 });
		await flush();
		assert.equal(s.report.history.length, 0, 'A previous report cannot populate its replacement');
		s.requests[1].resolve({ ok: true, id: 'next', items: [{ ...damage, id: 'next-damage' }], nextOffset: 1, total: 1 });
		await flush();
		assert.equal(s.report.history[0].id, 'next-damage');
	}
	{
		const s = fixture();
		s.apply({ active: false, recoveryNotice: { ...notice, total: 0 } });
		await flush();
		assert.equal(s.requests.length, 1, 'A restored report loads even before its history count is known');
		s.requests[0].resolve({ ok: true, id: 'report', items: [damage], nextOffset: 1, total: 1 });
		await flush();
		assert.equal(s.report.history.length, 1);
		assert.equal(s.report.historyLoaded, true);
	}
	console.log(
		'PASS: injury history read serialization, recovery acknowledgement, empty pages, retry, restored count and stale report isolation',
	);
})().catch((error) => {
	console.error(error);
	process.exitCode = 1;
});
