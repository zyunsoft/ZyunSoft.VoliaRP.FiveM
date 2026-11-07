import { test, expect, type Page } from '@playwright/test';
const send = (page: Page, type: string, payload: unknown) =>
	page.evaluate(({ type, payload }) => window.postMessage({ type, payload }, '*'), { type, payload });
test('OOC group colors, drag priority and leave; ping-only compass and centered aiming dot', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (e) => errors.push(e.message));
	await page.setViewportSize({ width: 1280, height: 720 });
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-groups' }));
	let state = {
		groups: [
			{
				id: 'own',
				kind: 'personal',
				name: 'Група: Ігор Буревій',
				own: true,
				canManage: true,
				color: '#55e6b1',
				members: [
					{ id: 'me', name: 'Ігор Буревій', owner: true, online: true, publicId: 1 },
					{ id: 'other', name: 'Олена Коваль', owner: false, online: true, publicId: 2 },
				],
			},
			{
				id: 'other',
				kind: 'personal',
				name: 'Група: Олена Коваль',
				own: false,
				canManage: false,
				color: '#ff607d',
				members: [{ id: 'other', name: 'Олена Коваль', owner: true, online: true, publicId: 2 }],
			},
		],
	};
	const requests: { endpoint: string; data: any }[] = [];
	let releaseSnapshot: (() => void) | undefined;
	let holdSnapshot = false;
	await page.route('https://volia-groups/**', async (route) => {
		const endpoint = route.request().url().split('/').at(-1)!;
		const data = route.request().postDataJSON();
		requests.push({ endpoint, data });
		if (endpoint === 'ui-operation-clock') return route.fulfill({ json: { ok: true, epochMs: Date.now() } });
		if (endpoint === 'groups-snapshot' && holdSnapshot)
			await new Promise<void>((resolve) => {
				releaseSnapshot = resolve;
			});
		if (endpoint === 'groups-preferences')
			state.groups = data.order.map((id: string) => ({ ...state.groups.find((g) => g.id === id)!, color: data.colors[id] }));
		if (endpoint === 'groups-remove') state.groups = state.groups.filter((g) => g.id !== data.groupId);
		await route.fulfill({ json: { ok: true, state, allowed: true } });
	});
	await page.goto('/');
	await page.waitForSelector('#hud-layer', { state: 'attached' });
	await send(page, 'ui:screen', { id: 'game', data: {} });
	await send(page, 'ui:hud', { visible: true, time: '12:00', playerId: 1, onlineCount: 2 });
	await send(page, 'ui:user-settings', { compassEnabled: true });
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await page.getByRole('tab', { name: 'Допомога', exact: true }).focus();
	await page.keyboard.press('ArrowDown');
	await expect(page.getByRole('tab', { name: 'Групи', exact: true })).toBeFocused();
	const cards = page.locator('.ui-group-card');
	await expect(cards).toHaveCount(2);
	await expect(cards.first()).toHaveCSS('padding', '14px');
	await expect(cards.first()).toContainText('Ігор Буревій');
	const input = cards.first().getByLabel('Колір групи');
	await input.fill('#3366ff');
	await input.dispatchEvent('change');
	await expect.poll(() => requests.some((r) => r.endpoint === 'groups-preferences' && r.data.colors.own === '#3366ff')).toBe(true);
	await cards.first().getByLabel('Перетягнути групу').dragTo(cards.nth(1));
	await expect(cards.first()).toContainText('Група: Олена Коваль');
	await expect.poll(() => requests.filter((r) => r.endpoint === 'groups-preferences').at(-1)?.data.order[0]).toBe('other');
	await cards.first().getByRole('button', { name: 'Залишити', exact: true }).click();
	await page.getByRole('dialog').getByRole('button', { name: 'Залишити', exact: true }).click();
	await expect(cards).toHaveCount(1);
	await page.screenshot({ path: '/tmp/volia-groups-ooc.png' });
	await page.keyboard.press('Escape');
	const compassBefore = await page.locator('.ui-compass').boundingBox();
	await send(page, 'ui:group-markers', {
		markers: [
			{
				id: 'member:2',
				kind: 'member',
				publicId: 2,
				color: '#3366ff',
				distance: 80,
				x: 0.25,
				y: 0.5,
				onScreen: true,
				compass: true,
				delta: -30,
			},
			{
				id: 'ping:1',
				kind: 'ping',
				publicId: 1,
				color: '#55e6b1',
				distance: 150,
				x: 0.6,
				y: 0.4,
				onScreen: true,
				compass: true,
				delta: 20,
			},
		],
	});
	await expect(page.locator('.ui-group-world .ui-group-marker')).toHaveCount(2);
	await expect(page.locator('.ui-group-compass > span')).toHaveCount(1);
	await expect(page.locator('.ui-group-compass')).toContainText('#1');
	const member = page.locator('.ui-group-marker[data-kind="member"]');
	const original = (await member.boundingBox())!;
	await member.evaluate((element) => {
		const row = element as HTMLElement & { _x_dataStack: { marker: unknown }[] };
		Object.assign(window, { groupMarkerRow: row, groupMarkerValue: row._x_dataStack[0].marker });
	});
	await send(page, 'ui:group-markers', {
		markers: [
			{
				id: 'member:2',
				kind: 'member',
				publicId: 2,
				color: '#3366ff',
				distance: 80,
				x: 0.35,
				y: 0.5,
				onScreen: true,
				compass: true,
				delta: -30,
			},
			{
				id: 'ping:1',
				kind: 'ping',
				publicId: 1,
				color: '#55e6b1',
				distance: 150,
				x: 0.7,
				y: 0.4,
				onScreen: true,
				compass: true,
				delta: 20,
			},
		],
	});
	await expect.poll(async () => (await member.boundingBox())!.x - original.x).toBeGreaterThan(120);
	expect(
		await member.evaluate((element) => {
			const previous = window as unknown as { groupMarkerRow: Element; groupMarkerValue: unknown };
			return (
				element === previous.groupMarkerRow &&
				(element as HTMLElement & { _x_dataStack: { marker: unknown }[] })._x_dataStack[0].marker === previous.groupMarkerValue
			);
		}),
	).toBe(true);

	const compassAfter = await page.locator('.ui-compass').boundingBox();
	const pingBounds = await page.locator('.ui-group-compass > span').boundingBox();
	expect(compassAfter!.y).toBe(compassBefore!.y);
	expect(pingBounds!.y).toBeGreaterThanOrEqual(0);
	expect(pingBounds!.y + pingBounds!.height).toBeLessThanOrEqual(compassAfter!.y);
	await send(page, 'ui:reticle', { visible: true, id: 'aiming', danger: true });
	const dot = page.locator('.ui-aiming-dot');
	await expect(dot).toBeVisible();
	await expect(dot).toHaveCSS('background-color', 'rgb(255, 75, 85)');
	const bounds = await dot.boundingBox();
	expect(Math.abs(bounds!.x + bounds!.width / 2 - 640)).toBeLessThan(1);
	expect(Math.abs(bounds!.y + bounds!.height / 2 - 360)).toBeLessThan(1);
	await send(page, 'ui:reticle', { visible: true, id: 'aiming', danger: false });
	await expect(dot).toHaveCSS('background-color', 'rgb(255, 255, 255)');
	await page.screenshot({ path: '/tmp/volia-groups-hud.png' });
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	holdSnapshot = true;
	await page.getByRole('tab', { name: 'Групи', exact: true }).click();
	await expect.poll(() => !!releaseSnapshot).toBe(true);
	await send(page, 'ui:groups', { groups: [] });
	await expect(page.locator('.ui-group-card')).toHaveCount(0);
	const completed = page.waitForResponse((response) => response.url().endsWith('/groups-snapshot'));
	releaseSnapshot!();
	await (await completed).finished();
	await page.evaluate(() => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve))));
	await expect(page.locator('.ui-group-card')).toHaveCount(0);
	expect(errors).toEqual([]);
});
