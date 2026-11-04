import { test } from 'node:test';
import assert from 'node:assert/strict';
import { UiScreenManager } from '../../src/UI/core/ui-screen-manager';
import { UiOverlayManager } from '../../src/UI/core/ui-overlay-manager';
import { UiHudComponentManager } from '../../src/UI/core/ui-hud-component-manager';
import { UiHudManager } from '../../src/UI/core/ui-hud-manager';
import { UiModuleScope } from '../../src/UI/core/ui-module-scope';
import { NuiBridge } from '../../src/UI/core/nui-bridge';
import { UiConfirmationManager } from '../../src/UI/core/ui-confirmation-manager';

test('screen transitions validate identity/data and dispose their active registration', () => {
	const screens = new UiScreenManager();
	let closed = 0;
	const remove = screens.register({ id: 'game', template: '', onClose: () => closed++ });
	screens.applyServerState({ id: 'game', data: { count: 1 } });
	const finish = screens.beginAction();
	assert.equal(typeof finish, 'function');
	assert.equal(screens.beginAction(), null);
	screens.applyServerState({ id: 'game', data: { count: 2 } });
	assert.equal(screens.actionPending, true);
	assert.equal(screens.beginAction(), null, 'A snapshot is not completion of the pending action');
	finish!();
	assert.equal(screens.actionPending, false);
	assert.throws(() => screens.applyServerState({ id: 'missing', data: {} }));
	assert.throws(() => screens.applyServerState({ id: 'game', data: null }));
	assert.equal(screens.current?.id, 'game');
	remove();
	remove();
	assert.equal(closed, 1);
	assert.equal(screens.current, null);
	assert.equal(screens.registeredIds.length, 0);
});
test('all overlay entry points enforce screen, exclusivity and duplicate policies', () => {
	const overlays = new UiOverlayManager();
	overlays.register({ id: 'chat', screens: ['game'], presentation: 'floating', hudVisibility: 'all' });
	const remove = overlays.register({
		id: 'menu',
		screens: ['game'],
		presentation: 'subpage',
		exclusive: true,
		hideRadar: true,
		hudVisibility: 'persistent-only',
	});
	assert.equal(overlays.open('chat'), null);
	overlays.setScreen('game');
	const chat = overlays.open('chat');
	assert.equal(overlays.open('chat'), chat);
	assert.equal(overlays.snapshot().length, 1);
	overlays.open('menu');
	assert.equal(overlays.snapshot().length, 1);
	assert.equal(overlays.open('chat'), null);
	overlays.register({ id: 'security', presentation: 'dialog', allowOverExclusive: true, hudVisibility: 'all' });
	assert.ok(overlays.open('security'));
	assert.equal(overlays.current?.definitionId, 'security');
	assert.equal(overlays.handleEscape(), true);
	assert.equal(overlays.current?.definitionId, 'menu');
	assert.deepEqual(overlays.runtimeState, { focus: true, hideRadar: true, hudVisibility: 'persistent-only' });
	remove();
	assert.deepEqual(overlays.runtimeState, { focus: false, hideRadar: false, hudVisibility: 'all' });
	overlays.open('chat');
	overlays.setScreen('character-selection');
	assert.equal(overlays.current, null);
	overlays.setScreen('game');
	overlays.open('chat');
	assert.equal(overlays.handleEscape(), true);
	assert.equal(overlays.current, null);
});
test('shared confirmations use the overlay stack, serialize requests and resolve dismissal as false', async () => {
	const overlays = new UiOverlayManager();
	const confirmations = new UiConfirmationManager(overlays, '<div role="dialog"></div>');
	const first = confirmations.confirm({ title: 'Створити?', message: 'Підтвердити створення?' });
	const firstOverlay = overlays.current;
	assert.equal(firstOverlay?.definitionId, 'ui-confirmation');
	assert.deepEqual(firstOverlay?.data, { title: 'Створити?', message: 'Підтвердити створення?' });

	const second = confirmations.confirm({ title: 'Видалити?', message: 'Підтвердити видалення?', tone: 'danger' });
	assert.equal(overlays.snapshot().length, 1);
	confirmations.resolve(firstOverlay!.instanceId, true);
	assert.equal(await first, true);
	assert.equal(overlays.current?.data && (overlays.current.data as { title: string }).title, 'Видалити?');

	assert.equal(overlays.handleEscape(), true);
	assert.equal(await second, false);
	assert.equal(overlays.current, null);
	confirmations.destroy();
});
test('HUD components have deterministic order and independent registration cleanup', () => {
	const hud = new UiHudComponentManager();
	const remove = hud.register({ id: 'chat', region: 'top-left', order: 2, template: '' });
	hud.register({ id: 'another', region: 'top-left', order: 1, template: '' });
	hud.register({ id: 'bottom', region: 'bottom-left', order: 3, template: '' });
	hud.register({ id: 'needs', region: 'radar-right', order: 1, template: '' });
	assert.deepEqual(
		hud.snapshot().map((value) => value.id),
		['another', 'needs', 'chat', 'bottom'],
	);
	remove();
	remove();
	assert.deepEqual(
		hud.snapshot().map((value) => value.id),
		['another', 'needs', 'bottom'],
	);
});
test('HUD accepts radar bounds and rejects invalid layout data', () => {
	const hud = new UiHudManager();
	hud.update({
		visible: true,
		radarLayout: {
			left: 0.05,
			top: 0.774,
			right: 0.191,
			bottom: 0.95,
			width: 0.141,
			height: 0.176,
			mode: 'normal',
		},
	});
	assert.equal(hud.snapshot().radarLayout?.right, 0.191);
	assert.equal(hud.snapshot().radarLayout?.visible, true);
	const layout = hud.snapshot().radarLayout!;
	hud.update({ visible: true, radarLayout: { ...layout, visible: false } });
	assert.equal(hud.snapshot().radarLayout?.visible, false);
	hud.update({ visible: true, radarLayout: { left: -1, mode: 'normal' } });
	assert.equal(hud.snapshot().radarLayout, null);
});
test('module disposal aborts work and tears resources down once in reverse order', () => {
	const scope = new UiModuleScope();
	const order: number[] = [];
	scope.own(() => order.push(1));
	scope.own(() => order.push(2));
	scope.destroy();
	scope.destroy();
	scope.own(() => order.push(3));
	assert.deepEqual(order, [2, 1, 3]);
	assert.equal(scope.controller.signal.aborted, true);
});
test('NUI routing delivers once, honors subscriptions and releases the window listener', () => {
	const target = new EventTarget();
	Object.assign(globalThis, { window: target });
	const bridge = new NuiBridge();
	let calls = 0;
	const remove = bridge.on('ui:hud', () => calls++);
	bridge.start();
	bridge.start();
	target.dispatchEvent(new MessageEvent('message', { data: { type: 'ui:hud' } }));
	bridge.dispatch({ type: 'unknown' });
	assert.equal(calls, 1);
	remove();
	bridge.dispatch({ type: 'ui:hud' });
	assert.equal(calls, 1);
	bridge.on('ui:hud', () => calls++);
	bridge.destroy();
	target.dispatchEvent(new MessageEvent('message', { data: { type: 'ui:hud' } }));
	assert.equal(calls, 1);
	assert.throws(() => bridge.on('unknown', () => {}));
});

