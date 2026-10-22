import type { UiModuleContext } from '../../src/UI/core/ui-module';
import { test, expect, type Page } from '@playwright/test';
const send = (page: Page, type: string, payload?: unknown, extra: object = {}) =>
	page.evaluate((value) => window.postMessage(value, '*'), { type, payload, ...extra });
async function game(page: Page, waitForHud = true) {
	await page.addInitScript(() => {
		Object.assign(window, { GetParentResourceName: () => 'volia-test', nuiRequests: [], failNextNuiRequest: false });
		const original = window.fetch;
		window.fetch = async (input, options) => {
			const url = String(input);
			if (!url.startsWith('https://volia-test/')) return original(input, options);
			const endpoint = url.split('/').at(-1);
			if (endpoint === 'air-alert-location-select' && (window as unknown as { failNextNuiRequest?: boolean }).failNextNuiRequest) {
				(window as unknown as { failNextNuiRequest: boolean }).failNextNuiRequest = false;
				return new Response(JSON.stringify({ ok: false, error: 'Тестова помилка сервера' }));
			}
			if (endpoint === 'ui-ready' && (window as unknown as { rejectReady?: boolean }).rejectReady)
				return new Response(JSON.stringify({ ok: false, error: 'Несумісна версія тесту' }));
			if (endpoint === 'ui-screen-error')
				setTimeout(() => window.postMessage({ type: 'ui:screen', payload: null, visible: true, revision: 0 }, '*'), 0);
			const payload = JSON.parse(String(options?.body ?? '{}'));
			(window as unknown as { nuiRequests: object[] }).nuiRequests.push({ endpoint, payload });
			if (endpoint === 'chat-send')
				setTimeout(
					() =>
						window.postMessage(
							{
								type: 'chat:message',
								payload: {
									id: payload.__operation.id,
									type: payload.type,
									text: payload.text,
									sender: 'Тестовий гравець',
									senderId: 1,
									time: '12:00:00',
								},
							},
							'*',
						),
					0,
				);
			if (endpoint === 'photo-studio-subject')
				return new Response(
					JSON.stringify({
						ok: true,
						options: [{ value: 'first', label: 'Перший' }],
						code: 'first',
						camera: { distance: 1.25, horizontalOffset: 0, angle: 0, elevation: 0, fov: 35, height: 0 },
					}),
				);
			if (endpoint === 'ui-ready')
				setTimeout(() => {
					window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
					window.postMessage(
						{ type: 'ui:hud', payload: { visible: true, time: '01:33', date: 'Чт 22.10.2026', playerId: 1, onlineCount: 2 } },
						'*',
					);
				}, 0);
			return new Response(JSON.stringify({ ok: true }), { headers: { 'Content-Type': 'application/json' } });
		};
	});
	await page.goto('/');
	if (waitForHud) await expect(page.locator('#persistent-hud-layer')).toBeVisible();
}

