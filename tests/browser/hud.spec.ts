import type { UiModuleContext } from '../../src/UI/core/ui-module';
import { test, expect, type Page } from '@playwright/test';
const send = (page: Page, type: string, payload?: unknown, extra: object = {}) =>
	page.evaluate((value) => window.postMessage(value, '*'), { type, payload, ...extra });
async function game(page: Page, waitForHud = true) {
	await page.addInitScript(() => {
		Object.assign(window, {
			GetParentResourceName: () => 'volia-test',
			nuiRequests: [],
			failNextNuiRequest: false,
			failNextChatSend: false,
			failNextTry: false,
			delayNextChatSendMs: 0,
			nextChatCanonicalText: undefined as string | undefined,
			chatSequence: 0,
			playerSettings: { hudPanelBackgroundEnabled: true, chatAutoCloseAfterSend: false },
		});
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
			if (endpoint === 'player-setting-update') {
				const testSettings = (window as unknown as { playerSettings: Record<string, unknown> }).playerSettings;
				testSettings[payload.settingName] = payload.value;
				return new Response(JSON.stringify({ ok: true, settings: { ...testSettings } }), {
					headers: { 'Content-Type': 'application/json' },
				});
			}
			if (endpoint === 'chat-send') {
				const testState = window as unknown as {
					failNextChatSend: boolean;
					unknownNextChatSend?: boolean;
					delayNextChatSendMs: number;
				};
				if (testState.failNextChatSend) {
					testState.failNextChatSend = false;
					return new Response(JSON.stringify({ ok: false, error: 'Тестова помилка чату' }), {
						headers: { 'Content-Type': 'application/json' },
					});
				}
				if (testState.unknownNextChatSend) {
					testState.unknownNextChatSend = false;
					return new Response(JSON.stringify({ ok: false, unknown: true, error: 'Результат тестового надсилання невідомий.' }), {
						headers: { 'Content-Type': 'application/json' },
					});
				}
				if (testState.delayNextChatSendMs > 0) {
					const delay = testState.delayNextChatSendMs;
					testState.delayNextChatSendMs = 0;
					await new Promise((resolve) => setTimeout(resolve, delay));
				}
				const tryState = window as unknown as { failNextTry: boolean; nextChatCanonicalText?: string; chatSequence: number };
				const tryResult = payload.type === 'try' && tryState.failNextTry ? 'failure' : 'success';
				if (payload.type === 'try') tryState.failNextTry = false;
				const sequence = ++tryState.chatSequence;
				const canonicalText = tryState.nextChatCanonicalText ?? payload.text;
				tryState.nextChatCanonicalText = undefined;
				const message = {
					messageId: `test-session:${sequence}`,
					sequence,
					serverTime: '12:00:00',
					type: payload.type,
					text: canonicalText,
					author: { displayName: 'Тестовий гравець', playerId: 1 },
					metadata: payload.type === 'try' ? { result: tryResult } : {},
				};
				const envelope = {
					recipientCharacterId: payload.characterId,
					serverSessionId: payload.serverSessionId,
					requestId: payload.__operation.id,
					message,
				};
				if (payload.type === 'do') window.postMessage({ type: 'chat:message', payload: envelope }, '*');
				else setTimeout(() => window.postMessage({ type: 'chat:message', payload: envelope }, '*'), 0);
				return new Response(
					JSON.stringify({
						ok: true,
						message,
						requestId: payload.__operation.id,
						characterId: payload.characterId,
						serverSessionId: payload.serverSessionId,
					}),
					{
						headers: { 'Content-Type': 'application/json' },
					},
				);
			}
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
						{
							type: 'ui:hud',
							payload: {
								visible: true,
								time: '01:33',
								date: 'Чт 22.10.2026',
								playerId: 1,
								onlineCount: 2,
								radarLayout: {
									left: 0.05,
									top: 0.774,
									right: 0.191,
									bottom: 0.95,
									width: 0.141,
									height: 0.176,
									mode: 'normal',
								},
							},
						},
						'*',
					);
					window.postMessage(
						{ type: 'ui:user-settings', payload: { ...(window as unknown as { playerSettings: object }).playerSettings } },
						'*',
					);
				}, 0);
			return new Response(JSON.stringify({ ok: true }), { headers: { 'Content-Type': 'application/json' } });
		};
	});
	await page.goto('/');
	if (waitForHud) {
		await expect(page.locator('#persistent-hud-layer')).toBeVisible();
		await expect(page.locator('#hud-layer')).toBeVisible();
	}
	if (waitForHud) {
		await send(page, 'chat:context', { characterId: 'character-1', serverSessionId: 'test-session' });
		await expect(page.locator('[data-chat-history]')).toHaveAttribute('data-chat-context-ready', 'true');
	}
}

const sendChat = (page: Page, value: unknown) =>
	send(page, 'chat:message', {
		recipientCharacterId: 'character-1',
		serverSessionId: 'test-session',
		...(Array.isArray(value) ? { history: true, messages: value } : { message: value }),
	});

