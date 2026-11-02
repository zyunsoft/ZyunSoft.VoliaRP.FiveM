import { test, expect } from '@playwright/test';
for (const [width, height] of [
	[800, 600],
	[1280, 720],
	[2560, 1440],
	[1920, 1080],
	[3440, 1440],
]) {
	test(`injury HUD stays readable and inside the screen ${width}x${height}`, async ({ page }) => {
		await page.setViewportSize({ width: width!, height: height! });
		const errors: string[] = [];
		page.on('pageerror', (error) => errors.push(error.message));
		await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-injuries' }));
		await page.route('https://volia-injuries/**', (route) =>
			route.fulfill({ json: { ok: true, epochMs: Date.now(), state: { active: false } } }),
		);
		await page.goto('/');
		await page.waitForSelector('#hud-layer', { state: 'attached' });
		await page.evaluate(() => {
			window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
			window.postMessage({ type: 'ui:hud', payload: { visible: true } }, '*');
			window.postMessage({ type: 'ui:user-settings', payload: { hudPanelBackgroundEnabled: false } }, '*');
			window.postMessage(
				{
					type: 'ui:injury',
					payload: {
						active: true,
						characterId: 'victim',
						episodeId: 'episode',
						phase: 'knocked',
						remainingMs: 120000,
						maximumRemainingMs: 600000,
						knockHealth: 65,
						knockMaximum: 100,
						cause: {
							id: 'reason',
							label: 'ДТП · Ушкодження від зіткнення з важким вантажним автомобілем',
							attacker: { label: 'Незнайомець', publicId: 2 },
						},
						history: [1, 2, 3, 4].map((id) => ({
							id: String(id),
							label: id === 1 ? 'Ушкодження зброєю · Важка великокаліберна снайперська гвинтівка' : 'Ушкодження зброєю · Пістолет',
							healthDelta: 15,
						})),
					},
				},
				'*',
			);
		});
		const panel = page.locator('.ui-injury');
		await expect(panel).toBeVisible();
		await expect(panel).toContainText('Незнайомець #2');
		await expect(panel).toContainText('65%');
		await expect(panel.locator('footer')).toBeVisible();
		const footerBox = await panel.locator('footer').boundingBox();
		const panelBox = await panel.boundingBox();
		expect(footerBox!.y + footerBox!.height).toBeLessThanOrEqual(panelBox!.y + panelBox!.height);
		expect(await panel.evaluate((el) => el.scrollHeight)).toBeLessThanOrEqual(Math.ceil(panelBox!.height));
		expect(await panel.evaluate((el) => el.closest('[data-hud-region]')?.getAttribute('data-hud-region'))).toBe('bottom-right');
		const box = await panel.boundingBox();
		expect(box).not.toBeNull();
		expect(box!.x).toBeGreaterThanOrEqual(0);
		expect(box!.y).toBeGreaterThanOrEqual(0);
		expect(box!.x + box!.width).toBeLessThanOrEqual(width!);
		expect(box!.y + box!.height).toBeLessThanOrEqual(height!);
		expect(await panel.evaluate((el) => getComputedStyle(el).backgroundColor)).not.toBe('rgba(0, 0, 0, 0)');
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:notification', payload: { type: 'error', message: 'Перевірка компонування' } }, '*'),
		);
		const toast = page.locator('[data-notification-type]').first();
		await expect(toast).toBeVisible();
		await expect
			.poll(async () => {
				const toastBox = await toast.boundingBox();
				const injuryBox = await panel.boundingBox();
				return toastBox && injuryBox ? toastBox.y + toastBox.height <= injuryBox.y : false;
			})
			.toBe(true);
		const assertToastGap = async () => {
			await expect
				.poll(async () => {
					const toastBox = await toast.boundingBox(),
						injuryBox = await panel.boundingBox();
					const gap = await panel.evaluate((el) => parseFloat(getComputedStyle(el.closest('[data-hud-region]')!).rowGap));
					return toastBox && injuryBox ? Math.abs(injuryBox.y - toastBox.y - toastBox.height - gap) : 999;
				})
				.toBeLessThan(1.5);
			const toastBox = await toast.boundingBox(),
				injuryBox = await panel.boundingBox();
			expect(Math.abs(toastBox!.x + toastBox!.width - injuryBox!.x - injuryBox!.width)).toBeLessThan(1.5);
		};
		await assertToastGap();
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:injury', payload: { active: true, phase: 'knocked', remainingMs: 0, key: 'E', history: [] } }, '*'),
		);
		await expect(panel).toContainText('Утримуйте, щоб втратити свідомість');
		await expect(panel.locator('footer kbd')).toBeVisible();
		await expect(panel.locator('footer kbd')).toHaveText('E');
		const prompt = await panel.locator('footer kbd').boundingBox();
		const expanded = await panel.boundingBox();
		expect(prompt!.y + prompt!.height).toBeLessThanOrEqual(expanded!.y + expanded!.height);
		if (width === 1920) await page.screenshot({ path: '/tmp/volia-injury-panel-fixed.png' });
		await page.evaluate(() => window.postMessage({ type: 'ui:injury', payload: { active: true, phase: 'recovering', history: [] } }, '*'));
		await expect(panel.locator('.ui-loading-spinner')).toBeVisible();
		await expect(panel.locator('.ui-injury-status')).toContainText('Відновлення…');
		const heading = panel.locator('header > strong');
		expect(await heading.evaluate((el) => el.getBoundingClientRect().height)).toBeLessThanOrEqual(
			await heading.evaluate((el) => parseFloat(getComputedStyle(el).lineHeight) + 1),
		);
		await expect(panel).not.toContainText('Можна повзати');
		if (width === 2560) await page.screenshot({ path: '/tmp/volia-injury-recovery-redesign.png' });
		const recoveryBounds = await panel.boundingBox();
		const statusBounds = await panel.locator('.ui-injury-status').boundingBox();
		expect(statusBounds!.x + statusBounds!.width).toBeLessThanOrEqual(recoveryBounds!.x + recoveryBounds!.width);
		await expect(panel.locator('footer')).toBeHidden();
		await assertToastGap();
		await page.evaluate(() => window.postMessage({ type: 'ui:hud', payload: { visible: false } }, '*'));
		await expect
			.poll(async () => {
				const toastBox = await toast.boundingBox();
				const edge = await toast.evaluate((el) => parseFloat(getComputedStyle(el.closest('.ui-notification-stack')!).paddingRight));
				return toastBox ? Math.abs(height! - toastBox.y - toastBox.height - edge) : 999;
			})
			.toBeLessThan(1.5);
		await page.evaluate(() => window.postMessage({ type: 'ui:hud', payload: { visible: true } }, '*'));
		await assertToastGap();
		await page.evaluate(() => window.postMessage({ type: 'ui:injury', payload: { active: false } }, '*'));
		await expect(panel).toBeHidden();
		await expect
			.poll(async () => {
				const toastBox = await toast.boundingBox();
				const edge = await toast.evaluate((el) => parseFloat(getComputedStyle(el.closest('.ui-notification-stack')!).paddingRight));
				return toastBox ? Math.abs(height! - toastBox.y - toastBox.height - edge) : 999;
			})
			.toBeLessThan(1.5);
		expect(errors).toEqual([]);
	});
}

