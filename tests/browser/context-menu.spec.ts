import { test, expect, type Page } from '@playwright/test';
import { registerContextMenuFixture } from './fixtures/context-menu';

async function fixture(page: Page, includeDemo = true) {
	if (includeDemo)
		await page.route('**/main.ts', async (route) => {
			const response = await route.fetch();
			await route.fulfill({
				response,
				body: `${await response.text()}
;(${registerContextMenuFixture.toString()})(application);`,
			});
		});
	const settings: Record<string, unknown> = { hudPanelBackgroundEnabled: true, chatAutoCloseAfterSend: false, contextMenuFavorites: [] };
	let fail = false;
	let targetAvailable = true;
	let resolveValidation: (() => void) | undefined;
	let delayValidation = false;
	const errors: string[] = [];
	const interactions: { focus: boolean; overlayId: string | null }[] = [];
	page.on('pageerror', (error) => {
		errors.push(error.message);
		console.error('Browser error:', error.message);
	});
	await page.addInitScript(() => {
		Object.assign(window, { GetParentResourceName: () => 'volia-context' });
	});
	await page.route('https://volia-context/**', async (route) => {
		const endpoint = route.request().url().split('/').at(-1);
		const payload = route.request().postDataJSON();
		if (endpoint === 'ui-operation-clock') {
			await route.fulfill({ json: { ok: true, epochMs: Date.now() } });
			return;
		}
		if (endpoint === 'ui-interaction-state') interactions.push(payload);
		if (endpoint === 'context-menu-validate') {
			if (delayValidation) await new Promise<void>((resolve) => (resolveValidation = resolve));
			await route.fulfill({ json: { ok: true, allowed: targetAvailable } });
			return;
		}
		if (endpoint === 'player-setting-update') {
			if (fail) {
				fail = false;
				await route.fulfill({ json: { ok: false, error: 'Тестова помилка збереження' } });
				return;
			}
			settings[payload.settingName] = payload.value;
			await route.fulfill({ json: { ok: true, settings } });
			return;
		}
		await route.fulfill({ json: { ok: true } });
	});
	async function boot() {
		await page.goto('/');
		await page.addStyleTag({ content: 'body { background: linear-gradient(135deg, #293e49, #18252d 65%, #3d4840); }' });
		await page.waitForSelector('#hud-layer', { state: 'attached' });
		await page.evaluate((settings) => {
			for (const message of [
				{ type: 'ui:screen', payload: { id: 'game', data: {} }, visible: true, revision: 1 },
				{ type: 'ui:hud', payload: { visible: true, time: '12:00', playerId: 1, onlineCount: 1 } },
				{ type: 'ui:user-settings', payload: settings },
			])
				window.postMessage(message, '*');
		}, settings);
	}
	await boot();
	return {
		settings,
		boot,
		errors,
		interactions,
		setTargetAvailable: (value: boolean) => {
			targetAvailable = value;
		},
		delayValidation: () => {
			delayValidation = true;
		},
		finishValidation: () => {
			resolveValidation?.();
		},
		validationPending: () => resolveValidation !== undefined,
		failSave: () => {
			fail = true;
		},
	};
}
async function open(page: Page, toggleKey = 'M', activateKey = 'E') {
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await page.evaluate(
		({ toggleKey, activateKey }) =>
			window.postMessage({ type: 'ui:context-menu', payload: { menuId: 'personal', allowed: true, toggleKey, activateKey } }, '*'),
		{ toggleKey, activateKey },
	);
	await expect(page.getByRole('dialog', { name: 'Контекстне меню' })).toBeVisible();
	await expect(page.locator('[data-context-selected="true"]')).toBeFocused();
}
const action = (page: Page, label: string) => page.locator('.ui-context-menu').getByRole('menuitem', { name: label, exact: true });

test('production menus contain no demo actions and ignore stale favorites', async ({ page }) => {
	const f = await fixture(page, false);
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:user-settings', payload: { contextMenuFavorites: ['documents.identity.show'] } }, '*'),
	);
	await page.evaluate(() =>
		window.postMessage(
			{ type: 'ui:context-menu', payload: { menuId: 'personal', allowed: true, context: { operator: { allowed: true } } } },
			'*',
		),
	);
	await expect(action(page, 'Оператор')).toBeVisible();
	await expect(page.getByRole('menuitem')).toHaveCount(1);
	await page.keyboard.press('Escape');
	await page.evaluate(() =>
		window.postMessage(
			{ type: 'ui:context-menu', payload: { menuId: 'target-player', allowed: true, context: { kind: 'player', playerServerId: 42 } } },
			'*',
		),
	);
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await expect(page.getByRole('menuitem')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('operator creation uses the shared confirmation dialog and sends only a confirmed current action', async ({ page }) => {
	const f = await fixture(page, false);
	let requests = 0;
	await page.route('https://volia-context/operator-recreate-confirm', async (route) => {
		requests++;
		await route.fulfill({ json: { ok: true } });
	});
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:context-menu',
				payload: { menuId: 'personal', allowed: true, context: { operator: { allowed: true } } },
			},
			'*',
		),
	);
	await action(page, 'Оператор').click();
	await action(page, 'Режим створення').click();
	const dialog = page.getByRole('dialog', { name: 'Повернути персонажа до створення?', exact: true });
	await expect(dialog).toBeVisible();
	await expect(dialog.getByRole('button', { name: 'Скасувати', exact: true })).toBeFocused();
	expect(requests).toBe(0);
	await page.keyboard.press('Escape');
	await expect(dialog).toHaveCount(0);
	expect(requests).toBe(0);
	await action(page, 'Режим створення').click();
	await dialog.getByRole('button', { name: 'Скасувати', exact: true }).click();
	expect(requests).toBe(0);
	await action(page, 'Режим створення').click();
	await dialog.getByRole('button', { name: 'До створення', exact: true }).click();
	await expect.poll(() => requests).toBe(1);
	await expect(dialog).toHaveCount(0);
	await action(page, 'Режим створення').click();
	await expect(dialog).toBeVisible();
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:screen',
				payload: { id: 'character-selection', data: {} },
				visible: true,
				revision: 2,
			},
			'*',
		),
	);
	await expect(dialog).toHaveCount(0);
	expect(requests).toBe(1);
	expect(f.errors).toEqual([]);
});