test('appearance range arrows stay outside the slider track in every control', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'character-creation', data: { mode: 'create', character: {} } }, { visible: true, revision: 2 });
	const assertVisibleSlidersAligned = async () => {
		const ranges = page.locator('.ui-appearance-slider input[type="range"]:visible');
		await expect(ranges.first()).toBeVisible();
		const layouts = await page.locator('.ui-appearance-slider').evaluateAll((elements) =>
			elements
				.filter((element) => element.getClientRects().length > 0)
				.map((element) => {
					const track = element.querySelector('input[type="range"]')!.getBoundingClientRect();
					const [previous, next] = [...element.querySelectorAll('.ui-appearance-slider-actions button')].map((button) =>
						button.getBoundingClientRect(),
					);
					return {
						trackLeft: track.left,
						trackRight: track.right,
						trackCenterY: track.top + track.height / 2,
						previousRight: previous!.right,
						previousCenterY: previous!.top + previous!.height / 2,
						nextLeft: next!.left,
						nextCenterY: next!.top + next!.height / 2,
					};
				}),
		);
		expect(layouts.length).toBeGreaterThan(0);
		for (const layout of layouts) {
			expect(layout.previousRight).toBeLessThan(layout.trackLeft);
			expect(layout.trackRight).toBeLessThan(layout.nextLeft);
			expect(Math.abs(layout.previousCenterY - layout.trackCenterY)).toBeLessThan(2);
			expect(Math.abs(layout.nextCenterY - layout.trackCenterY)).toBeLessThan(2);
		}
	};
	await page.getByRole('button', { name: 'Додати третього предка' }).click();
	await expect(page.locator('#heritage-third-influence')).toBeVisible();
	await expect(page.locator('output[for="heritage-third-influence"]')).toHaveCount(0);
	const thirdAncestorCard = page.locator('[aria-label="Прибрати третього предка"]').locator('xpath=../..');
	const closeIconBounds = await thirdAncestorCard.locator('button[aria-label="Прибрати третього предка"] iconify-icon').boundingBox();
	const resetButton = thirdAncestorCard.locator('button[data-slider-action][aria-label="Скинути повзунок до початкового значення"]');
	const resetIconBounds = await resetButton.locator('iconify-icon').boundingBox();
	expect(closeIconBounds).not.toBeNull();
	expect(resetIconBounds).not.toBeNull();
	expect(Math.abs(closeIconBounds!.x + closeIconBounds!.width / 2 - resetIconBounds!.x - resetIconBounds!.width / 2)).toBeLessThan(2);
	await resetButton.hover();
	await expect(resetButton).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await assertVisibleSlidersAligned();
	await page.getByRole('radio', { name: 'Риси обличчя' }).check({ force: true });
	await assertVisibleSlidersAligned();
});

test('camera instructions stay inside their columns across viewport sizes', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'character-creation', data: { mode: 'create', character: {} } }, { visible: true, revision: 2 });
	const instructions = page.getByRole('group', { name: 'Керування ракурсом' });
	await expect(instructions).toBeVisible();

	for (const width of [1920, 1024, 820, 800, 600]) {
		await page.setViewportSize({ width, height: 1080 });
		const layout = await instructions.evaluate((element) => {
			const [mouse, keyboard] = element.querySelectorAll('section');
			const rect = (node: Element) => {
				const { left, right, top, bottom } = node.getBoundingClientRect();
				return { left, right, top, bottom, scrollWidth: node.scrollWidth, clientWidth: node.clientWidth };
			};
			return { panel: rect(element), mouse: rect(mouse!), keyboard: rect(keyboard!) };
		});

		expect(layout.panel.left).toBeGreaterThanOrEqual(0);
		expect(layout.panel.right).toBeLessThanOrEqual(width);
		expect(layout.mouse.scrollWidth).toBeLessThanOrEqual(layout.mouse.clientWidth);
		expect(layout.keyboard.scrollWidth).toBeLessThanOrEqual(layout.keyboard.clientWidth);
		if (width >= 800) expect(layout.mouse.right).toBeLessThanOrEqual(layout.keyboard.left);
		else expect(layout.mouse.bottom).toBeLessThanOrEqual(layout.keyboard.top);
	}
});

