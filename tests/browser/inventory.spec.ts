import { test, expect, type Page } from '@playwright/test';

const fixture = (capacity = 30) => ({
	characterId: 'character-one',
	firstName: 'Ігор',
	lastName: 'Буревій',
	outfit: {
		id: 'outfit-one',
		name: 'Міський',
		topCode: 'starter.male.top.0',
		trousersCode: 'starter.male.trousers',
		footwearCode: 'starter.male.footwear',
	},
	inventory: {
		weightGrams: 2250,
		maximumWeightGrams: null,
		lens: null,
		equippedItem: null,
		backpack: capacity
			? {
					slot: 2,
					item: {
						id: 'bag-one',
						kind: 'backpack',
						quantity: 1,
						weightGrams: 1500,
						code: 'backpack.test',
						slotCount: capacity,
						maximumWeightGrams: capacity * 1000,
						slots: Array.from({ length: capacity }, (_, index) => ({ slot: index + 1, item: null })),
					},
				}
			: null,
		pockets: Array.from({ length: 10 }, (_, index) => ({
			slot: index + 10,
			item: index === 0 ? { id: 'lens-one', kind: 'lens', code: 'lens.test', quantity: 1, weightGrams: 5 } : null,
		})),
		hotSlots: Array.from({ length: 5 }, (_, index) => ({ slot: index + 5, item: null })),
	},
});
async function game(page: Page, capacity = 30) {
	await page.addInitScript(
		({ state }) => {
			Object.assign(window, {
				GetParentResourceName: () => 'volia-test',
				inventoryState: state,
				inventoryDelay: 0,
				inventoryFail: false,
				inventoryRequests: [],
			});
			const original = window.fetch;
			window.fetch = async (input, options) => {
				if (!String(input).startsWith('https://volia-test/')) return original(input, options);
				const endpoint = String(input).split('/').at(-1);
				const payload = JSON.parse(String(options?.body ?? '{}'));
				const w = window as unknown as {
					inventoryState: unknown;
					inventoryDelay: number;
					inventoryFail: boolean;
					inventoryRequests: { endpoint: string; payload: unknown }[];
				};
				w.inventoryRequests.push({ endpoint: endpoint!, payload });
				if (endpoint === 'ui-operation-clock') return Response.json({ ok: true, epochMs: Date.now() });
				if (endpoint === 'inventory-state') {
					const state = w.inventoryState;
					if (w.inventoryDelay) await new Promise((resolve) => setTimeout(resolve, w.inventoryDelay));
					return Response.json(w.inventoryFail ? { ok: false, error: 'Тест: інвентар недоступний' } : { ok: true, state });
				}
				if (endpoint === 'ui-ready')
					setTimeout(() => {
						window.postMessage({ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 }, '*');
						window.postMessage(
							{ type: 'ui:hud', payload: { visible: true, time: '12:30', date: 'Пн 02.11.2026', playerId: 1, onlineCount: 2 } },
							'*',
						);
					}, 0);
				return Response.json({ ok: true });
			};
		},
		{ state: fixture(capacity) },
	);
	await page.goto('/');
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	await expect(page.locator('#hud-layer')).toBeVisible();
}
const open = async (page: Page) => {
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'inventory' } }, '*'));
	await expect(page.locator('.vi-layout')).toBeVisible();
};
test('inventory reads own snapshot, selects slots and restores HUD on I / Escape', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	await open(page);
	await expect(page.locator('.ui-fullscreen-menu-subtitle')).toContainText('Ігор Буревій');
	await expect(page.locator('.vi-wearables .vi-slot')).toHaveCount(14);
	await expect(page.locator('[data-slot="outfit:backpack"]')).toHaveCount(0);
	await expect(page.locator('[data-slot="special:backpack"]')).toHaveCount(1);
	await expect(page.locator('.vi-outfit-count')).toHaveText('3 / 14');
	await expect(page.locator('.vi-backpack-grid .vi-slot')).toHaveCount(30);
	await expect(page.locator('.vi-silhouette')).toHaveCount(0);
	const presentation = await page.locator('.volia-inventory').evaluate((root) => {
		const columns = [...root.querySelectorAll('.vi-wearables')].map((column) =>
			[...column.querySelectorAll('button')].map((button) => button.getBoundingClientRect().top),
		);
		return {
			columns,
			titleFont: getComputedStyle(root.querySelector('h1')!).fontFamily,
			titleSize: parseFloat(getComputedStyle(root.querySelector('h1')!).fontSize),
			outfitBorder: getComputedStyle(root.querySelector('.vi-outfit')!).borderWidth,
			textFont: getComputedStyle(root).fontFamily,
			slotBackground: getComputedStyle(root.querySelector('.vi-grid button')!).backgroundColor,
		};
	});
	expect(presentation.titleFont).toContain('Oswald Variable');
	expect(presentation.titleSize).toBeLessThanOrEqual(33);
	expect(presentation.outfitBorder).toBe('0px');
	expect(presentation.textFont).toContain('Montserrat Variable');
	expect(presentation.slotBackground).toBe('rgba(8, 15, 27, 0.5)');
	const controls = await page.locator('.volia-inventory').evaluate((root) => ({
		slots: [...root.querySelectorAll('.vi-wearables button')].map((button) => {
			const style = getComputedStyle(button);
			return { border: style.borderWidth, shadow: style.boxShadow, height: button.getBoundingClientRect().height };
		}),
		rotation: [...root.querySelectorAll('.vi-preview-controls button')].map((button) => ({
			border: getComputedStyle(button).borderWidth,
			width: button.getBoundingClientRect().width,
		})),
	}));
	expect(controls.slots.every((slot) => slot.border === '0px' && slot.shadow === 'none' && slot.height <= 53)).toBe(true);
	expect(controls.rotation.every((button) => button.border === '0px' && button.width <= 32)).toBe(true);
	for (const rows of presentation.columns)
		for (let index = 0; index + 1 < rows.length; index += 2) expect(Math.abs(rows[index]! - rows[index + 1]!)).toBeLessThan(1);

	const access = await page.locator('.volia-inventory').evaluate((root) => {
		const quick = root.querySelector('.vi-hot')!.getBoundingClientRect(),
			hands = root.querySelector('.vi-hands')!.getBoundingClientRect(),
			pockets = root.querySelector('.vi-pockets')!.getBoundingClientRect();
		return { quickBottom: quick.bottom, handsBottom: hands.bottom, pocketsTop: pockets.top };
	});
	expect(access.quickBottom).toBeLessThan(access.pocketsTop);
	expect(access.handsBottom).toBe(access.quickBottom);
	await page.locator('[data-slot="Кишені:10"]').click();
	await expect(page.locator('.vi-selected')).toContainText('Лінзи');
	await expect(page.locator('.vi-selected')).toContainText('0,01 кг');
	await expect(page.locator('.vi-selected')).toContainText('lens.test');
	await page.locator('[data-slot="Кишені:11"]').click();
	await expect(page.locator('.vi-selected')).toContainText('Ця комірка порожня.');
	await expect(page.locator('#persistent-hud-layer [data-panel-background-enabled]')).toHaveAttribute(
		'data-panel-background-enabled',
		'false',
	);
	await page.keyboard.press('i');
	await expect(page.locator('.volia-inventory')).toHaveCount(0);
	await expect(page.locator('#persistent-hud-layer [data-panel-background-enabled]')).toHaveAttribute(
		'data-panel-background-enabled',
		'true',
	);
	await open(page);
	await page.keyboard.press('Escape');
	await expect(page.locator('.volia-inventory')).toHaveCount(0);
	const interaction = await page.evaluate(
		() =>
			(window as unknown as { inventoryRequests: { endpoint: string; payload: unknown }[] }).inventoryRequests
				.filter((r) => r.endpoint === 'ui-interaction-state')
				.at(-1)?.payload,
	);
	expect(interaction).toMatchObject({ focus: false, hideRadar: false });
	expect(errors).toEqual([]);
});
test('inventory rotates only its current portrait, batches dragging and stops on close', async ({ page }) => {
	await game(page);
	await open(page);
	const rotations = () =>
		page.evaluate(() =>
			(
				window as unknown as { inventoryRequests: { endpoint: string; payload: { viewId: string; deltaX: number } }[] }
			).inventoryRequests.filter((entry) => entry.endpoint === 'inventory-preview-rotate'),
		);
	await expect
		.poll(() =>
			page.evaluate(() =>
				(window as unknown as { inventoryRequests: { endpoint: string }[] }).inventoryRequests.some(
					(entry) => entry.endpoint === 'inventory-preview',
				),
			),
		)
		.toBe(true);
	await page.getByRole('button', { name: 'Повернути персонажа праворуч' }).click();
	await expect.poll(async () => (await rotations()).length).toBe(1);
	const first = (await rotations())[0]!;
	expect(first.payload.deltaX).toBe(80);
	expect(first.payload.viewId).toBeTruthy();
	await page.getByRole('button', { name: 'Повернути персонажа ліворуч' }).click();
	await expect.poll(async () => (await rotations()).length).toBe(2);
	expect((await rotations())[1]!.payload).toMatchObject({ viewId: first.payload.viewId, deltaX: -80 });
	const bounds = (await page.locator('.vi-portrait').boundingBox())!;
	await page.mouse.move(bounds.x + bounds.width / 2, bounds.y + bounds.height / 2);
	await page.mouse.down();
	await page.mouse.move(bounds.x + bounds.width / 2 + 70, bounds.y + bounds.height / 2, { steps: 8 });
	await page.mouse.up();
	await expect.poll(async () => (await rotations()).length).toBeGreaterThan(2);
	const current = await rotations();
	expect(current.slice(2).every((entry) => entry.payload.viewId === first.payload.viewId && entry.payload.deltaX > 0)).toBe(true);
	await page.keyboard.press('Escape');
	await page.mouse.move(bounds.x + bounds.width / 2 + 100, bounds.y + bounds.height / 2);
	const stopped = (await rotations()).length;
	await page.waitForTimeout(120);
	expect((await rotations()).length).toBe(stopped);
	await open(page);
	await expect(page.getByRole('button', { name: 'Повернути персонажа праворуч' })).toBeVisible();
	await page.getByRole('button', { name: 'Повернути персонажа праворуч' }).click();
	await expect.poll(async () => (await rotations()).length).toBe(stopped + 1);
	expect((await rotations()).at(-1)!.payload.viewId).not.toBe(first.payload.viewId);
});
test('inventory and OOC share header and footer presentation with a compact equipment dock', async ({ page }) => {
	await game(page);
	await open(page);
	const presentation = () =>
		page.evaluate(() => {
			const styles = (selector: string) => {
				const value = getComputedStyle(document.querySelector(selector)!);
				return [value.fontSize, value.fontFamily, value.padding, value.borderWidth, value.backgroundColor, value.color];
			};
			return {
				heading: styles('.ui-fullscreen-menu-title h1'),
				title: styles('.ui-fullscreen-menu-title'),
				detail: styles('.ui-fullscreen-menu-subtitle strong'),
				subtitle: styles('.ui-fullscreen-menu-subtitle span'),
				footer: styles('.ui-fullscreen-menu-footer'),
				button: styles('.ui-fullscreen-menu-footer > button'),
				key: styles('.ui-fullscreen-menu-footer kbd'),
			};
		});
	const inventory = await presentation();
	expect(inventory.button[3]).toBe('0px');
	expect(parseFloat(inventory.detail[0]!)).toBeGreaterThanOrEqual(19);
	expect(parseFloat(inventory.subtitle[0]!)).toBeGreaterThanOrEqual(15);
	const equipment = await page.locator('.vi-special').boundingBox();
	expect(equipment!.width).toBeLessThanOrEqual(230);
	await expect(page.locator('.vi-special .vi-slot')).toHaveCount(2);
	await page.keyboard.press('Escape');
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	await expect(page.locator('.ui-game-menu')).toBeVisible();
	expect(await presentation()).toEqual(inventory);
});
for (const capacity of [0, 10, 20, 30, 40])
	test(`inventory derives ${capacity} backpack slots from domain`, async ({ page }) => {
		await game(page, capacity);
		await open(page);
		await expect(page.locator('.vi-backpack-grid .vi-slot:not(:disabled)')).toHaveCount(capacity);
		await expect(page.locator('.vi-backpack-grid .vi-slot:disabled')).toHaveCount(0);
	});