test('operator and photography feedback goes to personal system chat without duplicate toasts', async ({ page }) => {
	const f = await fixture(page, false);
	await page.evaluate(() => {
		window.postMessage(
			{
				type: 'chat:context',
				payload: { characterId: 'one', serverSessionId: 'test-session', author: { playerId: 1, displayName: 'Ігор Буревій' } },
			},
			'*',
		);
		window.postMessage(
			{ type: 'ui:notification', payload: { type: 'success', title: 'Зйомка сценаріїв', message: 'Знімок збережено: captures/test.webp' } },
			'*',
		);
		window.postMessage(
			{ type: 'ui:notification', payload: { type: 'info', title: 'Оператор', message: 'Відображення меж зон увімкнено.' } },
			'*',
		);
	});
	await expect(page.locator('[data-chat-type="system"]').filter({ hasText: 'Знімок збережено' })).toBeVisible();
	await expect(page.locator('[data-chat-type="system"]').filter({ hasText: 'Відображення меж зон увімкнено.' })).toBeVisible();
	await expect(page.locator('.ui-notification-stack')).not.toContainText('Знімок збережено');
	await expect(page.locator('[data-chat-type="system"] .chat-message-author')).toHaveText(['Ігор Буревій', 'Ігор Буревій']);
	await expect(page.locator('[data-chat-type="system"] .chat-message-sender-id')).toHaveText(['1', '1']);
	expect(f.errors).toEqual([]);
});

test('OOC return uses the shared confirmation above the menu and Escape cancels only the dialog', async ({ page }) => {
	const f = await fixture(page, false);
	let requests = 0;
	await page.route('https://volia-context/character-selection-return', async (route) => {
		requests++;
		await route.fulfill({ json: { ok: true } });
	});
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	const button = page.getByRole('button', { name: 'Вибір персонажа', exact: true });
	await button.click();
	const dialog = page.getByRole('dialog', { name: 'Повернутися до вибору персонажа?', exact: true });
	await expect(dialog).toBeVisible();
	await expect(page.locator('.ui-game-menu')).toBeVisible();
	await expect(page.locator('[data-ui-focus="ui-confirmation"]')).toHaveCSS('z-index', '1');
	await page.keyboard.press('Escape');
	await expect(dialog).toHaveCount(0);
	await expect(page.locator('.ui-game-menu')).toBeVisible();
	expect(requests).toBe(0);
	await button.click();
	await dialog.getByRole('button', { name: 'Залишитися', exact: true }).click();
	expect(requests).toBe(0);
	await button.click();
	await dialog.getByRole('button', { name: 'Повернутися', exact: true }).click();
	await expect(page.locator('.ui-game-menu')).toHaveCount(0);
	expect(requests).toBe(1);
	expect(f.errors).toEqual([]);
});