test('character creation asks for confirmation before submitting', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'character-creation', data: { mode: 'create', character: {} } }, { visible: true, revision: 2 });
	await page.getByRole('radio', { name: 'Особисті дані' }).check({ force: true });
	await page.locator('input[autocomplete="given-name"]').fill('Олена');
	await page.locator('input[autocomplete="family-name"]').fill('Коваль');

	const createButton = page.getByRole('button', { name: 'Створити персонажа' });
	await createButton.click();
	const dialog = page.getByRole('dialog', { name: 'Створити персонажа?' });
	await expect(dialog).toBeVisible();
	const cancelButton = dialog.getByRole('button', { name: 'Скасувати' });
	await expect(cancelButton).toContainText('ESC');
	await expect(cancelButton.locator('kbd')).toHaveText('ESC');
	await expect(cancelButton).toBeFocused();
	const confirmButton = dialog.getByRole('button', { name: 'Створити' });
	await expect(confirmButton.locator('iconify-icon')).toHaveAttribute('icon', 'icon-park-outline:enter-key');
	await page.keyboard.press('Escape');
	await expect(dialog).toHaveCount(0);
	const pendingRequests = await page.evaluate(
		() =>
			(window as unknown as { nuiRequests: { endpoint: string }[] }).nuiRequests.filter(
				(request) => request.endpoint === 'character-creation-complete',
			).length,
	);
	expect(pendingRequests).toBe(0);

	await createButton.click();
	const cancelDialog = page.getByRole('dialog', { name: 'Створити персонажа?' });
	await expect(cancelDialog).toBeVisible();
	const cancelDialogButton = cancelDialog.getByRole('button', { name: 'Скасувати' });
	await expect(cancelDialogButton).toBeFocused();
	await cancelDialogButton.click();
	await expect(cancelDialog).toHaveCount(0);
	const requestsAfterCancel = await page.evaluate(
		() =>
			(window as unknown as { nuiRequests: { endpoint: string }[] }).nuiRequests.filter(
				(request) => request.endpoint === 'character-creation-complete',
			).length,
	);
	expect(requestsAfterCancel).toBe(0);

	await createButton.click();
	const enterDialog = page.getByRole('dialog', { name: 'Створити персонажа?' });
	await expect(enterDialog).toBeVisible();
	await expect(enterDialog.getByRole('button', { name: 'Скасувати' })).toBeFocused();
	const enterConfirmButton = enterDialog.getByRole('button', { name: 'Створити' });
	await enterConfirmButton.focus();
	await page.keyboard.press('Enter');
	await expect
		.poll(() =>
			page.evaluate(
				() =>
					(window as unknown as { nuiRequests: { endpoint: string }[] }).nuiRequests.filter(
						(request) => request.endpoint === 'character-creation-complete',
					).length,
			),
		)
		.toBe(1);
});

test('chat history has a stable layout, authoritative delivery, a 100-message limit and correct focus', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	const history = page.locator('[data-chat-history]');
	await expect(history).toHaveCount(1);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await expect(input).toBeFocused();
	for (const example of [
		{ type: 'ME', input: 'Відкриває двері!?', expected: 'відкриває двері.' },
		{ type: 'DO', input: 'двері відчинені', expected: 'Двері відчинені.' },
		{ type: 'TRY', input: 'Підіймає предмет...', expected: 'підіймає предмет.' },
	]) {
		await page.getByRole('button', { name: example.type }).click();
		await input.fill(example.input);
		await input.press('Enter');
		await expect(history.locator('article').last()).toContainText(example.expected);
	}
	for (let i = 0; i < 103; i++) {
		await input.fill(`Повідомлення ${i}`);
		await input.press('Enter');
		await expect(input).toHaveValue('');
	}
	await expect(history.locator('article')).toHaveCount(100);
	await expect(history).toContainText('повідомлення 102.');
	const dimensions = await history.evaluate((element) => ({ scrollHeight: element.scrollHeight, clientHeight: element.clientHeight }));
	expect(dimensions.scrollHeight).toBeGreaterThan(dimensions.clientHeight);
	const messageHeight = await history
		.locator('article')
		.last()
		.evaluate((element) => element.getBoundingClientRect().height);
	expect(messageHeight).toBeGreaterThan(24);
	const focusStyles = await input.evaluate((element) => {
		const style = getComputedStyle(element);
		const fieldStyle = getComputedStyle(element.parentElement!);
		return { outlineStyle: style.outlineStyle, fieldShadow: fieldStyle.boxShadow };
	});
	expect(focusStyles.outlineStyle).toBe('none');
	expect(focusStyles.fieldShadow).not.toBe('none');
	const surfaces = await page
		.locator('.chat-composer, .chat-composer-field')
		.evaluateAll((elements) => elements.map((element) => getComputedStyle(element).backgroundColor));
	for (const color of surfaces) expect(Number(color.match(/rgba\([^,]+,[^,]+,[^,]+, ([\d.]+)\)/)?.[1] ?? 1)).toBeGreaterThanOrEqual(0.9);
	await page.screenshot({ path: '/tmp/volia-chat-contrast.png' });
	const box = await history.boundingBox();
	expect(box!.y).toBe(0);
	const message = await history.locator('article').last().boundingBox();
	await input.press('Escape');
	await expect(input).toHaveCount(0);
	expect(await history.boundingBox()).toEqual(box);
	expect(await history.locator('article').last().boundingBox()).toEqual(message);
	expect(await history.evaluate((element) => getComputedStyle(element).overflowY)).toBe('hidden');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(input).toBeFocused();
	expect(await history.evaluate((element) => getComputedStyle(element).overflowY)).toBe('auto');
	await history.evaluate((element) => {
		element.scrollTop = 0;
		element.dispatchEvent(new Event('scroll'));
	});
	expect(await history.evaluate((element) => element.scrollTop)).toBe(0);
	await input.press('Escape');
	await expect
		.poll(() =>
			page.evaluate(
				() =>
					(window as unknown as { nuiRequests: { endpoint: string; payload: { focus: boolean } }[] }).nuiRequests
						.filter((request) => request.endpoint === 'ui-interaction-state')
						.at(-1)?.payload.focus,
			),
		)
		.toBe(false);
	expect(errors).toEqual([]);
});

