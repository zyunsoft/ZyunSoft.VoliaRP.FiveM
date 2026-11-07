import { test, expect, type Page } from '@playwright/test';

const send = (page: Page, type: string, payload: unknown) =>
	page.evaluate(({ type, payload }) => window.postMessage({ type, payload, visible: true }, '*'), { type, payload });

test('clothing categories capture every texture in order with per-scenario cameras and graceful stop', async ({ page }, testInfo) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await page.setViewportSize({ width: 1280, height: 900 });
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-photo-test' }));
	const options = ['d00000_t00000', 'd00000_t00001', 'd00001_t00000', 'd00001_t00001'].map((value) => ({ value, label: value }));
	const captures: { subject: string; code: string; gender: number; batchScenarioId: string }[] = [];
	const cameraWrites: { focus?: string; distance: number }[] = [];
	let camera = { focus: 'head', distance: 1.25, horizontalOffset: 0, angle: 0, elevation: 0, fov: 35, height: 0 };
	let hold = false;
	let release: (() => void) | undefined;
	await page.route('https://volia-photo-test/**', async (route) => {
		const endpoint = route.request().url().split('/').at(-1);
		const data = route.request().postDataJSON();
		if (endpoint === 'ui-operation-clock') return route.fulfill({ json: { ok: true, epochMs: Date.now() } });
		if (endpoint === 'photo-studio-subject') {
			if (!data.preserveCamera)
				camera = { ...camera, focus: data.subject === 'top' ? 'body' : 'head', distance: data.subject === 'top' ? 2.4 : 1.25 };
			return route.fulfill({
				json: { ok: true, options: data.includeOptions ? options : undefined, code: data.code ?? options[0].value, camera },
			});
		}
		if (endpoint === 'photo-studio-camera') {
			camera = { ...camera, ...data };
			cameraWrites.push({ ...camera });
		}
		if (endpoint === 'photo-studio-capture') {
			captures.push(data);
			if (hold)
				await new Promise<void>((resolve) => {
					release = resolve;
				});
			return route.fulfill({ json: { ok: true, path: `captures/${data.batchScenarioId}/${data.code}.webp` } });
		}
		return route.fulfill({ json: { ok: true, camera } });
	});
	await page.goto('/');
	await page.waitForSelector('#hud-layer', { state: 'attached' });
	await send(page, 'ui:screen', { id: 'photo-studio', data: { sessionId: 1, gender: 1 } });
	const selector = page.getByLabel('Що фотографуємо');
	await expect(selector.locator('option')).toHaveCount(20);
	await selector.selectOption('top');
	await expect(page.getByRole('spinbutton', { name: 'Відстань', exact: true })).toHaveValue('2.4');
	await page.getByRole('button', { name: 'Додати сценарій до черги' }).click();
	await selector.selectOption('hat');
	await page.getByRole('button', { name: 'Жінка', exact: true }).click();
	await expect(page.getByRole('spinbutton', { name: 'Відстань', exact: true })).toHaveValue('1.25');
	await page.getByRole('button', { name: 'Додати сценарій до черги' }).click();
	await expect(page.locator('article')).toHaveCount(2);
	await page.screenshot({ path: testInfo.outputPath('clothing-scenarios.png') });
	await page.getByRole('button', { name: /Запустити пакетну зйомку/ }).click();
	await expect.poll(() => captures.length).toBe(8);
	await expect(page.getByRole('button', { name: /Запустити пакетну зйомку/ })).toBeEnabled();
	expect(captures.slice(0, 4).map((item) => item.code)).toEqual(options.map((item) => item.value));
	expect(captures.slice(4).map((item) => item.code)).toEqual(options.map((item) => item.value));
	expect(captures.map((item) => item.batchScenarioId)).toEqual([...Array(4).fill('top_male'), ...Array(4).fill('hat_female')]);
	expect(cameraWrites.some((item) => item.focus === 'body' && item.distance === 2.4)).toBe(true);
	expect(cameraWrites.some((item) => item.focus === 'head' && item.distance === 1.25)).toBe(true);
	hold = true;
	await page.getByRole('button', { name: /Запустити пакетну зйомку/ }).click();
	await expect.poll(() => !!release).toBe(true);
	await page.getByRole('button', { name: 'Зупинити зйомку', exact: true }).click();
	await expect(page.getByRole('button', { name: 'Завершуємо поточний кадр…' })).toBeDisabled();
	release!();
	await expect(page.getByRole('button', { name: /Запустити пакетну зйомку/ })).toBeEnabled();
	expect(captures).toHaveLength(9);
	expect(errors).toEqual([]);
});