test('shared confirmation keeps readable accents without color-mix support', async ({ page }) => {
	await fixture(page, false);
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	await page.getByRole('button', { name: 'Вибір персонажа', exact: true }).click();
	const dialog = page.getByRole('dialog', { name: 'Повернутися до вибору персонажа?', exact: true });
	await expect(dialog).toBeVisible();
	// Drop unsupported declarations as an older CEF would, exposing generated fallback rules.
	await page.evaluate(() => {
		const strip = (rules: CSSRuleList) => {
			for (const rule of rules) {
				if (rule instanceof CSSStyleRule)
					for (const name of Array.from(rule.style)) {
						if (/color-mix\(|color\(|(?:rgb|rgba|hsl|hsla)\(from\s/.test(rule.style.getPropertyValue(name)))
							rule.style.removeProperty(name);
					}
				if ('cssRules' in rule) strip((rule as CSSGroupingRule).cssRules);
			}
		};
		for (const sheet of Array.from(document.styleSheets)) strip(sheet.cssRules);
	});
	for (const [tone, rgb] of [
		['default', '94, 233, 181'],
		['danger', '245, 166, 166'],
	] as const) {
		await dialog.evaluate((element, tone) => element.setAttribute('data-tone', tone), tone);
		const symbol = dialog.locator('.ui-confirmation-symbol');
		const accept = dialog.locator('.ui-confirmation-accept');
		await expect(symbol).toHaveCSS('color', `rgb(${rgb})`);
		await expect(symbol).toHaveCSS('background-color', `rgba(${rgb}, 0.08)`);
		await expect(accept).toHaveCSS('color', `rgb(${rgb})`);
		await expect(accept).toHaveCSS('background-color', `rgba(${rgb}, 0.1)`);
		await accept.hover();
		await expect(accept).toHaveCSS('background-color', `rgba(${rgb}, 0.18)`);
		await symbol.hover();
		await expect(accept.locator('span')).toHaveText('Повернутися');
	}
	await page.keyboard.press('Escape');
	await expect(dialog).toHaveCount(0);
	await expect(page.locator('.ui-game-menu')).toBeVisible();
});

test('chat author uses available message width before truncating', async ({ page }) => {
	await fixture(page, false);
	await page.evaluate(() => {
		window.postMessage({ type: 'chat:context', payload: { characterId: 'one', serverSessionId: 'test-session' } }, '*');
		window.postMessage(
			{
				type: 'chat:message',
				payload: {
					recipientCharacterId: 'one',
					serverSessionId: 'test-session',
					message: {
						messageId: 'test-session:1',
						sequence: 1,
						serverTime: '05:02:45',
						type: 'me',
						text: 'зазнав тяжких ушкоджень і впав.',
						author: { playerId: 1, displayName: 'Владислав Буревій' },
						metadata: {},
						canRollback: false,
						rollbackRemainingMs: 0,
						rollbackStatus: 'active',
					},
				},
			},
			'*',
		);
	});
	const author = page.locator('.chat-message-author');
	await expect(author).toHaveText('Владислав Буревій');
	await expect.poll(() => author.evaluate((element) => element.scrollWidth <= element.clientWidth)).toBe(true);
});

test('a completed Context Action tap opens each target menu and keeps it open without holding', async ({ page }) => {
	const f = await fixture(page);
	for (const [menuId, context, label] of [
		[
			'target-player',
			{ kind: 'player', playerServerId: 42, injury: { phase: 'knocked', firstAid: true, episodeId: 'episode' } },
			'Надати ПМД',
		],
	] as const) {
		await page.keyboard.press('E');
		await page.evaluate(
			({ menuId, context }) =>
				window.postMessage({ type: 'ui:context-menu', payload: { menuId, allowed: true, toggleKey: 'E', context } }, '*'),
			{ menuId, context },
		);
		await expect(action(page, label)).toBeFocused();
		await expect(page.getByRole('menuitem')).toHaveCount(1);
		await expect.poll(() => f.interactions.at(-1)?.focus).toBe(true);
		await page.keyboard.press('2');
		await expect(page.locator('.ui-context-menu')).toBeVisible();
		await expect(page.locator('.ui-radial-confirm')).toContainText('E');
		await page.keyboard.press('E');
		await expect(page.getByText('Ця взаємодія поки недоступна.', { exact: true })).toHaveCount(0);
		await expect(page.locator('.ui-context-menu')).toBeVisible();
		await page.keyboard.press('Escape');
		await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	}
	expect(f.errors).toEqual([]);
});

test('target actions are denied when the target moves away or the menu closes during validation', async ({ page }) => {
	const f = await fixture(page);
	const openTarget = async () => {
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:vehicle-maneuver-options', payload: { networkId: 100, flip: true, push: false } }, '*'),
		);
		await page.evaluate(() =>
			window.postMessage(
				{
					type: 'ui:context-menu',
					payload: {
						menuId: 'target-vehicle',
						allowed: true,
						toggleKey: 'E',
						validateBeforeAction: true,
						context: { kind: 'vehicle', networkId: 100 },
					},
				},
				'*',
			),
		);
		await expect(action(page, 'Перевернути')).toBeVisible();
	};
	await openTarget();
	f.setTargetAvailable(false);
	await action(page, 'Перевернути').click();
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await expect(page.getByText('Ця взаємодія поки недоступна.')).toHaveCount(0);
	f.setTargetAvailable(true);
	await openTarget();
	f.delayValidation();
	const appearanceBefore = await action(page, 'Перевернути').evaluate((element) => getComputedStyle(element).color);
	await action(page, 'Перевернути').click();
	await expect.poll(f.validationPending).toBe(true);
	await expect(action(page, 'Перевернути')).toHaveAttribute('aria-disabled', 'true');
	await expect(action(page, 'Перевернути')).toHaveCSS('color', appearanceBefore);
	await expect(page.locator('.ui-radial-confirm')).toHaveCSS('opacity', '1');
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	f.finishValidation();
	await expect(page.getByText('Ця взаємодія поки недоступна.')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('mouse, keyboard, nested favorites, original action and reconnect use the same registry and settings', async ({ page }) => {
	const f = await fixture(page);
	await open(page);
	await expect(action(page, 'Документи')).toBeFocused();
	await expect(page.locator('.ui-radial-hub h2')).toHaveText('Документи');
	await expect(page.locator('.ui-radial-description')).toHaveText('Особисті документи, посвідчення та ліцензії.');
	await expect(page.locator('.ui-radial-pagination')).toBeHidden();
	await page.keyboard.press('2');
	await expect(page.locator('.ui-radial-category')).toHaveText('Персональне меню');
	await expect(action(page, 'Дії')).toBeFocused();
	await page.keyboard.press('E');
	await page.keyboard.press('1');
	await page.keyboard.press('E');
	await expect(page.getByRole('menuitem')).toHaveCount(10);
	await expect(page.locator('.ui-radial-pagination')).toBeVisible();
	await expect(page.locator('.ui-context-page-dot[data-active="true"]')).toHaveCount(1);
	await expect(page.locator('.ui-context-page')).toHaveText(/1\s*\/\s*2/);
	await expect(page.locator('.ui-radial-category')).toHaveText('Анімації');
	await expect(page.locator('.ui-radial-heading .ui-radial-main-icon')).toHaveCount(0);
	await expect(page.locator('.ui-radial-heading h2')).not.toBeEmpty();
	await expect(page.locator('.ui-radial-hub')).not.toContainText('Рівень 3');
	for (let index = 0; index < 9; index++) await page.keyboard.press('D');
	await expect(page.locator('[data-context-selected="true"] .ui-radial-slot-label')).toHaveText('Схрестити руки');
	await page.keyboard.press('W');
	await expect(page.locator('.ui-context-page')).toHaveText(/2\s*\/\s*2/);
	await expect(page.getByRole('menuitem')).toHaveCount(2);
	await expect(page.getByRole('menuitem').first()).toHaveAccessibleName('Роздивлятися');
	await page.keyboard.press('Q');
	await expect(page.getByRole('menuitem')).toHaveCount(10);
	for (let index = 0; index < 4; index++) await page.keyboard.press('D');
	await expect(page.locator('[data-context-selected="true"] .ui-radial-slot-label')).toHaveText('Заперечити');
	await page.keyboard.press('D');
	await expect(page.locator('[data-context-selected="true"] .ui-radial-slot-label')).toHaveText('Потиснути плечима');
	await page.keyboard.press('Escape');
	await open(page);
	await action(page, 'Документи').click();
	await page.keyboard.press('E');
	await expect(page.locator('.ui-radial-category')).toHaveText('Посвідчення особи');
	await page.keyboard.press('D');
	await expect(page.locator('[data-context-selected="true"] .ui-radial-slot-label')).toHaveText('Показати');
	await page.keyboard.press('F');
	await expect(page.getByRole('button', { name: 'Видалити з обраного: Показати', exact: true })).toHaveAttribute('aria-pressed', 'true');
	await page.keyboard.press('S');
	await page.keyboard.press('S');
	await expect(action(page, 'Показати посвідчення')).toBeVisible();
	await action(page, 'Показати посвідчення').click();
	await expect(page.getByText('Функція поки недоступна', { exact: true })).toBeVisible();
	await expect(page.locator('.ui-radial-category')).toHaveText('Персональне меню');
	expect(f.settings.contextMenuFavorites).toEqual(['documents.identity.show']);
	await page.keyboard.press('M');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await open(page);
	await expect(action(page, 'Показати посвідчення')).toBeVisible();
	await f.boot();
	await open(page);
	await expect(action(page, 'Показати посвідчення')).toBeVisible();
	await page.getByRole('button', { name: 'Видалити з обраного: Показати посвідчення', exact: true }).click();
	await expect(action(page, 'Показати посвідчення')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('failed settings save rolls back; star clicks do not execute the action', async ({ page }) => {
	const f = await fixture(page);
	await open(page);
	await action(page, 'Документи').click();
	await action(page, 'Посвідчення особи').click();
	f.failSave();
	await action(page, 'Показати').hover();
	await page.getByRole('button', { name: 'Додати в обране: Показати', exact: true }).click();
	await expect(page.getByText('Тестова помилка збереження', { exact: true })).toBeVisible();
	await expect(page.getByRole('button', { name: 'Додати в обране: Показати', exact: true })).toHaveAttribute('aria-pressed', 'false');
	await expect(page.getByText('Функція поки недоступна', { exact: true })).toHaveCount(0);
	await page.keyboard.press('S');
	await page.keyboard.press('S');
	expect(f.settings.contextMenuFavorites).toEqual([]);
	expect(f.errors).toEqual([]);
});

test('mouse wheel rotates the selection; centre controls paginate without scrolling', async ({ page }) => {
	const f = await fixture(page);
	await open(page);
	await action(page, 'Дії').click();
	await action(page, 'Анімації').click();
	const wheel = page.locator('.ui-radial-wheel');
	const bounds = await wheel.boundingBox();
	await page.mouse.move(bounds!.x + bounds!.width / 2, bounds!.y + bounds!.height / 2);
	await page.mouse.wheel(0, 120);
	await expect(page.locator('.ui-radial-hub h2')).toHaveText('Помахати рукою');
	await expect(page.locator('.ui-context-page')).toHaveText(/1\s*\/\s*2/);
	await page.mouse.wheel(0, -120);
	await expect(page.locator('.ui-radial-hub h2')).toHaveText('Привітатися');
	await page.getByRole('button', { name: 'Наступна сторінка', exact: true }).click();
	await expect(page.getByRole('menuitem')).toHaveCount(2);
	await expect(page.locator('.ui-context-page')).toHaveText(/2\s*\/\s*2/);
	await page.getByRole('button', { name: 'Попередня сторінка', exact: true }).click();
	await expect(page.getByRole('menuitem')).toHaveCount(10);
	await expect(wheel).toHaveJSProperty('scrollTop', 0);
	await page.mouse.click(20, 300, { button: 'right' });
	await expect(page.locator('.ui-radial-category')).toHaveText('Дії');
	await page.dispatchEvent('body', 'contextmenu', { button: 2, bubbles: true, cancelable: true });
	await expect(page.locator('.ui-radial-category')).toHaveText('Дії');
	await page.dispatchEvent('body', 'mousedown', { button: 2, bubbles: true, cancelable: true });
	await expect(page.locator('.ui-radial-category')).toHaveText('Персональне меню');
	await page.dispatchEvent('body', 'mousedown', { button: 2, bubbles: true, cancelable: true });
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await page.keyboard.press('S');
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await expect.poll(() => f.interactions.at(-1)?.focus).toBe(false);
	expect(f.errors).toEqual([]);
});

test('unavailable and hidden entries, focus release, rebound toggle and screen transitions', async ({ page }) => {
	const f = await fixture(page);
	await open(page, 'K');
	await page.evaluate(() => {
		window.postMessage({ type: 'ui:context-menu', payload: { menuId: 'other-context', allowed: false } }, '*');
		window.postMessage({ type: 'ui:context-menu', payload: { menuId: 'missing-menu', allowed: true } }, '*');
	});
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await action(page, 'Документи').click();
	await expect(action(page, 'Ліцензії')).toBeDisabled();
	await expect(action(page, 'Прихована тестова дія')).toHaveCount(0);
	await page.keyboard.press('D');
	await page.keyboard.press('D');
	await expect(page.locator('[data-context-selected="true"]')).toContainText('Посвідчення особи');
	await page.keyboard.press('K');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await open(page);
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await open(page, 'F');
	await expect(page.locator('.ui-context-footer')).toContainText('G');
	await page.keyboard.press('F');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await open(page);
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'chat-composer' } }, '*'));
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await expect(page.locator('.chat-composer')).toHaveCount(0);
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await page.keyboard.press('Escape');
	await open(page);
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-close', payload: { id: 'context-menu' } }, '*'));
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await open(page);
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:screen', payload: { id: 'character-selection', data: {} }, visible: true, revision: 2 }, '*'),
	);
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('remapped activation, disabled inspection and reduced-motion close preserve central focus ownership', async ({ page }) => {
	await page.emulateMedia({ reducedMotion: 'reduce' });
	const f = await fixture(page);
	await open(page, 'E');
	await expect(page.locator('.ui-radial-confirm')).toContainText('E');
	await expect(page.locator('.ui-context-footer > span').last()).toHaveText('Esc Закрити', { useInnerText: true });
	await page.keyboard.press('E');
	await expect(page.locator('.ui-radial-category')).toHaveText('Документи');
	await action(page, 'Ліцензії').hover();
	await expect(page.locator('.ui-radial-hub h2')).toHaveText('Ліцензії');
	await expect(page.locator('.ui-radial-confirm')).toBeDisabled();
	await page.keyboard.press('Enter');
	await expect(page.getByText('Функція поки недоступна', { exact: true })).toHaveCount(0);
	await expect.poll(() => f.interactions.at(-1)?.focus).toBe(true);
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await expect.poll(() => f.interactions.at(-1)?.focus).toBe(false);
	await open(page);
	await page.keyboard.press('0');
	await expect(page.locator('.ui-radial-category')).toHaveText('Персональне меню');
	await page.keyboard.press('1');
	await page.keyboard.press('E');
	await page.keyboard.press('1');
	await page.keyboard.press('E');
	const star = page.getByRole('button', { name: 'Додати в обране: Переглянути', exact: true });
	await star.focus();
	await page.keyboard.press('Enter');
	await expect.poll(() => f.settings.contextMenuFavorites).toEqual(['documents.identity.view']);
	await expect(page.getByText('Функція поки недоступна', { exact: true })).toHaveCount(0);
	for (let index = 0; index < 12; index++) await page.keyboard.press('Tab');
	await expect.poll(() => page.evaluate(() => document.querySelector('.ui-context-menu')?.contains(document.activeElement))).toBe(true);
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	await expect.poll(() => f.interactions.at(-1)?.overlayId).toBe(null);
	expect(f.errors).toEqual([]);
});

test('radial slots, hub and controls fit every viewport while keyboard navigation changes pages', async ({ page }, testInfo) => {
	const f = await fixture(page);
	for (const [width, height] of [
		[800, 600],
		[1280, 720],
		[1920, 1080],
		[2560, 1440],
		[3440, 1440],
		[3840, 2160],
	]) {
		await page.setViewportSize({ width, height });
		await open(page);
		await page.waitForFunction(() => !document.querySelector('[data-radial-shell]')?.getAnimations().length);
		if (width === 1920) await page.locator('.ui-context-menu').screenshot({ path: testInfo.outputPath('radial-root-preview.png') });
		await action(page, 'Дії').click();
		await action(page, 'Анімації').click();
		await page.waitForFunction(() => !document.querySelector('[data-radial-level]')?.getAnimations().length);
		const typeSizes = await page.evaluate(() => ({
			slot: parseFloat(getComputedStyle(document.querySelector('.ui-radial-slot-label')!).fontSize),
			title: parseFloat(getComputedStyle(document.querySelector('.ui-radial-hub h2')!).fontSize),
		}));
		expect(typeSizes.slot).toBeGreaterThanOrEqual(14);
		expect(typeSizes.title).toBeGreaterThanOrEqual(22);
		const hubFits = await page.locator('.ui-radial-hub').evaluate((hub) => {
			const bounds = hub.getBoundingClientRect();
			return Array.from(hub.children).every((child) => {
				const item = child.getBoundingClientRect();
				return item.height === 0 || (item.y >= bounds.y - 1 && item.bottom <= bounds.bottom + 1);
			});
		});
		expect(hubFits, 'The selected title, description and controls stay within the hub').toBe(true);
		const shapes = await page.locator('.ui-radial-slot').evaluateAll((slots) =>
			slots.map((slot) => {
				const bounds = slot.getBoundingClientRect(),
					shape = slot.querySelector('path')!.getBoundingClientRect();
				return { slotWidth: bounds.width, slotHeight: bounds.height, shapeWidth: shape.width, shapeHeight: shape.height };
			}),
		);
		const roundingTolerance = (await page.locator('.ui-radial-wheel').evaluate((wheel) => wheel.getBoundingClientRect().width)) * 0.02;
		for (const shape of shapes) {
			expect(Math.abs(shape.shapeWidth - shape.slotWidth)).toBeLessThan(roundingTolerance);
			expect(Math.abs(shape.shapeHeight - shape.slotHeight)).toBeLessThan(roundingTolerance);
		}
		await page.screenshot({ path: testInfo.outputPath(`radial-ten-slots-${width}x${height}.png`) });
		if (width === 1920) await page.locator('.ui-context-menu').screenshot({ path: testInfo.outputPath('radial-ten-preview.png') });
		for (let index = 0; index < 11; index++) await page.keyboard.press('D');
		const bounds = await page.locator('.ui-context-menu').boundingBox();
		expect(bounds).not.toBeNull();
		expect(bounds!.x).toBeGreaterThanOrEqual(0);
		expect(bounds!.y).toBeGreaterThanOrEqual(0);
		expect(bounds!.x + bounds!.width).toBeLessThanOrEqual(width + 1);
		expect(bounds!.y + bounds!.height).toBeLessThanOrEqual(height + 1);
		const header = await page.locator('.ui-persistent-header').boundingBox();
		expect(bounds!.y).toBeGreaterThanOrEqual(header!.y + header!.height);
		await expect(page.locator('[data-context-selected="true"]')).toContainText('Відпочивати');
		await expect(page.getByRole('menuitem')).toHaveCount(2);
		await expect(page.locator('.ui-context-page')).toHaveText(/2\s*\/\s*2/);
		await page.screenshot({ path: testInfo.outputPath(`context-menu-${width}x${height}.png`) });
		await page.keyboard.press('Escape');
	}
	expect(f.errors).toEqual([]);
});

test('single-page root hides back and page arrows while nested menus keep back', async ({ page }) => {
	await fixture(page);
	await open(page);
	await expect(page.locator('.ui-radial-controls button[aria-label="Назад"]')).toBeHidden();
	await expect(page.getByRole('button', { name: 'Попередня сторінка', exact: true })).toBeHidden();
	await expect(page.getByRole('button', { name: 'Наступна сторінка', exact: true })).toBeHidden();
	await expect(page.locator('.ui-radial-pagination')).toBeHidden();
	await expect(page.locator('.ui-context-page-dot')).toBeHidden();
	await action(page, 'Документи').click();
	await expect(page.locator('.ui-radial-controls button[aria-label="Назад"]')).toBeVisible();
	await expect(page.locator('.ui-radial-pagination')).toBeHidden();
	await page.locator('.ui-radial-controls button[aria-label="Назад"]').click();
	await expect(page.locator('.ui-radial-controls button[aria-label="Назад"]')).toBeHidden();
});

test('native Context Action rebind applies to personal and seat menus without navigation conflicts', async ({ page }) => {
	const f = await fixture(page);
	await open(page, 'M', 'D');
	await expect(page.locator('.ui-radial-confirm')).toContainText('D');
	await page.keyboard.press('E');
	await expect(page.locator('.ui-radial-category')).toHaveText('Персональне меню');
	await page.keyboard.press('D');
	await expect(page.locator('.ui-radial-category')).toHaveText('Документи');
	await page.keyboard.press('M');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	let selectedSeat: number | undefined;
	await page.route('https://volia-context/vehicle-enter-seat', async (route) => {
		selectedSeat = route.request().postDataJSON().seat;
		await route.fulfill({ json: { ok: true } });
	});
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:context-menu',
				payload: {
					menuId: 'target-vehicle-seats',
					allowed: true,
					toggleKey: 'K',
					activateKey: 'K',
					context: { kind: 'vehicle', networkId: 100, availableSeats: [{ seat: -1, label: 'Водійське місце' }, { seat: 0, label: 'Переднє пасажирське місце' }] },
				},
			},
			'*',
		),
	);
	await expect(action(page, 'Водійське місце')).toBeFocused();
	await expect(page.locator('.ui-radial-pagination')).toBeHidden();
	await page.keyboard.press('2');
	await expect(action(page, 'Переднє пасажирське місце')).toBeFocused();
	await page.keyboard.press('K');
	await expect.poll(() => selectedSeat).toBe(0);
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('vehicle maneuver actions follow live vehicle conditions and execute through the vehicle feature', async ({ page }) => {
	const f = await fixture(page);
	let selected = '';
	await page.route('https://volia-context/vehicle-maneuver-start', async (route) => {
		selected = route.request().postDataJSON().action;
		await route.fulfill({ json: { ok: true } });
	});
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:context-menu',
				payload: {
					menuId: 'target-vehicle',
					allowed: true,
					toggleKey: 'E',
					activateKey: 'E',
					validateBeforeAction: true,
					context: { kind: 'vehicle', networkId: 100 },
				},
			},
			'*',
		),
	);
	await expect(page.getByRole('dialog', { name: 'Контекстне меню' })).toBeVisible();
	await expect(action(page, 'Оглянути транспорт')).toHaveCount(0);
	await expect(action(page, 'Перевернути')).toHaveCount(0);
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:vehicle-maneuver-options', payload: { networkId: 100, flip: true, push: false } }, '*'),
	);
	await expect(action(page, 'Перевернути')).toBeVisible();
	await expect(action(page, 'Штовхати')).toHaveCount(0);
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:vehicle-maneuver-options', payload: { networkId: 100, flip: false, push: true } }, '*'),
	);
	await expect(action(page, 'Перевернути')).toHaveCount(0);
	await expect(action(page, 'Штовхати')).toBeVisible();
	await action(page, 'Штовхати').click();
	await expect.poll(() => selected).toBe('push');
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('compass visibility uses saved user settings and keeps cardinal directions branded', async ({ page }) => {
	const f = await fixture(page, false);
	await expect(page.getByRole('group', { name: 'Компас', exact: true })).toBeVisible();
	await expect(
		page
			.locator('.ui-compass-tick-cardinal span')
			.filter({ hasText: /^(Пн|Сх|Пд|Зх)$/ })
			.first(),
	).toHaveCSS('color', 'rgb(94, 233, 181)');
	await page.evaluate(() => window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*'));
	await page.getByRole('tab', { name: 'Налаштування', exact: true }).click();
	const toggle = page.getByRole('switch', { name: 'Показувати компас', exact: true });
	await expect(toggle).toBeChecked();
	await toggle.click();
	await expect(toggle).not.toBeChecked();
	await page.keyboard.press('Escape');
	await expect(page.getByRole('group', { name: 'Компас', exact: true })).toBeHidden();
	expect(f.errors).toEqual([]);
});

test('vehicle operator cards have equal surfaces and keep labels inside each card', async ({ page }) => {
	await page.setViewportSize({ width: 1920, height: 1080 });
	await fixture(page, false);
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:context-menu',
				payload: {
					menuId: 'vehicle-interior',
					presentation: 'strip',
					allowed: true,
					open: true,
					context: { vehicleLabel: 'Автомобіль', networkId: 10, seats: [], operator: { allowed: true } },
				},
			},
			'*',
		),
	);
	const strip = page.locator('.ui-menu-strip');
	await expect(strip).toBeVisible();
	const input = async (action: string) =>
		page.evaluate(
			(action) => window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action } }, '*'),
			action,
		);
	for (let i = 0; i < 10 && (await strip.locator('[aria-current=true]').getAttribute('aria-label')) !== 'Оператор'; i++)
		await input('next');
	await expect(strip.locator('[aria-current=true]')).toHaveAttribute('aria-label', 'Оператор');
	await input('activate');
	await expect(strip.locator('[role=menuitem]')).toHaveCount(5);
	const dimensions = await strip.locator('.ui-menu-arc-slot').evaluateAll((slots) =>
		slots.map((slot) => {
			const path = slot.querySelector<SVGPathElement>('path')!;
			const content = slot.querySelector<HTMLElement>('.ui-menu-arc-content')!;
			const box = path.getBoundingClientRect(),
				bounds = content.getBoundingClientRect();
			return {
				width: box.width,
				height: box.height,
				inside: bounds.left >= box.left && bounds.right <= box.right && bounds.top >= box.top && bounds.bottom <= box.bottom,
			};
		}),
	);
	for (const item of dimensions) {
		expect(item.width).toBeCloseTo(dimensions[2]!.width, 1);
		expect(item.height).toBeCloseTo(dimensions[2]!.height, 1);
		expect(item.inside).toBe(true);
	}
	await page.screenshot({ path: '/tmp/volia-operator-composed.png' });
});