test('показники води, їжі, голосу й рації тримаються біля радара на різних співвідношеннях сторін', async ({ page }) => {
	await game(page);
	const rail = page.locator('[data-hud-region="radar-right"]');
	await expect(rail).toBeVisible();
	await expect(rail).toContainText('--%');
	const needsGroup = rail.locator('[role="group"][aria-label="Вода та їжа"]');
	const communicationGroup = rail.locator('[role="group"][aria-label="Голосовий чат і рація"]');
	await expect(needsGroup).toHaveCount(1);
	await expect(communicationGroup).toHaveCount(1);
	await expect(needsGroup.locator(':scope > div')).toHaveCount(2);
	await expect(communicationGroup.locator(':scope > div')).toHaveCount(2);
	await expect(needsGroup.locator(':scope > div').nth(0)).toHaveAttribute('aria-label', 'Вода: дані поки недоступні');
	await expect(needsGroup.locator(':scope > div').nth(1)).toHaveAttribute('aria-label', 'Їжа: дані поки недоступні');
	const voiceStatus = communicationGroup.locator(':scope > div').nth(0);
	const radioStatus = communicationGroup.locator(':scope > div').nth(1);
	await expect(voiceStatus).toHaveAttribute('aria-label', 'Голосовий чат неактивний: мікрофон не передає звук');
	await expect(voiceStatus.locator('iconify-icon')).toHaveAttribute('icon', 'lucide:mic-off');
	await expect(radioStatus).toHaveAttribute('aria-label', 'Рація: функція ще не доступна');
	await expect(radioStatus.locator('iconify-icon')).toHaveAttribute('icon', 'lucide:radio-tower');
	const panelAppearance = await rail.evaluate((element) => {
		const groups = Array.from(element.querySelectorAll<HTMLElement>('[role="group"]'));
		return {
			groups: groups.map((group) => ({
				colors: Array.from(group.children).map((section) => getComputedStyle(section).backgroundColor),
				borderWidth: getComputedStyle(group).borderTopWidth,
				shadow: getComputedStyle(group).boxShadow,
				bounds: group.getBoundingClientRect().toJSON(),
			})),
			bounds: element.getBoundingClientRect().toJSON(),
		};
	});
	expect(panelAppearance.groups).toHaveLength(2);
	expect(new Set(panelAppearance.groups[0].colors).size).toBe(2);
	expect(new Set(panelAppearance.groups[1].colors).size).toBe(2);
	for (const group of panelAppearance.groups) {
		expect(group.borderWidth).toBe('0px');
		expect(group.shadow).not.toBe('none');
		expect(group.bounds.width).toBeLessThanOrEqual(56);
	}
	expect(panelAppearance.bounds.height).toBeGreaterThanOrEqual(200);
	const inactiveVoiceColor = await voiceStatus.evaluate((element) => getComputedStyle(element).backgroundColor);
	await send(page, 'ui:hud', { visible: true, time: '01:33', playerId: 1, onlineCount: 2, radarLayout: null, voiceActive: true });
	await expect(voiceStatus).toHaveAttribute('aria-label', 'Голосовий чат активний: мікрофон передає звук');
	await expect(voiceStatus.locator('iconify-icon')).toHaveAttribute('icon', 'lucide:mic');
	const activeVoiceColor = await voiceStatus.evaluate((element) => getComputedStyle(element).backgroundColor);
	expect(activeVoiceColor).not.toBe(inactiveVoiceColor);
	await expect(rail).toBeVisible();
	await expect(rail).toContainText('--%');
	const fallbackPosition = await rail.evaluate((element) => element.getBoundingClientRect().toJSON());
	expect(fallbackPosition.left).toBeGreaterThan(0);
	expect(fallbackPosition.top).toBeGreaterThan(0);
	await send(page, 'ui:hud', {
		visible: true,
		time: '01:33',
		playerId: 1,
		onlineCount: 2,
		radarLayout: {
			left: 0.05,
			top: 0.774,
			right: 0.191,
			bottom: 0.95,
			width: 0.141,
			height: 0.176,
			mode: 'normal',
		},
	});

	const gapAtViewport = async (radarRight: number) =>
		page.evaluate((right) => {
			const bounds = document.querySelector<HTMLElement>('[data-hud-region="radar-right"]')!.getBoundingClientRect();
			return bounds.left - right * window.innerWidth;
		}, radarRight);

	expect(await gapAtViewport(0.191)).toBeGreaterThan(0);
	await page.setViewportSize({ width: 1280, height: 720 });
	const shortViewportBottom = await rail.evaluate((element) => element.getBoundingClientRect().bottom);
	expect(shortViewportBottom).toBeLessThanOrEqual(720);
	await page.setViewportSize({ width: 2560, height: 1080 });
	await send(page, 'ui:hud', {
		visible: true,
		time: '01:33',
		playerId: 1,
		onlineCount: 2,
		radarLayout: {
			left: 0.05,
			top: 0.774,
			right: 0.155,
			bottom: 0.95,
			width: 0.105,
			height: 0.176,
			mode: 'normal',
		},
	});
	const panelBottom = await rail.evaluate((element) => element.getBoundingClientRect().bottom);
	expect(panelBottom).toBeLessThanOrEqual(1080);
	const wideGap = await gapAtViewport(0.155);
	expect(wideGap).toBeGreaterThan(0);
	expect(wideGap).toBeLessThan(24);
	await page.setViewportSize({ width: 1280, height: 960 });
	await send(page, 'ui:hud', {
		visible: true,
		time: '01:33',
		playerId: 1,
		onlineCount: 2,
		radarLayout: {
			left: 0.05,
			top: 0.774,
			right: 0.238,
			bottom: 0.95,
			width: 0.188,
			height: 0.176,
			mode: 'normal',
		},
	});
	expect(await gapAtViewport(0.238)).toBeGreaterThan(0);

	await send(page, 'ui:hud', {
		visible: true,
		time: '01:33',
		playerId: 1,
		onlineCount: 2,
		radarLayout: {
			left: 0.05,
			top: 0.66,
			right: 0.191,
			bottom: 0.95,
			width: 0.141,
			height: 0.29,
			mode: 'expanded',
		},
	});
	await expect(rail).toBeHidden();
});

const manuallyScroll = (page: Page, key: 'Home' | 'PageUp' | 'End') =>
	page.evaluate((scrollKey) => {
		const history = document.querySelector<HTMLElement>('[data-chat-history]');
		if (!history) throw new Error('Історію чату не змонтовано');
		history.dispatchEvent(new WheelEvent('wheel', { deltaY: scrollKey === 'End' ? 1 : -1, bubbles: true }));
		history.scrollTop =
			scrollKey === 'Home' ? 0 : scrollKey === 'End' ? history.scrollHeight : Math.max(0, history.scrollTop - history.clientHeight);
		history.dispatchEvent(new Event('scroll', { bubbles: true }));
		return new Promise<void>((resolve) => requestAnimationFrame(() => resolve()));
	}, key);

