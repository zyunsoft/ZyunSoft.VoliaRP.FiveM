import { test, expect } from '@playwright/test';

test('setup and login use the shared authenticator dialog', async ({ page }) => {
	await page.addInitScript(() => {
		const state = { enabled: false, verified: false, requests: [] as string[] };
		HTMLCanvasElement.prototype.getContext = (() => {
			throw new Error('canvas unavailable');
		}) as typeof HTMLCanvasElement.prototype.getContext;
		Object.assign(window, { GetParentResourceName: () => 'volia-test', factorState: state });
		const original = window.fetch;
		window.fetch = async (input, options) => {
			const url = String(input);
			if (!url.startsWith('https://volia-test/')) return original(input, options);
			const endpoint = url.split('/').at(-1)!;
			if (endpoint === 'ui-operation-clock') return Response.json({ ok: true, epochMs: Date.now() });
			state.requests.push(endpoint);
			let body: object = { ok: true };
			if (endpoint === 'two-factor-status') body = { ok: true, enabled: state.enabled, verified: state.verified, available: true };
			if (endpoint === 'two-factor-enroll')
				body = {
					ok: true,
					uri: 'otpauth://totp/Volia%20RP:12345678-1234-1234-1234-123456789012?secret=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ&issuer=Volia+RP&algorithm=SHA1&digits=6&period=30',
				};
			if (endpoint === 'two-factor-confirm') {
				await new Promise((resolve) => setTimeout(resolve, 800));
				state.enabled = true;
				state.verified = true;
			}
			if (endpoint === 'two-factor-verify') state.verified = true;
			if (endpoint === 'ui-ready')
				setTimeout(() => window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*'), 0);
			return new Response(JSON.stringify(body), { headers: { 'Content-Type': 'application/json' } });
		};
	});
	await page.goto('/');
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	const enable = page.getByRole('button', { name: 'Увімкнути' });
	await expect(enable).toBeEnabled();
	await enable.click();
	const dialog = page.getByRole('dialog', { name: 'Двофакторна автентифікація' });
	await expect(dialog).toHaveCSS('border-top-width', '0px');
	await expect(dialog).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
	await expect(dialog.locator('img')).toBeVisible();
	await expect(dialog.locator('img')).toHaveAttribute('src', /^data:image\/svg\+xml/);
	await expect(dialog.getByText('GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ')).toBeVisible();
	const layers = await page
		.locator('[data-ui-focus]')
		.evaluateAll((elements) => elements.map((el) => ({ id: el.getAttribute('data-ui-focus'), z: getComputedStyle(el).zIndex })));
	const menu = layers.find((layer) => layer.id === 'game-menu');
	const factor = layers.find((layer) => layer.id === 'two-factor');
	expect(Number(factor?.z)).toBeGreaterThan(Number(menu?.z));
	await dialog.locator('input').fill('123456');
	await dialog.getByRole('button', { name: 'Підтвердити' }).click();
	await expect(dialog.getByRole('button', { name: 'Закрити й очікувати' })).toBeDisabled();
	await page.keyboard.press('Escape');
	await expect(dialog).toBeVisible();
	await expect(dialog).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Вимкнути' })).toBeVisible();
	await page.evaluate(() => {
		(window as unknown as { factorState: { verified: boolean } }).factorState.verified = false;
		window.postMessage(
			{
				type: 'ui:screen',
				payload: {
					id: 'character-selection',
					data: { characters: [{ itemInstanceId: 'c1', status: 3, firstName: 'Тест', lastName: 'Гравець' }], selectedCharacterId: 'c1' },
				},
				visible: true,
				revision: 2,
			},
			'*',
		);
	});
	await page.getByText('Почати грати').click();
	await expect(dialog).toBeVisible();
	await dialog.getByRole('button', { name: 'Скасувати' }).click();
	await expect(dialog).toHaveCount(0);
	await expect
		.poll(() =>
			page.evaluate(() =>
				(window as unknown as { factorState: { requests: string[] } }).factorState.requests.includes('character-selection-play'),
			),
		)
		.toBe(false);
	await page.getByText('Почати грати').click();
	await expect(dialog).toBeVisible();
	await dialog.locator('input').fill('123456');
	await dialog.getByRole('button', { name: 'Підтвердити' }).click();
	await expect
		.poll(() =>
			page.evaluate(() =>
				(window as unknown as { factorState: { requests: string[] } }).factorState.requests.includes('character-selection-play'),
			),
		)
		.toBe(true);
});

test('manual setup remains available when QR encoding fails', async ({ page }) => {
	await page.addInitScript(() => {
		Object.assign(window, { GetParentResourceName: () => 'volia-test' });
		const original = window.fetch;
		window.fetch = async (input, options) => {
			const url = String(input);
			if (!url.startsWith('https://volia-test/')) return original(input, options);
			const endpoint = url.split('/').at(-1);
			if (endpoint === 'ui-operation-clock') return Response.json({ ok: true, epochMs: Date.now() });
			let body: object = { ok: true };
			if (endpoint === 'two-factor-status') body = { ok: true, enabled: false, verified: true, available: true };
			if (endpoint === 'two-factor-enroll')
				body = { ok: true, uri: `otpauth://totp/test?secret=JBSWY3DPEHPK3PXP&issuer=${'A'.repeat(10000)}` };
			if (endpoint === 'ui-ready')
				setTimeout(() => window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*'), 0);
			return new Response(JSON.stringify(body), { headers: { 'Content-Type': 'application/json' } });
		};
	});
	await page.goto('/');
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	const enable = page.getByRole('button', { name: 'Увімкнути' });
	await expect(enable).toBeEnabled();
	await enable.click();
	const dialog = page.getByRole('dialog', { name: 'Двофакторна автентифікація' });
	await expect(dialog.getByText('JBSWY3DPEHPK3PXP')).toBeVisible();
	await expect(dialog.getByRole('alert')).toContainText('Введіть ключ вручну');
	await dialog.locator('input').fill('123456');
	await expect(dialog.getByRole('button', { name: 'Підтвердити' })).toBeEnabled();
	await dialog.getByRole('button', { name: 'Підтвердити' }).click();
	await expect(dialog).toHaveCount(0);
});