test('closing during a read and changing character never applies the old snapshot', async ({ page }) => {
	await game(page);
	await page.evaluate(() => {
		(window as unknown as { inventoryDelay: number }).inventoryDelay = 500;
		window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'inventory' } }, '*');
	});
	await expect(page.locator('.vi-status')).toContainText('Завантаження');
	await page.keyboard.press('Escape');
	await page.evaluate(
		(state) => {
			Object.assign(window, { inventoryState: state, inventoryDelay: 0 });
		},
		{ ...fixture(), characterId: 'character-two', firstName: 'Владислав' },
	);
	await open(page);
	await expect(page.locator('.ui-fullscreen-menu-subtitle')).toContainText('Владислав');
	await page.waitForTimeout(650);
	await expect(page.locator('.ui-fullscreen-menu-subtitle')).toContainText('Владислав');
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:screen', payload: { id: 'character-selection', data: {} }, visible: true, revision: 2 }, '*'),
	);
	await expect(page.locator('.volia-inventory')).toHaveCount(0);
});
test('failed reads show retry without invented inventory items', async ({ page }) => {
	await game(page);
	await page.evaluate(() => Object.assign(window, { inventoryFail: true }));
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'inventory' } }, '*'));
	await expect(page.locator('.vi-status')).toContainText('Тест: інвентар недоступний');
	await expect(page.locator('.vi-slot')).toHaveCount(0);
	await page.evaluate(() => Object.assign(window, { inventoryFail: false }));
	await page.getByRole('button', { name: 'Повторити завантаження' }).click();
	await expect(page.locator('.vi-layout')).toBeVisible();
});
test('fullscreen layout fits Full HD, QHD, 4K and ultrawide; small screens scroll inside', async ({ page }) => {
	await game(page);
	await open(page);
	for (const [width, height] of [
		[1920, 1080],
		[2560, 1440],
		[3840, 2160],
		[3440, 1440],
		[1280, 720],
	]) {
		await page.setViewportSize({ width: width!, height: height! });
		const layout = await page.locator('.volia-inventory').evaluate((root) => {
			const bounds = root.getBoundingClientRect();
			const storage = root.querySelector('.vi-storage-scroll')!;
			const wardrobe = root.querySelector('.vi-wardrobe-scroll')!;
			const rail = root.querySelector('.vi-wardrobe')!.getBoundingClientRect();
			const portrait = root.querySelector('.vi-portrait')!.getBoundingClientRect();
			const footer = root.querySelector('.ui-fullscreen-menu-footer')!.getBoundingClientRect();
			return {
				width: bounds.width,
				height: bounds.height,
				scroll: storage.scrollHeight - storage.clientHeight,
				wardrobeScroll: wardrobe.scrollHeight - wardrobe.clientHeight,
				railRight: rail.right,
				railLeft: rail.left,
				headerLeft: root.querySelector('.ui-fullscreen-menu-title')!.getBoundingClientRect().left,
				footerLeft: root.querySelector('.ui-fullscreen-menu-footer > span')!.getBoundingClientRect().left,
				portraitLeft: portrait.left,
				portraitWidth: portrait.width,
				footerBottom: footer.bottom,
				overflow: root.scrollWidth - root.clientWidth,
			};
		});
		expect(layout.width).toBe(width);
		expect(layout.height).toBe(height);
		expect(layout.footerBottom).toBeLessThanOrEqual(height!);
		expect(layout.overflow).toBe(0);
		expect(layout.railRight).toBeLessThan(layout.portraitLeft);
		expect(layout.railLeft).toBeCloseTo(layout.headerLeft, 0);
		expect(layout.railLeft).toBeCloseTo(layout.footerLeft, 0);
		if (width! >= 1920) {
			expect(layout.scroll).toBeLessThanOrEqual(1);
			expect(layout.wardrobeScroll).toBeLessThanOrEqual(1);
			expect(layout.portraitWidth).toBeGreaterThan(350);
		}
	}
	await page.setViewportSize({ width: 1920, height: 1080 });
	await page.screenshot({ path: '/tmp/volia-inventory-game-fullhd.png' });
});