test('стрілки діапазону зовнішнього вигляду залишаються за межами доріжки повзунка', async ({ page }) => {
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

test('підказки керування камерою залишаються в межах колонок на різних розмірах екрана', async ({ page }) => {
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

test('створення персонажа запитує підтвердження перед надсиланням', async ({ page }) => {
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

test('форма чату оформлює всі елементи темою типу й показує стан надсилання', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const form = page.locator('.chat-composer');
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	const sendButton = form.locator('.chat-composer-send');
	const scrollLatest = form.locator('.chat-scroll-latest');
	await expect(sendButton.locator('iconify-icon')).toHaveAttribute('icon', 'icon-park-outline:enter-key');
	const themes = [
		{ label: 'IC', accent: '113 128 150', caret: 'rgb(113, 128, 150)', icon: 'lucide:message-square-text' },
		{ label: 'ME', accent: '177 125 158', caret: 'rgb(177, 125, 158)', icon: 'lucide:user-round-pen' },
		{ label: 'DO', accent: '112 169 198', caret: 'rgb(112, 169, 198)', icon: 'lucide:eye' },
		{ label: 'TRY', accent: '100 169 157', caret: 'rgb(100, 169, 157)', icon: 'lucide:dices' },
		{ label: 'OOC', accent: '146 150 168', caret: 'rgb(146, 150, 168)', icon: 'lucide:messages-square' },
	];
	await input.fill('Тематичний текст');
	const initialBounds = await form.boundingBox();
	const composerTints: string[] = [];
	const composerBorders: string[] = [];
	const fieldTints: string[] = [];
	const fieldBorders: string[] = [];
	const sendBackgrounds: string[] = [];
	const selectedButtonTints: string[] = [];
	const visualBackdrops = [
		{
			name: 'dark',
			background: 'linear-gradient(135deg, #07111f 0%, #1b2b3c 52%, #05070c 100%)',
		},
		{
			name: 'light',
			background: 'linear-gradient(135deg, #d3dce7 0%, #aab6c5 48%, #e4d1b8 100%)',
		},
	];
	for (const theme of themes) {
		const option = page.getByRole('button', { name: theme.label, exact: true });
		await option.hover();
		await expect.poll(() => option.evaluate((element) => getComputedStyle(element).filter)).toBe('brightness(1.1)');
		await option.click();
		await expect(form).toHaveAttribute('data-chat-type', theme.label.toLowerCase());
		await expect(option).toHaveAttribute('data-chat-type', theme.label.toLowerCase());
		await expect(option).toHaveAttribute('aria-pressed', 'true');
		await expect(input).toBeFocused();
		await expect(option.locator('iconify-icon')).toHaveAttribute('icon', theme.icon);
		await expect(scrollLatest).toBeVisible();
		await expect(scrollLatest).toBeDisabled();
		await expect(scrollLatest).toHaveText('');
		await page.waitForTimeout(210);
		const appearance = await form.evaluate((element) => {
			const field = element.querySelector<HTMLElement>('.chat-composer-field')!;
			const input = element.querySelector<HTMLInputElement>('[data-chat-composer-input]')!;
			const send = element.querySelector<HTMLElement>('.chat-composer-send')!;
			return {
				accent: getComputedStyle(element).getPropertyValue('--chat-accent-rgb').trim(),
				composerBackground: getComputedStyle(element).backgroundColor,
				composerTint: getComputedStyle(element).backgroundImage,
				composerBorder: getComputedStyle(element).borderTopColor,
				fieldBackground: getComputedStyle(field).backgroundColor,
				fieldTint: getComputedStyle(field).backgroundImage,
				fieldBorder: getComputedStyle(field).borderTopColor,
				sendBackground: getComputedStyle(send).backgroundColor,
				caret: getComputedStyle(input).caretColor,
				inputColor: getComputedStyle(input).color,
				placeholderColor: getComputedStyle(input, '::placeholder').color,
			};
		});
		expect(appearance.accent).toBe(theme.accent);
		expect(appearance.caret).toBe(theme.caret);
		expect(appearance.placeholderColor).toBe('rgb(144, 161, 185)');
		expect(appearance.composerBackground).not.toBe('rgba(0, 0, 0, 0)');
		expect(appearance.composerTint).not.toBe('none');
		expect(appearance.composerBorder).not.toBe('rgba(0, 0, 0, 0)');
		expect(appearance.fieldBackground).not.toBe('rgba(0, 0, 0, 0)');
		expect(appearance.fieldTint).not.toBe('none');
		expect(appearance.fieldBorder).not.toBe('rgba(0, 0, 0, 0)');
		selectedButtonTints.push(await option.evaluate((element) => getComputedStyle(element).backgroundImage));
		composerTints.push(appearance.composerTint);
		composerBorders.push(appearance.composerBorder);
		fieldTints.push(appearance.fieldTint);
		fieldBorders.push(appearance.fieldBorder);
		sendBackgrounds.push(appearance.sendBackground);
		for (const backdrop of visualBackdrops) {
			await page.evaluate((background) => {
				document.documentElement.style.background = background;
				document.body.style.background = background;
			}, backdrop.background);
			await page.screenshot({ path: `/tmp/volia-chat-form-${theme.label.toLowerCase()}-${backdrop.name}.png` });
		}
		const bounds = await form.boundingBox();
		expect(Math.abs(bounds!.width - initialBounds!.width)).toBeLessThanOrEqual(1);
		expect(Math.abs(bounds!.height - initialBounds!.height)).toBeLessThanOrEqual(1);
	}
	expect(new Set(composerTints).size).toBe(5);
	expect(new Set(composerBorders).size).toBe(5);
	expect(new Set(fieldTints).size).toBe(5);
	expect(new Set(fieldBorders).size).toBe(5);
	expect(new Set(sendBackgrounds).size).toBe(5);
	expect(new Set(selectedButtonTints).size).toBe(5);
	const defaultViewport = page.viewportSize()!;
	for (const viewport of [
		{ width: 390, height: 844 },
		{ width: 640, height: 900 },
		{ width: 800, height: 900 },
		{ width: 1920, height: 1080 },
	]) {
		await page.setViewportSize(viewport);
		const bounds = await form.boundingBox();
		expect(bounds!.x).toBeGreaterThanOrEqual(0);
		expect(bounds!.x + bounds!.width).toBeLessThanOrEqual(viewport.width);
		expect(await form.evaluate((element) => element.scrollWidth <= element.clientWidth)).toBe(true);
		for (const theme of themes) await expect(page.getByRole('button', { name: theme.label, exact: true })).toBeVisible();
	}
	await page.setViewportSize(defaultViewport);
	await input.fill('');
	await expect(sendButton).toBeDisabled();

	await page.evaluate(() => {
		(window as unknown as { delayNextChatSendMs: number }).delayNextChatSendMs = 250;
	});
	await input.fill('Повідомлення з очікуванням');
	await input.press('Enter');
	await expect(sendButton).toBeDisabled();
	await expect(form).toHaveAttribute('aria-busy', 'true');
	await expect(form.locator('.chat-composer-send iconify-icon')).toHaveAttribute('icon', 'lucide:loader-circle');
	await expect(input).toHaveValue('');
	await expect(form).not.toHaveAttribute('aria-busy', 'true');

	await page.evaluate(() => {
		(window as unknown as { delayNextChatSendMs: number }).delayNextChatSendMs = 2500;
	});
	await input.fill('Відлуння підтвердило раніше за відповідь');
	await input.press('Enter');
	const echoedBeforeAcknowledgement = page.locator('[data-chat-history] .chat-message').filter({
		hasText: 'Відлуння підтвердило раніше за відповідь',
	});
	await expect(echoedBeforeAcknowledgement).toHaveAttribute('data-delivery', 'accepted');
	await expect(form).not.toHaveAttribute('aria-busy', 'true');
	await input.fill('Наступне повідомлення без очікування відповіді');
	await input.press('Enter');
	await expect(page.locator('[data-chat-history]')).toContainText('Наступне повідомлення без очікування відповіді');
	await expect(
		page.locator('[data-chat-history] .chat-message').filter({ hasText: 'Наступне повідомлення без очікування відповіді' }),
	).toHaveAttribute('data-delivery', 'accepted');

	await page.evaluate(() => {
		(window as unknown as { failNextChatSend: boolean }).failNextChatSend = true;
	});
	await input.fill('Повідомлення з помилкою');
	await input.press('Enter');
	await expect(form).toHaveClass(/chat-composer--error/);
	await expect(input).toHaveAttribute('aria-invalid', 'true');
	await expect(page.getByText('Тестова помилка чату')).toHaveCount(1);
	await input.fill('Виправлений текст');
	await expect(form).not.toHaveClass(/chat-composer--error/);
	await expect(input).not.toHaveAttribute('aria-invalid', 'true');
	await input.fill('Повідомлення з помилкою');
	await input.press('Enter');
	const retriedRow = page.locator('[data-chat-history] .chat-message').filter({ hasText: 'Повідомлення з помилкою' });
	await expect(retriedRow).toHaveCount(1);
	await expect(retriedRow).toHaveAttribute('data-delivery', 'accepted');
	await expect(input).toHaveValue('');
	await expect(form).not.toHaveAttribute('aria-busy', 'true');

	const history = page.locator('[data-chat-history]');
	const uncertainText = 'Невідоме повідомлення';
	await page.evaluate(() => {
		(window as unknown as { unknownNextChatSend: boolean }).unknownNextChatSend = true;
	});
	await input.fill(uncertainText);
	await input.press('Enter');
	const uncertainRow = history.locator('.chat-message').filter({ hasText: uncertainText });
	await expect(uncertainRow).toHaveAttribute('data-delivery', 'unknown');
	await expect(form).toHaveAttribute('aria-busy', 'true');
	await expect(sendButton).toBeDisabled();
	await expect(form.locator('.chat-composer-send iconify-icon')).toHaveAttribute('icon', 'lucide:loader-circle');
	const uncertainRequestId = await page.evaluate(
		(text) =>
			(
				window as unknown as { nuiRequests: { endpoint: string; payload: { text: string; __operation: { id: string } } }[] }
			).nuiRequests.find((request) => request.endpoint === 'chat-send' && request.payload.text === text)?.payload.__operation.id,
		uncertainText,
	);
	expect(uncertainRequestId).toBeTruthy();

	const queuedDraft = 'Чернетка під час очікування';
	await input.fill(queuedDraft);
	await input.press('Enter');
	await expect(history).not.toContainText(queuedDraft);
	const requestCountWhileUnconfirmed = await page.evaluate(
		(text) =>
			(window as unknown as { nuiRequests: { endpoint: string; payload: { text: string } }[] }).nuiRequests.filter(
				(request) => request.endpoint === 'chat-send' && request.payload.text === text,
			).length,
		uncertainText,
	);
	expect(requestCountWhileUnconfirmed).toBe(1);
	await send(page, 'chat:message', {
		recipientCharacterId: 'character-1',
		serverSessionId: 'test-session',
		requestId: uncertainRequestId,
		message: {
			messageId: 'test-session:late',
			sequence: 999,
			serverTime: '12:00:01',
			type: 'ic',
			text: uncertainText,
			author: { displayName: 'Тестовий гравець', playerId: 1 },
			metadata: {},
		},
	});
	await expect(uncertainRow).toHaveAttribute('data-delivery', 'accepted');
	await expect(form).not.toHaveAttribute('aria-busy', 'true');
	await input.press('Enter');
	await expect(history).toContainText(queuedDraft);
	await expect(history.locator('.chat-message').filter({ hasText: queuedDraft })).toHaveAttribute('data-delivery', 'accepted');
});

test('вибір емодзі відкривається українською та вставляє символ у позицію курсора', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const form = page.locator('.chat-composer');
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	const toggle = form.getByRole('button', { name: 'Відкрити вибір емодзі' });
	await input.fill('Привіт світе');
	await input.evaluate((element: HTMLInputElement) => element.setSelectionRange(7, 7));
	await expect(toggle).toBeEnabled();
	await toggle.click();
	const picker = page.locator('em-emoji-picker');
	await expect(picker).toBeVisible();
	await expect(toggle).toHaveAttribute('aria-expanded', 'true');
	const fieldBounds = await form.locator('.chat-composer-field').boundingBox();
	const pickerBounds = await picker.boundingBox();
	expect(pickerBounds!.y).toBeGreaterThan(fieldBounds!.y + fieldBounds!.height);
	expect(pickerBounds!.width).toBeLessThanOrEqual(320);
	await expect(picker.locator('input[placeholder="Пошук"]')).toBeVisible();
	await expect(picker.locator('button[aria-label="Смайли та люди"]')).toBeVisible();
	await expect(picker.locator('button[aria-label="Прапори"]')).toBeVisible();
	const foodCategory = picker.locator('button[aria-label="Їжа та напої"]');
	const emojiScroll = picker.locator('.scroll');
	const initialEmojiScrollTop = await emojiScroll.evaluate((element) => (element as HTMLElement).scrollTop);
	await foodCategory.click();
	await expect.poll(() => emojiScroll.evaluate((element) => (element as HTMLElement).scrollTop)).toBeGreaterThan(initialEmojiScrollTop);
	await expect.poll(() => foodCategory.getAttribute('aria-selected')).toBe('true');
	await emojiScroll.hover();
	const categoryScrollTop = await emojiScroll.evaluate((element) => (element as HTMLElement).scrollTop);
	await page.mouse.wheel(0, 260);
	await expect.poll(() => emojiScroll.evaluate((element) => (element as HTMLElement).scrollTop)).toBeGreaterThan(categoryScrollTop);
	await emojiScroll.evaluate((element) => ((element as HTMLElement).scrollTop = 0));
	await picker.locator('button[aria-label="😀"]').first().click();
	await expect(input).toHaveValue('Привіт 😀світе');
	await expect(toggle).toHaveAttribute('aria-expanded', 'false');
	await toggle.click();
	await expect(picker).toBeVisible();
	await page.keyboard.press('Escape');
	await expect(picker).toBeHidden();
	await expect(form).toBeVisible();
	await toggle.click();
	await expect(picker).toBeVisible();
	await form.getByRole('button', { name: 'ME', exact: true }).click();
	await expect(picker).toBeHidden();
	await expect(form).toHaveAttribute('data-chat-type', 'me');
});

test('налаштування користувача проходять через спільний сервіс і керують поведінкою чату', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const hudBackgroundSwitch = page.getByRole('switch', { name: 'Прозорі підкладки HUD' });
	await expect(hudBackgroundSwitch).toHaveAttribute('aria-checked', 'true');
	await hudBackgroundSwitch.click();
	await expect(hudBackgroundSwitch).toHaveAttribute('aria-checked', 'false');
	expect(
		await page.evaluate(() => (window as unknown as { nuiRequests: { endpoint: string; payload: Record<string, unknown> }[] }).nuiRequests),
	).toEqual(
		expect.arrayContaining([
			expect.objectContaining({
				endpoint: 'player-setting-update',
				payload: expect.objectContaining({ settingName: 'hudPanelBackgroundEnabled', value: false }),
			}),
		]),
	);
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-persistent-info-panel')).toHaveAttribute('data-panel-background-enabled', 'false');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const autoCloseSwitch = page.getByRole('switch', { name: 'Автоматично закривати форму чату після надсилання' });
	await expect(autoCloseSwitch).toHaveAttribute('aria-checked', 'false');
	await autoCloseSwitch.click();
	await expect(autoCloseSwitch).toHaveAttribute('aria-checked', 'true');
	expect(
		await page.evaluate(() => (window as unknown as { nuiRequests: { endpoint: string; payload: Record<string, unknown> }[] }).nuiRequests),
	).toEqual(
		expect.arrayContaining([
			expect.objectContaining({
				endpoint: 'player-setting-update',
				payload: expect.objectContaining({ settingName: 'chatAutoCloseAfterSend', value: true }),
			}),
		]),
	);
	await page.keyboard.press('Escape');

	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await input.fill('Форма закрилася після підтвердження');
	await input.press('Enter');
	const acceptedMessage = page.locator('[data-chat-history] .chat-message').filter({ hasText: 'Форма закрилася після підтвердження' });
	await expect(acceptedMessage).toHaveAttribute('data-delivery', 'accepted');
	await expect(input).toHaveCount(0);

	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(autoCloseSwitch).toHaveAttribute('aria-checked', 'true');
	await page.keyboard.press('Escape');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await page.evaluate(() => {
		(window as unknown as { failNextChatSend: boolean }).failNextChatSend = true;
	});
	const failedInput = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await failedInput.fill('Помилка не закриває форму');
	await failedInput.press('Enter');
	await expect(page.locator('.chat-composer')).toHaveClass(/chat-composer--error/);
	await expect(failedInput).toBeVisible();
	await page.keyboard.press('Escape');

	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await autoCloseSwitch.click();
	await expect(autoCloseSwitch).toHaveAttribute('aria-checked', 'false');
	expect(
		await page.evaluate(() => (window as unknown as { nuiRequests: { endpoint: string; payload: Record<string, unknown> }[] }).nuiRequests),
	).toEqual(
		expect.arrayContaining([
			expect.objectContaining({
				endpoint: 'player-setting-update',
				payload: expect.objectContaining({ settingName: 'chatAutoCloseAfterSend', value: false }),
			}),
		]),
	);
	await page.keyboard.press('Escape');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const persistentInput = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await persistentInput.fill('Форма лишилася відкрита');
	await persistentInput.press('Enter');
	const persistentMessage = page.locator('[data-chat-history] .chat-message').filter({ hasText: 'Форма лишилася відкрита' });
	await expect(persistentMessage).toHaveAttribute('data-delivery', 'accepted');
	await expect(persistentInput).toBeVisible();
});

test('історія чату має стабільне компонування, серверне підтвердження, обмеження у 5000 повідомлень і коректне фокусування', async ({
	page,
}) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	const history = page.locator('[data-chat-history]');
	await page.evaluate(() => Object.assign(window, { __chatHistoryNode: document.querySelector('[data-chat-history]') }));
	const historyWasRemounted = () =>
		page.evaluate(
			() => (window as unknown as { __chatHistoryNode: Element }).__chatHistoryNode !== document.querySelector('[data-chat-history]'),
		);
	await expect(history).toHaveCount(1);
	const historyWidth = await history.evaluate((element) => element.getBoundingClientRect().width);
	const chatWidth = await page.locator('.chat-hud').evaluate((element) => element.getBoundingClientRect().width);
	expect(Math.abs(historyWidth - chatWidth)).toBeLessThanOrEqual(1);
	const messageRailTints = new Set<string>();
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	expect(await historyWasRemounted()).toBe(false);
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await expect(input).toBeFocused();
	await input.fill('Текст IC');
	await input.press('Enter');
	const icMessage = history.locator('article').last();
	await expect(icMessage).toHaveAttribute('data-chat-type', 'ic');
	await expect(icMessage).toHaveAttribute('data-delivery', 'accepted');
	await expect(icMessage.locator('.chat-message-content')).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.38)');
	const icRailAppearance = await icMessage.locator('.chat-message-type-rail').evaluate((element) => ({
		background: getComputedStyle(element).backgroundColor,
		tint: getComputedStyle(element).backgroundImage,
	}));
	expect(icRailAppearance.background).not.toBe('rgba(0, 0, 0, 0)');
	expect(icRailAppearance.tint).not.toBe('none');
	messageRailTints.add(icRailAppearance.tint);
	await expect(icMessage).toHaveCSS('border-left-color', 'rgba(113, 128, 150, 0.88)');
	for (const example of [
		{
			type: 'ME',
			input: '  Відкриває двері!?  ',
			expected: 'відкриває двері.',
			border: 'rgba(177, 125, 158, 0.88)',
		},
		{
			type: 'DO',
			input: 'двері відчинені',
			expected: 'Двері відчинені.',
			border: 'rgba(112, 169, 198, 0.88)',
		},
		{
			type: 'TRY',
			input: 'Підіймає предмет...',
			expected: 'підіймає предмет.',
			border: 'rgba(100, 169, 157, 0.88)',
		},
	]) {
		await page.getByRole('button', { name: example.type }).click();
		await page.evaluate((text) => {
			(window as unknown as { nextChatCanonicalText?: string }).nextChatCanonicalText = text;
			if (text.startsWith('відкриває')) (window as unknown as { delayNextChatSendMs: number }).delayNextChatSendMs = 1200;
		}, example.expected);
		await input.fill(example.input);
		const pressingEnter = input.press('Enter');
		if (example.type === 'ME') {
			const optimistic = history.locator('[data-delivery="pending"]');
			await expect(optimistic).toHaveCount(1);
			expect(await optimistic.locator('p span').textContent()).toBe(example.input);
			const pendingLayout = await optimistic.evaluate((element) => {
				const box = (selector: string) => {
					const bounds = element.querySelector(selector)!.getBoundingClientRect();
					return { x: bounds.x, y: bounds.y, width: bounds.width, height: bounds.height };
				};
				return {
					key: element.getAttribute('data-chat-ui-key'),
					height: element.getBoundingClientRect().height,
					time: box('header time'),
					author: box('header strong'),
					id: box('.chat-message-sender-id'),
				};
			});
			await pressingEnter;
			const acceptedLayout = await history
				.locator('article')
				.last()
				.evaluate((element) => {
					const box = (selector: string) => {
						const bounds = element.querySelector(selector)!.getBoundingClientRect();
						return { x: bounds.x, y: bounds.y, width: bounds.width, height: bounds.height };
					};
					return {
						key: element.getAttribute('data-chat-ui-key'),
						height: element.getBoundingClientRect().height,
						time: box('header time'),
						author: box('header strong'),
						id: box('.chat-message-sender-id'),
					};
				});
			expect(acceptedLayout.key).toBe(pendingLayout.key);
			expect(acceptedLayout.height).toBe(pendingLayout.height);
			for (const slot of ['time', 'author', 'id'] as const) {
				expect(acceptedLayout[slot]).toEqual(pendingLayout[slot]);
			}
			await expect(history.locator('[data-delivery="pending"]')).toHaveCount(0);
			await expect(history.locator('article')).toHaveCount(2);
		}
		await pressingEnter;
		const message = history.locator('article').last();
		await expect(message).toContainText(example.expected);
		await expect(message.locator('p')).toHaveCSS('font-size', '20px');
		await expect(message.locator('.chat-message-type-rail span')).toHaveCSS('font-size', '12px');
		await expect(message).toHaveAttribute('data-delivery', 'accepted');
		await expect(message.locator('.chat-message-content')).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.38)');
		const railAppearance = await message.locator('.chat-message-type-rail').evaluate((element) => ({
			background: getComputedStyle(element).backgroundColor,
			tint: getComputedStyle(element).backgroundImage,
		}));
		expect(railAppearance.background).not.toBe('rgba(0, 0, 0, 0)');
		expect(railAppearance.tint).not.toBe('none');
		messageRailTints.add(railAppearance.tint);
		await expect(message).toHaveCSS('border-left-color', example.border);
		if (example.type === 'ME') {
			await expect(history.locator('[data-delivery="pending"]')).toHaveCount(0);
			await expect(history.locator('article')).toHaveCount(2);
		}
		if (example.type === 'DO') await expect(history.locator('article')).toHaveCount(3);
		if (example.type === 'TRY') {
			const tryMessage = message;
			await expect(tryMessage).toContainText('Вдалося');
			await expect(tryMessage.locator('.chat-message-try-result')).toHaveClass(/bg-emerald-400\/15.*text-emerald-200/);
			await expect(tryMessage.locator('header time')).toHaveCSS('font-size', '16px');
			await expect(tryMessage.locator('header strong')).toHaveCSS('font-size', '16px');
			await expect(tryMessage.locator('.chat-message-sender-id')).toHaveCSS('font-size', '16px');
			await expect(tryMessage.locator('.chat-message-try-result')).toHaveCSS('font-size', '16px');
			const headerWidths = await tryMessage.evaluate((element) => ({
				time: element.querySelector('header time')!.getBoundingClientRect().width,
				author: element.querySelector('header strong')!.getBoundingClientRect().width,
				id: element.querySelector('.chat-message-sender-id')!.getBoundingClientRect().width,
				tryResult: element.querySelector('.chat-message-try-result')!.getBoundingClientRect().width,
			}));
			expect(headerWidths.time).toBeLessThan(100);
			expect(headerWidths.author).toBeLessThanOrEqual(144);
			expect(headerWidths.id).toBeLessThan(32);
			expect(headerWidths.tryResult).toBeLessThan(112);
			const headerTextTops = await Promise.all(
				[
					tryMessage.locator('header time span'),
					tryMessage.locator('header strong'),
					tryMessage.locator('.chat-message-sender-id'),
					tryMessage.locator('.chat-message-try-result span'),
				].map((text) => text.evaluate((element) => element.getBoundingClientRect().top)),
			);
			expect(Math.max(...headerTextTops) - Math.min(...headerTextTops)).toBeLessThanOrEqual(1);
		}
		if (example.type === 'ME') {
			await expect(message).toHaveCSS('border-top-left-radius', '12px');
			await expect(message).toHaveCSS('border-top-width', '0px');
			await expect(message).toHaveCSS('border-right-width', '0px');
			await expect(message).toHaveCSS('border-left-width', '3px');
			await expect(page.locator('.chat-composer')).toHaveCSS('border-top-left-radius', '12px');
			const firstMessage = await history.locator('article').first().boundingBox();
			expect(firstMessage!.y).toBeGreaterThanOrEqual(32);
		}
	}
	await page.getByRole('button', { name: 'OOC' }).click();
	await input.fill('Повідомлення OOC');
	await input.press('Enter');
	const oocMessage = history.locator('article').last();
	await expect(oocMessage).toHaveAttribute('data-chat-type', 'ooc');
	const senderId = oocMessage.locator('.chat-message-sender-id');
	await expect(senderId).toHaveText('#1');
	await expect(senderId).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	const oocRailAppearance = await oocMessage.locator('.chat-message-type-rail').evaluate((element) => ({
		background: getComputedStyle(element).backgroundColor,
		tint: getComputedStyle(element).backgroundImage,
	}));
	const oocContentAppearance = await oocMessage.locator('.chat-message-content').evaluate((element) => ({
		background: getComputedStyle(element).backgroundColor,
		tint: getComputedStyle(element).backgroundImage,
	}));
	expect(oocRailAppearance.background).not.toBe('rgba(0, 0, 0, 0)');
	expect(oocRailAppearance.tint).not.toBe('none');
	expect(oocContentAppearance).toEqual(oocRailAppearance);
	messageRailTints.add(oocRailAppearance.tint);
	await expect(oocMessage).toHaveCSS('border-left-color', 'rgba(146, 150, 168, 0.88)');
	await expect(oocMessage).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await expect(oocMessage).toHaveCSS('border-top-width', '0px');
	await expect(oocMessage).toHaveCSS('border-right-width', '0px');
	await expect(oocMessage).toHaveCSS('border-left-width', '3px');
	expect(messageRailTints.size).toBe(5);
	const originalViewport = page.viewportSize()!;
	await page.setViewportSize({ width: 1600, height: 1200 });
	for (const backdrop of [
		{ name: 'dark', background: 'linear-gradient(135deg, #07111f 0%, #1b2b3c 52%, #05070c 100%)' },
		{ name: 'light', background: 'linear-gradient(135deg, #d3dce7 0%, #aab6c5 48%, #e4d1b8 100%)' },
	]) {
		await page.evaluate((background) => {
			document.documentElement.style.background = background;
			document.body.style.background = background;
		}, backdrop.background);
		await page.screenshot({ path: `/tmp/volia-chat-messages-${backdrop.name}.png` });
	}
	await page.setViewportSize(originalViewport);
	await page.getByRole('button', { name: 'TRY' }).click();
	await page.evaluate(() => {
		const state = window as unknown as { failNextTry: boolean; nextChatCanonicalText: string };
		state.failNextTry = true;
		state.nextChatCanonicalText = 'спроба не вдалася.';
	});
	await input.fill('Спроба не вдалася');
	await input.press('Enter');
	const failedTryMessage = history.locator('article').last();
	const failedTryResult = failedTryMessage.locator('.chat-message-try-result');
	await expect(failedTryResult).toContainText('Не вдалося');
	await expect(failedTryResult).toHaveClass(/bg-rose-400\/15.*text-rose-200/);
	await expect(failedTryMessage).toHaveCSS('border-left-color', 'rgba(100, 169, 157, 0.88)');
	expect(await historyWasRemounted()).toBe(false);
	await sendChat(
		page,
		Array.from({ length: 103 }, (_, index) => ({
			messageId: `bulk:${index + 1}`,
			sequence: index + 7,
			serverTime: '12:01:00',
			type: 'ic',
			text: `повідомлення ${index}.`,
			author: { displayName: 'Тестовий гравець', playerId: 1 },
			metadata: {},
		})),
	);
	await page.evaluate(() => Object.assign(window, { chatSequence: 109 }));
	await expect(history).toHaveAttribute('data-chat-history-count', '109');
	await expect.poll(() => history.locator('article').count()).toBeLessThan(80);
	expect(await historyWasRemounted()).toBe(false);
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
	await input.fill('Довге повідомлення '.repeat(25));
	await input.press('Enter');
	await expect(input).toHaveValue('');
	const composerBox = await page.locator('.chat-composer').boundingBox();
	const fullMessageBox = await history.locator('article').last().boundingBox();
	expect(Math.abs(composerBox!.width - fullMessageBox!.width)).toBeLessThanOrEqual(10);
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
	expect(await history.evaluate((element) => getComputedStyle(element).pointerEvents)).toBe('auto');
	const initialScroll = await history.evaluate((element) => ({
		top: element.scrollTop,
		maximum: element.scrollHeight - element.clientHeight,
	}));
	expect(initialScroll.maximum - initialScroll.top).toBeLessThanOrEqual(1);
	await manuallyScroll(page, 'PageUp');
	await expect.poll(() => history.evaluate((element) => element.scrollTop)).toBeLessThan(initialScroll.top - 10);
	const latest = page.getByRole('button', { name: 'До останніх повідомлень' });
	await expect(latest).toBeVisible();
	await expect(latest).toBeEnabled();
	await expect.poll(() => latest.evaluate((element) => getComputedStyle(element).backgroundColor)).not.toBe('rgba(0, 0, 0, 0)');
	await expect.poll(() => latest.evaluate((element) => getComputedStyle(element).color)).toBe('rgb(100, 169, 157)');
	await manuallyScroll(page, 'End');
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);
	await expect(latest).toBeDisabled();
	await expect(latest).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await manuallyScroll(page, 'Home');
	await expect(latest).toBeVisible();
	await expect(latest).toBeEnabled();
	await latest.click();
	await expect(latest).toBeDisabled();
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(20);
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

test('чат прокручується вниз лише за вибором гравця та зберігає прив’язку до історії', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const history = page.locator('[data-chat-history]');
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await sendChat(
		page,
		Array.from({ length: 32 }, (_, index) => ({
			messageId: `initial:${index + 1}`,
			sequence: index + 1,
			serverTime: '12:00:00',
			type: 'ic',
			text: `Початкове повідомлення ${index}.`,
			author: { displayName: 'Тестовий гравець', playerId: 1 },
			metadata: {},
		})),
	);
	await expect(history).toHaveAttribute('data-chat-history-count', '32');
	await expect(history).toBeVisible();
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(20);
	await manuallyScroll(page, 'Home');
	await expect.poll(() => history.evaluate((element) => element.scrollTop)).toBe(0);
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	const latest = page.locator('.chat-scroll-latest');
	await expect(latest).toBeEnabled();
	const liveAnchor = await history.evaluate((element) => {
		const viewport = element.getBoundingClientRect();
		const row = Array.from(element.querySelectorAll<HTMLElement>('[data-chat-message-id]')).find((entry) => {
			const bounds = entry.getBoundingClientRect();
			return bounds.bottom > viewport.top && bounds.top < viewport.bottom;
		});
		return { id: row!.dataset.chatMessageId, top: row!.getBoundingClientRect().top };
	});
	const liveMessages = [0, 1, 2].map((index) => ({
		messageId: `remote:${index}`,
		sequence: 1000 + index,
		serverTime: '12:30:00',
		type: 'ic',
		text: `Нове повідомлення ${index}`,
		author: { displayName: 'Інший гравець', playerId: index + 2 },
		metadata: {},
	}));
	for (const message of liveMessages) await sendChat(page, message);
	await expect(history).toHaveAttribute('data-chat-history-count', '35');
	await expect(history).toHaveAttribute('data-new-message-count', '3');
	const liveAnchorRow = history.locator(`[data-chat-message-id="${liveAnchor.id}"]`);
	await expect.poll(() => liveAnchorRow.evaluate((element) => element.getBoundingClientRect().top)).toBeCloseTo(liveAnchor.top, 0);
	await expect(latest).toHaveAttribute('aria-label', 'До останніх повідомлень, нових: 3');
	const tryStatus = {
		messageId: 'remote:try',
		sequence: 1003,
		serverTime: '12:30:01',
		type: 'try',
		text: 'Пробує відчинити двері.',
		author: { displayName: 'Інший гравець', playerId: 5 },
		metadata: { result: 'success' },
	};
	await sendChat(page, tryStatus);
	await expect(history).toHaveAttribute('data-chat-history-count', '36');
	await expect(latest).toHaveAttribute('aria-label', 'До останніх повідомлень, нових: 4');
	await sendChat(page, { ...tryStatus, metadata: { result: 'failure' } });
	await expect(history).toHaveAttribute('data-new-message-count', '4');
	await expect.poll(() => liveAnchorRow.evaluate((element) => element.getBoundingClientRect().top)).toBeCloseTo(liveAnchor.top, 0);
	await expect(latest).toHaveAttribute('aria-label', 'До останніх повідомлень, нових: 4');

	const visibleAnchor = await history.evaluate((element) => {
		const viewport = element.getBoundingClientRect();
		const row = Array.from(element.querySelectorAll<HTMLElement>('[data-chat-message-id]')).find((entry) => {
			const bounds = entry.getBoundingClientRect();
			return bounds.bottom > viewport.top && bounds.top < viewport.bottom;
		});
		return { id: row!.dataset.chatMessageId, top: row!.getBoundingClientRect().top };
	});
	await sendChat(page, [
		{
			messageId: 'older:0',
			sequence: 0,
			serverTime: '12:00:00',
			type: 'ic',
			text: 'Старіше повідомлення з довгим текстом. '.repeat(10),
			author: { displayName: 'Гравець', playerId: 9 },
			metadata: {},
		},
	]);
	await expect(history.locator('[data-chat-message-id="older:0"]')).toBeAttached();
	const restoredAnchor = history.locator(`[data-chat-message-id="${visibleAnchor.id}"]`);
	await expect(restoredAnchor).toBeAttached();
	await expect.poll(() => restoredAnchor.evaluate((element) => element.getBoundingClientRect().top)).toBeCloseTo(visibleAnchor.top, 0);
	await expect(latest).toHaveAttribute('aria-label', 'До останніх повідомлень, нових: 4');

	await latest.click();
	await expect(latest).toBeDisabled();
	await expect(history).toContainText('Не вдалося');
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);
	await sendChat(page, { ...liveMessages[2]!, messageId: 'remote:latest', sequence: 1004, text: 'Надійшло внизу' });
	await expect(history).toContainText('Надійшло внизу');
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);

	await manuallyScroll(page, 'PageUp');
	await expect(latest).toBeEnabled();
	const beforeClose = await history.evaluate((element) => element.scrollTop);
	await input.press('Escape');
	await expect(input).toHaveCount(0);
	await sendChat(page, { ...liveMessages[0]!, messageId: 'remote:closed', sequence: 1005, text: 'Поки чат закритий' });
	await expect.poll(() => history.evaluate((element, expected) => Math.abs(element.scrollTop - expected), beforeClose)).toBeLessThan(5);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(input).toBeFocused();
	await expect.poll(() => history.evaluate((element, expected) => Math.abs(element.scrollTop - expected), beforeClose)).toBeLessThan(5);
	await expect(latest).toBeEnabled();

	await latest.click();
	await input.press('Escape');
	await sendChat(page, { ...liveMessages[0]!, messageId: 'remote:gameplay', sequence: 1006, text: 'У режимі гри' });
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);
});

