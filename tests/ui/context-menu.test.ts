import assert from 'node:assert/strict';
import { test } from 'node:test';
import { ContextMenuRegistry } from '../../src/UI/core/context-menu/registry';
import { ContextMenuSession } from '../../src/UI/core/context-menu/session';
import { createPlayerSettingsStore } from '../../src/UI/core/ui-player-settings';
import { UiNotificationManager } from '../../src/UI/core/ui-notification-manager';
import { UiModuleScope } from '../../src/UI/core/ui-module-scope';

function fixture() {
	let persisted: Record<string, unknown> = { contextMenuFavorites: [] };
	let fail = false;
	const writes: unknown[] = [];
	const notifications = new UiNotificationManager();
	const settings = createPlayerSettingsStore(
		{
			post: async (_endpoint, payload) => {
				writes.push(payload);
				if (fail) return { ok: false, error: 'Не збережено' } as never;
				const request = payload as { settingName: string; value: unknown };
				persisted = { ...persisted, [request.settingName]: request.value };
				return { ok: true, settings: persisted } as never;
			},
		},
		notifications,
	);
	settings.applySnapshot(persisted);
	const registry = new ContextMenuRegistry();
	registry.registerMenu({ id: 'personal', label: 'Персонаж', favorites: true });
	registry.register({ kind: 'category', id: 'documents', menuId: 'personal', label: 'Документи' });
	registry.register({ kind: 'category', id: 'identity', menuId: 'personal', parentId: 'documents', label: 'Посвідчення' });
	let calls = 0;
	registry.registerPolicy('show.access', () => true);
	registry.register({
		kind: 'action',
		id: 'show',
		menuId: 'personal',
		parentId: 'identity',
		label: 'Показати',
		description: 'Показати посвідчення іншому гравцю.',
		icon: 'lucide:contact',
		favoriteLabel: 'Показати посвідчення',
		favoritable: true,
		policy: 'show.access',
		run: () => {
			calls++;
		},
	});
	const session = new ContextMenuSession(registry, settings, (message) => notifications.error(message));
	settings.subscribe(() => session.refresh());
	registry.subscribe(() => session.refresh());
	session.open('personal');
	return {
		registry,
		settings,
		session,
		notifications,
		writes,
		fail: () => {
			fail = true;
		},
		persisted: () => persisted,
		calls: () => calls,
	};
}
test('activation validates the live context and discards replies after the session closes', async () => {
	const f = fixture();
	let calls = 0;
	f.registry.register({
		kind: 'action',
		id: 'test.target',
		menuId: 'personal',
		label: 'Ціль',
		run: () => {
			calls++;
		},
	});
	let allowed = false;
	let complete: ((value: boolean) => void) | undefined;
	let pending = false;
	const session = new ContextMenuSession(
		f.registry,
		f.settings,
		() => {},
		() =>
			pending
				? new Promise<boolean>((resolve) => {
						complete = resolve;
					})
				: Promise.resolve(allowed),
	);
	session.open('personal');
	await session.activate('item:test.target');
	assert.equal(calls, 0);
	allowed = true;
	await session.activate('item:test.target');
	assert.equal(calls, 1);
	pending = true;
	const action = session.activate('item:test.target');
	session.close();
	complete!(true);
	await action;
	assert.equal(calls, 1, 'A late validation cannot run an action from a closed menu');
	f.notifications.clear();
});
test('nested favorites update the root immediately, preserve order and execute the original handler', async () => {
	const f = fixture();
	await f.session.activate('item:documents');
	await f.session.activate('item:identity');
	const saving = f.session.toggleFavorite('show');
	assert.deepEqual(f.settings.contextMenuFavorites, ['show']);
	f.session.back();
	f.session.back();
	assert.equal(f.session.rows[0]?.label, 'Обране');
	assert.equal(f.session.rows[1]?.label, 'Показати посвідчення');
	assert.equal(f.session.rows[1]?.description, 'Показати посвідчення іншому гравцю.');
	await saving;
	assert.deepEqual(f.writes, [{ settingName: 'contextMenuFavorites', value: ['show'] }]);
	await f.session.activate('favorite:show');
	assert.equal(f.calls(), 1);
	assert.equal(f.session.levels.length, 1, 'Favorite execution must not navigate to the original category');
	await f.session.activate('item:documents');
	await f.session.activate('item:identity');
	assert(
		f.session.rows.some((row) => row.id === 'show'),
		'Original entry remains in its category',
	);
	await f.session.activate('item:show');
	assert.equal(f.calls(), 2);
	await f.session.toggleFavorite('show');
	f.session.back();
	f.session.back();
	assert(!f.session.rows.some((row) => row.key === 'favorites-heading'));
	await f.session.toggleFavorite('show');
	f.session.select('favorite:show');
	await f.session.toggleFavorite('show');
	assert.equal(f.session.selected?.id, 'documents', 'Removing the first favorite selects the next available item');
	f.notifications.clear();
});
test('user snapshots restore favorites across reconnects; duplicates and stale ids are harmless', async () => {
	const f = fixture();
	await f.session.toggleFavorite('show');
	const fresh = fixture();
	fresh.settings.applySnapshot(f.persisted());
	assert.equal(fresh.session.rows[1]?.id, 'show');
	fresh.settings.applySnapshot({ contextMenuFavorites: ['show', 'show', 'missing'] });
	assert.deepEqual(fresh.settings.contextMenuFavorites, ['show', 'missing']);
	assert.equal(fresh.session.rows.filter((row) => row.id === 'show').length, 1);
	fresh.session.close();
	fresh.session.open('personal');
	assert.equal(fresh.session.rows[1]?.id, 'show');
	f.notifications.clear();
	fresh.notifications.clear();
});
test('policies apply to original actions, favorites and ancestors, and are checked again at execution', async () => {
	const f = fixture();
	let access = { visible: true, enabled: true };
	const unregister = f.registry.registerPolicy('dynamic', () => access);
	const remove = f.registry.register({
		kind: 'action',
		id: 'dynamic-action',
		menuId: 'personal',
		parentId: 'identity',
		label: 'Дія',
		favoritable: true,
		policy: 'dynamic',
		run: () => {
			throw new Error('must not run');
		},
	});
	f.settings.applySnapshot({ contextMenuFavorites: ['dynamic-action'] });
	assert.equal(f.session.rows[1]?.enabled, true);
	access = { visible: true, enabled: false };
	f.registry.invalidate();
	assert.equal(f.session.rows[1]?.enabled, false);
	await f.session.activate('favorite:dynamic-action');
	assert.equal(f.notifications.snapshot().length, 0);
	access = { visible: false, enabled: true };
	f.registry.invalidate();
	assert(!f.session.rows.some((row) => row.id === 'dynamic-action'));
	remove();
	unregister();
	f.session.refresh();
	assert(!f.session.rows.some((row) => row.id === 'dynamic-action'));
	assert(!f.registry.canFavorite('documents', { menuId: 'personal', data: {} }));
	f.notifications.clear();
});
test('hidden groups and categories hide nested favorites; unregistered policies fail closed', () => {
	const r = new ContextMenuRegistry();
	r.registerMenu({ id: 'test', label: 'Test', favorites: true });
	r.registerPolicy('deny', () => false);
	r.register({ id: 'group', kind: 'group', menuId: 'test', label: 'Hidden', policy: 'deny' });
	r.register({ id: 'category', kind: 'category', menuId: 'test', groupId: 'group', label: 'Category' });
	r.register({ id: 'action', kind: 'action', menuId: 'test', parentId: 'category', label: 'Action', favoritable: true, run() {} });
	assert.deepEqual(r.rows({ menuId: 'test', data: {} }, undefined, ['action']), []);
	r.register({ id: 'unresolved', kind: 'action', menuId: 'test', label: 'Unknown permission', policy: 'missing', run() {} });
	assert.deepEqual(r.rows({ menuId: 'test', data: {} }, undefined, []), []);
});
test('failed optimistic saves roll back and report a central toast', async () => {
	const f = fixture();
	f.fail();
	const saving = f.session.toggleFavorite('show');
	assert.equal(f.session.rows[1]?.id, 'show');
	await saving;
	assert.deepEqual(f.settings.contextMenuFavorites, []);
	assert(!f.session.rows.some((row) => row.key === 'favorites-heading'));
	assert.equal(f.notifications.snapshot()[0]?.message, 'Не збережено');
	f.notifications.clear();
});
test('separate features extend the same category with deterministic order, scoped cleanup and id conflict checks', () => {
	const f = fixture();
	const scope = new UiModuleScope();
	scope.own(
		f.registry.register({ id: 'extra', kind: 'action', menuId: 'personal', parentId: 'identity', label: 'Extra', order: -10, run() {} }),
	);
	const ctx = { menuId: 'personal', data: {} };
	assert.deepEqual(
		f.registry.rows(ctx, 'identity', []).map((row) => row.id),
		['extra', 'show'],
	);
	assert.throws(() => f.registry.register({ id: 'show', kind: 'category', menuId: 'personal', label: 'Duplicate' }));
	assert.throws(() => f.registry.register({ id: 'cycle', kind: 'category', menuId: 'personal', parentId: 'cycle', label: 'Cycle' }));
	scope.destroy();
	assert.deepEqual(
		f.registry.rows(ctx, 'identity', []).map((row) => row.id),
		['show'],
	);
	f.registry.registerMenu({ id: 'vehicle', label: 'Vehicle' });
	assert.deepEqual(f.registry.rows({ menuId: 'vehicle', data: {} }, undefined, ['show']), []);
	f.notifications.clear();
});
test('radial navigation has ten slots, fixed pages and restores page, selection and breadcrumbs after returning', async () => {
	const f = fixture();
	f.registry.register({ kind: 'category', id: 'many', menuId: 'personal', label: 'Many' });
	for (let index = 0; index < 24; index++) {
		if (index === 12) continue;
		f.registry.register({
			kind: 'action',
			id: `many.${index}`,
			menuId: 'personal',
			parentId: 'many',
			label: `Action ${index}`,
			order: index,
			run() {},
		});
	}
	f.registry.register({ kind: 'category', id: 'branch', menuId: 'personal', parentId: 'many', label: 'Branch', order: 12 });
	f.registry.register({ kind: 'action', id: 'branch.action', menuId: 'personal', parentId: 'branch', label: 'Child', run() {} });
	await f.session.activate('item:many');
	assert.equal(f.session.visibleRows.length, 10);
	assert.equal(f.session.pageCount, 3);
	f.session.page(1);
	assert.equal(f.session.selected?.id, 'many.10');
	assert.equal(f.session.pageNumber, 2);
	f.session.selectVisible(2);
	await f.session.activate();
	assert.deepEqual(f.session.breadcrumbs, ['Персонаж', 'Many', 'Branch']);
	assert.equal(f.session.depth, 3);
	assert(f.session.back());
	assert.equal(f.session.pageNumber, 2);
	assert.equal(f.session.selected?.id, 'branch');
	f.session.page(1);
	assert.equal(f.session.pageNumber, 3);
	assert.deepEqual(
		f.session.visibleRows.map((row) => row.id),
		['many.20', 'many.21', 'many.22', 'many.23'],
	);
	f.session.move(1);
	assert.equal(f.session.pageNumber, 3);
	f.session.page(-1);
	f.session.page(-1);
	assert.equal(f.session.pageNumber, 1);
	for (let index = 0; index < 10; index++) f.session.move(1);
	assert.equal(f.session.pageNumber, 2);
	assert.equal(f.session.visibleRows[0]?.id, 'many.10');
	assert(f.session.back());
	assert.equal(f.session.selected?.id, 'many');
	assert(!f.session.back());
	f.notifications.clear();
});
test('disabled items can be inspected without executing, and pages with only disabled items stay stable', async () => {
	const f = fixture();
	let calls = 0;
	for (let index = 0; index < 11; index++)
		f.registry.register({
			kind: 'action',
			id: `locked.${index}`,
			menuId: 'personal',
			label: 'Locked',
			enabled: false,
			order: 100 + index,
			run() {
				calls++;
			},
		});
	f.session.refresh();
	f.session.page(1);
	assert.equal(f.session.pageNumber, 2);
	f.session.selectVisible(1);
	const selected = f.session.selected?.id;
	f.registry.invalidate();
	assert.equal(f.session.pageNumber, 2);
	assert.equal(f.session.selected?.id, selected);
	await f.session.activate();
	assert.equal(calls, 0);
	f.session.move(1);
	assert.equal(f.session.selected?.id, 'documents');
	assert.equal(f.session.pageNumber, 1);
	f.notifications.clear();
});
test('removing a favorite selects the preceding available favorite', async () => {
	const f = fixture();
	for (const id of ['favorite-a', 'favorite-b'])
		f.registry.register({
			kind: 'action',
			id,
			menuId: 'personal',
			label: id,
			favoritable: true,
			run() {},
		});
	await f.session.toggleFavorite('favorite-a');
	await f.session.toggleFavorite('favorite-b');
	f.session.select('favorite:favorite-b');
	await f.session.toggleFavorite('favorite-b');
	assert.equal(f.session.selected?.id, 'favorite-a');
});
test('released scope subscriptions do not run twice during module destruction', () => {
	const scope = new UiModuleScope();
	let calls = 0;
	const release = scope.own(() => {
		calls++;
	});
	release();
	release();
	scope.own(() => {
		calls += 10;
	});
	scope.destroy();
	scope.destroy();
	assert.equal(calls, 11);
});

