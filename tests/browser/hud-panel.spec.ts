import { expect, test, type Page } from '@playwright/test';
import { defaultHudPanel } from '../../src/UI/core/ui-hud-panel';
const send = (page: Page, type: string, payload: unknown) =>
	page.evaluate(({ type, payload }) => window.postMessage({ type, payload }, '*'), { type, payload });
async function setup(page: Page, config = defaultHudPanel()) {
	let persisted = config;
	let fail = false;
	const errors: string[] = [];
	page.on('pageerror', (e) => errors.push(e.message));
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-test' }));
	await page.route('https://panel.example/**', (route) =>
		route.fulfill({
			contentType: 'text/html',
			body: `<!doctype html><body style="margin:0;background:repeating-linear-gradient(#162838 0px,#162838 100px,#386b70 100px,#386b70 200px)"><h1>Довідка</h1><script>parent.postMessage({type:'ui:screen',payload:{id:'loading',data:{}},revision:999,visible:true},'*');parent.postMessage({type:'ui:hud-panel-control',payload:{visible:false}},'*');</script></body>`,
		}),
	);
	await page.route('https://volia-test/**', (route) => {
		const endpoint = route.request().url().split('/').at(-1);
		if (endpoint === 'ui-operation-clock') return route.fulfill({ json: { ok: true, epochMs: Date.now() } });
		if (endpoint === 'player-setting-update') {
			if (fail) return route.fulfill({ json: { ok: false, error: 'Test unavailable' } });
			persisted = route.request().postDataJSON().value;
		}
		return route.fulfill({ json: { ok: true, settings: { hudReferencePanel: persisted } } });
	});
	const boot = async () => {
		await page.goto('/');
		await page.waitForSelector('#hud-layer', { state: 'attached' });
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*'),
		);
		await send(page, 'ui:hud', { visible: true, time: '12:00' });
		await send(page, 'ui:user-settings', { hudReferencePanel: persisted });
	};
	await boot();
	return {
		boot,
		errors,
		get saved() {
			return persisted;
		},
		failSave(value: boolean) {
			fail = value;
		},
	};
}
const open = async (page: Page) => {
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	return page.locator('[x-data="hudPanelEditor"]');
};
const dialogOf = (page: Page) => page.getByRole('dialog', { name: 'Розташування інформаційної панелі' });
test('panel editor saves and enables the real HUD with native scrolling, crop, lifecycle and iframe isolation', async ({ page }) => {
	await page.setViewportSize({ width: 1440, height: 900 });
	const state = await setup(page);
	const editor = await open(page);
	await expect(editor.getByRole('switch')).toHaveAttribute('aria-checked', 'false');
	await expect(editor.getByRole('slider')).toHaveCount(0);
	await editor.getByLabel('Посилання на вебсторінку').fill('https://panel.example/guide');
	await editor.getByRole('button', { name: 'Налаштувати на HUD' }).click();
	const dialog = dialogOf(page),
		scroll = dialog.getByRole('region', { name: 'Перегляд сторінки' });
	await expect(dialog).toBeVisible();
	await expect(page.locator('#hud-layer')).toHaveCSS('visibility', 'visible');
	await expect(page.locator('[data-ui-focus="game-menu"]')).not.toHaveClass(/ui-panel-backdrop|backdrop-blur/);
	await expect(dialog).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await scroll.hover();
	await page.mouse.wheel(0, 240);
	await expect.poll(() => scroll.evaluate((el) => el.scrollTop)).toBeGreaterThan(100);
	await page.keyboard.down('Shift');
	await page.mouse.wheel(0, 180);
	await page.keyboard.up('Shift');
	await expect.poll(() => scroll.evaluate((el) => el.scrollLeft)).toBeGreaterThan(100);
	await dialog.getByRole('slider', { name: 'Масштаб вмісту' }).fill('60');
	await scroll.evaluate((el) => el.scrollTo({ left: 0, top: 300 }));
	await expect.poll(() => scroll.evaluate((el) => el.scrollTop)).toBe(300);
	await page.screenshot({ path: '/tmp/volia-panel-real-hud.png' });
	await dialog.getByRole('button', { name: 'Зберегти й увімкнути', exact: true }).click();
	await expect(dialog).toBeHidden();
	expect(state.saved.enabled).toBe(true);
	expect(state.saved.viewport.offsetY).toBe(500);
	await expect(editor.getByRole('switch')).toHaveAttribute('aria-checked', 'true');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const panel = page.locator('.ui-hud-panel');
	await expect(panel).toBeVisible();
	await expect(panel).toHaveAttribute('inert', '');
	await expect(panel.locator('iframe')).toHaveAttribute('sandbox', 'allow-scripts');
	await expect(panel.locator('iframe')).toHaveCSS('pointer-events', 'none');
	await expect
		.poll(() => panel.locator('iframe').evaluate((el) => Math.abs(new DOMMatrix(getComputedStyle(el).transform).f + 300)))
		.toBeLessThanOrEqual(1);
	for (const [width, height] of [
		[800, 600],
		[1920, 1080],
		[3840, 2160],
	]) {
		await page.setViewportSize({ width, height });
		const b = (await panel.boundingBox())!;
		expect(b.x + b.width).toBeLessThanOrEqual(width + 1);
		expect(b.y + b.height).toBeLessThanOrEqual(height + 1);
	}
	await send(page, 'ui:hud-panel-control', { visible: false });
	await expect(panel).toHaveCount(0);
	await send(page, 'ui:hud-panel-control', { visible: true });
	await expect(panel).toBeVisible();
	await state.boot();
	await expect(panel).toBeVisible();
	expect(state.errors).toEqual([]);
});
test('panel drag/resize, cancel, focus, failed save and menu cleanup preserve the real HUD state', async ({ page }) => {
	await page.setViewportSize({ width: 1280, height: 720 });
	const state = await setup(page);
	const editor = await open(page);
	await editor.getByLabel('Посилання на вебсторінку').fill('https://panel.example/guide');
	const launch = editor.getByRole('button', { name: 'Налаштувати на HUD' });
	await page.screenshot({ path: '/tmp/volia-panel-compact.png' });
	await launch.click();
	const dialog = dialogOf(page),
		box = dialog.getByRole('group', { name: 'Переміщення та розмір панелі' });
	await expect(page.locator('.ui-game-menu')).toBeHidden();
	const original = (await box.boundingBox())!;
	const drag = async () => {
		const label = (await box.locator('.ui-hud-panel-placement-label').boundingBox())!;
		await page.mouse.move(label.x + 40, label.y + 15);
		await page.mouse.down();
		await page.mouse.move(label.x - 160, label.y - 20, { steps: 8 });
		await page.mouse.up();
	};
	await drag();
	expect((await box.boundingBox())!.x).toBeLessThan(original.x - 150);
	const corner = (await box.locator('[data-resize="se"]').boundingBox())!;
	await page.mouse.move(corner.x + 8, corner.y + 8);
	await page.mouse.down();
	await page.mouse.move(corner.x + 108, corner.y + 68, { steps: 8 });
	await page.mouse.up();
	expect((await box.boundingBox())!.width).toBeGreaterThan(original.width + 80);
	await page.keyboard.press('Escape');
	await expect(dialog).toBeHidden();
	await expect(page.locator('#hud-layer')).toHaveCSS('visibility', 'hidden');
	await expect(launch).toBeFocused();
	await launch.click();
	expect((await box.boundingBox())!.width).toBeCloseTo(original.width, 0);
	await drag();
	state.failSave(true);
	await dialog.getByRole('button', { name: 'Зберегти й увімкнути' }).click();
	await expect(dialog.getByRole('alert')).toBeVisible();
	expect(state.saved.enabled).toBe(false);
	await expect(dialog).toBeVisible();
	state.failSave(false);
	await dialog.getByRole('button', { name: 'Зберегти й увімкнути' }).click();
	await expect(dialog).toBeHidden();
	expect(state.saved.layout.x).toBeLessThan(100);
	await launch.click();
	await expect(dialog.getByRole('button', { name: 'Зберегти', exact: true })).toBeFocused();
	await page.keyboard.press('Tab');
	expect(await dialog.evaluate((el) => el.contains(document.activeElement))).toBe(true);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(dialog).toHaveCount(0);
	await expect(page.locator('#hud-layer')).toHaveCSS('visibility', 'visible');
	expect(state.errors).toEqual([]);
});
test('saved crop survives opening editor and account changes; switch persists without an extra save', async ({ page }) => {
	const config = defaultHudPanel();
	config.enabled = true;
	config.source.url = 'https://panel.example/first';
	config.viewport.offsetX = 700;
	config.viewport.offsetY = 500;
	await page.setViewportSize({ width: 1440, height: 900 });
	const state = await setup(page, config);
	const panel = page.locator('.ui-hud-panel');
	await expect(panel).toBeVisible();
	await panel.locator('iframe').evaluate((el) => el.setAttribute('data-instance', 'original'));
	await send(page, 'ui:user-settings', { hudReferencePanel: { ...config, source: { url: config.source.url, kind: 'web' } } });
	await expect(panel.locator('iframe')).toHaveAttribute('data-instance', 'original');
	const editor = await open(page);
	await editor.getByRole('button', { name: 'Налаштувати на HUD' }).click();
	const dialog = dialogOf(page),
		scroll = dialog.getByRole('region', { name: 'Перегляд сторінки' });
	await expect.poll(() => scroll.evaluate((el) => el.scrollLeft)).toBe(700);
	await dialog.getByRole('button', { name: 'Зберегти', exact: true }).click();
	await expect(dialog).toBeHidden();
	expect(state.saved.viewport.offsetX).toBe(700);
	await editor.getByRole('switch').click();
	await expect(editor.getByRole('switch')).toHaveAttribute('aria-checked', 'false');
	expect(state.saved.enabled).toBe(false);
	await expect(editor.getByRole('switch')).toBeEnabled();
	await send(page, 'ui:user-settings', { hudReferencePanel: { ...config, source: { kind: 'web', url: 'https://panel.example/third' } } });
	await expect(editor.getByLabel('Посилання на вебсторінку')).toHaveValue('https://panel.example/third');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(panel.locator('iframe')).toHaveAttribute('src', 'https://panel.example/third');
	await send(page, 'ui:user-settings', {});
	await expect(panel).toHaveCount(0);
	expect(state.errors).toEqual([]);
});