test('чат віртуалізує історію з 5000 повідомлень, ізолює персонажів і зберігає ручну позицію прокручування', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const history = page.locator('[data-chat-history]');
	await page.evaluate(() => {
		const messages = Array.from({ length: 5000 }, (_, index) => ({
			messageId: `bulk:${index + 1}`,
			sequence: index + 1,
			serverTime: '12:34:56',
			type: 'ic',
			text: index % 17 === 0 ? `Довге повідомлення ${index}. `.repeat(12) : `Історія ${index}`,
			author: { playerId: index % 40, displayName: `Гравець ${index % 40}` },
			metadata: {},
		}));
		window.postMessage(
			{
				type: 'chat:message',
				payload: { recipientCharacterId: 'character-1', serverSessionId: 'test-session', history: true, messages },
			},
			'*',
		);
	});
	await expect(history).toHaveAttribute('data-chat-history-count', '5000');
	await expect.poll(() => history.locator('.chat-message').count()).toBeLessThan(80);
	await expect(history).toBeVisible();
	await manuallyScroll(page, 'Home');
	await expect(page.locator('.chat-scroll-latest')).toBeEnabled();
	const beforeIncoming = await history.evaluate((element) => element.scrollTop);
	await sendChat(page, {
		messageId: 'bulk:5001',
		sequence: 5001,
		serverTime: '12:35:00',
		type: 'ic',
		text: 'Нове, поки користувач переглядає історію',
		author: { playerId: 11, displayName: 'Гравець 11' },
		metadata: {},
	});
	await expect(history).toHaveAttribute('data-new-message-count', '1');
	await expect.poll(() => history.evaluate((element, expected) => Math.abs(element.scrollTop - expected), beforeIncoming)).toBeLessThan(1);
	await expect.poll(() => history.locator('.chat-message').count()).toBeLessThan(80);
	await page.locator('.chat-scroll-latest').click();
	await expect(page.locator('.chat-scroll-latest')).toBeDisabled();
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);

	await send(page, 'chat:context', { characterId: 'character-2', serverSessionId: 'test-session' });
	await expect(history).toHaveAttribute('data-chat-history-count', '0');
	await sendChat(page, {
		messageId: 'stale:5002',
		sequence: 5002,
		serverTime: '12:35:01',
		type: 'ic',
		text: 'Застаріле повідомлення попереднього персонажа',
		author: { playerId: 1, displayName: 'Старий персонаж' },
		metadata: {},
	});
	await expect(history).not.toContainText('Застаріле повідомлення попереднього персонажа');
	await send(page, 'chat:message', {
		recipientCharacterId: 'character-2',
		serverSessionId: 'test-session',
		message: {
			messageId: 'new-character:1',
			sequence: 1,
			serverTime: '12:35:02',
			type: 'ic',
			text: 'Історія нового персонажа',
			author: { playerId: 1, displayName: 'Новий персонаж' },
			metadata: {},
		},
	});
	await expect(history).toContainText('Історія нового персонажа');
});

