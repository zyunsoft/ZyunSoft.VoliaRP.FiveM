import { test, expect } from '@playwright/test';
for (const [width, height] of [
	[800, 600],
	[1280, 720],
	[1920, 1080],
	[2560, 1440],
	[3440, 1440],
])
	test(`vehicle menu and request layout ${width}x${height}`, async ({ page }) => {
		await page.setViewportSize({ width: width!, height: height! });
		const errors: string[] = [];
		page.on('pageerror', (e) => errors.push(e.message));
		const focus: boolean[] = [];
		await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-seats' }));
		await page.route('https://volia-seats/**', async (route) => {
			const endpoint = route.request().url().split('/').at(-1);
			if (endpoint === 'ui-operation-clock') return route.fulfill({ json: { ok: true, epochMs: Date.now() } });
			if (endpoint === 'ui-interaction-state') focus.push(route.request().postDataJSON().focus);
			await route.fulfill({ json: endpoint === 'context-menu-validate' ? { ok: true, allowed: true } : { ok: true } });
		});
		await page.goto('/');
		await page.waitForSelector('#hud-layer', { state: 'attached' });
		await page.addStyleTag({ content: 'html,body,#app{background:#263943 !important}' });
		await page.evaluate(() => {
			window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
			window.postMessage(
				{
					type: 'ui:hud',
					payload: {
						visible: true,
						time: '12:00',
						playerId: 1,
						onlineCount: 1,
						radarLayout: {
							left: 0.05,
							top: 0.774,
							right: 0.191,
							bottom: 0.95,
							width: 0.141,
							height: 0.176,
							mode: 'normal',
							visible: true,
							safeZone: 0.95,
						},
					},
				},
				'*',
			);
			window.postMessage({ type: 'ui:user-settings', payload: { hudPanelBackgroundEnabled: false, contextMenuFavorites: [] } }, '*');
			window.postMessage(
				{
					type: 'ui:context-menu',
					payload: {
						menuId: 'vehicle-interior',
						presentation: 'strip',
						allowed: true,
						open: true,
						context: {
							vehicleLabel: 'Гелікоптер',
							networkId: 10,
							seats: Array.from({ length: 17 }, (_, i) => ({ seat: i - 1, state: i === 0 ? 'current' : 'free' })),
						},
					},
				},
				'*',
			);
		});
		await page.evaluate(() =>
			window.postMessage(
				{
					type: 'ui:vehicle-hud',
					payload: {
						visible: true,
						speed: 0,
						gear: 'N',
						fuel: { current: 48, capacity: 65 },
						status: { engine: false, seatbelt: false, locks: false, fuel: true },
					},
				},
				'*',
			),
		);
		const strip = page.locator('.ui-menu-strip');
		await expect(strip).toBeVisible();
		await expect(page.locator('[data-hud-component="context-menu-strip"]')).toHaveCSS('display', 'contents');
		await expect(strip.locator('.ui-context-page')).toBeHidden();
		const input = async (action: string) =>
			page.evaluate(
				(action) => window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action } }, '*'),
				action,
			);
		await expect(strip.locator('header strong')).toHaveText('Гелікоптер');
		await input('activate');
		await expect(strip.locator('[role=menuitem]')).not.toHaveCount(1);
		const count = await strip.locator('[role=menuitem]').count();
		expect(count).toBeLessThanOrEqual(5);
		expect(count).toBeGreaterThan(0);
		await expect(strip.locator('header strong')).toHaveText('Пересісти');
		await expect(strip.locator('.ui-menu-arc-selection strong')).toHaveText('Пасажирське місце 1');
		await expect(strip.locator('.ui-menu-arc-description')).toHaveText('Вільне');
		await expect(strip.locator('[data-active=true] .ui-menu-arc-caption')).toHaveText('Пасажирське місце 1');
		await expect(strip.locator('.ui-menu-arc-key')).toHaveCount(count);
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action: 'select', index: 3 } }, '*'),
		);
		await expect(strip.locator('.ui-menu-arc-selection strong')).toHaveText('Пасажирське місце 2');
		await expect(strip.locator('header strong')).toHaveText('Пересісти');
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action: 'select', index: 1 } }, '*'),
		);
		const panelBefore = await strip.boundingBox();
		const originalPanel = await strip.elementHandle();
		const first = await strip.locator('[data-active=true] .ui-menu-arc-caption').innerText();
		await input('previous');
		await expect(strip.locator('[data-active=true] .ui-menu-arc-caption')).toHaveText(first);
		for (let i = 0; i < count; i++) await input('next');
		await expect(strip.locator('.ui-context-page')).toBeVisible();
		await expect.poll(async () => Math.abs((await strip.boundingBox())!.height - panelBefore!.height)).toBeLessThan(1);
		expect(await originalPanel!.evaluate((element) => element === document.querySelector('.ui-menu-strip'))).toBe(true);
		await expect(strip.locator('kbd').filter({ hasText: /^Esc$/ })).not.toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
		await expect(strip.locator('.ui-context-page-dot[data-active=true]')).toHaveCount(1);
		await expect(strip.locator('.ui-context-page-dot[data-active=true]')).not.toHaveCSS('background-color', 'rgb(255, 255, 255)');
		await expect(strip.locator('.ui-context-page-dot[data-active=false]').first()).toHaveCSS('background-color', 'rgb(255, 255, 255)');
		await page.evaluate(() =>
			window.postMessage(
				{
					type: 'ui:confirmation-request',
					payload: {
						prompt: {
							id: 'request-1',
							title: 'Обмін місцями',
							message: 'Незнайомець пропонує помінятися місцями у транспорті.',
							remainingMs: 15000,
							durationMs: 30000,
							hold: 0.5,
							acceptKey: 'K',
							declineKey: 'J',
						},
						outgoing: 0,
						cancelKey: 'U',
					},
				},
				'*',
			),
		);
		const prompt = page.locator('.ui-request');
		await expect(prompt).toBeVisible();
		if (width === 800)
			await expect
				.poll(async () => {
					const menu = await strip.boundingBox(),
						request = await prompt.boundingBox();
					const upper = await page.locator('[data-hud-region="top-center"]').boundingBox();
					return (
						!!menu && !!request && !!upper && request.x + request.width <= menu.x && Math.min(menu.y, request.y) >= upper.y + upper.height
					);
				})
				.toBe(true);
		const a = await strip.boundingBox(),
			b = await prompt.boundingBox();
		expect(a).toBeTruthy();
		expect(b).toBeTruthy();
		if (width === 800) {
			expect(b!.x + b!.width).toBeLessThanOrEqual(a!.x);
			const upper = await page.locator('[data-hud-region="top-center"]').boundingBox();
			expect(Math.min(a!.y, b!.y)).toBeGreaterThanOrEqual(upper!.y + upper!.height);
		} else expect(b!.y + b!.height).toBeLessThanOrEqual(a!.y);
		expect(a!.x).toBeGreaterThanOrEqual(0);
		expect(a!.x + a!.width).toBeLessThanOrEqual(width!);
		expect(b!.y).toBeGreaterThan(0);
		const rail = await page.locator('[data-hud-region="radar-right"]').boundingBox();
		const vehicle = await page.locator('[data-hud-region="bottom-right"]').boundingBox();
		if (rail && rail.height > 0 && a!.y + a!.height > rail.y) expect(a!.x).toBeGreaterThanOrEqual(rail.x + rail.width);
		if (vehicle && vehicle.height > 0 && a!.y + a!.height > vehicle.y) expect(a!.x + a!.width).toBeLessThanOrEqual(vehicle.x);
		await expect(prompt).not.toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
		await expect(strip).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
		await expect(strip.locator('[data-active=true] > svg > path')).not.toHaveCSS('fill', 'rgba(0, 0, 0, 0)');
		for (const panel of [strip, prompt]) {
			const metrics = await panel.evaluate((el) => ({ name: el.className, scroll: el.scrollHeight, height: el.clientHeight }));
			expect(metrics.scroll, JSON.stringify(metrics)).toBeLessThanOrEqual(metrics.height + 1);
		}
		await page.screenshot({ path: `/tmp/volia-seats-${width}.png` });
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:context-menu', payload: { menuId: 'vehicle-interior', presentation: 'strip', allowed: false } }, '*'),
		);
		await expect(strip).toHaveCount(0);
		await expect(prompt).toBeVisible();
		if (width === 800) await expect.poll(async () => (await prompt.boundingBox())!.width).toBeGreaterThan(b!.width);
		const bottom = await prompt.boundingBox();
		if (width === 800) {
			// The wider request keeps the shared lower anchor; its padding and height may change.
			expect(bottom!.y + bottom!.height).toBeCloseTo(b!.y + b!.height, 0);
			const upper = await page.locator('[data-hud-region="top-center"]').boundingBox();
			expect(bottom!.y).toBeGreaterThanOrEqual(upper!.y + upper!.height);
		} else expect(bottom!.y).toBeGreaterThan(b!.y);
		await page.evaluate(() => window.postMessage({ type: 'ui:confirmation-request', payload: { outgoing: 0 } }, '*'));
		await expect(page.locator('.ui-request-host')).toBeHidden();
		await expect(page.locator('.ui-menu-strip-host')).toBeHidden();
		expect((await page.locator('[data-hud-region="bottom-center"]').boundingBox())?.height ?? 0).toBe(0);
		await page.evaluate(() =>
			window.postMessage(
				{
					type: 'ui:context-menu',
					payload: {
						menuId: 'vehicle-interior',
						presentation: 'strip',
						allowed: true,
						context: {
							networkId: 32,
							seats: [
								{ seat: -1, state: 'current' },
								{ seat: 0, state: 'free' },
								{ seat: 1, state: 'free' },
								{ seat: 2, state: 'free' },
							],
						},
					},
				},
				'*',
			),
		);
		await expect(strip).toBeVisible();
		const reopened = await strip.boundingBox();
		expect(reopened!.width).toBeGreaterThan(0);
		expect(reopened!.height).toBeGreaterThan(0);
		await expect(strip.locator('.ui-context-page')).toBeHidden();
		expect(focus).not.toContain(true);
		expect(errors).toEqual([]);
	});