test('OOC menu is exclusive, retains the global header and closes with Escape', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.getByRole('textbox', { name: 'Текст повідомлення' })).toHaveCount(0);
	await expect(page.getByRole('tab', { name: 'Налаштування' })).toBeFocused();
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	await page.getByRole('tab', { name: 'Допомога' }).click();
	await expect(page.getByRole('tabpanel', { name: 'Допомога' })).toBeVisible();
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-game-menu')).toHaveCount(0);
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	expect(errors).toEqual([]);
});

test('screen transitions dispose overlays and pause visibility restores the HUD', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await send(
		page,
		'ui:screen',
		{ id: 'character-selection', data: { characters: [], selectedCharacterId: null } },
		{ visible: true, revision: 2 },
	);
	await expect(page.locator('.ui-game-menu')).toHaveCount(0);
	await expect(page.locator('#active-screen')).toContainText('персонажа');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.locator('.ui-game-menu')).toHaveCount(0);
	await send(page, 'ui:screen', { id: 'game', data: [] }, { visible: true, revision: 3 });
	await expect(page.locator('[role="alert"]')).toHaveCount(0);
	await send(page, 'ui:screen', { id: 'game', data: {} }, { visible: true, revision: 3 });
	await send(page, 'ui:pause-state', undefined, { active: true });
	await expect(page.locator('#app')).toBeHidden();
	await send(page, 'ui:pause-state', undefined, { active: false });
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	expect(errors).toEqual([]);
});
for (const width of [1024, 1280, 2560])
	test(`HUD fits the ${width}px viewport`, async ({ page }) => {
		await page.setViewportSize({ width, height: 720 });
		await game(page);
		await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
		const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
		await expect(input).toBeVisible();
		const box = await input.boundingBox();
		expect(box!.x).toBeGreaterThanOrEqual(0);
		expect(box!.x + box!.width).toBeLessThanOrEqual(width);
		expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(width);
	});

test('module registration initializes once, cleans subscriptions and permits independent replacement', async ({ page }) => {
	await game(page);
	const result = await page.evaluate(async () => {
		// Exercise the actual application registry independently of the already mounted application.
		const applicationPath = '/core/application/ui-application.ts';
		const bridgePath = '/core/nui-bridge.ts';
		const { UiApplication } = await import(applicationPath);
		const { NuiBridge } = await import(bridgePath);
		const bridge = new NuiBridge();
		let initialized = 0,
			cleaned = 0,
			messages = 0,
			keys = 0;
		const module = {
			id: 'fixture',
			register(context: UiModuleContext) {
				context.screens.register({ id: 'game', template: '' });
				context.hudComponents.register({ id: 'fixture', region: 'bottom-left', template: '' });
				context.overlays.register({ id: 'fixture', screens: ['game'], presentation: 'floating', hudVisibility: 'all' });
				context.nui.on('ui:hud', () => messages++);
				context.keyboard.subscribe('k', () => {
					keys++;
				});
				context.scope.own(() => {
					cleaned++;
				});
			},
			initialize() {
				initialized++;
			},
		};
		const app = new UiApplication([module], bridge);
		app.initialize();
		app.initialize();
		app.screens.applyServerState({ id: 'game', data: {} });
		app.overlays.open('fixture');
		bridge.dispatch({ type: 'ui:hud' });
		window.dispatchEvent(new KeyboardEvent('keydown', { key: 'k' }));
		app.unregisterModule('fixture');
		bridge.dispatch({ type: 'ui:hud' });
		window.dispatchEvent(new KeyboardEvent('keydown', { key: 'k' }));
		const removed = app.hudComponents.snapshot().length === 0 && app.screens.current === null && app.overlays.current === null;
		app.registerModule(module);
		app.destroy();
		app.destroy();
		bridge.destroy();
		return { initialized, cleaned, messages, keys, removed };
	});
	expect(result).toEqual({ initialized: 2, cleaned: 2, messages: 1, keys: 1, removed: true });
});