test('injury history scrolls without moving the panel and survives new snapshots', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-history' }));
	const history = Array.from({ length: 90 }, (_, index) => ({ id: String(index), label: 'Ушкодження ' + index, healthDelta: 1 }));
	await page.route('https://volia-history/**', async (route) => {
		if (route.request().url().endsWith('/injury-history')) {
			const data = route.request().postDataJSON();
			const end = Math.min(data.before ?? (data.offset ?? 0) + 64, history.length);
			const offset = data.before != null ? Math.max(0, end - 64) : (data.offset ?? 0);
			await route.fulfill({
				json: { ok: true, id: data.id, items: history.slice(offset, end), offset, nextOffset: end, total: history.length },
			});
		} else await route.fulfill({ json: { ok: true, epochMs: Date.now(), state: { active: false } } });
	});
	await page.goto('/');
	await page.waitForSelector('#hud-layer', { state: 'attached' });
	await page.evaluate((history) => {
		window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
		window.postMessage({ type: 'ui:hud', payload: { visible: true } }, '*');
		window.postMessage(
			{
				type: 'ui:injury',
				payload: {
					active: true,
					episodeId: 'ep',
					phase: 'knocked',
					knockHealth: 60,
					historyTotal: history.length,
					history: history.slice(-4),
				},
			},
			'*',
		);
	}, history);
	const list = page.locator('.ui-injury-history-list');
	await expect(list).toBeVisible();
	await page.getByRole('button', { name: 'Раніше', exact: true }).click();
	await expect(list.locator('li')).toHaveCount(68);
	expect(await list.evaluate((el) => el.scrollHeight > el.clientHeight)).toBe(true);
	await expect.poll(() => list.evaluate((el) => el.scrollTop)).toBeGreaterThan(0);
	await list.evaluate((el) => {
		el.scrollTop = 0;
		el.dispatchEvent(new Event('scroll'));
	});
	await expect(list.locator('li')).toHaveCount(90);
	await page.evaluate(
		(history) =>
			window.postMessage(
				{
					type: 'ui:injury',
					payload: {
						active: true,
						episodeId: 'ep',
						phase: 'knocked',
						knockHealth: 59,
						historyTotal: history.length,
						history: history.slice(-4),
					},
				},
				'*',
			),
		history,
	);
	await expect(list.locator('li')).toHaveCount(90);
	const before = await list.evaluate((el) => {
		el.scrollTop = el.scrollHeight - el.clientHeight - 8;
		return el.scrollTop;
	});
	await page.evaluate((history) => {
		for (let index = 0; index < 10; index++)
			window.postMessage(
				{
					type: 'ui:injury',
					payload: {
						active: true,
						episodeId: 'ep',
						phase: 'knocked',
						knockHealth: 59,
						historyTotal: history.length,
						history: history.slice(-4),
					},
				},
				'*',
			);
	}, history);
	await expect.poll(() => list.evaluate((el) => el.scrollTop)).toBeCloseTo(before, 0);
	await expect(list).toHaveClass(/ui-scrollbar/);
	const stableTop = await list.evaluate((el) => el.scrollTop);
	await page.evaluate((history) => {
		const recent = history
			.slice(-4)
			.map((item, index) => (index === 3 ? { ...item, label: 'Уточнений вибух', attacker: { label: 'Знайомий', publicId: 2 } } : item));
		window.postMessage(
			{ type: 'ui:injury', payload: { active: true, episodeId: 'ep', phase: 'knocked', historyTotal: history.length, history: recent } },
			'*',
		);
	}, history);
	await expect(list.locator('li').last()).toContainText('Уточнений вибух');
	await expect(list.locator('li')).toHaveCount(90);
	await expect.poll(() => list.evaluate((el) => el.scrollTop)).toBeCloseTo(stableTop, 0);

	expect(errors).toEqual([]);
});