test('a rejected seat transfer produces one centralized error toast', async ({ page }) => {
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-seats' }));
	let requests = 0;
	const message = 'Спочатку відстебніть пасок безпеки.';
	await page.route('https://volia-seats/**', async (route) => {
		const endpoint = route.request().url().split('/').at(-1);
		if (endpoint === 'ui-operation-clock') return route.fulfill({ json: { ok: true, epochMs: Date.now() } });
		if (endpoint === 'vehicle-seat-transfer') requests++;
		await route.fulfill({
			json:
				endpoint === 'vehicle-seat-transfer'
					? { ok: false, error: message }
					: endpoint === 'context-menu-validate'
						? { ok: true, allowed: true }
						: { ok: true },
		});
	});
	await page.goto('/');
	await page.waitForSelector('#hud-layer', { state: 'attached' });
	await page.evaluate(() => {
		window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
		window.postMessage({ type: 'ui:hud', payload: { visible: true, time: '12:00', playerId: 1, onlineCount: 1 } }, '*');
		window.postMessage(
			{
				type: 'ui:context-menu',
				payload: {
					menuId: 'vehicle-interior',
					presentation: 'strip',
					allowed: true,
					context: {
						networkId: 10,
						seats: [
							{ seat: -1, state: 'current' },
							{ seat: 0, state: 'free' },
						],
					},
				},
			},
			'*',
		);
	});
	const strip = page.locator('.ui-menu-strip');
	await expect(strip).toBeVisible();
	const activate = () =>
		page.evaluate(() =>
			window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action: 'activate' } }, '*'),
		);
	await activate();
	await expect(strip.locator('header strong')).toHaveText('Пересісти');
	await activate();
	await expect(page.getByText(message, { exact: true })).toHaveCount(1);
	expect(requests).toBe(1);
	await expect(page.getByText('Пересадка', { exact: true })).toHaveCount(0);
});