test('меню OOC працює окремо, зберігає глобальну шапку й закривається клавішею Escape', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	const infoPanel = page.locator('.ui-persistent-info-panel');
	await expect(infoPanel).toHaveAttribute('data-panel-background-enabled', 'true');
	await expect(infoPanel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.38)');
	await expect(infoPanel).toHaveCSS('border-radius', '16px');
	await expect(infoPanel).toHaveCSS('overflow', 'hidden');
	await expect(infoPanel).toHaveCSS('text-shadow', 'none');
	await expect(infoPanel).toHaveCSS('backdrop-filter', 'none');
	await expect(infoPanel.locator('iconify-icon').first()).toHaveCSS('filter', 'none');
	await send(page, 'ui:hud', {
		visible: true,
		time: '19:38',
		date: 'Чт 22.10.2026',
		playerId: 1,
		onlineCount: 1,
		airAlert: { status: 'RED', title: 'ПОВІТРЯНА ТРИВОГА', subtitle: 'Прямуйте в укриття', icon: 'lucide:triangle-alert' },
	});
	const redAlert = page.locator('.ui-air-alert-pulse-red');
	await expect(redAlert).toBeVisible();
	expect(await redAlert.locator('iconify-icon').evaluate((icon) => getComputedStyle(icon).filter)).toContain('drop-shadow');
	const separated = await page.evaluate(() => {
		const alert = document.querySelector('.ui-air-alert-pulse-red')!.getBoundingClientRect();
		const info = document.querySelector('.ui-persistent-info-panel')!.getBoundingClientRect();
		return info.left - alert.right;
	});
	expect(separated).toBeGreaterThan(30);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(page.locator('#hud-layer')).toBeVisible();
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.getByRole('textbox', { name: 'Текст повідомлення' })).toHaveCount(0);
	await expect(page.locator('#hud-layer')).toBeHidden();
	await expect(page.getByRole('tab', { name: 'Налаштування' })).toBeFocused();
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	const panelBackgroundSwitch = page.getByRole('switch', { name: 'Прозорі підкладки HUD' });
	await expect(panelBackgroundSwitch).toHaveAttribute('aria-checked', 'true');
	await panelBackgroundSwitch.click();
	await expect(panelBackgroundSwitch).toHaveAttribute('aria-checked', 'false');
	await expect(infoPanel).toHaveAttribute('data-panel-background-enabled', 'false');
	await page.getByRole('tab', { name: 'Допомога' }).click();
	await expect(page.getByRole('tabpanel', { name: 'Допомога' })).toBeVisible();
	await page.keyboard.press('Escape');
	await expect(page.locator('.ui-game-menu')).toHaveCount(0);
	await expect(page.locator('#hud-layer')).toBeVisible();
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	await expect(infoPanel).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const reopenedSwitch = page.getByRole('switch', { name: 'Прозорі підкладки HUD' });
	await expect(reopenedSwitch).toHaveAttribute('aria-checked', 'false');
	await reopenedSwitch.click();
	await page.keyboard.press('Escape');
	await expect(infoPanel).toHaveAttribute('data-panel-background-enabled', 'true');
	await expect(infoPanel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.38)');
	const savedHudSettings = await page.evaluate(() =>
		(window as unknown as { nuiRequests: { endpoint: string; payload: Record<string, unknown> }[] }).nuiRequests
			.filter((request) => request.endpoint === 'player-setting-update')
			.map((request) => ({ name: request.payload.settingName, value: request.payload.value })),
	);
	expect(savedHudSettings).toEqual([
		{ name: 'hudPanelBackgroundEnabled', value: false },
		{ name: 'hudPanelBackgroundEnabled', value: true },
	]);
	expect(errors).toEqual([]);
});

