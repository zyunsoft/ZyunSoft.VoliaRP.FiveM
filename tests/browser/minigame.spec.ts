import { expect, test } from '@playwright/test';

test('button mash HUD is centered, responsive and retains its required background', async ({ page }) => {
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-test' }));
	await page.route('https://volia-test/**', async (route) => {
		const endpoint = route.request().url().split('/').at(-1);
		if (endpoint === 'ui-operation-clock') return route.fulfill({ json: { ok: true, epochMs: Date.now() } });
		await route.fulfill({ json: endpoint === 'minigame-state' ? { ok: true, minigame: { visible: false } } : { ok: true } });
	});
	await page.goto('/');
	await page.waitForSelector('#hud-layer', { state: 'attached' });
	await page.evaluate(() => {
		window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
		window.postMessage({ type: 'ui:hud', payload: { visible: true, time: '12:00' } }, '*');
	});
	for (const [width, height] of [
		[800, 600],
		[1920, 1080],
		[3840, 2160],
	]) {
		await page.setViewportSize({ width, height });
		for (const enabled of [true, false]) {
			await page.evaluate((enabled) => {
				window.postMessage({ type: 'ui:user-settings', payload: { hudPanelBackgroundEnabled: enabled } }, '*');
				window.postMessage(
					{
						type: 'ui:minigame',
						payload: {
							visible: true,
							id: 'test:1',
							type: 'button-mash',
							title: 'Перевернути транспорт',
							description: 'Швидко натискайте',
							key: 'K',
							progress: 48,
						},
					},
					'*',
				);
			}, enabled);
			const panel = page.locator('.ui-button-mash[x-data="buttonMashHud"]');
			await expect(panel).toBeVisible();
			await expect(panel).not.toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
			await expect(panel).toHaveAttribute('data-panel-background-enabled', 'true');
			await expect(panel.getByRole('progressbar', { name: 'Зусилля' })).toHaveAttribute('aria-valuenow', '48');
			await expect(panel).toContainText('K');
			const bounds = await panel.boundingBox();
			expect(bounds).not.toBeNull();
			const sizes = await panel.evaluate((element) => ({ height: element.clientHeight, content: element.scrollHeight }));
			expect(sizes.height).toBeGreaterThanOrEqual(sizes.content);
			expect(Math.abs(bounds!.x + bounds!.width / 2 - width / 2)).toBeLessThan(2);
			expect(bounds!.x).toBeGreaterThanOrEqual(0);
			expect(bounds!.y).toBeGreaterThanOrEqual(0);
			expect(bounds!.y + bounds!.height).toBeLessThanOrEqual(height);
		}
	}

	await page.setViewportSize({ width: 800, height: 600 });
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:minigame',
				payload: {
					visible: true,
					id: 'hold',
					type: 'button-mash',
					title: 'Перша медична допомога',
					description: 'Швидко натискайте',
					key: 'E',
					progress: 80,
					holdThreshold: 70,
					holdProgress: 45,
				},
			},
			'*',
		),
	);
	const holdPanel = page.locator('.ui-button-mash[x-data="buttonMashHud"]');
	await expect(holdPanel.getByRole('progressbar', { name: 'Виконання' })).toBeVisible();
	await expect(holdPanel.getByRole('progressbar', { name: 'Виконання' })).toHaveAttribute('aria-valuenow', '45');
	await expect(holdPanel.locator('.ui-button-mash-threshold')).toBeVisible();
	await expect(holdPanel.locator('.ui-button-mash-hold')).toHaveAttribute('data-counting', 'true');
	expect(await holdPanel.innerText()).not.toMatch(/\d+\s*с\b/);
	const fit = await holdPanel.evaluate((element) => element.scrollWidth <= element.clientWidth);
	expect(fit).toBe(true);
	await page.evaluate(() => window.postMessage({ type: 'ui:minigame', payload: {
		visible: true, id: 'timed', type: 'timed-action', title: 'Зламати замок', progress: 50,
	} }, '*'));
	await expect(holdPanel).toBeVisible();
	await expect(holdPanel.getByRole('progressbar', { name: 'Виконання' }).filter({ visible: true })).toHaveCount(1);
	await expect(holdPanel.locator('.ui-button-mash-meter').first()).toHaveAttribute('aria-valuenow', '50');
	await expect(holdPanel.locator('p')).toBeHidden();
	await expect(holdPanel.locator('.ui-button-mash-hold')).toBeHidden();
	await expect(holdPanel.locator('kbd').filter({ visible: true })).toHaveText(['Esc']);
	await expect(holdPanel).toContainText('Скасувати');
	await page.evaluate(() => window.postMessage({ type: 'ui:minigame', payload: { visible: false } }, '*'));

	await expect(page.locator('.ui-button-mash[x-data="buttonMashHud"]')).toBeHidden();
	await expect(page.locator('[x-data="vehiclePushHud"]')).toHaveCount(0);
});