test('vehicle lockpick requires current door eligibility and closes after an accepted start', async ({ page }) => {
	const f = await fixture(page, false);
	let received: unknown;
	await page.route('https://volia-context/vehicle-lockpick-start', async (route) => {
		received = route.request().postDataJSON();
		await route.fulfill({ json: { ok: true } });
	});
	await page.evaluate(() => {
		window.postMessage({ type: 'ui:vehicle-lockpick-options', payload: { networkId: 99, available: true } }, '*');
		window.postMessage(
			{ type: 'ui:context-menu', payload: { menuId: 'target-vehicle', allowed: true, context: { kind: 'vehicle', networkId: 20 } } },
			'*',
		);
	});
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await expect(action(page, 'Зламати замок')).toHaveCount(0);
	await page.evaluate(() => window.postMessage({ type: 'ui:vehicle-lockpick-options', payload: { networkId: 20, available: true } }, '*'));
	await expect(action(page, 'Зламати замок')).toBeVisible();
	await page.evaluate(() => window.postMessage({ type: 'ui:vehicle-lockpick-options', payload: { networkId: 20, available: false } }, '*'));
	await expect(action(page, 'Зламати замок')).toHaveCount(0);
	await page.evaluate(() => window.postMessage({ type: 'ui:vehicle-lockpick-options', payload: { networkId: 20, available: true } }, '*'));
	await action(page, 'Зламати замок').click();
	await expect.poll(() => received).toMatchObject({ networkId: 20 });
	await expect(page.locator('.ui-context-menu')).toHaveCount(0);
	expect(f.errors).toEqual([]);
});