test('recovery summary keeps full history and requires confirmed dismissal', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await page.addInitScript(() => Object.assign(window, { GetParentResourceName: () => 'volia-summary' }));
	const history = Array.from({ length: 90 }, (_, index) => ({
		id: String(index),
		label: index === 89 ? 'Пістолет · Голова' : 'Падіння',
		healthDelta: 5,
		terminal: index === 89,
		at: 1793239200000 + index * 1000,
	}));
	const notice = { id: 'report', reason: 'damage', total: 90, cause: history[89], initialCause: history[0] };
	let dismissals = 0;
	await page.route('https://volia-summary/**', async (route) => {
		const url = route.request().url();
		if (url.endsWith('/injury-history')) {
			const { id, offset } = route.request().postDataJSON();
			await route.fulfill({
				json: { ok: true, id, items: history.slice(offset, offset + 64), nextOffset: Math.min(offset + 64, 90), total: 90 },
			});
		} else if (url.endsWith('/injury-recovery-dismiss')) {
			dismissals++;
			await route.fulfill({ json: dismissals === 1 ? { ok: false, error: 'Тимчасова помилка' } : { ok: true, state: { active: false } } });
		} else await route.fulfill({ json: { ok: true, epochMs: Date.now(), state: { active: false } } });
	});
	await page.goto('/');
	await page.waitForSelector('#hud-layer', { state: 'attached' });
	await page.evaluate((notice) => {
		window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
		window.postMessage({ type: 'ui:injury', payload: { active: true, phase: 'recovering', episodeId: 'ep', recoveryNotice: notice } }, '*');
	}, notice);
	const dialog = page.getByRole('dialog', { name: 'Втрата свідомості' });
	await expect(dialog).toBeVisible();
	await expect(dialog.getByRole('button', { name: 'Продовжити', exact: true })).toBeDisabled();
	await expect(dialog).toContainText('Відродження…');
	await page.evaluate(
		(notice) => window.postMessage({ type: 'ui:injury', payload: { active: false, recoveryNotice: notice } }, '*'),
		notice,
	);
	await expect(dialog.getByRole('button', { name: 'Продовжити', exact: true })).toBeEnabled();
	await expect(dialog.locator('.ui-injury-history-entry')).toHaveCount(64);
	await dialog.getByRole('button', { name: 'Показати ще', exact: true }).click();
	await expect(dialog.locator('.ui-injury-history-entry')).toHaveCount(90);
	const causeCard = dialog.getByRole('region', { name: 'Причина втрати свідомості' });
	const beforeScroll = await causeCard.boundingBox();
	await dialog.locator('.ui-injury-recovery-scroll').evaluate((el) => {
		el.scrollTop = el.scrollHeight;
	});
	await expect.poll(async () => (await causeCard.boundingBox())!.y).toBeCloseTo(beforeScroll!.y, 1);
	await page.setViewportSize({ width: 800, height: 600 });
	const footer = await dialog.getByRole('button', { name: 'Продовжити', exact: true }).boundingBox();
	expect(footer!.y + footer!.height).toBeLessThanOrEqual(600);
	const compactCard = await causeCard.boundingBox();
	const scrollBox = await dialog.locator('.ui-injury-recovery-scroll').boundingBox();
	expect(scrollBox!.height).toBeGreaterThan(60);
	expect(compactCard!.y + compactCard!.height).toBeLessThan(scrollBox!.y);
	await expect(dialog.locator('[data-terminal="true"]')).toContainText('Пістолет · Голова');
	await page.evaluate((notice) => {
		const longCause = {
			id: 'long',
			label: 'Ушкодження зброєю · Великокаліберна снайперська гвинтівка Mk II · Голова',
			attacker: { label: 'Олександр Константинопольський', publicId: 12345 },
		};
		window.postMessage(
			{
				type: 'ui:injury',
				payload: { active: false, recoveryNotice: { ...notice, reason: 'surrender', cause: longCause, initialCause: longCause } },
			},
			'*',
		);
	}, notice);
	await expect(dialog.getByRole('heading', { name: 'Ви перестали триматися' })).toBeVisible();
	await expect.poll(async () => (await dialog.locator('.ui-injury-recovery-scroll').boundingBox())!.height).toBeGreaterThan(60);
	const longFooter = await dialog.getByRole('button', { name: 'Продовжити', exact: true }).boundingBox();
	expect(longFooter!.y + longFooter!.height).toBeLessThanOrEqual(600);

	await dialog.getByRole('button', { name: 'Продовжити', exact: true }).click();
	await expect(dialog).toBeVisible();
	await dialog.getByRole('button', { name: 'Продовжити', exact: true }).click();
	await expect(dialog).not.toBeVisible();
	expect(dismissals).toBe(2);
	expect(errors).toEqual([]);
});