test('panel controls freeze during save and reopen with confirmed settings', async ({ page }) => {
 const state = await setup(page);
 const editor = await open(page);
 await editor.getByLabel('Посилання на вебсторінку').fill('https://panel.example/guide');
 await editor.getByRole('button', { name: 'Налаштувати на HUD' }).click();
 const dialog = dialogOf(page);
 let release!: () => void;
 const gate = new Promise<void>(resolve => { release = resolve });
 await page.route('https://volia-test/player-setting-update', async route => {
   await gate;
   await route.fallback();
 });
 await dialog.getByRole('slider', { name: 'Непрозорість' }).fill('80');
 await dialog.getByRole('button', { name: 'Зберегти й увімкнути' }).click();
 await expect(dialog.getByRole('button', { name: 'Збереження…' })).toBeDisabled();
 await expect(dialog.getByRole('slider', { name: 'Непрозорість' })).toBeDisabled();
 await expect(dialog.getByRole('slider', { name: 'Масштаб вмісту' })).toBeDisabled();
 release();
 await expect(dialog).toBeHidden();
 expect(state.saved.layout.opacity).toBe(80);
 await editor.getByRole('button', { name: 'Налаштувати на HUD' }).click();
 await expect(dialog.getByRole('slider', { name: 'Непрозорість' })).toHaveValue('80');
 expect(state.errors).toEqual([]);
});
test('unfinished URL cannot prevent disabling the saved panel', async ({ page }) => {
 const config = defaultHudPanel(); config.enabled = true; config.source.url = 'https://panel.example/guide';
 const state = await setup(page, config);
 const editor = await open(page);
 await editor.getByLabel('Посилання на вебсторінку').fill('invalid');
 await editor.getByRole('switch').click();
 await expect(editor.getByRole('switch')).toHaveAttribute('aria-checked', 'false');
 expect(state.saved.enabled).toBe(false);
 await expect(editor.getByRole('alert')).toBeHidden();
 expect(state.saved.source.url).toBe(config.source.url);
 expect(state.errors).toEqual([]);
});