test('stale screen revisions do not replace the current screen', async ({ page }) => {
	await game(page);
	await send(
		page,
		'ui:screen',
		{ id: 'character-selection', data: { characters: [], selectedCharacterId: null } },
		{ visible: true, revision: 8 },
	);
	await expect(page.locator('#active-screen')).toContainText('персонажа');
	await send(page, 'ui:screen', { id: 'game', data: {} }, { visible: true, revision: 7 });
	await expect(page.locator('#active-screen')).toContainText('персонажа');
});

test('invalid screen state is reported only through the centralized toast', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'game', data: ['invalid'] }, { visible: true, revision: 2 });
	await expect(page.locator('[role="alert"]')).toContainText('Screen data must be an object.');
	await expect(page.locator('#active-screen')).not.toContainText('Не вдалося відкрити інтерфейс:');
	await expect(page.getByRole('button', { name: 'Спробувати знову' })).toBeVisible();
});

test('failed NUI actions enter the centralized error notification queue', async ({ page }) => {
	await game(page);
	const result = await page.evaluate(async () => {
		(window as unknown as { failNextNuiRequest: boolean }).failNextNuiRequest = true;
		const { UiApplication } = await import('/core/application/ui-application.ts');
		const { NuiBridge } = await import('/core/nui-bridge.ts');
		let nui: import('../../src/UI/core/ui-module').UiModuleContext['nui'] | undefined;
		const application = new UiApplication(
			[
				{
					id: 'nui-failure-test',
					register(context: import('../../src/UI/core/ui-module').UiModuleContext) {
						nui = context.nui;
					},
				},
			],
			new NuiBridge(),
		);
		application.initialize();
		const response = await nui!.post('air-alert-location-select');
		const notifications = application.notifications.snapshot().map(({ type, message }) => ({ type, message }));
		application.destroy();
		return { ok: response.ok, notifications };
	});
	expect(result).toEqual({
		ok: false,
		notifications: [{ type: 'error', message: 'Тестова помилка сервера' }],
	});
});

test('standalone preview uses contract bindings and submits messages without FiveM', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await page.goto('/');
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await expect(input).toBeFocused();
	await input.press('Escape');
	await expect(input).toHaveCount(0);
	await page.keyboard.press('y');
	await expect(input).toBeFocused();
	await input.fill('Локальне демо');
	await input.press('Enter');
	await expect(page.locator('[data-chat-history]')).toContainText('Локальне демо');
	expect(errors).toEqual([]);
});

test('Tab and Shift+Tab stay inside the active OOC surface', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.getByRole('tab', { name: 'Налаштування' })).toBeFocused();
	for (const key of ['Tab', 'Shift+Tab'])
		for (let index = 0; index < 12; index++) {
			await page.keyboard.press(key);
			expect(await page.evaluate(() => Boolean(document.activeElement?.closest('.ui-game-menu')))).toBe(true);
		}
});

test('a rejected startup contract appears as a toast and recovers through its action', async ({ page }) => {
	await page.addInitScript(() => Object.assign(window, { rejectReady: true }));
	await game(page, false);
	await expect(page.locator('[role="alert"]')).toContainText('Не вдалося відкрити інтерфейс:');
	await expect(page.locator('#active-screen')).not.toContainText('Не вдалося відкрити інтерфейс:');
	await page.evaluate(() => Object.assign(window, { rejectReady: false }));
	await page.getByRole('button', { name: 'Спробувати знову' }).click();
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	await expect(page.getByRole('button', { name: 'Спробувати знову' })).toHaveCount(0);
});