test('заголовок вибору персонажа збігається за висотою та скляним стилем із постійною інформаційною панеллю', async ({ page }) => {
	await game(page);
	await send(
		page,
		'ui:screen',
		{ id: 'character-selection', data: { characters: [], selectedCharacterId: null } },
		{ visible: true, revision: 2 },
	);
	const titlePanel = page.locator('.ui-page-title-panel');
	const infoPanel = page.locator('.ui-persistent-info-panel');
	await expect(titlePanel).toBeVisible();
	await expect(titlePanel.locator('h1')).toHaveText('ВИБІР ПЕРСОНАЖА');
	await expect(titlePanel.locator('h1')).toHaveCSS('font-size', '42px');
	await expect(titlePanel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.38)');
	await expect(titlePanel).toHaveCSS('border-radius', '16px');
	await expect(titlePanel).toHaveCSS('padding-left', '12px');
	await expect(titlePanel).toHaveCSS('align-items', 'center');
	const panelHeights = await page.evaluate(() => ({
		title: document.querySelector('.ui-page-title-panel')!.getBoundingClientRect().height,
		info: document.querySelector('.ui-persistent-info-panel')!.getBoundingClientRect().height,
	}));
	expect(Math.abs(panelHeights.title - panelHeights.info)).toBeLessThanOrEqual(1);
});

