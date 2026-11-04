import { test, expect } from '@playwright/test';

for (const viewport of [
	{ width: 1920, height: 1080 },
	{ width: 390, height: 844 },
]) {
	test(`character arrows, dots and selected creation slot at ${viewport.width}px`, async ({ page }) => {
		await page.setViewportSize(viewport);
		await page.addInitScript(() => {
			const characters = [
				{ itemInstanceId: 'a', status: 3, firstName: 'Ігор', lastName: 'Буревій' },
				{ itemInstanceId: 'b', status: 1, firstName: 'Тарас', lastName: 'Шевченко' },
				{ itemInstanceId: 'c', status: 3, firstName: 'Зайнятий', lastName: 'Персонаж', inUse: true },
			];
			const state = { requests: [] as { endpoint: string; data: Record<string, unknown> }[], revision: 0 };
			Object.assign(window, { GetParentResourceName: () => 'volia-test', characterSelectionTest: state });
			const publish = (id: string, requestId = 0) => {
				state.revision++;
				window.postMessage(
					{
						type: 'ui:screen',
						payload: { id: 'character-selection', data: { characters, selectedCharacterId: id, previewRequestId: requestId } },
						visible: true,
						revision: state.revision,
					},
					'*',
				);
			};
			const original = window.fetch;
			window.fetch = async (input, options) => {
				const url = String(input);
				if (!url.startsWith('https://volia-test/')) return original(input, options);
				const endpoint = url.split('/').at(-1)!;
				const data = JSON.parse(String(options?.body ?? '{}')) as Record<string, unknown>;
				state.requests.push({ endpoint, data });
				if (endpoint === 'ui-operation-clock') return Response.json({ ok: true, epochMs: Date.now() });
				if (endpoint === 'ui-ready') setTimeout(() => publish('a'), 0);
				if (endpoint === 'character-selection-preview') setTimeout(() => publish(String(data.characterId), Number(data.requestId)), 0);
				return new Response(JSON.stringify(endpoint === 'injury-state' ? { ok: true, state: { active: false } } : { ok: true }), {
					headers: { 'Content-Type': 'application/json' },
				});
			};
		});
		await page.goto('/');
		const navigation = page.getByRole('navigation', { name: 'Вибір персонажа' });
		await expect(page.getByRole('heading', { name: 'Ігор Буревій' })).toBeVisible();
		await expect(navigation).toBeVisible();
		await expect(navigation.locator('[aria-current="true"]')).toHaveCount(1);
		await expect(navigation.getByRole('button', { name: /Зайнятий Персонаж/ })).toBeEnabled();
		await navigation.getByRole('button', { name: 'Наступний персонаж' }).click();
		await expect(page.getByRole('heading', { name: 'Новий персонаж' })).toBeVisible();
		await expect(navigation.getByRole('button', { name: 'Наступний персонаж' })).toBeEnabled();
		await page.keyboard.press('ArrowRight');
		await expect(page.getByRole('heading', { name: 'Зайнятий Персонаж' })).toBeVisible();
		await expect(page.getByRole('button', { name: 'У грі', exact: true })).toHaveCount(0);
		await expect(page.getByText('У грі в іншій сесії', { exact: true })).toBeVisible();
		await expect(navigation.getByRole('button', { name: 'Наступний персонаж' })).toBeEnabled();
		await page.keyboard.press('ArrowRight');
		await expect(page.getByRole('heading', { name: 'Ігор Буревій' })).toBeVisible();
		await expect(navigation.getByRole('button', { name: 'Наступний персонаж' })).toBeEnabled();
		await page.keyboard.press('ArrowLeft');
		await expect(page.getByRole('heading', { name: 'Зайнятий Персонаж' })).toBeVisible();
		await expect(navigation.getByRole('button', { name: 'Наступний персонаж' })).toBeEnabled();
		await page.keyboard.press('ArrowLeft');
		await expect(page.getByRole('heading', { name: 'Новий персонаж' })).toBeVisible();
		await expect(page.getByRole('button', { name: 'Створити персонажа', exact: true })).toBeEnabled();
		await page.getByRole('button', { name: 'Створити персонажа', exact: true }).click();
		const genderDialog = page.getByRole('dialog', { name: 'Оберіть стать' });
		await expect(genderDialog).toHaveCSS('border-top-width', '0px');
		await expect(genderDialog).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
		await page.getByRole('button', { name: 'Жіноча', exact: true }).click();
		await expect
			.poll(() =>
				page.evaluate(
					() =>
						(
							window as unknown as { characterSelectionTest: { requests: { endpoint: string; data: unknown }[] } }
						).characterSelectionTest.requests.find((request) => request.endpoint === 'character-selection-create')?.data,
				),
			)
			.toEqual(expect.objectContaining({ gender: 2, characterId: 'b' }));
		const bounds = await navigation.boundingBox();
		expect(bounds).not.toBeNull();
		expect(bounds!.x).toBeGreaterThanOrEqual(0);
		expect(bounds!.x + bounds!.width).toBeLessThanOrEqual(viewport.width);
	});
}