test('authoritative late results use centralized feedback exactly once', async ({ page }) => {
	await game(page);
	const notifications = await page.evaluate(async () => {
		const { UiApplication } = await import('/core/application/ui-application.ts');
		const { NuiBridge } = await import('/core/nui-bridge.ts');
		let nui: import('../../src/UI/core/ui-module').UiModuleContext['nui'] | undefined;
		const application = new UiApplication(
			[
				{
					id: 'late-feedback-test',
					register(context: import('../../src/UI/core/ui-module').UiModuleContext) {
						nui = context.nui;
					},
				},
			],
			new NuiBridge(),
		);
		application.initialize();
		application.bridge.start();
		const original = window.fetch;
		let outcome: object = { ok: true };
		window.fetch = async (_input, options) => {
			const packet = JSON.parse(String(options?.body));
			const message = {
				type: 'ui:operation-result',
				payload: { name: 'air-alert-location-select', id: packet.__operation.id, result: outcome },
			};
			setTimeout(() => {
				window.postMessage(message, '*');
				window.postMessage(message, '*');
			}, 0);
			return new Response(JSON.stringify({ pending: true }));
		};
		try {
			const success = await nui!.post('air-alert-location-select', { locationId: 1 });
			if (!success.ok) throw new Error('Expected authoritative success');
			outcome = { ok: false, error: 'Відмова сервера' };
			const rejection = await nui!.post('air-alert-location-select', { locationId: 2 });
			if (rejection.ok) throw new Error('Expected authoritative rejection');
			return application.notifications.snapshot().map(({ type, message }) => ({ type, message }));
		} finally {
			window.fetch = original;
			application.destroy();
		}
	});
	expect(notifications).toEqual([
		{ type: 'success', message: 'Налаштування збережено.' },
		{ type: 'error', message: 'Відмова сервера' },
	]);
});

test('root information survives every page and OOC transition without remounting', async ({ page }) => {
	await game(page);
	const root = await page.locator('#persistent-hud-layer section').elementHandle();
	const pages = [
		{ id: 'character-selection', data: { characters: [] } },
		{ id: 'character-creation', data: { mode: 'create', character: { gender: 1 } } },
		{ id: 'photo-studio', data: { sessionId: 1, gender: 1 } },
		{ id: 'game', data: {} },
	];
	let revision = 2;
	for (const screen of [...pages, ...pages]) {
		await send(page, 'ui:screen', screen, { visible: true, revision: revision++ });
		await expect(page.locator('#persistent-hud-layer')).toBeVisible();
		expect(await root!.evaluate((node) => node === document.querySelector('#persistent-hud-layer section'))).toBe(true);
		await expect(page.locator('#active-screen')).not.toContainText('VOLIA');
		if (screen.id === 'game') await expect(page.locator('#hud-layer')).toBeVisible();
		else await expect(page.locator('#hud-layer')).toBeHidden();
	}
	await send(page, 'ui:hud', { visible: false, time: '08:42', playerId: 44, onlineCount: 51 });
	await expect(page.locator('#persistent-hud-layer')).toContainText('08:42');
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.locator('.ui-game-menu')).toBeVisible();
	await send(page, 'ui:notification', { type: 'error', message: 'Помилка поверх OOC' });
	await expect(page.getByRole('alert')).toContainText('Помилка поверх OOC');
	expect(await root!.evaluate((node) => node === document.querySelector('#persistent-hud-layer section'))).toBe(true);
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-game-menu')).toHaveCount(0);
});

test('closing a page aborts its request even when the controller supplied another signal', async ({ page }) => {
	await game(page);
	const result = await page.evaluate(async () => {
		const { UiApplication } = await import('/core/application/ui-application.ts');
		const { NuiBridge } = await import('/core/nui-bridge.ts');
		let context: UiModuleContext;
		const application = new UiApplication(
			[
				{
					id: 'scoped-page-test',
					register(value: UiModuleContext) {
						context = value;
						value.screens.register({ id: 'character-creation', template: '' });
						value.screens.register({ id: 'game', template: '' });
					},
				},
			],
			new NuiBridge(),
		);
		application.screens.applyServerState({ id: 'character-creation', data: {} });
		const original = window.fetch;
		window.fetch = async (_url, options) =>
			new Promise((_resolve, reject) => {
				options!.signal!.addEventListener('abort', () => reject(new DOMException('Aborted', 'AbortError')), { once: true });
			});
		try {
			const action = context!.nui.post('character-creation-complete', {}, new AbortController().signal);
			application.screens.applyServerState({ id: 'game', data: {} });
			const response = await action;
			return { cancelled: response.cancelled, notifications: application.notifications.snapshot().length };
		} finally {
			window.fetch = original;
			application.destroy();
		}
	});
	expect(result).toEqual({ cancelled: true, notifications: 0 });
});