test('arbitrary outfit names stay inside the header and preserve the count', async ({ page }) => {
	await game(page);
	for (const name of ['Мій улюблений комплект для вечірніх прогулянок '.repeat(8), 'ДовільнаНазваБезПробілів'.repeat(20)]) {
		await page.evaluate((name) => {
			(window as unknown as { inventoryState: { outfit: { name: string } } }).inventoryState.outfit.name = name;
		}, name);
		await open(page);
		for (const width of [1920, 1280]) {
			await page.setViewportSize({ width, height: width === 1920 ? 1080 : 720 });
			await expect(page.locator('.vi-outfit strong')).toHaveAttribute('title', name);
			await expect(page.locator('.vi-outfit strong')).toHaveAttribute('data-text-overflow', 'true');
			await expect
				.poll(() => page.locator('.vi-outfit strong .ui-text-ticker-content').evaluate((el) => el.getAnimations().length))
				.toBe(1);
			const layout = await page.locator('.vi-outfit').evaluate((header) => {
				const title = header.querySelector('strong')!;
				const count = header.querySelector('.vi-outfit-count')!;
				const bounds = header.getBoundingClientRect();
				return {
					overflow: header.scrollWidth - header.clientWidth,
					titleRight: title.getBoundingClientRect().right,
					titleTop: title.getBoundingClientRect().top,
					countBottom: count.getBoundingClientRect().bottom,
					countLeft: count.getBoundingClientRect().left,
					countRight: count.getBoundingClientRect().right,
					right: bounds.right,
					height: title.getBoundingClientRect().height,
					lineHeight: parseFloat(getComputedStyle(title).lineHeight),
				};
			});
			expect(layout.overflow).toBe(0);
			expect(layout.titleRight).toBeLessThan(layout.right);
			expect(layout.titleTop).toBeGreaterThanOrEqual(layout.countBottom);
			expect(layout.countRight).toBeLessThan(layout.right);
			expect(layout.height).toBeLessThanOrEqual(layout.lineHeight * 2 + 1);
		}
		await page.keyboard.press('Escape');
	}
});