test('NUI screen routing converts FiveM empty Lua tables back into empty objects', () => {
	const bridge = new NuiBridge();
	let received: unknown;
	bridge.on('ui:screen', (message) => {
		received = message.payload;
	});
	bridge.dispatch({ type: 'ui:screen', payload: { id: 'game', data: [] } });
	assert.deepEqual(received, { id: 'game', data: {} });
	bridge.destroy();
});
test('scoped NUI requests abort on teardown and reject invalid responses', async () => {
	Object.assign(globalThis, { GetParentResourceName: () => 'volia-test' });
	const original = globalThis.fetch;
	let aborted = false;
	globalThis.fetch = async (_url, options) =>
		new Promise<Response>((_resolve, reject) =>
			options?.signal?.addEventListener('abort', () => {
				aborted = true;
				reject(new Error('aborted'));
			}),
		);
	const bridge = new NuiBridge();
	const scope = new UiModuleScope();
	const oldError = console.error;
	console.error = () => {};
	try {
		const pending = bridge.post('ui-ready', {}, scope.controller.signal);
		scope.destroy();
		assert.equal((await pending).ok, false);
		assert.equal(aborted, true);
		globalThis.fetch = async () => new Response('[]', { status: 200 });
		assert.equal((await bridge.post('ui-ready')).ok, false);
		await assert.rejects(bridge.post('unknown'));
	} finally {
		console.error = oldError;
		globalThis.fetch = original;
		delete (globalThis as { GetParentResourceName?: unknown }).GetParentResourceName;
		bridge.destroy();
	}
});

