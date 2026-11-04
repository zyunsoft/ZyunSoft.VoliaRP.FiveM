import { placementLayout } from '../../src/UI/features/hud-panel/placement';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { defaultHudPanel, panelBox, readHudPanel, registerPanelSource, viewportStyle } from '../../src/UI/core/ui-hud-panel';
import { webPanelSource, validPanelUrl } from '../../src/UI/features/hud-panel/web-source';
import { createPlayerSettingsStore, settingValuesEqual } from '../../src/UI/core/ui-player-settings';
import { NuiBridge } from '../../src/UI/core/nui-bridge';
import { UiNotificationManager } from '../../src/UI/core/ui-notification-manager';

test('panel settings validate content and geometry; sources do not require URLs', () => {
	const dispose = registerPanelSource('web', webPanelSource);
	try {
		const value = defaultHudPanel();
		assert.deepEqual(readHudPanel(value), value);
		value.enabled = true;
		assert.equal(readHudPanel(value), null);
		value.source.url = 'https://example.org/guide#section';
		assert.deepEqual(readHudPanel(value), value);
		for (const url of [
			'javascript:alert(1)',
			'data:text/html,x',
			'file:///tmp/x',
			'http://example.org',
			'https://user:pass@example.org',
			'https://cfx-nui-volia/a',
			'https://x\\y',
			'https://x\ny',
			'https://example.org/' + 'я'.repeat(1024),
		])
			assert.equal(validPanelUrl(url), false);
		value.layout.opacity = NaN;
		assert.equal(readHudPanel(value), null);
		const release = registerPanelSource('note', {
			validate: (source) => typeof source.text === 'string',
			ready: () => true,
			create: () => {
				throw new Error('not needed');
			},
		});
		const note = defaultHudPanel();
		note.source = { kind: 'note', text: 'Future content' };
		note.enabled = true;
		assert.deepEqual(readHudPanel(note), note);
		release();
		assert.equal(readHudPanel(note), null);
	} finally {
		dispose();
	}
});
test('panel stays within the screen and cropping never exposes an empty surface', () => {
	const value = defaultHudPanel();
	value.layout.x = 100;
	value.layout.y = 100;
	assert.equal(panelBox(value.layout).left, '65%');
	assert.equal(panelBox(value.layout).top, '55%');
	value.viewport.zoom = 25;
	value.viewport.offsetX = 3840;
	value.viewport.offsetY = 16000;
	const style = viewportStyle(value.viewport, 1920, 1080);
	assert.equal(style.width, '7680px');
	assert.equal(style.height, '6000px');
	assert.equal(style.transform, 'scale(0.25) translate(0px, -1680px)');
});
test('nested account settings survive reordered JSON keys and persistence failure', async () => {
	const dispose = registerPanelSource('web', webPanelSource);
	try {
		const value = defaultHudPanel();
		value.source.url = 'https://example.org';
		value.enabled = true;
		const reordered = { viewport: value.viewport, layout: value.layout, source: { url: value.source.url, kind: 'web' }, enabled: true };
		assert(settingValuesEqual(value, reordered));
		let success = true;
		const settings = createPlayerSettingsStore(
			{ post: async () => (success ? { ok: true, settings: { hudReferencePanel: reordered } } : { ok: false, cancelled: true }) as never },
			new UiNotificationManager(),
		);
		assert(await settings.set('hudReferencePanel', value));
		assert.deepEqual(settings.hudReferencePanel, reordered);
		success = false;
		assert.equal(await settings.set('hudReferencePanel', defaultHudPanel(), true), false);
		assert.deepEqual(settings.hudReferencePanel, reordered);
		settings.applySnapshot({});
		assert.deepEqual(settings.hudReferencePanel, defaultHudPanel());
	} finally {
		dispose();
	}
});

test('NUI accepts FiveM parent messages and rejects embedded content messages', () => {
	const previousWindow = globalThis.window;
	const globals = globalThis as Record<string, unknown>;
	const previousResource = globals.GetParentResourceName;
	const host = Object.assign(new EventTarget(), { parent: {} });
	Object.assign(globalThis, { window: host, GetParentResourceName: () => 'volia' });
	const bridge = new NuiBridge();
	let received = 0;
	bridge.on('ui:hud-panel-control', () => received++);
	bridge.start();
	try {
		for (const source of [null, host, host.parent, {}]) {
			const event = new Event('message');
			Object.assign(event, { source, data: { type: 'ui:hud-panel-control', payload: { visible: true } } });
			host.dispatchEvent(event);
		}
		assert.equal(received, 3);
	} finally {
		bridge.destroy();
		globals.window = previousWindow;
		if (previousResource === undefined) delete globals.GetParentResourceName;
		else globals.GetParentResourceName = previousResource;
	}
});

test('interactive placement keeps every edge inside the viewport and preserves minimum dimensions', () => {
	const layout = defaultHudPanel().layout;
	for (const edge of ['', 'n', 'e', 's', 'w', 'ne', 'se', 'sw', 'nw']) {
		for (const [x, y] of [
			[-3000, -3000],
			[3000, 3000],
			[0, 0],
		]) {
			const next = placementLayout({ id: 1, x: 0, y: 0, width: 1280, height: 720, layout, edge }, x, y);
			assert.ok(next.width >= 10 && next.width <= 100);
			assert.ok(next.height >= 10 && next.height <= 100);
			assert.ok(next.x >= 0 && next.x <= 100 && next.y >= 0 && next.y <= 100);
			const box = panelBox(next);
			assert.ok(parseFloat(box.left) + next.width <= 100.00001);
			assert.ok(parseFloat(box.top) + next.height <= 100.00001);
		}
	}
	const full = { ...layout, width: 100, height: 100 };
	const moved = placementLayout({ id: 1, x: 0, y: 0, width: 1280, height: 720, layout: full, edge: '' }, 100, 100);
	assert.equal(moved.x, 0);
	assert.equal(moved.y, 0);
});