test('перехід між екранами закриває накладки, а після паузи HUD знову з’являється', async ({ page }) => {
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
	test(`HUD уміщується в області перегляду шириною ${width} пікселів`, async ({ page }) => {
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

test('модуль ініціалізується один раз, очищує підписки та підтримує незалежну заміну', async ({ page }) => {
	await game(page);
	const result = await page.evaluate(async () => {
		// Перевіряємо реєстр застосунку окремо від уже змонтованого екземпляра.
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

test('застарілі версії екрана не замінюють поточний екран', async ({ page }) => {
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

test('про некоректний стан екрана повідомляє лише централізований toast', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'game', data: ['invalid'] }, { visible: true, revision: 2 });
	await expect(page.locator('[role="alert"]')).toContainText('Дані екрана мають бути об’єктом.');
	await expect(page.locator('#active-screen')).not.toContainText('Не вдалося відкрити інтерфейс:');
	await expect(page.getByRole('button', { name: 'Спробувати знову' })).toBeVisible();
});

test('помилки дій NUI потрапляють до централізованої черги сповіщень', async ({ page }) => {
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

test('окремий попередній перегляд використовує прив’язки контракту й надсилає повідомлення без FiveM', async ({ page }) => {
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

test('Tab і Shift+Tab залишають фокус у відкритій поверхні OOC', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.getByRole('tab', { name: 'Налаштування' })).toBeFocused();
	for (const key of ['Tab', 'Shift+Tab'])
		for (let index = 0; index < 12; index++) {
			await page.keyboard.press(key);
			expect(await page.evaluate(() => Boolean(document.activeElement?.closest('.ui-game-menu')))).toBe(true);
		}
});

test('відхилений стартовий контракт показується як toast і відновлюється через його дію', async ({ page }) => {
	await page.addInitScript(() => Object.assign(window, { rejectReady: true }));
	await game(page, false);
	await expect(page.locator('[role="alert"]')).toContainText('Не вдалося відкрити інтерфейс:');
	await expect(page.locator('#active-screen')).not.toContainText('Не вдалося відкрити інтерфейс:');
	await page.evaluate(() => Object.assign(window, { rejectReady: false }));
	await page.getByRole('button', { name: 'Спробувати знову' }).click();
	await expect(page.locator('#persistent-hud-layer')).toBeVisible();
	await expect(page.getByRole('button', { name: 'Спробувати знову' })).toHaveCount(0);
});

test('пізні підтверджені результати використовують централізований зворотний зв’язок лише один раз', async ({ page }) => {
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
			if (!success.ok) throw new Error('Очікувався підтверджений сервером успіх');
			outcome = { ok: false, error: 'Відмова сервера' };
			const rejection = await nui!.post('air-alert-location-select', { locationId: 2 });
			if (rejection.ok) throw new Error('Очікувалася підтверджена сервером відмова');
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

test('коренева інформація зберігається під час переходів між сторінками та OOC без повторного монтування', async ({ page }) => {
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

test('закриття сторінки скасовує її запит, навіть якщо контролер передав інший сигнал', async ({ page }) => {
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

test('панелі редактора залишають місце для глобальної інформації на вузьких екранах', async ({ page }) => {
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
					titlePanel: document.querySelector('.ui-page-title-panel')!.getBoundingClientRect().toJSON(),
				}));
				expect(alignment.panel.x).toBe(alignment.titlePanel.x);
				expect(alignment.panel.top).toBeLessThan(144);
				expect(alignment.panel.top).toBeGreaterThan(alignment.titlePanel.bottom);
			}
			if (screen.id === 'character-creation' && [800, 1920].includes(width))
				await page.screenshot({ path: `/tmp/volia-root-creation-${width}.png` });
		}
	}
});

test('заголовок сторінки узгоджений із глобальною інформацією, а типи toast мають різні акценти', async ({ page }) => {
	await game(page);
	await send(page, 'ui:screen', { id: 'character-selection', data: { characters: [] } }, { visible: true, revision: 2 });
	const heading = page.getByRole('heading', { name: 'ВИБІР ПЕРСОНАЖА', exact: true });
	await expect(heading).toBeVisible();
	const layout = await page.evaluate(() => {
		const title = document.querySelector('header h1')!;
		const titlePanel = document.querySelector('.ui-page-title-panel')!.getBoundingClientRect();
		const info = document.querySelector('#persistent-hud-layer section')!.getBoundingClientRect();
		const box = title.getBoundingClientRect();
		return {
			left: titlePanel.left,
			top: titlePanel.top,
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