test('interior ignition bypass follows driver engine eligibility and submits the current vehicle', async ({ page }) => {
	const f = await fixture(page, false);
	let received: unknown;
	await page.route('https://volia-context/vehicle-hotwire-start', async (route) => {
		received = route.request().postDataJSON();
		await route.fulfill({ json: { ok: true } });
		await page.evaluate(() =>
			window.postMessage({ type: 'ui:context-menu', payload: { menuId: 'vehicle-interior', presentation: 'strip', allowed: false } }, '*'),
		);
	});
	const show = async (hotwire: boolean) =>
		page.evaluate(
			(hotwire) =>
				window.postMessage(
					{
						type: 'ui:context-menu',
						payload: {
							menuId: 'vehicle-interior',
							presentation: 'strip',
							open: true,
							allowed: true,
							context: {
								networkId: 42,
								vehicleLabel: 'Автомобіль',
								hotwire,
								seats: [
									{ seat: -1, state: 'current' },
									{ seat: 0, state: 'free' },
								],
							},
						},
					},
					'*',
				),
			hotwire,
		);
	await show(false);
	await expect(page.locator('.ui-menu-strip')).toBeVisible();
	await expect(page.locator('.ui-menu-strip').getByRole('menuitem', { name: 'Зламати запалювання', exact: true })).toHaveCount(0);
	await show(true);
	await expect(page.locator('.ui-menu-strip').getByRole('menuitem', { name: 'Зламати запалювання', exact: true })).toBeVisible();
	await show(false);
	await expect(page.locator('.ui-menu-strip').getByRole('menuitem', { name: 'Зламати запалювання', exact: true })).toHaveCount(0);
	await show(true);
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action: 'next' } }, '*'),
	);
	await expect(page.locator('.ui-menu-strip [aria-current=true]')).toHaveAttribute('aria-label', 'Зламати запалювання');
	await page.evaluate(() =>
		window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action: 'activate' } }, '*'),
	);
	await expect.poll(() => received).toMatchObject({ networkId: 42 });
	await expect(page.locator('.ui-menu-strip')).toBeHidden();
	expect(f.errors).toEqual([]);
});