test('a delayed settings confirmation cannot overwrite a newer broadcast', async () => {
	let resolve!: (value: never) => void;
	const settings = createPlayerSettingsStore(
		{
			post: () =>
				new Promise((done) => {
					resolve = done;
				}),
		},
		new UiNotificationManager(),
	);
	settings.applySnapshot({ contextMenuFavorites: [], hudPanelBackgroundEnabled: true });
	const pending = settings.set('contextMenuFavorites', ['show'], true);
	settings.applySnapshot({ contextMenuFavorites: ['other'], hudPanelBackgroundEnabled: false });
	resolve({ ok: true, settings: { contextMenuFavorites: ['show'], hudPanelBackgroundEnabled: true } } as never);
	assert.equal(await pending, true);
	assert.deepEqual(settings.contextMenuFavorites, ['other']);
	assert.equal(settings.hudPanelBackgroundEnabled, false);
	assert.deepEqual(settings.pending, []);
});

test('compact session changes slot count, crosses pages without wrapping and restores parent selection', async () => {
	const f = fixture();
	for (let i = 0; i < 17; i++)
		f.registry.register({
			kind: 'action',
			id: `slot.${i}`,
			menuId: 'personal',
			parentId: 'documents',
			label: `Seat ${i}`,
			order: i,
			run: () => {},
		});
	const s = f.session;
	s.pageSize = 3;
	s.wrap = false;
	s.select('item:documents');
	await s.activate();
	s.select('item:slot.2');
	s.move(1);
	assert.equal(s.selected?.id, 'slot.3');
	assert.equal(s.pageNumber, 2);
	assert.equal(s.visibleRows.length, 3);
	s.select('item:slot.16');
	s.move(1);
	assert.equal(s.selected?.id, 'slot.16');
	s.select('item:identity');
	s.move(-1);
	assert.equal(s.selected?.id, 'identity');
	s.pageSize = 5;
	s.refresh();
	s.select('item:identity');
	await s.activate();
	assert(s.back());
	assert.equal(s.selected?.id, 'identity');
});