test('page activation owns cancellation and cleanup across updates, failures and reopening', () => {
	const screens = new UiScreenManager();
	const activations: import('../../src/UI/core/ui-screen-manager').UiScreenLifecycle[] = [];
	let released = 0;
	screens.register({
		id: 'game',
		template: '',
		onActivate(lifecycle) {
			activations.push(lifecycle);
			lifecycle.own(() => released++);
		},
	});
	screens.register({
		id: 'photo-studio',
		template: '',
		onActivate(lifecycle) {
			lifecycle.own(() => released++);
			throw new Error('activation failed');
		},
	});
	screens.applyServerState({ id: 'game', data: {} });
	screens.applyServerState({ id: 'game', data: { update: true } });
	assert.equal(activations.length, 1);
	assert.equal(activations[0]!.isCurrent(), true);
	assert.throws(() => screens.applyServerState({ id: 'photo-studio', data: {} }), /activation failed/);
	assert.equal(screens.current, null);
	assert.equal(released, 2);
	assert.equal(activations[0]!.signal.aborted, true);
	assert.equal(activations[0]!.isCurrent(), false);
	activations[0]!.own(() => released++);
	assert.equal(released, 3, 'Resources acquired by a late task must be released immediately');
	screens.applyServerState({ id: 'game', data: {} });
	assert.equal(activations.length, 2);
	assert.notEqual(activations[0]!.signal, activations[1]!.signal);
	screens.applyServerState(null);
	assert.equal(released, 4);
});

test('a late action release cannot unlock an action belonging to a replacement page', () => {
	const screens = new UiScreenManager();
	screens.register({ id: 'game', template: '' });
	screens.register({ id: 'character-selection', template: '' });
	screens.applyServerState({ id: 'game', data: {} });
	const releaseOld = screens.beginAction()!;
	screens.applyServerState({ id: 'character-selection', data: {} });
	const releaseNew = screens.beginAction()!;
	releaseOld();
	assert.equal(screens.actionPending, true);
	releaseNew();
	assert.equal(screens.actionPending, false);
});

test('async page activation coalesces updates and cannot publish after cancellation', async () => {
	const screens = new UiScreenManager();
	let complete!: () => void;
	let fail!: (error: Error) => void;
	const states: unknown[] = [];
	let cleaned = 0;
	screens.register({
		id: 'character-creation',
		template: '',
		onActivate(lifecycle) {
			lifecycle.own(() => cleaned++);
			return new Promise<void>((resolve, reject) => {
				complete = resolve;
				fail = reject;
			});
		},
		onState: (state) => states.push(state),
	});
	screens.register({ id: 'game', template: '' });
	const first = screens.applyServerState({ id: 'character-creation', data: { value: 1 } });
	const update = screens.applyServerState({ id: 'character-creation', data: { value: 2 } });
	assert.equal(first, update);
	complete();
	await first;
	assert.deepEqual(states, [{ value: 2 }]);
	screens.applyServerState({ id: 'game', data: {} });
	const stale = screens.applyServerState({ id: 'character-creation', data: { value: 3 } });
	screens.applyServerState({ id: 'game', data: {} });
	await stale;
	fail(new Error('late rejected activation'));
	await Promise.resolve();
	assert.equal(screens.current?.id, 'game');
	assert.deepEqual(states, [{ value: 2 }]);
	assert.equal(cleaned, 2);
});

test('адреса й зона мають безпечні значення без клієнтського визначення пріоритетів', () => {
	const hud = new UiHudManager();
	hud.update({
		visible: true,
		address: { street: 'Senora Rd', district: 'Grand Senora Desert', crossing: 'Joshua Rd' },
		zone: { type: 'green', id: 'green' },
	});
	assert.equal(hud.snapshot().address.crossing, 'Joshua Rd');
	assert.equal(hud.snapshot().zone.type, 'green');
	hud.update({ visible: true, address: { street: '', district: null, crossing: 0 }, zone: { type: 'forged' } });
	assert.equal(hud.snapshot().address.street, 'Поза вулицями');
	assert.equal(hud.snapshot().address.district, 'Невідома місцевість');
	assert.equal(hud.snapshot().zone.type, 'normal');
});