test('vehicle extraction selects a seat with the server-visible identity and rejects stale vehicle options', async ({ page }) => {
	const f = await fixture(page, false);
	let received: unknown;
	await page.route('https://volia-context/vehicle-extract-start', async (route) => {
		received = route.request().postDataJSON();
		await route.fulfill({ json: { ok: true } });
	});
	await page.evaluate(() => {
		window.postMessage(
			{
				type: 'ui:vehicle-extract-options',
				payload: { networkId: 99, mode: 'outside', occupants: [{ seat: 0, targetId: 22, label: 'Незнайомка · #2' }] },
			},
			'*',
		);
		window.postMessage(
			{ type: 'ui:context-menu', payload: { menuId: 'target-vehicle', allowed: true, context: { kind: 'vehicle', networkId: 20 } } },
			'*',
		);
	});
	await expect(page.locator('.ui-context-menu')).toBeVisible();
	await expect(action(page, 'Висадити людину')).toHaveCount(0);
	await page.evaluate(() =>
		window.postMessage(
			{
				type: 'ui:vehicle-extract-options',
				payload: {
					networkId: 20,
					mode: 'outside',
					occupants: [
						{ seat: -1, targetId: 21, label: 'Ігор Буревій · #1' },
						{ seat: 0, targetId: 22, label: 'Незнайомка · #2' },
					],
				},
			},
			'*',
		),
	);
	await action(page, 'Висадити людину').click();
	await expect(action(page, 'Водій · Ігор Буревій · #1')).toBeVisible();
	await expect(action(page, 'Пасажир 1 · Незнайомка · #2')).toBeVisible();
	await action(page, 'Пасажир 1 · Незнайомка · #2').click();
	await expect.poll(() => received).toMatchObject({ networkId: 20, seat: 0, targetId: 22 });
	expect(f.errors).toEqual([]);
});

