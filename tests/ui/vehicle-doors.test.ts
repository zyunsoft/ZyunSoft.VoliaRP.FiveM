import assert from 'node:assert/strict';
import { test } from 'node:test';
import { ContextMenuRegistry } from '../../src/UI/core/context-menu/registry';
import type { UiModuleContext } from '../../src/UI/core/ui-module';
import { registerDoorMenu } from '../../src/UI/features/vehicle-doors/menu';

test('door actions follow the current target, mode, availability and open state', async () => {
	const registry = new ContextMenuRegistry();
	const listeners: ((message: unknown) => void)[] = [];
	const requests: unknown[] = [];
	const context = {
		contextMenus: registry,
		nui: {
			on: (_name: string, callback: (message: unknown) => void) => listeners.push(callback),
			post: async (name: string, data: unknown) => {
				requests.push({ name, data });
				return { ok: true };
			},
		},
	} as unknown as UiModuleContext;
	registry.registerPolicy('access', () => true);
	for (const [id, mode] of [
		['vehicle-interior', 'driver'],
		['target-vehicle', 'outside'],
	] as const) {
		registry.registerMenu({ id, label: id });
		registerDoorMenu(context, id, 'access', mode);
	}
	const driver = { menuId: 'vehicle-interior', data: { networkId: 42 } };
	const outside = { menuId: 'target-vehicle', data: { networkId: 42 } };
	const emit = (mode: string, open: boolean, items = [{ index: 4, label: 'Капот', open }]) => {
		for (const listener of listeners) listener({ payload: { networkId: 42, mode, items } });
	};
	emit('driver', false);
	assert.equal(registry.rows(driver, undefined, []).length, 1);
	assert.equal(registry.rows(outside, undefined, []).length, 0);
	assert.equal(registry.rows(driver, 'vehicle-interior.doors', []).length, 1);
	assert.equal(await registry.execute('vehicle-interior.doors.4', driver), true);
	assert.deepEqual(requests[0], { name: 'vehicle-door-toggle', data: { networkId: 42, index: 4, open: true } });
	emit('outside', true);
	assert.equal(registry.rows(driver, undefined, []).length, 0);
	assert.equal(registry.rows(outside, undefined, [])[0].label, 'Зачинити капот');
	assert.equal(registry.rows(outside, undefined, [])[0].kind, 'action');
	await registry.execute('target-vehicle.doors.4', outside);
	assert.deepEqual(requests[1], { name: 'vehicle-door-toggle', data: { networkId: 42, index: 4, open: false } });
	assert.equal(await registry.execute('target-vehicle.doors.4', { ...outside, data: { networkId: 99 } }), false);
	emit('outside', false, [{ index: 7, label: 'Додаткова панель 2', open: false }]);
	assert.equal(registry.rows(outside, undefined, []).length, 0);
	assert.equal(await registry.execute('target-vehicle.doors.7', outside), false);
	emit('outside', false, []);
	assert.equal(registry.rows(outside, undefined, []).length, 0);
	assert.equal(await registry.execute('target-vehicle.doors.4', outside), false);
});