test('feature-owned menu titles follow live context and preserve nested category titles', async () => {
	const f = fixture();
	f.registry.registerMenu({
		id: 'typed-vehicle',
		label: 'Транспорт',
		title: ({ data }) => {
			if (data.invalid) throw new Error('stale context');
			return String(data.vehicleLabel ?? 'Транспорт');
		},
	});
	f.registry.register({ kind: 'category', id: 'typed-seats', menuId: 'typed-vehicle', label: 'Пересісти' });
	f.session.open('typed-vehicle', { vehicleLabel: 'Гелікоптер' });
	assert.equal(f.session.title, 'Гелікоптер');
	await f.session.activate('item:typed-seats');
	assert.equal(f.session.title, 'Пересісти');
	assert.deepEqual(f.session.breadcrumbs, ['Гелікоптер', 'Пересісти']);
	f.session.back();
	assert.equal(f.session.title, 'Гелікоптер');
	f.session.context!.data = { vehicleLabel: 'Човен' };
	assert.equal(f.session.title, 'Човен');
	f.session.context!.data = { invalid: true };
	assert.equal(f.session.title, 'Транспорт');
});

test('dynamic entry labels resolve centrally for rows, favorites, groups and breadcrumbs', async () => {
	const registry = new ContextMenuRegistry();
	registry.registerMenu({ id: 'vehicle', label: 'Транспорт', favorites: true });
	registry.register({ kind: 'category', id: 'people', menuId: 'vehicle', label: ({ data }) => String(data.title) });
	registry.register({ kind: 'group', id: 'group', parentId: 'people', menuId: 'vehicle', label: ({ data }) => String(data.group) });
	registry.register({
		kind: 'action',
		id: 'person',
		parentId: 'people',
		groupId: 'group',
		menuId: 'vehicle',
		label: ({ data }) => String(data.name),
		favoritable: true,
		run() {},
	});
	const context = { menuId: 'vehicle', data: { title: 'Пасажири', group: 'Передні місця', name: 'Незнайомка · #2' } };
	const rows = registry.rows(context, 'people', []);
	assert.equal(rows[1]?.label, 'Незнайомка · #2');
	assert.equal(rows[1]?.groupLabel, 'Передні місця');
	assert.equal(registry.rows(context, undefined, ['person'])[1]?.label, 'Незнайомка · #2');
	const session = new ContextMenuSession(registry, fixture().settings, () => {});
	session.open('vehicle', context.data);
	await session.activate('item:people');
	assert.equal(session.title, 'Пасажири');
	assert.deepEqual(session.breadcrumbs, ['Транспорт', 'Пасажири']);
	registry.register({
		kind: 'action',
		id: 'broken',
		menuId: 'vehicle',
		label: () => {
			throw new Error('expired');
		},
		run() {},
	});
	assert.equal(registry.label('broken', context), '');
});