test('driver can select a passenger for animated ejection, passengers cannot see that action', async ({ page }) => {
	const f = await fixture(page, false);
	let received: unknown;
	await page.route('https://volia-context/vehicle-extract-start', async (route) => {
		received = route.request().postDataJSON();
		await route.fulfill({ json: { ok: true } });
	});
	const show = async (driver: boolean) =>
		page.evaluate((driver) => {
			window.postMessage(
				{
					type: 'ui:vehicle-extract-options',
					payload: {
						networkId: 42,
						mode: 'driver',
						occupants: [
							{ seat: 0, targetId: 22, label: 'Незнайомка · #2' },
							{ seat: 2, targetId: 23, label: 'Ігор Буревій · #3' },
						],
					},
				},
				'*',
			);
			window.postMessage(
				{
					type: 'ui:context-menu',
					payload: {
						menuId: 'vehicle-interior',
						presentation: 'strip',
						open: true,
						allowed: true,
						context: {
							networkId: 42,
							driver,
							seats: [
								{ seat: -1, state: driver ? 'current' : 'player' },
								{ seat: 0, state: driver ? 'player' : 'current' },
							],
						},
					},
				},
				'*',
			);
		}, driver);
	const menu = page.locator('.ui-menu-strip');
	await show(false);
	await expect(menu).toBeVisible();
	await expect(menu.getByRole('menuitem', { name: 'Викинути пасажира', exact: true })).toHaveCount(0);
	await show(true);
	await expect(menu.getByRole('menuitem', { name: 'Викинути пасажира', exact: true })).toBeVisible();
	const input = (action: string) =>
		page.evaluate(
			(action) => window.postMessage({ type: 'ui:context-menu-input', payload: { menuId: 'vehicle-interior', action } }, '*'),
			action,
		);
	await input('next');
	await expect(menu.locator('[aria-current=true]')).toHaveAttribute('aria-label', 'Викинути пасажира');
	await input('activate');
	await expect(menu.getByRole('menuitem', { name: 'Пасажир 1 · Незнайомка · #2', exact: true })).toBeVisible();
	await expect(menu.getByRole('menuitem', { name: /^Водій/ })).toHaveCount(0);
	await input('next');
	await input('activate');
	await expect.poll(() => received).toMatchObject({ networkId: 42, seat: 2, targetId: 23 });
	expect(f.errors).toEqual([]);
});