test('editor panels reserve space for global information at narrow viewports', async ({ page }) => {
	await game(page);
	let revision = 2;
	for (const width of [800, 1024, 1280, 1920]) {
		await page.setViewportSize({ width, height: 900 });
		for (const screen of [
			{ id: 'character-creation', data: { mode: 'create', character: {} } },
			{ id: 'photo-studio', data: { sessionId: 1, gender: 1 } },
		]) {
			await send(page, 'ui:screen', screen, { visible: true, revision: revision++ });
			await expect(page.locator('#active-screen aside').first()).toBeVisible();
			await expect
				.poll(() =>
					page.evaluate(() => {
						const info = document.querySelector('#persistent-hud-layer section')!.getBoundingClientRect();
						const panel = document.querySelector('#active-screen aside')!.getBoundingClientRect();
						return (
							Math.max(0, Math.min(info.right, panel.right) - Math.max(info.left, panel.left)) *
							Math.max(0, Math.min(info.bottom, panel.bottom) - Math.max(info.top, panel.top))
						);
					}),
				)
				.toBe(0);
			if (screen.id === 'character-creation' && width === 1920) {
				const alignment = await page.evaluate(() => ({
					panel: document.querySelector('#active-screen aside')!.getBoundingClientRect().toJSON(),
					heading: document.querySelector('header h1')!.getBoundingClientRect().toJSON(),
				}));
				expect(alignment.panel.x).toBe(alignment.heading.x);
				expect(alignment.panel.top).toBeLessThan(144);
				expect(alignment.panel.top).toBeGreaterThan(alignment.heading.bottom);
			}
			if (screen.id === 'character-creation' && [800, 1920].includes(width))
				await page.screenshot({ path: `/tmp/volia-root-creation-${width}.png` });
		}
	}
});

test('page heading matches the global information block and toast types have distinct accents', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'character-selection', data: { characters: [] } }, { visible: true, revision: 2 });
	const heading = page.getByRole('heading', { name: 'ВИБІР ПЕРСОНАЖА', exact: true });
	await expect(heading).toBeVisible();
	const layout = await page.evaluate(() => {
		const title = document.querySelector('header h1')!;
		const info = document.querySelector('#persistent-hud-layer section')!.getBoundingClientRect();
		const box = title.getBoundingClientRect();
		return {
			left: box.left,
			top: box.top,
			right: window.innerWidth - info.right,
			infoTop: info.top,
			size: getComputedStyle(title).fontSize,
			brandSize: getComputedStyle(document.querySelector('#persistent-hud-layer .ui-hud-primary')!).fontSize,
		};
	});
	expect(layout.left).toBe(layout.right);
	expect(layout.top).toBe(layout.infoTop);
	expect(layout.size).toBe(layout.brandSize);
	for (const type of ['info', 'success', 'warning', 'error'])
		await send(page, 'ui:notification', {
			type,
			title: { info: 'Інформація', success: 'Успішно', warning: 'Увага', error: 'Помилка' }[type],
			message: `Тестове повідомлення: ${type}. Перевірте результат виконаної дії.`,
		});
	const cards = page.locator('[data-notification-type]');
	await expect(cards).toHaveCount(4);
	const styles = await cards.evaluateAll((elements) =>
		elements.map((element) => ({
			accent: getComputedStyle(element).borderLeftColor,
			width: element.getBoundingClientRect().width,
			titleSize: getComputedStyle(element.querySelector('strong')!).fontSize,
			messageSize: getComputedStyle(element.querySelector('span')!).fontSize,
		})),
	);
	expect(new Set(styles.map((style) => style.accent)).size).toBe(4);
	for (const style of styles) {
		expect(style.width).toBe(520);
		expect(style.titleSize).toBe('20px');
		expect(style.messageSize).toBe('18px');
	}
	await page.screenshot({ path: '/tmp/volia-heading-toasts.png' });
});