for (const hasClothing of [false, true]) {
	test(`creation preserves clothing and shared backdrop: clothing=${hasClothing}`, async ({ page }) => {
		await page.addInitScript((clothed) => {
			Object.assign(window, { GetParentResourceName: () => 'volia-create' });
			const original = window.fetch;
			window.fetch = async (input, options) => {
				if (!String(input).startsWith('https://volia-create/')) return original(input, options);
				const endpoint = String(input).split('/').at(-1);
				if (endpoint === 'ui-ready')
					setTimeout(
						() =>
							window.postMessage(
								{
									type: 'ui:screen',
									payload: { id: 'character-creation', data: { mode: 'create', hasClothing: clothed, character: { gender: 1 } } },
									visible: true,
									revision: 1,
								},
								'*',
							),
						0,
					);
				return Response.json({ ok: true, epochMs: Date.now(), state: { active: false } });
			};
		}, hasClothing);
		await page.goto('/');
		await expect(page.getByRole('radio', { name: 'Риси обличчя', exact: true })).toBeAttached();
		await expect(page.getByRole('radio', { name: 'Стартовий одяг', exact: true })).toHaveCount(hasClothing ? 0 : 1);
		for (const name of ['Тіло', 'Косметика', 'Шкіра']) await expect(page.getByRole('radio', { name, exact: true })).toHaveCount(0);
		const panel = page.locator('#active-screen aside').first();
		await expect(panel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.9)');
		await page.getByRole('radio', { name: 'Волосся', exact: true }).locator('..').click();
		const brow = panel
			.locator('[id^="appearance-section-"]')
			.filter({ has: page.getByRole('button', { name: 'Другий колір', exact: true }) })
			.first();
		const colors = brow.getByRole('button', { name: /^(Колір|Другий колір)$/, exact: true });
		await expect(colors).toHaveCount(2);
		const bounds = await colors.evaluateAll((nodes) => nodes.map((node) => node.getBoundingClientRect().y));
		expect(bounds[0]).toBe(bounds[1]);
	});
}

test('switching masks the whole viewport until the matching ready state and cleans up on error or close', async ({ page }) => {
	await page.addInitScript(() => {
		const characters = [
			{ itemInstanceId: 'a', status: 3, firstName: 'Ігор', lastName: 'Буревій' },
			{ itemInstanceId: 'b', status: 3, firstName: 'Інший', lastName: 'Персонаж', inUse: true },
		];
		let revision = 0;
		const publish = (selectedCharacterId: string, previewRequestId: number, previewPending = false, previewError = false) =>
			window.postMessage(
				{
					type: 'ui:screen',
					payload: { id: 'character-selection', data: { characters, selectedCharacterId, previewRequestId, previewPending, previewError } },
					visible: true,
					revision: ++revision,
				},
				'*',
			);
		Object.assign(window, { GetParentResourceName: () => 'volia-test', previewTest: { publish } });
		const original = window.fetch;
		window.fetch = async (input, options) => {
			if (!String(input).startsWith('https://volia-test/')) return original(input, options);
			const endpoint = String(input).split('/').at(-1);
			if (endpoint === 'ui-ready') setTimeout(() => publish('a', 0, true), 0);
			return Response.json({ ok: true, epochMs: Date.now(), state: { active: false } });
		};
	});
	await page.goto('/');
	const loader = page.getByRole('status', { name: 'Завантаження персонажа…' });
	await expect(loader).toBeVisible();
	await expect(loader).toHaveCSS('background-color', 'rgb(8, 15, 27)');
	const header = page.locator('.ui-persistent-info-panel');
	await expect(header).toBeVisible();
	await expect(header).toHaveAttribute('data-panel-background-enabled', 'false');
	await expect(header).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await expect(page.getByRole('heading', { name: 'ВИБІР ПЕРСОНАЖА', exact: true })).toBeVisible();
	await expect(page.locator('.ui-page-title-panel')).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await expect(page.locator('#persistent-hud-layer')).toHaveCSS('z-index', '150');
	await expect(page.locator('#screen-loading-layer')).toHaveCSS('z-index', '140');
	const viewport = page.viewportSize()!;
	const bounds = await loader.boundingBox();
	expect(bounds).toEqual({ x: 0, y: 0, width: viewport.width, height: viewport.height });
	const publish = (id: string, request: number, pending = false, error = false) =>
		page.evaluate(
			({ id, request, pending, error }) => {
				(
					window as unknown as { previewTest: { publish: (id: string, request: number, pending: boolean, error: boolean) => void } }
				).previewTest.publish(id, request, pending, error);
			},
			{ id, request, pending, error },
		);
	await publish('a', 0);
	await expect(loader).toBeHidden();
	await expect(header).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
	await page.getByRole('button', { name: 'Наступний персонаж' }).click();
	await expect(loader).toBeVisible();
	// A successful HTTP acknowledgement alone does not mean the native ped is ready.
	await expect(page.locator('#active-screen section').first()).toHaveAttribute('aria-busy', 'true');
	await publish('a', 0);
	await expect(loader).toBeVisible();
	await publish('b', 1, true);
	await expect(loader).toBeVisible();
	await publish('b', 1, false, true);
	await expect(loader).toBeHidden();
	await expect(page.getByRole('button', { name: 'Повторити вибір' })).toHaveCount(0);
	const occupied = page.getByText('У грі в іншій сесії', { exact: true });
	await expect(occupied).toBeVisible();
	await expect(occupied).toHaveCSS('font-weight', '600');
	expect(parseFloat(await occupied.evaluate((el) => getComputedStyle(el).fontSize))).toBeGreaterThanOrEqual(18);
	await page.getByRole('button', { name: 'Наступний персонаж' }).click();
	await expect(loader).toBeVisible();
	await page.evaluate(() => window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 20 }, '*'));
	await expect(loader).toHaveCount(0);
	await expect(header).toHaveAttribute('data-panel-background-enabled', 'true');
});
