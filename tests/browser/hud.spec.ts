import { writeFile } from 'node:fs/promises';
import chatContract from '../../txData/server/resources/volia/shared/player/chat-message-types.json';
import type { UiModuleContext } from '../../src/UI/core/ui-module';
import { test, expect, type Page } from '@playwright/test';
const send = (page: Page, type: string, payload?: unknown, extra: object = {}) =>
	page.evaluate((value) => window.postMessage(value, '*'), { type, payload, ...extra });
const hudGap = (page: Page) => page.locator('[data-hud-region="radar-top"]').evaluate((el) => parseFloat(getComputedStyle(el).gap));
async function game(page: Page, waitForHud = true) {
	await page.addInitScript(() => {
		Object.assign(window, {
			GetParentResourceName: () => 'volia-test',
			nuiRequests: [],
			failNextNuiRequest: false,
			failNextChatSend: false,
			nextChatSendError: undefined as string | undefined,
			failNextTry: false,
			failNextChatRollback: false,
			delayNextChatRollbackMs: 0,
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
			if (endpoint === 'ui-operation-clock') return Response.json({ ok: true, epochMs: Date.now() });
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
					nextChatSendError?: string;
					unknownNextChatSend?: boolean;
					delayNextChatSendMs: number;
				};
				if (testState.failNextChatSend) {
					testState.failNextChatSend = false;
					const error = testState.nextChatSendError ?? 'Тестова помилка чату';
					testState.nextChatSendError = undefined;
					return new Response(JSON.stringify({ ok: false, error }), {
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
					canRollback: true,
					rollbackRemainingMs: 60_000,
					rollbackStatus: 'active',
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
			if (endpoint === 'chat-rollback') {
				const testState = window as unknown as { failNextChatRollback: boolean; delayNextChatRollbackMs: number };
				if (testState.failNextChatRollback) {
					testState.failNextChatRollback = false;
					return new Response(JSON.stringify({ ok: false, error: 'Час для відкату минув.' }), {
						headers: { 'Content-Type': 'application/json' },
					});
				}
				if (testState.delayNextChatRollbackMs > 0) {
					const delay = testState.delayNextChatRollbackMs;
					testState.delayNextChatRollbackMs = 0;
					await new Promise((resolve) => setTimeout(resolve, delay));
				}
				return new Response(
					JSON.stringify({
						ok: true,
						requestId: payload.__operation.id,
						characterId: payload.characterId,
						serverSessionId: payload.serverSessionId,
						messageId: payload.messageId,
						rolledBackAt: Date.now(),
					}),
					{ headers: { 'Content-Type': 'application/json' } },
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

const withRollbackDefaults = (value: unknown) => {
	const message = value as Record<string, unknown>;
	return {
		...message,
		canRollback: typeof message.canRollback === 'boolean' ? message.canRollback : false,
		rollbackRemainingMs: typeof message.rollbackRemainingMs === 'number' ? message.rollbackRemainingMs : 0,
		rollbackStatus: typeof message.rollbackStatus === 'string' ? message.rollbackStatus : 'active',
	};
};

const sendChat = (page: Page, value: unknown) =>
	send(page, 'chat:message', {
		recipientCharacterId: 'character-1',
		serverSessionId: 'test-session',
		...(Array.isArray(value)
			? {
					history: true,
					messages: value.map((entry) => withRollbackDefaults(entry)),
				}
			: {
					message: withRollbackDefaults(value),
				}),
	});

test('HUD показує серверне обмеження мікрофона без увімкнення рації', async ({ page }) => {
	await game(page);
	const communication = page.locator('[role="group"][aria-label="Голосовий чат"]');
	const microphone = communication.locator(':scope > div').nth(0);
	const voice = {
		enabled: true,
		connected: true,
		talking: true,
		canTransmit: true,
		canReceive: true,
		muted: false,
		deaf: false,
		routes: [
			{
				id: 'proximity',
				kind: 'proximity',
				label: 'Голос поруч',
				connected: true,
				canTransmit: true,
				canReceive: true,
				muted: false,
				deaf: false,
				reasons: [],
			},
		],
	};
	await send(page, 'ui:hud', { visible: true, voice });
	await expect(microphone).toHaveAttribute('aria-label', 'Голосовий чат активний: мікрофон передає звук');
	await send(page, 'ui:hud', { visible: true, voiceActive: true, voice: { ...voice, muted: true, canTransmit: false } });
	await expect(microphone).toHaveAttribute('aria-label', 'Мікрофон вимкнено: передавання голосу обмежено');
	await expect(microphone.locator('iconify-icon')).toHaveAttribute('icon', 'lucide:mic-off');
	await expect(communication.locator('iconify-icon[icon="lucide:radio-tower"]')).toHaveCount(0);
	await send(page, 'ui:hud', { visible: true, voice: { ...voice, enabled: false, connected: false } });
	await expect(microphone).toHaveAttribute('aria-label', 'Голосовий зв’язок не підключено');
});

test('потреби біля радара, а зв’язок у шапці на різних співвідношеннях сторін', async ({ page }) => {
	await game(page);
	const rail = page.locator('[data-hud-region="radar-right"]');
	await expect(rail).toBeVisible();
	await expect(rail).toContainText('--%');
	const needsGroup = rail.locator('[role="group"][aria-label="Вода та їжа"]');
	const communicationGroup = page.locator('.ui-persistent-header').locator('[role="group"][aria-label="Голосовий чат"]');
	await expect(needsGroup).toHaveCount(1);
	await expect(communicationGroup).toHaveCount(1);
	await expect(needsGroup.locator(':scope > div')).toHaveCount(2);
	await expect(communicationGroup.locator(':scope > div')).toHaveCount(1);
	await expect(needsGroup.locator(':scope > div').nth(0)).toHaveAttribute('aria-label', 'Вода: дані поки недоступні');
	await expect(needsGroup.locator(':scope > div').nth(1)).toHaveAttribute('aria-label', 'Їжа: дані поки недоступні');
	const voiceStatus = communicationGroup.locator(':scope > div').nth(0);
	await expect(voiceStatus).toHaveAttribute('aria-label', 'Голосовий зв’язок не підключено');
	await expect(voiceStatus.locator('iconify-icon')).toHaveAttribute('icon', 'lucide:mic-off');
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
	expect(panelAppearance.groups).toHaveLength(1);
	expect(new Set(panelAppearance.groups[0].colors).size).toBe(1);
	for (const group of panelAppearance.groups) {
		expect(group.borderWidth).toBe('0px');
		expect(group.shadow).toBe('none');
		expect(group.bounds.width).toBeLessThanOrEqual(56);
	}
	expect(panelAppearance.bounds.height).toBeGreaterThanOrEqual(100);
	const needsBounds = await needsGroup.evaluate((el) => el.getBoundingClientRect().toJSON());
	const communicationBounds = await communicationGroup.evaluate((el) => el.getBoundingClientRect().toJSON());
	expect(needsBounds.bottom).toBeCloseTo(panelAppearance.bounds.bottom, 0);
	const brandBounds = await page.locator('.ui-persistent-header').boundingBox();
	expect(brandBounds).not.toBeNull();
	expect(communicationBounds.top).toBeGreaterThanOrEqual(brandBounds!.y);
	expect(communicationBounds.bottom).toBeLessThanOrEqual(brandBounds!.y + brandBounds!.height);
	expect(communicationBounds.right).toBeLessThanOrEqual(brandBounds!.x + brandBounds!.width);
	const inactiveVoiceColor = await voiceStatus.evaluate((element) => getComputedStyle(element).backgroundColor);
	await send(page, 'ui:hud', { visible: true, time: '01:33', playerId: 1, onlineCount: 2, radarLayout: null, voiceActive: true });
	await expect(voiceStatus).toHaveAttribute('aria-label', 'Голосовий чат активний: мікрофон передає звук');
	await expect(voiceStatus.locator('iconify-icon')).toHaveAttribute('icon', 'lucide:mic');
	await expect.poll(() => voiceStatus.evaluate((element) => getComputedStyle(element).backgroundColor)).not.toBe(inactiveVoiceColor);
	await expect(rail).toBeHidden();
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

	await expect(rail).toBeVisible();
	await expect.poll(() => gapAtViewport(0.191)).toBeCloseTo(await hudGap(page), 0);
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
	await expect(rail).toBeVisible();
});

test('заглушка бодікамера прив’язана над радаром у кожному режимі та показує живий час', async ({ page }) => {
	await game(page);
	const region = page.locator('[data-hud-region="radar-top"]');
	const badge = page.locator('[data-hud-component="bodycam"] > aside');
	await expect(badge).toBeVisible();
	await expect(badge).toHaveAttribute('aria-label', 'Бодікамера: активний запис');
	await expect(badge.locator('strong')).toHaveText(/^\d{2}:\d{2}:\d{2}$/);
	await expect(badge.locator('span').last()).toHaveText(/^від \d{2}\.\d{2}\.\d{4} \d{2}:\d{2}:\d{2}$/);
	await expect.poll(() => badge.locator('strong').innerText(), { timeout: 3500 }).not.toBe('00:00:00');
	const headerSize = await badge.evaluate((element) => {
		const bounds = element.getBoundingClientRect();
		return { width: bounds.width, height: bounds.height };
	});
	expect(headerSize.width).toBeGreaterThan(180);
	expect(headerSize.width).toBeLessThan(400);
	expect(headerSize.height).toBeLessThanOrEqual((await page.locator('.ui-persistent-info-panel').boundingBox())!.height);

	for (const layout of [
		{ left: 0.05, top: 0.7738, right: 0.1906, bottom: 0.95, width: 0.1406, height: 0.1762, mode: 'normal' },
		{ left: 0.05, top: 0.5222, right: 0.2732, bottom: 0.95, width: 0.2232, height: 0.4278, mode: 'expanded' },
		{ left: 0.05, top: 0.5222, right: 0.2732, bottom: 0.95, width: 0.2232, height: 0.4278, mode: 'full' },
		{ left: 0, top: 0.561583334, right: 0.360025, bottom: 1, width: 0.360025, height: 0.438416666, mode: 'expanded' },
	] as const) {
		await send(page, 'ui:hud', { visible: true, radarLayout: layout });
		const bounds = await region.evaluate((element) => element.getBoundingClientRect().toJSON());
		expect(bounds.left).toBeGreaterThanOrEqual(4);
		expect(bounds.left).toBeLessThanOrEqual(Math.max(4, layout.left * page.viewportSize()!.width) + 1);
		expect(bounds.bottom).toBeLessThan(layout.top * page.viewportSize()!.height);
		expect(layout.top * page.viewportSize()!.height - bounds.bottom).toBeCloseTo(await hudGap(page), 0);
		const railBounds = await page
			.locator('[data-hud-region="radar-right"]')
			.evaluate((element) => element.getBoundingClientRect().toJSON());
		expect(railBounds.left - layout.right * page.viewportSize()!.width).toBeCloseTo(await hudGap(page), 0);
		expect(railBounds.bottom).toBeCloseTo(Math.min(layout.bottom * page.viewportSize()!.height, page.viewportSize()!.height - 4), 0);
		if (layout.mode !== 'normal') {
			expect(bounds.top).toBeGreaterThan(page.viewportSize()!.height * 0.3);
			await expect(page.getByRole('group', { name: 'Вода та їжа', exact: true })).toBeVisible();
		} else {
			await expect(page.getByRole('group', { name: 'Вода та їжа', exact: true })).toBeVisible();
		}
	}
	await page.setViewportSize({ width: 1280, height: 720 });
	await send(page, 'ui:hud', {
		visible: true,
		radarLayout: { left: 0.05, top: 0.5222, right: 0.2732, bottom: 0.95, width: 0.2232, height: 0.4278, mode: 'expanded' },
	});
	const compactBounds = await badge.evaluate((element) => element.getBoundingClientRect().toJSON());
	expect(compactBounds.left).toBeGreaterThanOrEqual(0);
	expect(compactBounds.right).toBeLessThanOrEqual(1280);
	expect(compactBounds.bottom).toBeLessThan(0.5222 * 720);
	await page.setViewportSize({ width: 1024, height: 600 });
	const narrowBounds = await badge.evaluate((element) => element.getBoundingClientRect().toJSON());
	expect(narrowBounds.right).toBeLessThanOrEqual(1024);
});

test('централізовані прив’язки радара враховують малі екрани, Safe Zone, режими та приховування', async ({ page }, testInfo) => {
	await game(page);
	const badge = page.locator('[data-hud-component="bodycam"] > aside');
	const rail = page.locator('[data-hud-region="radar-right"]');
	const viewportSizes = [
		{ width: 800, height: 600 },
		{ width: 1024, height: 600 },
		{ width: 1280, height: 720 },
		{ width: 1280, height: 800 },
		{ width: 1920, height: 1080 },
		{ width: 2560, height: 1440 },
		{ width: 3840, height: 2160 },
		{ width: 3440, height: 1440 },
	];
	// Прямокутник замінює лише нативний радар у браузері; геометрія Lua перевіряється окремо.
	await page.evaluate(() => {
		const map = document.createElement('div');
		map.id = 'radar-test-reference';
		map.style.cssText =
			'position:fixed;pointer-events:none;background:rgba(90,110,125,.3);border:1px solid #8899aa;z-index:0;box-sizing:border-box';
		document.body.append(map);
	});
	for (const viewport of viewportSizes) {
		await page.setViewportSize(viewport);
		for (const safeZone of [0.9, 0.95, 1]) {
			for (const mode of ['normal', 'expanded', 'full'] as const) {
				const inset = (1 - safeZone) / 2;
				const height = mode === 'normal' ? 0.18 : 0.44;
				const width = ((mode === 'normal' ? 0.275 : 0.422) * viewport.height) / viewport.width;
				const layout = {
					left: inset,
					top: 1 - inset - height,
					right: inset + width,
					bottom: 1 - inset,
					width,
					height,
					mode,
					visible: true,
				};
				await send(page, 'ui:hud', { visible: true, radarLayout: layout });
				await expect(badge).toBeVisible();
				await expect(rail).toBeVisible();
				await expect
					.poll(() => rail.evaluate((el) => el.getBoundingClientRect().left))
					.toBeCloseTo(layout.right * viewport.width + (await hudGap(page)), 0);
				const badgeBounds = await badge.evaluate((el) => el.getBoundingClientRect().toJSON());
				const railBounds = await rail.evaluate((el) => el.getBoundingClientRect().toJSON());
				await expect(rail.locator('[role="group"]')).toHaveCount(1);
				expect(badgeBounds.left).toBeCloseTo(Math.max(4, layout.left * viewport.width), 0);
				await expect
					.poll(() => page.locator('[data-hud-region="radar-top"]').evaluate((el) => el.getBoundingClientRect().bottom))
					.toBeCloseTo(Math.min(layout.top * viewport.height, railBounds.top) - (await hudGap(page)), 0);
				expect(badgeBounds.top).toBeGreaterThanOrEqual(0);
				expect(badgeBounds.right).toBeLessThanOrEqual(viewport.width);
				expect(railBounds.bottom).toBeCloseTo(Math.min(layout.bottom * viewport.height, viewport.height - 4), 0);
				expect(railBounds.top).toBeGreaterThanOrEqual(0);
				expect(railBounds.right).toBeLessThanOrEqual(viewport.width);
				await page.evaluate((rect) => {
					Object.assign(document.getElementById('radar-test-reference')!.style, {
						left: `${rect.left * 100}%`,
						top: `${rect.top * 100}%`,
						width: `${rect.width * 100}%`,
						height: `${rect.height * 100}%`,
					});
				}, layout);
				if (
					safeZone === 0.95 &&
					((viewport.width === 800 && mode === 'expanded') ||
						(viewport.width === 1920 && mode === 'normal') ||
						(viewport.width === 3440 && mode === 'full'))
				) {
					await page.screenshot({ path: testInfo.outputPath(`radar-${viewport.width}x${viewport.height}-${mode}.png`) });
				}
			}
		}
	}
	const layout = { left: 0.05, top: 0.52, right: 0.3, bottom: 0.95, width: 0.25, height: 0.43, mode: 'expanded' };
	await send(page, 'ui:hud', { visible: true, radarLayout: { ...layout, visible: false } });
	await expect(badge).toBeHidden();
	await expect(rail).toBeHidden();
	await send(page, 'ui:hud', { visible: true, radarLayout: { ...layout, visible: true } });
	await expect(badge).toBeVisible();
	await expect(rail).toBeVisible();
	await send(page, 'ui:hud', { visible: true, radarLayout: null });
	await expect(badge).toBeHidden();
	await expect(rail).toBeHidden();
});

test('адреса наслідує підкладку HUD і змінює прив’язку при перемиканні радара', async ({ page }) => {
	await game(page);
	const address = page.getByRole('group', { name: 'Поточна адреса', exact: true });
	const camera = page.getByRole('group', { name: 'Бодікамера: активний запис', exact: true });
	const header = page.locator('.ui-persistent-info-panel');
	for (const viewport of [
		{ width: 800, height: 600 },
		{ width: 1280, height: 800 },
		{ width: 1920, height: 1080 },
		{ width: 2560, height: 1440 },
		{ width: 3440, height: 1440 },
		{ width: 3840, height: 2160 },
	]) {
		await page.setViewportSize(viewport);
		for (const mode of ['normal', 'expanded', 'full'] as const) {
			const layout = {
				left: 0.025,
				top: mode === 'normal' ? 0.78 : 0.53,
				right: 0.3,
				bottom: 0.97,
				width: 0.275,
				height: mode === 'normal' ? 0.19 : 0.44,
				mode,
			};
			await send(page, 'ui:hud', {
				visible: true,
				radarLayout: layout,
				address: { street: 'Senora Rd', district: 'Grand Senora Desert', crossing: 'Joshua Rd' },
				zone: { type: 'normal', id: '' },
			});
			await expect(address).toBeVisible();
			await expect(address).toContainText('Senora Rd');
			await expect(address).toContainText('Grand Senora Desert');
			await expect(address).toContainText('Joshua Rd');
			expect(parseFloat(await address.evaluate((el) => getComputedStyle(el).paddingRight))).toBeGreaterThanOrEqual(12);
			expect(await address.locator('strong').evaluate((el) => getComputedStyle(el).whiteSpace)).toBe('nowrap');
			expect(await address.locator('strong').evaluate((el) => getComputedStyle(el).overflowX)).toBe('hidden');
			const a = await address.boundingBox();
			const b = await camera.boundingBox();
			if (mode === 'normal') {
				expect(a!.x).toBeCloseTo(b!.x, 0);
				expect(a!.y - b!.y - b!.height).toBeCloseTo(await hudGap(page), 0);
			} else {
				expect(a!.y).toBeCloseTo(b!.y, 0);
				expect(a!.x - b!.x - b!.width).toBeCloseTo(await hudGap(page), 0);
			}
			expect(b!.y).toBeGreaterThanOrEqual(0);
			expect(a!.x + a!.width).toBeLessThanOrEqual(viewport.width);
			expect(a!.y + a!.height).toBeLessThan(layout.top * viewport.height);
			const properties = (element: Element) => ({
				background: getComputedStyle(element).backgroundColor,
				border: getComputedStyle(element).borderColor,
				radius: getComputedStyle(element).borderRadius,
			});
			const headerProperties = await header.evaluate(properties);
			await expect.poll(() => address.evaluate(properties)).toEqual(headerProperties);
			expect(await address.locator('strong').evaluate((el) => getComputedStyle(el).fontSize)).toBe(
				await camera.locator('strong').evaluate((el) => getComputedStyle(el).fontSize),
			);
			for (const type of ['green', 'yellow'] as const) {
				await send(page, 'ui:hud', {
					visible: true,
					radarLayout: layout,
					address: { street: 'Senora Rd', district: 'Grand Senora Desert', crossing: null },
					zone: { type, id: 'test' },
				});
				await expect(address).toHaveAttribute('data-zone', type);
				await expect(address).not.toContainText('зона');
				await expect(address).not.toContainText('Green');
				await expect.poll(() => address.evaluate((el) => getComputedStyle(el).backgroundColor)).not.toEqual(headerProperties.background);
			}
		}
	}
});

test('довга адреса рухається лише при переповненні та зупиняється після зміни тексту', async ({ page }) => {
	await game(page);
	const radarLayout = { left: 0.025, top: 0.7, right: 0.3, bottom: 0.97, width: 0.275, height: 0.27, mode: 'normal' };
	const address = page.getByRole('group', { name: 'Поточна адреса', exact: true });
	await send(page, 'ui:hud', {
		visible: true,
		radarLayout,
		address: {
			district: 'Дуже довга назва району для перевірки рухомого тексту',
			street: 'Довга назва вулиці для перевірки прокручування',
			crossing: 'Ще одна довга вулиця',
		},
	});
	await expect(address).toBeVisible();
	expect(await address.evaluate((el) => el.clientWidth)).toBeLessThanOrEqual(360);
	await expect
		.poll(() =>
			address.evaluate((el) => el.getAnimations({ subtree: true }).filter((a) => a.effect?.getTiming().iterations === Infinity).length),
		)
		.toBe(2);
	const result = await address.locator('strong .ui-text-ticker-content').evaluate((el) => {
		const animation = el.getAnimations()[0]!;
		const frames = (animation.effect as KeyframeEffect).getKeyframes();
		animation.currentTime = Number(animation.effect!.getTiming().duration) / 2;
		return { transform: getComputedStyle(el).transform, first: frames[0]!.transform, last: frames.at(-1)!.transform };
	});
	expect(result.first).toBe('translateX(0px)');
	expect(result.last).toBe('translateX(0px)');
	expect(result.transform).not.toBe('matrix(1, 0, 0, 1, 0, 0)');
	await send(page, 'ui:hud', { visible: true, radarLayout, address: { district: 'Центр', street: 'Мирна', crossing: null } });
	await expect(address.locator('strong')).toHaveText('Центр');
	await expect
		.poll(() =>
			address.evaluate((el) => el.getAnimations({ subtree: true }).filter((a) => a.effect?.getTiming().iterations === Infinity).length),
		)
		.toBe(0);
});

test('компас: центр, шапка, напрямки, підкладка, циклічна шкала та видимість', async ({ page }, testInfo) => {
	await game(page);
	const compass = page.getByRole('group', { name: 'Компас', exact: true });
	const heading = compass.locator('[data-compass-heading]');
	for (const viewport of [
		{ width: 800, height: 600 },
		{ width: 1280, height: 720 },
		{ width: 1920, height: 1080 },
		{ width: 2560, height: 1440 },
		{ width: 3440, height: 1440 },
		{ width: 3840, height: 2160 },
	]) {
		await page.setViewportSize(viewport);
		for (const airAlert of [null, { status: 'RED', title: 'РАКЕТНА', subtitle: 'НЕБЕЗПЕКА', icon: 'lucide:rocket' }]) {
			await send(page, 'ui:hud', { visible: true, time: '01:33', date: 'Пн 26.10.2026', playerId: 1, onlineCount: 2, airAlert });
			await expect(compass).toBeVisible();
			await expect
				.poll(async () => {
					const box = await compass.boundingBox();
					if (Math.abs(box!.x + box!.width / 2 - viewport.width / 2) > 1) return false;
					if (box!.x < 0 || box!.x + box!.width > viewport.width + 1) return false;
					if (Math.abs(box!.width - 600) > 1) return false;
					const header = await page.locator('.ui-persistent-header').boundingBox();
					const overlap = box!.x < header!.x + header!.width && box!.x + box!.width > header!.x;
					return overlap ? box!.y >= header!.y + header!.height + (await hudGap(page)) - 1 : Math.abs(box!.y - header!.y) < 1;
				})
				.toBe(true);
			const chat = await page.getByRole('region', { name: 'Чат', exact: true }).boundingBox();
			expect(chat!.y).toBeGreaterThanOrEqual(0);
		}
	}
	await send(page, 'ui:hud', { visible: true, time: '01:33', date: 'Пн 26.10.2026', playerId: 1, onlineCount: 2, airAlert: null });
	const nodes = await compass.locator('.ui-compass-tick').count();
	for (const [degrees, label] of [
		[0, 'Пн'],
		[45, 'ПнСх'],
		[90, 'Сх'],
		[135, 'ПдСх'],
		[180, 'Пд'],
		[225, 'ПдЗх'],
		[270, 'Зх'],
		[315, 'ПнЗх'],
		[359, 'Пн'],
		[0, 'Пн'],
	] as const) {
		await send(page, 'ui:compass', { heading: degrees });
		await expect(heading).toHaveText(`${label} ${String(degrees).padStart(3, '0')}°`);
	}
	expect(await compass.locator('.ui-compass-tick').count()).toBe(nodes);
	await page.setViewportSize({ width: 1920, height: 1080 });
	await page.screenshot({ path: testInfo.outputPath('compass-1920.png') });
	await expect(compass).toHaveCSS('border-top-width', '0px');
	await expect(page.locator('.ui-persistent-info-panel')).toHaveCSS('border-top-width', '0px');
	await expect(compass.locator('.ui-compass-tick:not(.ui-compass-tick-major) span')).toHaveText(
		Array(nodes - (await compass.locator('.ui-compass-tick-major').count())).fill(''),
	);
	const scale = (await compass.locator('.ui-compass-viewport').boundingBox())!;
	const readout = (await heading.boundingBox())!;
	expect(readout.y).toBeGreaterThan(scale.y + scale.height);
	const panel = await compass.locator('.ui-compass-backdrop').evaluate((el) => getComputedStyle(el).fill);
	expect(panel).toBe(await page.locator('.ui-persistent-info-panel').evaluate((el) => getComputedStyle(el).backgroundColor));
	for (const type of ['green', 'yellow', 'normal']) {
		await send(page, 'ui:hud', { visible: true, zone: { type, id: 'compass-zone' } });
		await expect(compass).toHaveAttribute('data-zone', type);
		const fill = await compass.locator('.ui-compass-backdrop').evaluate((el) => getComputedStyle(el).fill);
		expect(fill).toBe(await page.locator('.ui-address-panel').evaluate((el) => getComputedStyle(el).backgroundColor));
		if (type !== 'normal') expect(fill).not.toBe(panel);
	}
	await send(page, 'ui:hud', {
		visible: true,
		radarLayout: { left: 0.05, top: 0.774, right: 0.191, bottom: 0.95, width: 0.141, height: 0.176, mode: 'normal', visible: true },
	});
	await expect(page.locator('.ui-address-panel')).toBeVisible();
	await send(page, 'ui:user-settings', { compassEnabled: false });
	await expect(compass).toBeHidden();
	await expect(page.locator('.ui-compass-address-district')).toBeHidden();
	await expect(page.locator('.ui-compass-address-street')).toBeHidden();
	await expect(page.locator('.ui-compass')).toHaveAttribute('data-compass-active', 'false');
	await expect(page.locator('.ui-address-panel')).toBeVisible();
	await send(page, 'ui:user-settings', { compassEnabled: true });
	await expect(compass).toBeVisible();
	await expect(compass).toHaveAttribute('data-compass-active', 'true');
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
	await expect(compass).toHaveAttribute('data-panel-background-enabled', 'false');
	await expect(compass.locator('.ui-compass-backdrop')).toBeHidden();
	expect(await compass.evaluate((el) => getComputedStyle(el).backgroundColor)).toBe('rgba(0, 0, 0, 0)');
	await send(page, 'ui:pause-state', undefined, { active: true });
	await expect(page.locator('.ui-compass')).toHaveAttribute('data-compass-active', 'false');
	await send(page, 'ui:pause-state', undefined, { active: false });
	await expect(compass).toHaveAttribute('data-compass-active', 'true');
	await send(page, 'ui:compass', { heading: 90 });
	await expect(heading).toHaveText('Сх 090°');
	await send(page, 'ui:compass', { heading: 'bad' });
	await expect(heading).toHaveText('Сх 090°');
	await send(page, 'ui:screen', { id: 'photo-studio', data: {} }, { visible: true, revision: 2 });
	await expect(compass).not.toBeVisible();
	await expect(page.locator('.ui-compass')).toHaveAttribute('data-compass-active', 'false');
});

test('тривога перемикає текст, іконку й анімацію та вміщується на вузькому екрані', async ({ page }) => {
	await game(page);
	const alert = page.locator('#persistent-hud-layer .ui-hud-shadow').first();
	for (const width of [1920, 900, 390]) {
		await page.setViewportSize({ width, height: 1080 });
		for (const status of ['RED', 'YELLOW', null, 'YELLOW', 'RED', null] as const) {
			await send(page, 'ui:hud', {
				visible: true,
				time: '12:00',
				date: 'Пн 26.10.2026',
				playerId: 1,
				onlineCount: 2,
				airAlert: status
					? {
							status,
							title: status === 'RED' ? 'РАКЕТНА' : 'ЗАГРОЗА',
							subtitle: status === 'RED' ? 'НЕБЕЗПЕКА' : 'БПЛА',
							icon: status === 'RED' ? 'lucide:rocket' : 'lucide:radar',
						}
					: null,
			});
			if (!status) {
				await expect(alert).toBeHidden();
				continue;
			}
			await expect(alert).toBeVisible();
			await expect(alert).toHaveClass(status === 'RED' ? /ui-air-alert-pulse-red/ : /ui-air-alert-pulse-yellow/);
			await expect(alert).not.toHaveClass(status === 'RED' ? /ui-air-alert-pulse-yellow/ : /ui-air-alert-pulse-red/);
			await expect(alert.locator('strong')).toHaveText(status === 'RED' ? 'РАКЕТНА' : 'ЗАГРОЗА');
			await expect(alert.locator('div > span')).toHaveText(status === 'RED' ? 'НЕБЕЗПЕКА' : 'БПЛА');
			await expect(alert.locator('iconify-icon')).toHaveAttribute('icon', status === 'RED' ? 'lucide:rocket' : 'lucide:radar');
			expect(await alert.evaluate((el) => getComputedStyle(el, '::before').animationName)).toBe(
				status === 'RED' ? 'ui-air-alert-pulse-red' : 'none',
			);
			const bounds = (await alert.boundingBox())!;
			expect(bounds.x).toBeGreaterThanOrEqual(0);
			expect(bounds.x + bounds.width).toBeLessThanOrEqual(width);
		}
	}
});

test('адреса без підкладки використовує кольори тривоги та бренду для обох рядків', async ({ page }) => {
	await game(page);
	const address = page.getByRole('group', { name: 'Поточна адреса', exact: true });
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
	for (const type of ['yellow', 'green'] as const) {
		await send(page, 'ui:hud', {
			visible: true,
			radarLayout: { left: 0.05, top: 0.774, right: 0.191, bottom: 0.95, width: 0.141, height: 0.176, mode: 'normal' },
			address: { district: 'Центр', street: 'Мирна', crossing: null },
			zone: { type, id: 'test' },
			airAlert: { status: 'YELLOW', title: 'ЗАГРОЗА', subtitle: 'БПЛА', icon: 'lucide:radar' },
		});
		await expect(address).toHaveAttribute('data-zone', type);
		await expect(address).toHaveAttribute('data-panel-background-enabled', 'false');
		await expect(address).toHaveCSS('border-top-width', '0px');
		for (const text of await address.locator('[data-address-ticker]').all()) {
			const lineHeightRatio = await text.evaluate((el) => {
				const style = getComputedStyle(el);
				return Number.parseFloat(style.lineHeight) / Number.parseFloat(style.fontSize);
			});
			expect(lineHeightRatio).toBeGreaterThanOrEqual(1.09);
		}
		const reference =
			type === 'green'
				? page.locator('.ui-persistent-info-panel .text-volia')
				: page.locator('#persistent-hud-layer .text-amber-200').first();
		const color = await reference.evaluate((el) => getComputedStyle(el).color);
		if (type === 'yellow') {
			const alert = page.locator('.ui-air-alert-pulse-yellow');
			await expect(alert).toHaveCSS('opacity', '1');
			await expect(alert).toHaveCSS('animation-name', 'none');
			for (const line of await alert.locator('strong, div > span').all()) {
				await expect(line).toHaveCSS('color', color);
				await expect(line).toHaveCSS('opacity', '1');
			}
			await expect(alert.locator('iconify-icon')).toHaveCSS('animation-name', 'ui-air-alert-pulse-yellow');
		}
		for (const text of await address.locator('[data-address-ticker], .ui-address-icon').all())
			await expect.poll(() => text.evaluate((el) => getComputedStyle(el).color)).toBe(color);
	}
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: true });
	await expect(address).toHaveAttribute('data-panel-background-enabled', 'true');
	expect(await address.locator('strong').evaluate((el) => getComputedStyle(el).color)).not.toBe(
		await address.locator('.ui-address-icon').evaluate((el) => getComputedStyle(el).color),
	);
});

test('бодікамера зберігає колір індикатора без підкладки та не змінює шапку', async ({ page }) => {
	await game(page);
	await send(page, 'ui:hud', {
		visible: true,
		radarLayout: { left: 0.05, top: 0.774, right: 0.191, bottom: 0.95, width: 0.141, height: 0.176, mode: 'normal' },
		airAlert: { status: 'RED', title: 'РАКЕТНА', subtitle: 'НЕБЕЗПЕКА', icon: 'lucide:rocket' },
	});
	const camera = page.getByRole('group', { name: 'Бодікамера: активний запис', exact: true });
	await expect(camera).toHaveCSS('border-top-width', '0px');
	const alert = page.locator('#persistent-hud-layer strong').first();
	const headerColor = await alert.evaluate((el) => getComputedStyle(el).color);
	const indicator = camera.locator('> span[aria-hidden="true"] > span');
	const red = await indicator.evaluate((el) => getComputedStyle(el).backgroundColor);
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
	await expect(camera).toHaveAttribute('data-panel-background-enabled', 'false');
	for (const text of await camera.locator('.ui-bodycam-text > *').all())
		expect(await text.evaluate((el) => getComputedStyle(el).color)).toBe(red);
	expect(await camera.evaluate((el) => getComputedStyle(el).backgroundColor)).toBe('rgba(0, 0, 0, 0)');
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: true });
	await expect(camera).toHaveAttribute('data-panel-background-enabled', 'true');
	expect(await camera.locator('strong').evaluate((el) => getComputedStyle(el).color)).not.toBe(red);
	expect(await indicator.evaluate((el) => getComputedStyle(el).backgroundColor)).toBe(red);
	expect(await alert.evaluate((el) => getComputedStyle(el).color)).toBe(headerColor);
});

const manuallyScroll = (page: Page, key: 'Home' | 'PageUp' | 'End') =>
	page.evaluate((scrollKey) => {
		const history = document.querySelector<HTMLElement>('[data-chat-history]');
		if (!history) throw new Error('Історію чату не змонтовано');
		history.dispatchEvent(new WheelEvent('wheel', { deltaY: scrollKey === 'End' ? 1 : -1, bubbles: true }));
		history.scrollTop =
			scrollKey === 'Home' ? 0 : scrollKey === 'End' ? history.scrollHeight : Math.max(0, history.scrollTop - history.clientHeight);
		history.dispatchEvent(new Event('scroll', { bubbles: true }));
		// Wait for the virtual window, row measurements and anchor restoration to settle.
		return new Promise<void>((resolve) => {
			let stable = 0;
			let previous = Number.NaN;
			const check = () => {
				stable = Math.abs(history.scrollTop - previous) < 0.5 ? stable + 1 : 0;
				previous = history.scrollTop;
				if (stable >= 4) resolve();
				else requestAnimationFrame(check);
			};
			requestAnimationFrame(check);
		});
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
	const scrollLatest = page.locator('.chat-scroll-latest');
	const counter = form.locator('.chat-composer-counter');
	await expect(form).toHaveCSS('border-top-width', '0px');
	await expect(sendButton.locator('iconify-icon')).toHaveAttribute('icon', 'icon-park-outline:enter-key');
	await expect(form.locator('.chat-composer-escape')).toHaveCount(0);
	expect(parseFloat(await counter.evaluate((el) => getComputedStyle(el).fontSize))).toBeGreaterThanOrEqual(12);
	await expect(counter).toHaveCSS('font-weight', '600');
	await expect(counter).toHaveCSS('color', 'rgba(173, 188, 209, 0.94)');
	const themes = [
		{
			label: 'IC',
			accent: '105 153 201',
			text: '167 207 241',
			pickerBackground: '28, 40, 55',
			pickerInput: '13, 21, 32',
			caret: 'rgb(105, 153, 201)',
			icon: 'lucide:message-square-text',
		},
		{
			label: 'ME',
			accent: '193 120 157',
			text: '230 169 201',
			pickerBackground: '48, 32, 43',
			pickerInput: '29, 16, 25',
			caret: 'rgb(193, 120, 157)',
			icon: 'lucide:user-round-pen',
		},
		{
			label: 'DO',
			accent: '194 160 83',
			text: '237 207 138',
			pickerBackground: '47, 41, 29',
			pickerInput: '28, 23, 14',
			caret: 'rgb(194, 160, 83)',
			icon: 'lucide:eye',
		},
		{
			label: 'TRY',
			accent: '80 169 145',
			text: '144 216 189',
			pickerBackground: '25, 43, 38',
			pickerInput: '13, 25, 21',
			caret: 'rgb(80, 169, 145)',
			icon: 'lucide:dices',
		},
		{
			label: 'OOC',
			accent: '151 132 201',
			text: '201 184 238',
			pickerBackground: '39, 33, 53',
			pickerInput: '22, 17, 32',
			caret: 'rgb(151, 132, 201)',
			icon: 'lucide:messages-square',
		},
	];
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
	await expect(form).toHaveAttribute('data-panel-background-enabled', 'true');
	await expect(form).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
	const glass = await form.evaluate((el) => getComputedStyle(el).getPropertyValue('--ui-hud-glass-background').trim());
	expect(glass).not.toBe('');
	const normalBackground = await form.evaluate((el) => getComputedStyle(el).backgroundColor);
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: true });
	await expect(form).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
	expect(normalBackground).toBe('rgba(8, 15, 27, 0.5)');
	expect(await form.evaluate((el) => getComputedStyle(el).backgroundColor)).toBe('rgba(8, 15, 27, 0.5)');
	await input.fill('Тематичний текст');
	const initialBounds = await form.boundingBox();
	const composerTints: string[] = [];
	const fieldTints: string[] = [];
	const fieldBorders: string[] = [];
	const sendBackgrounds: string[] = [];
	const selectedButtonTints: string[] = [];
	const selectedButtonColors: string[] = [];
	const emojiColors: string[] = [];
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
		await expect(scrollLatest).toBeHidden();
		await page.waitForTimeout(210);
		const appearance = await form.evaluate((element) => {
			const field = element.querySelector<HTMLElement>('.chat-composer-field')!;
			const input = element.querySelector<HTMLInputElement>('[data-chat-composer-input]')!;
			const emoji = element.querySelector<HTMLElement>('.chat-emoji-toggle')!;
			const typeButton = element.querySelector<HTMLElement>('.chat-type-option[aria-pressed="true"]')!;
			const emojiIcon = emoji.querySelector<HTMLElement>('iconify-icon')!;
			const send = element.querySelector<HTMLElement>('.chat-composer-send')!;
			return {
				accent: getComputedStyle(element).getPropertyValue('--chat-accent-rgb').trim(),
				pickerBackground: getComputedStyle(element).getPropertyValue('--chat-emoji-picker-background-rgb').trim(),
				pickerInput: getComputedStyle(element).getPropertyValue('--chat-emoji-picker-input-rgb').trim(),
				emojiColor: getComputedStyle(emoji).color,
				emojiIconColor: getComputedStyle(emojiIcon).color,
				emojiBorderWidth: getComputedStyle(emoji).borderTopWidth,
				emojiRightInset: field.getBoundingClientRect().right - emoji.getBoundingClientRect().right,
				typeButtonColor: getComputedStyle(typeButton).color,
				composerBackground: getComputedStyle(element).backgroundColor,
				composerTint: getComputedStyle(element).backgroundImage,
				composerBorderWidth: getComputedStyle(element).borderTopWidth,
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
		expect(appearance.pickerBackground).toBe(theme.pickerBackground);
		expect(appearance.pickerInput).toBe(theme.pickerInput);
		expect(appearance.emojiColor).toBe(`rgb(${theme.text.replaceAll(' ', ', ')})`);
		expect(appearance.emojiIconColor).toBe(appearance.emojiColor);
		expect(appearance.emojiBorderWidth).toBe('0px');
		expect(appearance.emojiRightInset).toBeLessThan(16);
		expect(appearance.typeButtonColor).toBe(appearance.emojiColor);
		expect(appearance.caret).toBe(theme.caret);
		expect(appearance.placeholderColor).toBe('rgb(144, 161, 185)');
		expect(appearance.composerBackground).not.toBe('rgba(0, 0, 0, 0)');
		expect(appearance.composerTint).toBe('none');
		expect(appearance.composerBorderWidth).toBe('0px');
		expect(appearance.fieldBackground).not.toBe('rgba(0, 0, 0, 0)');
		expect(appearance.fieldTint).not.toBe('none');
		expect(appearance.fieldBorder).not.toBe('rgba(0, 0, 0, 0)');
		selectedButtonTints.push(await option.evaluate((element) => getComputedStyle(element).backgroundImage));
		selectedButtonColors.push(appearance.typeButtonColor);
		emojiColors.push(appearance.emojiColor);
		composerTints.push(appearance.composerTint);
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
	expect(new Set(composerTints).size).toBe(1);
	expect(new Set(fieldTints).size).toBe(5);
	expect(new Set(fieldBorders).size).toBe(5);
	expect(new Set(sendBackgrounds).size).toBe(5);
	expect(new Set(selectedButtonTints).size).toBe(5);
	expect(new Set(selectedButtonColors).size).toBe(5);
	expect(new Set(emojiColors).size).toBe(5);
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
		(window as unknown as { failNextChatSend: boolean; nextChatSendError: string }).failNextChatSend = true;
		(window as unknown as { nextChatSendError: string }).nextChatSendError = 'Повідомлення надходять надто часто. Зачекайте трохи.';
	});
	const rejectedText = 'Повідомлення з помилкою';
	await input.fill(rejectedText);
	await input.press('Enter');
	await expect(form).toHaveClass(/chat-composer--error/);
	await expect(input).toHaveAttribute('aria-invalid', 'true');
	await expect(page.getByText('Повідомлення надходять надто часто. Зачекайте трохи.')).toHaveCount(1);
	await expect(page.locator('[data-chat-history] .chat-message').filter({ hasText: rejectedText })).toHaveCount(0);
	await expect(input).toHaveValue(rejectedText);
	await input.fill('Виправлений текст');
	await expect(form).not.toHaveClass(/chat-composer--error/);
	await expect(input).not.toHaveAttribute('aria-invalid', 'true');
	await input.fill(rejectedText);
	await input.press('Enter');
	const retriedRow = page.locator('[data-chat-history] .chat-message').filter({ hasText: rejectedText });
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
			canRollback: true,
			rollbackRemainingMs: 60_000,
			rollbackStatus: 'active',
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
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element).getPropertyValue('--rgb-background').trim()))
		.toBe('28, 40, 55');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element).getPropertyValue('--rgb-input').trim()))
		.toBe('13, 21, 32');
	await expect.poll(() => picker.evaluate((element) => getComputedStyle(element).boxShadow)).toBe('none');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element.shadowRoot!.querySelector('#root')!).backgroundColor))
		.toBe('rgba(0, 0, 0, 0)');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element.closest('.chat-emoji-picker')!).backgroundColor))
		.toBe('rgba(8, 15, 27, 0.5)');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element.closest('.chat-emoji-picker')!).borderBottomLeftRadius))
		.toBe('0px');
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
	await toggle.click();
	await expect(picker).toBeVisible();
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element).getPropertyValue('--rgb-background').trim()))
		.toBe('48, 32, 43');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element).getPropertyValue('--rgb-input').trim()))
		.toBe('29, 16, 25');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element.shadowRoot!.querySelector('#root')!).backgroundColor))
		.toBe('rgba(0, 0, 0, 0)');
	await expect
		.poll(() => picker.evaluate((element) => getComputedStyle(element.closest('.chat-emoji-picker')!).backgroundColor))
		.toBe('rgba(8, 15, 27, 0.5)');
});

test('відкат доступний лише для підтверджених повідомлень автора, а подія не змінює порядок чи прокрутку', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const history = page.locator('[data-chat-history]');
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await input.fill('Повідомлення для відкату');
	await input.press('Enter');
	const ownRow = history.locator('.chat-message').filter({ hasText: 'Повідомлення для відкату' });
	await expect(ownRow).toHaveAttribute('data-delivery', 'accepted');
	const messageId = await ownRow.getAttribute('data-chat-message-id');
	const uiKey = await ownRow.getAttribute('data-chat-ui-key');
	const rollbackButton = ownRow.getByRole('button', { name: /Відкотити повідомлення/ });
	await expect(rollbackButton).toBeVisible();
	await page.evaluate(() => {
		(window as unknown as { delayNextChatRollbackMs: number }).delayNextChatRollbackMs = 250;
	});
	await rollbackButton.click();
	await expect(rollbackButton).toBeDisabled();
	await expect(rollbackButton.locator('iconify-icon').first()).toHaveAttribute('icon', 'lucide:loader-circle');
	await expect(ownRow).toHaveAttribute('data-chat-rollback-status', 'rolledBack');
	await expect(ownRow.getByText('Відкачено')).toBeVisible();
	const rolledBackText = ownRow.locator('p span');
	await expect(rolledBackText).toHaveClass(/line-through/);
	await expect(rolledBackText).toHaveCSS('text-decoration-color', 'rgb(255, 77, 109)');
	await expect(rolledBackText).toHaveCSS('text-decoration-thickness', '4px');
	await expect(ownRow.getByRole('button', { name: /Відкотити повідомлення/ })).toHaveCount(0);
	await expect(page.locator('[role="alert"]')).toHaveCount(0);
	await send(page, 'chat:message-rolled-back', {
		messageId,
		status: 'rolledBack',
		rolledBackAt: Date.now(),
		serverSessionId: 'test-session',
	});
	await expect(history).toHaveAttribute('data-chat-history-count', '1');
	await expect(ownRow).toHaveAttribute('data-chat-ui-key', uiKey!);

	const countBeforeSecond = Number(await history.getAttribute('data-chat-history-count'));
	await input.fill('Повідомлення з помилкою відкату');
	await input.press('Enter');
	const failedRow = history.locator('.chat-message').filter({ hasText: 'Повідомлення з помилкою відкату' });
	const failedButton = failedRow.getByRole('button', { name: /Відкотити повідомлення/ });
	await expect(failedButton).toBeVisible();
	await page.evaluate(() => {
		(window as unknown as { failNextChatRollback: boolean }).failNextChatRollback = true;
	});
	await failedButton.click();
	await expect(failedRow).toHaveAttribute('data-chat-rollback-status', 'active');
	await expect(failedRow.getByRole('button', { name: /Відкотити повідомлення/ })).toBeEnabled();
	await expect(page.locator('[role="alert"]')).toContainText('Час для відкату минув.');
	await expect(page.locator('[role="alert"]')).toHaveCount(1);

	await sendChat(page, {
		messageId: 'other:1',
		sequence: 40,
		serverTime: '12:01:00',
		type: 'ic',
		text: 'Чуже повідомлення',
		author: { displayName: 'Інший гравець', playerId: 2 },
		metadata: {},
	});
	const otherRow = history.locator('.chat-message').filter({ hasText: 'Чуже повідомлення' });
	await expect(otherRow.getByRole('button', { name: /Відкотити повідомлення/ })).toHaveCount(0);
	await sendChat(page, {
		messageId: 'expired:1',
		sequence: 41,
		serverTime: '12:01:01',
		type: 'ic',
		text: 'Минув час відкату',
		author: { displayName: 'Цей гравець', playerId: 1 },
		metadata: {},
		canRollback: true,
		rollbackRemainingMs: 0,
	});
	const expiredRow = history.locator('.chat-message').filter({ hasText: 'Минув час відкату' });
	await expect(expiredRow.getByRole('button', { name: /Відкотити повідомлення/ })).toHaveCount(0);

	await send(page, 'chat:message-rolled-back', {
		messageId: 'race:1',
		status: 'rolledBack',
		rolledBackAt: Date.now(),
		serverSessionId: 'test-session',
	});
	await expect(history).toHaveAttribute('data-chat-history-count', String(countBeforeSecond + 3));
	await sendChat(page, {
		messageId: 'race:1',
		sequence: 43,
		serverTime: '12:01:01',
		type: 'ic',
		text: 'Повідомлення надійшло після події',
		author: { displayName: 'Інший гравець', playerId: 2 },
		metadata: {},
		canRollback: true,
		rollbackRemainingMs: 60_000,
	});
	const lateRow = history.locator('.chat-message').filter({ hasText: 'Повідомлення надійшло після події' });
	await expect(lateRow).toHaveAttribute('data-chat-rollback-status', 'rolledBack');
	await expect(lateRow.locator('p span')).toHaveClass(/line-through/);

	const bulk = Array.from({ length: 45 }, (_, index) => ({
		messageId: `rollback-scroll:${index + 1}`,
		sequence: 100 + index,
		serverTime: '12:02:00',
		type: 'ic',
		text: `Історичне повідомлення ${index + 1}`,
		author: { displayName: 'Інший гравець', playerId: 2 },
		metadata: {},
		...(index === 0 ? { canRollback: true, rollbackRemainingMs: 60_000 } : {}),
	}));
	await sendChat(page, bulk);
	await history.evaluate((element) => {
		element.dispatchEvent(new WheelEvent('wheel', { deltaY: -400, bubbles: true }));
		element.scrollTop = 0;
		element.dispatchEvent(new Event('scroll', { bubbles: true }));
	});
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	const scrollTop = await history.evaluate((element) => element.scrollTop);
	await send(page, 'chat:message-rolled-back', {
		messageId: 'rollback-scroll:1',
		status: 'rolledBack',
		rolledBackAt: Date.now(),
		serverSessionId: 'test-session',
	});
	await expect(history.locator('[data-chat-message-id="rollback-scroll:1"]')).toHaveAttribute('data-chat-rollback-status', 'rolledBack');
	expect(await history.evaluate((element) => element.scrollTop)).toBe(scrollTop);
});

test('кнопка відкату зникає після завершення серверного відліку', async ({ page }) => {
	await game(page);
	await sendChat(page, {
		messageId: 'rollback-expiry:1',
		sequence: 1,
		serverTime: '12:03:00',
		type: 'ic',
		text: 'Часовий відкат',
		author: { displayName: 'Тестовий гравець', playerId: 1 },
		metadata: {},
		canRollback: true,
		rollbackRemainingMs: 200,
	});
	const row = page.locator('[data-chat-message-id="rollback-expiry:1"]');
	const button = row.getByRole('button', { name: /Відкотити повідомлення/ });
	await expect(button).toBeVisible();
	await expect(button).toHaveCount(0, { timeout: 2_000 });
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
	await expect(icMessage.locator('.chat-message-content')).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
	const icRailAppearance = await icMessage.locator('.chat-message-type-rail').evaluate((element) => ({
		background: getComputedStyle(element).backgroundColor,
		tint: getComputedStyle(element).backgroundImage,
	}));
	expect(icRailAppearance.background).not.toBe('rgba(0, 0, 0, 0)');
	expect(icRailAppearance.tint).not.toBe('none');
	messageRailTints.add(icRailAppearance.tint);
	await expect(icMessage).toHaveCSS('border-left-color', 'rgba(105, 153, 201, 0.88)');
	for (const example of [
		{
			type: 'ME',
			input: '  Відкриває двері!?  ',
			expected: 'відкриває двері.',
			border: 'rgba(193, 120, 157, 0.88)',
		},
		{
			type: 'DO',
			input: 'двері відчинені',
			expected: 'Двері відчинені.',
			border: 'rgba(194, 160, 83, 0.88)',
		},
		{
			type: 'TRY',
			input: 'Підіймає предмет...',
			expected: 'підіймає предмет.',
			border: 'rgba(80, 169, 145, 0.88)',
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
		expect(parseFloat(await message.locator('p').evaluate((el) => getComputedStyle(el).fontSize))).toBeGreaterThanOrEqual(14);
		await expect(message.locator('.chat-message-type-rail span')).toHaveCSS('font-size', '10px');
		await expect(message).toHaveAttribute('data-delivery', 'accepted');
		await expect(message.locator('.chat-message-content')).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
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
			await expect(tryMessage.locator('header time')).toHaveCSS('font-size', '12px');
			await expect(tryMessage.locator('header strong')).toHaveCSS('font-size', '12px');
			await expect(tryMessage.locator('.chat-message-sender-id')).toHaveCSS('font-size', '12px');
			await expect(tryMessage.locator('.chat-message-try-result')).toHaveCSS('font-size', '12px');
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
			expect(
				parseFloat(await page.locator('.chat-composer').evaluate((el) => getComputedStyle(el).borderTopLeftRadius)),
			).toBeGreaterThanOrEqual(10);
			const firstMessage = await history.locator('article').first().boundingBox();
			expect(firstMessage!.y).toBeGreaterThanOrEqual(12);
		}
	}
	await page.getByRole('button', { name: 'OOC' }).click();
	await input.fill('Повідомлення OOC');
	await input.press('Enter');
	const oocMessage = history.locator('article').last();
	await expect(oocMessage).toHaveAttribute('data-chat-type', 'ooc');
	const senderId = oocMessage.locator('.chat-message-sender-id');
	await expect(senderId).toHaveText('1');
	await expect(senderId.locator('iconify-icon')).toHaveAttribute('icon', 'fluent-emoji-high-contrast:id-button');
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
	await expect(oocMessage).toHaveCSS('border-left-color', 'rgba(151, 132, 201, 0.88)');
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
	await expect(failedTryMessage).toHaveCSS('border-left-color', 'rgba(80, 169, 145, 0.88)');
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
		.locator('.chat-composer-field')
		.evaluateAll((elements) => elements.map((element) => getComputedStyle(element).backgroundColor));
	for (const color of surfaces) expect(Number(color.match(/rgba\([^,]+,[^,]+,[^,]+, ([\d.]+)\)/)?.[1] ?? 1)).toBe(0.5);
	await input.fill('Довге повідомлення '.repeat(25));
	await input.press('Enter');
	await expect(input).toHaveValue('');
	const composerBox = await page.locator('.chat-composer').boundingBox();
	const fullMessageBox = await history.locator('article').last().boundingBox();
	expect(Math.abs(composerBox!.width - fullMessageBox!.width)).toBeLessThanOrEqual(10);
	await page.screenshot({ path: '/tmp/volia-chat-contrast.png' });
	const box = await history.boundingBox();
	expect(box!.y).toBeGreaterThanOrEqual(0);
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
	const expectedAccentText = await latest.evaluate(
		(element) => `rgb(${getComputedStyle(element).getPropertyValue('--chat-accent-text-rgb').trim().split(/\s+/).join(', ')})`,
	);
	await expect.poll(() => latest.evaluate((element) => getComputedStyle(element).color)).toBe(expectedAccentText);
	await history.evaluate((element) => {
		// Остання подія інерційного прокручування без нового wheel.
		element.scrollTop = element.scrollHeight;
		element.dispatchEvent(new Event('scroll', { bubbles: true }));
	});
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);
	await expect(latest).toHaveCount(0);
	await manuallyScroll(page, 'Home');
	await expect(latest).toBeVisible();
	await expect(latest).toBeEnabled();
	await latest.click();
	await expect(latest).toHaveCount(0);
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
	await expect(latest).toBeVisible();
	await expect(latest).toContainText('До останніх повідомлень');
	await expect(latest).toHaveCSS('border-top-left-radius', '8px');
	const normalButtonStyle = await latest.evaluate((element) => ({
		border: getComputedStyle(element).borderTopColor,
		shadow: getComputedStyle(element).boxShadow,
	}));
	await latest.hover();
	await expect.poll(() => latest.evaluate((element) => getComputedStyle(element).borderTopColor)).not.toBe(normalButtonStyle.border);
	await expect.poll(() => latest.evaluate((element) => getComputedStyle(element).boxShadow)).not.toBe(normalButtonStyle.shadow);
	const floatingButton = await latest.evaluate((element) => {
		const button = element.getBoundingClientRect();
		const viewport = element.parentElement!.getBoundingClientRect();
		return {
			position: getComputedStyle(element).position,
			centerOffset: Math.abs(button.left + button.width / 2 - (viewport.left + viewport.width / 2)),
		};
	});
	expect(floatingButton.position).toBe('absolute');
	expect(floatingButton.centerOffset).toBeLessThanOrEqual(1);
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
	await expect(latest).toBeHidden();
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
	await expect(latest).toBeVisible();
	// Virtual row measurements can change scrollTop while preserving the same visible content.
	const beforeClose = await history.evaluate((element) => {
		const top = element.getBoundingClientRect().top + Number.parseFloat(getComputedStyle(element).paddingTop);
		const row = [...element.querySelectorAll<HTMLElement>('[data-chat-ui-key]')].find((row) => row.getBoundingClientRect().bottom > top)!;
		return { key: row.dataset.chatUiKey!, top: row.getBoundingClientRect().top };
	});
	const closedAnchor = history.locator(`[data-chat-ui-key="${beforeClose.key}"]`);
	await input.press('Escape');
	await expect(input).toHaveCount(0);
	await expect(latest).toBeHidden();
	await sendChat(page, { ...liveMessages[0]!, messageId: 'remote:closed', sequence: 1005, text: 'Поки чат закритий' });
	await expect
		.poll(() => closedAnchor.evaluate((element, top) => Math.abs(element.getBoundingClientRect().top - top), beforeClose.top))
		.toBeLessThan(5);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(input).toBeFocused();
	await expect
		.poll(() => closedAnchor.evaluate((element, top) => Math.abs(element.getBoundingClientRect().top - top), beforeClose.top))
		.toBeLessThan(5);
	await expect(latest).toBeVisible();

	await latest.click();
	await input.press('Escape');
	await sendChat(page, { ...liveMessages[0]!, messageId: 'remote:gameplay', sequence: 1006, text: 'У режимі гри' });
	await expect
		.poll(() => history.evaluate((element) => element.scrollHeight - element.scrollTop - element.clientHeight))
		.toBeLessThanOrEqual(1);
});

for (const historyLimit of [5000, 10000])
	test(`чат віртуалізує ${historyLimit} повідомлень, ізолює персонажів і зберігає позицію`, async ({ page }, testInfo) => {
		if (historyLimit !== chatContract.limits.maximumHistory) {
			await page.route('**/chat-message-types.json*', (route) =>
				route.fulfill({
					contentType: 'application/javascript',
					body: `const contract = ${JSON.stringify({ ...chatContract, limits: { ...chatContract.limits, maximumHistory: historyLimit } })}; export default contract;`,
				}),
			);
		}
		const started = performance.now();
		await game(page);
		await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
		const history = page.locator('[data-chat-history]');
		await page.evaluate((historyLimit) => {
			const messages = Array.from({ length: historyLimit }, (_, index) => ({
				messageId: `bulk:${index + 1}`,
				sequence: index + 1,
				serverTime: '12:34:56',
				type: 'ic',
				text: index % 17 === 0 ? `Довге повідомлення ${index}. `.repeat(12) : `Історія ${index}`,
				author: { playerId: index % 40, displayName: `Гравець ${index % 40}` },
				metadata: {},
				canRollback: false,
				rollbackRemainingMs: 0,
				rollbackStatus: 'active',
			}));
			window.postMessage(
				{
					type: 'chat:message',
					payload: { recipientCharacterId: 'character-1', serverSessionId: 'test-session', history: true, messages },
				},
				'*',
			);
		}, historyLimit);
		await expect(history).toHaveAttribute('data-chat-history-count', String(historyLimit));
		await expect.poll(() => history.locator('.chat-message').count()).toBeLessThan(80);
		await expect(history).toBeVisible();
		const metricsPath = testInfo.outputPath('chat-performance.json');
		await writeFile(
			metricsPath,
			JSON.stringify(
				{ historyLimit, renderedRows: await history.locator('.chat-message').count(), startupAndDeliveryMs: performance.now() - started },
				null,
				2,
			),
		);
		await testInfo.attach('chat-performance.json', { contentType: 'application/json', path: metricsPath });
		await manuallyScroll(page, 'Home');
		await expect(page.locator('.chat-scroll-latest')).toBeVisible();
		const beforeIncoming = await history.evaluate((element) => element.scrollTop);
		await sendChat(page, {
			messageId: `bulk:${historyLimit + 1}`,
			sequence: historyLimit + 1,
			serverTime: '12:35:00',
			type: 'ic',
			text: 'Нове, поки користувач переглядає історію',
			author: { playerId: 11, displayName: 'Гравець 11' },
			metadata: {},
		});
		await expect(history).toHaveAttribute('data-new-message-count', '1');
		await expect
			.poll(() => history.evaluate((element, expected) => Math.abs(element.scrollTop - expected), beforeIncoming))
			.toBeLessThan(1);
		await expect.poll(() => history.locator('.chat-message').count()).toBeLessThan(80);
		await page.locator('.chat-scroll-latest').click();
		await expect(page.locator('.chat-scroll-latest')).toBeHidden();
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
				canRollback: false,
				rollbackRemainingMs: 0,
				rollbackStatus: 'active',
			},
		});
		await expect(history).toContainText('Історія нового персонажа');
	});

test('OOC зберігає компонування чату, поки HUD прихований', async ({ page }) => {
	await game(page);
	await sendChat(
		page,
		Array.from({ length: 32 }, (_, index) => ({
			messageId: `ooc-layout:${index}`,
			sequence: index + 1,
			serverTime: '12:00:00',
			type: 'ic',
			text: `Повідомлення для перевірки компонування ${index}.`,
			author: { displayName: 'Тестовий гравець', playerId: 1 },
			metadata: {},
		})),
	);
	const history = page.locator('[data-chat-history]');
	await expect(history).toHaveAttribute('data-chat-history-count', '32');
	const layout = () =>
		page.evaluate(async () => {
			for (let frame = 0; frame < 4; frame++) await new Promise(requestAnimationFrame);
			const host = document.querySelector<HTMLElement>('#app')!;
			return {
				mode: host.dataset.chatMode,
				values: ['--ui-chat-left', '--ui-chat-top', '--ui-chat-width', '--ui-chat-history-height'].map((name) =>
					host.style.getPropertyValue(name),
				),
			};
		});
	const before = await layout();
	expect(before.values.every((value) => value !== '')).toBe(true);
	const height = await history.evaluate((element) => element.getBoundingClientRect().height);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(page.locator('.ui-game-menu')).toBeVisible();
	expect(await layout()).toEqual(before);
	const updateRadar = (visible: boolean) =>
		send(page, 'ui:hud', {
			visible: true,
			time: '01:33',
			date: 'Чт 22.10.2026',
			playerId: 1,
			onlineCount: 2,
			radarLayout: { left: 0.05, top: 0.774, right: 0.191, bottom: 0.95, width: 0.141, height: 0.176, mode: 'normal', visible },
		});
	await updateRadar(false);
	await layout();
	await page.keyboard.press('Escape');
	await expect(history).toBeVisible();
	expect(await layout()).toEqual(before);
	await updateRadar(true);
	expect(await layout()).toEqual(before);
	expect(await history.evaluate((element) => element.getBoundingClientRect().height)).toBeCloseTo(height, 1);
	await updateRadar(false);
	await page.setViewportSize({ width: 900, height: 900 });
	const resized = await layout();
	expect(resized.values).not.toEqual(before.values);
	const chatBounds = await page.locator('.chat-hud').boundingBox();
	expect(chatBounds!.x).toBeGreaterThanOrEqual(0);
	expect(chatBounds!.x + chatBounds!.width).toBeLessThanOrEqual(900);
});

for (const width of [800, 1920])
	test(`закриття OOC зберігає чат покадрово при затриманому поверненні радара: ${width}px`, async ({ page }) => {
		await game(page);
		await page.setViewportSize({ width, height: width === 800 ? 600 : 1080 });
		const history = page.locator('[data-chat-history]');
		const messages = Array.from({ length: 60 }, (_, index) => ({
			messageId: `ooc-history:${index}`,
			sequence: index + 1,
			serverTime: '12:00:00',
			type: 'ic',
			text: `Повідомлення ${index}. ${'Довгий рядок '.repeat((index % 4) + 1)}`,
			author: { displayName: 'Гравець', playerId: 1 },
			metadata: {},
		}));
		await sendChat(page, messages);
		await expect(history).toHaveAttribute('data-chat-history-count', '60');
		await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
		await expect.poll(() => history.evaluate((el) => el.scrollHeight - el.clientHeight - el.scrollTop)).toBeLessThanOrEqual(1);
		await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
		await expect(history).toBeHidden();
		await send(page, 'ui:hud', {
			visible: true,
			radarLayout: {
				left: 0.05,
				top: 0.774,
				right: 0.191,
				bottom: 0.95,
				width: 0.141,
				height: 0.176,
				mode: 'normal',
				visible: false,
			},
		});

		await sendChat(page, { ...messages[0], messageId: 'ooc-history:hidden', sequence: 61, text: 'Повідомлення під OOC' });
		await expect(history).toHaveAttribute('data-chat-history-count', '61');
		expect(await history.evaluate((el) => el.clientHeight)).toBeGreaterThan(0);
		await expect.poll(() => history.evaluate((el) => el.scrollHeight - el.clientHeight - el.scrollTop)).toBeLessThanOrEqual(1);
		const frames = await page.evaluate(async () => {
			const frames: { first: string | null; height: number; remaining: number; x: number; y: number }[] = [];
			window.postMessage({ type: 'ui:overlay-toggle', payload: { id: 'game-menu' } }, '*');
			for (let frame = 0; frame < 60; frame++) {
				await new Promise(requestAnimationFrame);

				// Keep the radar hidden beyond the former 300 ms timeout.
				if (frame === 30)
					window.postMessage(
						{
							type: 'ui:hud',
							payload: {
								visible: true,
								radarLayout: {
									left: 0.05,
									top: 0.774,
									right: 0.191,
									bottom: 0.95,
									width: 0.141,
									height: 0.176,
									mode: 'normal',
									visible: true,
								},
							},
						},
						'*',
					);
				const el = document.querySelector<HTMLElement>('[data-chat-history]')!;

				if (getComputedStyle(el).visibility === 'hidden') continue;
				frames.push({
					first: el.querySelector('[data-chat-ui-key]')?.getAttribute('data-chat-ui-key') ?? null,
					height: el.clientHeight,
					x: el.getBoundingClientRect().x,
					y: el.getBoundingClientRect().y,
					remaining: el.scrollHeight - el.clientHeight - el.scrollTop,
				});
			}
			return frames;
		});
		expect(frames.length).toBeGreaterThan(0);
		expect(new Set(frames.map((frame) => frame.first)).size).toBe(1);
		expect(new Set(frames.map((frame) => frame.height)).size).toBe(1);
		expect(new Set(frames.map((frame) => frame.x)).size).toBe(1);
		expect(new Set(frames.map((frame) => frame.y)).size).toBe(1);
		for (const frame of frames) expect(frame.remaining).toBeLessThanOrEqual(1);
		await send(page, 'ui:pause-state', undefined, { active: true });
		await expect(history).toBeHidden();
		await send(page, 'ui:pause-state', undefined, { active: false });
		await expect(history).toBeVisible();
	});

test('меню OOC працює окремо, зберігає глобальну шапку й закривається клавішею Escape', async ({ page }) => {
	const errors: string[] = [];
	page.on('pageerror', (error) => errors.push(error.message));
	await game(page);
	const infoPanel = page.locator('.ui-persistent-info-panel');
	await expect(infoPanel).toHaveAttribute('data-panel-background-enabled', 'true');
	await expect(infoPanel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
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
	expect(separated).toBeGreaterThanOrEqual(await hudGap(page));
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
	await expect(infoPanel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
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
	expect(await titlePanel.locator('h1').evaluate((el) => getComputedStyle(el).fontSize)).toBe(
		await infoPanel
			.locator('time')
			.first()
			.evaluate((el) => getComputedStyle(el).fontSize),
	);
	await expect(titlePanel).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.5)');
	expect(await titlePanel.evaluate((el) => getComputedStyle(el).borderRadius)).toBe(
		await infoPanel.evaluate((el) => getComputedStyle(el).borderRadius),
	);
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
	await page.keyboard.press('t');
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
			if (String(_input).endsWith('/ui-operation-clock')) return Response.json({ ok: true, epochMs: Date.now() });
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
			await expect(page.locator('#active-screen aside').first()).toHaveCSS('background-color', 'rgba(8, 15, 27, 0.9)');
			await expect(page.locator('#active-screen aside').first()).toHaveCSS('border-width', '0px');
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

const responsiveViewports = [
	[800, 600],
	[1024, 768],
	[1280, 720],
	[1366, 768],
	[1440, 900],
	[1600, 900],
	[1920, 1080],
	[2560, 1440],
	[3440, 1440],
	[3840, 2160],
] as const;
for (const [width, height] of responsiveViewports)
	test(`адаптивний HUD ${width}x${height}: композиція, стани та зміна радара`, async ({ page }, testInfo) => {
		await game(page);
		await page.setViewportSize({ width, height });
		await page.evaluate(() => {
			document.body.style.background = 'linear-gradient(125deg,#46545d,#152333 45%,#708176)';
		});
		await send(page, 'ui:compass', { heading: 225 });
		await send(page, 'ui:vehicle-hud', {
			visible: true,
			speed: 128,
			gear: '4',
			previousGear: '3',
			nextGear: '5',
			status: { engine: true, seatbelt: true, locks: true, fuel: true },
			fuel: { current: 48, capacity: 65 },
		});
		await sendChat(
			page,
			Array.from({ length: 80 }, (_, i) => ({
				messageId: `responsive:${i}`,
				sequence: i + 1,
				type: ['ic', 'me', 'do', 'try', 'ooc'][i % 5],
				text: `Повідомлення ${i + 1}: перевірка читабельності та прокручування історії.`,
				serverTime: '12:00:00',
				author: { displayName: 'Ігор Буревій', playerId: 1 },
				metadata: i % 5 === 3 ? { result: 'success' } : {},
			})),
		);
		await expect(page.locator('[data-chat-history]')).toHaveAttribute('data-chat-history-count', '80');
		await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
		const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
		await input.fill('Чернетка після зміни розміру');
		for (const mode of ['normal', 'expanded', 'full'] as const)
			for (const background of [true, false]) {
				const inset = background ? 0.025 : 0.04;
				const radarHeight = mode === 'normal' ? 0.185 : 0.46;
				const radarWidth = ((mode === 'normal' ? 0.258 : 0.397) * height) / width;
				const radarLayout = {
					left: inset,
					top: 1 - inset - radarHeight,
					right: inset + radarWidth,
					bottom: 1 - inset,
					width: radarWidth,
					height: radarHeight,
					mode,
					visible: true,
					safeZone: background ? 1 : 0.96,
				};
				await page.evaluate((plain) => {
					document.body.style.background = plain
						? 'repeating-linear-gradient(35deg,#e7eadf 0 10px,#cbd9dd 10px 24px)'
						: 'linear-gradient(125deg,#46545d,#152333 45%,#708176)';
				}, !background);
				await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: background });
				await send(page, 'ui:hud', {
					visible: true,
					time: '23:59',
					date: 'Сб 24.10.2026',
					playerId: 1234,
					onlineCount: 1500,
					airAlert: {
						status: background ? 'YELLOW' : 'RED',
						title: background ? 'ЗАГРОЗА' : 'РАКЕТНА',
						subtitle: background ? 'БПЛА' : 'НЕБЕЗПЕКА',
						icon: 'lucide:radar',
					},
					radarLayout,
					address: {
						district: 'Дуже довга назва району міста',
						street: 'Вулиця з дуже довгою назвою',
						crossing: 'Перехрестя біля лікарні',
					},
					zone: { type: background ? 'yellow' : 'green', id: 'test' },
					voiceActive: !background,
				});
				const addressHeight = (await page.locator('.ui-address-panel').boundingBox())!.height;
				const bodycamHeight = (await page.locator('.ui-bodycam-panel').boundingBox())!.height;
				expect(addressHeight).toBeCloseTo(bodycamHeight, 1);
				await page.evaluate((layout) => {
					let map = document.querySelector<HTMLElement>('#responsive-radar');
					if (!map) {
						map = document.createElement('div');
						map.id = 'responsive-radar';
						map.style.cssText =
							'position:fixed;background:repeating-linear-gradient(35deg,#708b8366 0 2px,#263c4588 2px 28px);border:1px solid #aabbbb66;pointer-events:none;z-index:-1';
						document.body.append(map);
					}
					Object.assign(map.style, {
						left: `${layout.left * 100}%`,
						top: `${layout.top * 100}%`,
						width: `${layout.width * 100}%`,
						height: `${layout.height * 100}%`,
					});
				}, radarLayout);
				const violations = () =>
					page.evaluate(() => {
						const selectors = [
							'#persistent-hud-layer section',
							'.ui-compass',
							'.chat-hud',
							'.ui-bodycam-panel',
							'.ui-address-panel',
							'[data-hud-region="radar-right"]',
							'#responsive-radar',
							'.ui-speedometer',
						];
						const boxes = selectors.map((selector) => ({
							selector,
							box: document.querySelector<HTMLElement>(selector)!.getBoundingClientRect(),
						}));
						const errors: string[] = [];
						const speedometer = document.querySelector('.ui-speedometer')!.getBoundingClientRect();
						const fuel = document.querySelector('.ui-speedometer-fuel-reading')!.getBoundingClientRect();
						const fuelDial = document.querySelector('.ui-speedometer-fuel-dial')!.getBoundingClientRect();
						if (fuel.left < fuelDial.left + 8 || fuel.right > fuelDial.right - 8) errors.push('Текст пального наближений до дуги');
						const speed = document.querySelector('[data-vehicle-speed]')!.getBoundingClientRect();
						const gear = document.querySelector('.ui-speedometer-gears')!.getBoundingClientRect();
						if (speed.bottom + 4 > gear.top) errors.push('Швидкість перекриває передачу');
						for (const element of document.querySelectorAll('.ui-speedometer strong, .ui-speedometer kbd, .ui-speedometer iconify-icon')) {
							if (element.closest('.sr-only') || element.getClientRects().length === 0) continue;
							const b = element.getBoundingClientRect();
							if (b.left < speedometer.left || b.right > speedometer.right || b.top < speedometer.top || b.bottom > speedometer.bottom)
								errors.push('Вміст спідометра обрізаний');
						}
						for (const { selector, box } of boxes)
							if (box.x < -1 || box.y < -1 || box.right > innerWidth + 1 || box.bottom > innerHeight + 1)
								errors.push(`${selector}: за межами ${JSON.stringify(box)}`);
						for (let i = 0; i < boxes.length; i++)
							for (let j = i + 1; j < boxes.length; j++) {
								const a = boxes[i]!,
									b = boxes[j]!;
								if (
									Math.min(a.box.right, b.box.right) - Math.max(a.box.left, b.box.left) > 1 &&
									Math.min(a.box.bottom, b.box.bottom) - Math.max(a.box.top, b.box.top) > 1
								)
									errors.push(`${a.selector} перетинає ${b.selector}`);
							}
						return errors;
					});
				await expect.poll(violations, { timeout: 5000 }).toEqual([]);
				await expect(input).toHaveValue('Чернетка після зміни розміру');
				await expect(page.locator('.chat-composer')).toHaveAttribute('data-panel-background-enabled', 'true');
				if (!background)
					for (const selector of ['.ui-address-panel', '.ui-bodycam-panel', '.ui-compass', '.ui-persistent-info-panel', '.ui-speedometer'])
						await expect
							.poll(() => page.locator(selector).evaluate((el) => getComputedStyle(el).backgroundColor))
							.toMatch(/rgba\([^)]*,\s*0\)$/);
				await page.screenshot({ path: testInfo.outputPath(`${width}x${height}-${mode}-${background ? 'glass' : 'plain'}.png`) });
			}
		await input.press('Escape');
		await expect(input).toHaveCount(0);
	});

test('адаптивний чат: компактні повідомлення Full HD, чернетка та ручна прокрутка після resize', async ({ page }, testInfo) => {
	await game(page);
	await sendChat(
		page,
		Array.from({ length: 80 }, (_, i) => ({
			messageId: `density:${i}`,
			sequence: i + 1,
			serverTime: '12:00:00',
			type: 'ic',
			text: '123',
			author: { displayName: 'Ігор Буревій', playerId: 1 },
			metadata: {},
		})),
	);
	const history = page.locator('[data-chat-history]');
	await expect(history).toHaveAttribute('data-chat-history-count', '80');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await input.fill('Збережена чернетка');
	const measureDensity = () =>
		history.evaluate((el) => {
			const box = el.getBoundingClientRect();
			const rows = [...el.querySelectorAll<HTMLElement>('article')].filter((row) => {
				const b = row.getBoundingClientRect();
				return b.top >= box.top && b.bottom <= box.bottom;
			});
			return { count: rows.length, font: parseFloat(getComputedStyle(el.querySelector('p')!).fontSize) };
		});
	await expect.poll(() => history.evaluate((el) => el.getBoundingClientRect().top)).toBe(0);
	await expect.poll(async () => (await measureDensity()).font).toBeLessThanOrEqual(15);
	await expect.poll(async () => (await measureDensity()).count).toBeGreaterThanOrEqual(5);
	await expect.poll(() => page.locator('.chat-hud').evaluate((el) => el.getBoundingClientRect().width)).toBeLessThanOrEqual(590);
	await page.screenshot({ path: testInfo.outputPath('fullhd-short-messages.png') });
	await manuallyScroll(page, 'Home');
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	for (const viewport of [
		{ width: 800, height: 600 },
		{ width: 2560, height: 1440 },
		{ width: 1920, height: 1080 },
	]) {
		await page.setViewportSize(viewport);
		await expect(input).toHaveValue('Збережена чернетка');
		await expect(history).toHaveAttribute('data-chat-history-count', '80');
		await expect(history).toHaveAttribute('data-follow-latest', 'false');
		if (viewport.width === 2560)
			await expect
				.poll(() =>
					history
						.locator('p')
						.first()
						.evaluate((el) => parseFloat(getComputedStyle(el).fontSize)),
				)
				.toBeCloseTo(20, 0);
	}
});

test('порожня історія не залишає зайвого відступу перед формою чату', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(page.getByRole('textbox', { name: 'Текст повідомлення' })).toBeVisible();
	await expect
		.poll(() =>
			page.evaluate(() => {
				const form = document.querySelector('.chat-composer')!.getBoundingClientRect();
				const chat = document.querySelector('.chat-hud')!.getBoundingClientRect();
				return form.top - chat.top;
			}),
		)
		.toBe(0);
});

test('спідометр: посадка, вихід, дані, індикатори, фон і централізована видимість HUD', async ({ page }, testInfo) => {
	await game(page);
	const panel = page.getByRole('group', { name: 'Спідометр', exact: true });
	await expect(panel).toBeHidden();
	const sample = {
		visible: true,
		speed: 87,
		gear: '3',
		previousGear: '2',
		nextGear: '4',
		fuel: { current: 48, capacity: 65 },
		status: { engine: true, seatbelt: true, locks: true, fuel: true },
	};
	await send(page, 'ui:vehicle-hud', sample);
	await expect(panel).toBeVisible();
	await expect(panel.locator('[data-vehicle-speed]')).toHaveText('87');
	await expect(panel.locator('[data-vehicle-speed]')).toHaveCSS('font-style', 'normal');
	await expect(panel.locator('[data-vehicle-speed]')).toHaveCSS('color', 'rgb(255, 255, 255)');
	await expect(panel.locator('[data-vehicle-gear]')).toHaveText('3');
	await expect(panel.locator('[data-vehicle-gear]')).toHaveCSS('font-style', 'normal');
	await expect(panel.locator('[data-vehicle-previous-gear]')).toHaveText('2');
	await expect(panel.locator('[data-vehicle-next-gear]')).toHaveText('4');
	await expect(panel.locator('[data-vehicle-fuel-current]')).toHaveText('48');
	await expect(panel.locator('[data-vehicle-fuel-capacity]')).toHaveText('65 л');
	await expect(panel.locator('[data-vehicle-fuel-current]')).toHaveCSS('color', 'rgb(94, 233, 181)');
	await expect(panel.locator('[data-vehicle-fuel-capacity]')).toHaveCSS('color', 'rgb(94, 233, 181)');
	const panelBounds = (await panel.boundingBox())!;
	const statusesBounds = (await panel.locator('.ui-speedometer-statuses').boundingBox())!;
	const arcEndpointX = await panel.locator('.ui-speedometer-dial .ui-speedometer-track').evaluate((element) => {
		const path = element as SVGGeometryElement;
		const endpoint = path.getPointAtLength(path.getTotalLength());
		if (endpoint === 'ui-operation-clock') return Response.json({ ok: true, epochMs: Date.now() });
		return new DOMPoint(endpoint.x, endpoint.y).matrixTransform(path.getScreenCTM()!).x;
	});
	expect(Math.abs(statusesBounds.x + statusesBounds.width - arcEndpointX)).toBeLessThan(panelBounds.width * 0.015);
	const fuelArcBounds = (await panel.locator('.ui-speedometer-fuel-arc').boundingBox())!;
	expect(fuelArcBounds.width).toBeGreaterThan(panelBounds.width * 0.27);
	await expect(panel.locator('.ui-speedometer-fuel-dial')).toHaveCSS('overflow', 'visible');
	const firstStatusIcon = panel.locator('.ui-speedometer-indicator iconify-icon').first();
	const firstStatusKey = panel.locator('.ui-speedometer-indicator kbd').first();
	expect((await firstStatusIcon.boundingBox())!.height).toBeGreaterThanOrEqual((await firstStatusKey.boundingBox())!.height * 0.95);
	const gearPanel = panel.locator('.ui-speedometer-gears');
	const gearText = () => panel.locator('[data-vehicle-gear]');
	const highlight = panel.locator('.ui-speedometer-gear-highlight');
	const fixedHighlight = (await highlight.boundingBox())!;
	await page.emulateMedia({ reducedMotion: 'reduce' });
	await send(page, 'ui:vehicle-hud', { ...sample, gear: '4', previousGear: '3', nextGear: '5' });
	await expect(gearPanel).toHaveAttribute('data-gear-moving', 'true');
	const frames = await page.evaluate(async (sample) => {
		const gears = document.querySelector<HTMLElement>('.ui-speedometer-gears')!;
		const highlight = gears.querySelector('.ui-speedometer-gear-highlight')!;
		const samples: { time: number; position: number; highlightX: number }[] = [];
		let target = '4';
		let published = '';
		let start = 0;
		return await new Promise<typeof samples>((resolve) => {
			const tick = (now: number) => {
				if (!start) start = now;
				const elapsed = now - start;
				target = elapsed >= 340 ? '5' : elapsed >= 220 ? '2' : elapsed >= 100 ? '6' : '4';
				// Same-gear telemetry continues at 20 Hz while shifts skip and reverse.
				const signature = target + ':' + Math.floor(elapsed / 50);
				if (signature !== published) {
					window.postMessage(
						{
							type: 'ui:vehicle-hud',
							payload: { ...sample, gear: target, previousGear: String(Number(target) - 1), nextGear: String(Number(target) + 1) },
						},
						'*',
					);
					published = signature;
				}
				samples.push({ time: now, position: Number(gears.dataset.gearPosition), highlightX: highlight.getBoundingClientRect().x });
				if (elapsed >= 1200) resolve(samples);
				else requestAnimationFrame(tick);
			};
			requestAnimationFrame(tick);
		});
	}, sample);
	expect(frames.filter((frame) => Math.abs(frame.position - Math.round(frame.position)) > 0.01).length).toBeGreaterThan(10);
	for (let index = 1; index < frames.length; index++) {
		const previous = frames[index - 1];
		const frame = frames[index];
		expect(Math.abs(frame.position - previous.position) / ((frame.time - previous.time) / 1000)).toBeLessThan(60);
		expect(Math.abs(frame.highlightX - fixedHighlight.x)).toBeLessThan(0.1);
	}
	await expect(gearPanel).toHaveAttribute('data-gear-moving', 'false');
	await expect(gearText()).toHaveText('5');
	const activeDigit = (await panel.locator('[data-gear-index="5"]').boundingBox())!;
	expect(Math.abs(activeDigit.x + activeDigit.width / 2 - fixedHighlight.x - fixedHighlight.width / 2)).toBeLessThan(0.5);
	await send(page, 'ui:vehicle-hud', { ...sample, gear: '2', previousGear: '1', nextGear: '3' });
	await expect(gearPanel).toHaveAttribute('data-gear-moving', 'true');
	await expect(gearText()).toHaveText('2');
	await expect(gearPanel).toHaveAttribute('data-gear-moving', 'false');
	for (const [current, low] of [
		[14, false],
		[13, true],
		[0, true],
		[65, false],
	] as const) {
		await send(page, 'ui:vehicle-hud', { ...sample, fuel: { current, capacity: 65 } });
		await expect(panel.locator('.ui-speedometer-fuel-arc')).toHaveAttribute('data-low-fuel', String(low));
		await expect(panel.locator('[data-vehicle-fuel-current]')).toHaveText(String(current));
	}
	await send(page, 'ui:vehicle-hud', sample);
	await expect(panel.locator('.ui-speedometer-units')).toHaveText('км/год');
	await expect(panel.locator('[data-vehicle-indicator="turnLeft"]')).toHaveAttribute('data-active', 'false');
	await expect(panel.locator('[data-vehicle-indicator="turnRight"]')).toHaveAttribute('data-active', 'false');
	await expect(panel.locator('[data-vehicle-indicator]')).toHaveCount(6);
	for (const key of ['engine', 'seatbelt', 'locks', 'fuel'])
		await expect(panel.locator(`[data-vehicle-indicator="${key}"]`)).toHaveAttribute('data-active', 'true');
	await expect(panel.locator('kbd')).toHaveText(['Q', 'Tab', 'L']);
	for (const [speed, offset] of [
		[0, 100],
		[120, 50],
		[300, 0],
	]) {
		await send(page, 'ui:vehicle-hud', { ...sample, speed });
		await expect(panel.locator('.ui-speedometer-progress')).toHaveAttribute('style', `stroke-dashoffset:${offset}`);
	}
	await send(page, 'ui:vehicle-hud', { ...sample, status: { ...sample.status, engine: false } });
	await expect(panel.locator('[data-vehicle-indicator="engine"]')).toHaveAttribute('data-active', 'false');
	await expect(panel.locator('[data-vehicle-speed]')).toHaveCSS('color', 'rgb(141, 148, 158)');
	await expect(panel.locator('[data-vehicle-indicator="seatbelt"]')).toHaveAttribute('data-active', 'true');
	for (const gear of ['N', 'R', '—', '6']) {
		await send(page, 'ui:vehicle-hud', { ...sample, gear, speed: gear === 'N' ? 0 : 123 });
		if (gear === '—') {
			await expect(panel.locator('.ui-speedometer-gears')).toBeHidden();
			await expect(gearText()).toHaveText('');
		} else {
			await expect(panel.locator('.ui-speedometer-gears')).toBeVisible();
			await expect(gearText()).toHaveText(gear);
			await expect(gearPanel).toHaveAttribute('data-gear-moving', 'false');
		}
	}
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
	await expect(panel).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await expect(panel).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await expect(panel).not.toHaveCSS('text-shadow', 'none');
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: true });
	await expect(panel).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await expect(panel).toHaveCSS('border-top-width', '0px');
	await send(page, 'ui:pause-state', undefined, { active: true });
	await expect(panel).toBeHidden();
	await send(page, 'ui:pause-state', undefined, { active: false });
	await expect(panel).toBeVisible();
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(panel).toBeHidden();
	await page.keyboard.press('Escape');
	await expect(panel).toBeVisible();
	await send(page, 'ui:vehicle-hud', { visible: false });
	await expect(panel).toBeHidden();
	await send(page, 'ui:vehicle-hud', sample);
	await expect(panel).toBeVisible();
	await send(
		page,
		'ui:screen',
		{ id: 'character-selection', data: { characters: [], selectedCharacterId: null } },
		{ visible: true, revision: 100 },
	);
	await expect(panel).toBeHidden();
	await send(page, 'ui:screen', { id: 'game', data: {} }, { visible: true, revision: 101 });
	await expect(panel).toBeVisible();
	await expect(page.locator('.ui-speedometer')).toHaveCount(1);
	await page.screenshot({ path: testInfo.outputPath('speedometer-fullhd.png') });
	for (const [width, height] of [
		[800, 600],
		[1280, 720],
		[2560, 1440],
		[3440, 1440],
	]) {
		await page.setViewportSize({ width: width!, height: height! });
		for (const key of await panel.locator('kbd').all()) {
			const fits = await key.evaluate((element) => {
				const text = document.createRange();
				text.selectNodeContents(element);
				return text.getBoundingClientRect().width <= element.clientWidth;
			});
			expect(fits).toBe(true);
		}
	}
});

test('тимчасовий чат зберігає налаштування, приховує архів і незалежно прибирає лише нові повідомлення', async ({ page }) => {
	await game(page);
	const message = (id: string, sequence: number, text: string) => ({
		messageId: id,
		sequence,
		serverTime: '12:00:00',
		type: 'ic',
		text,
		author: { playerId: 2, displayName: 'Гравець' },
		metadata: {},
	});
	await sendChat(page, [message('transient:old', 1, 'Старе повідомлення')]);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const toggle = page.getByRole('switch', { name: 'Тимчасові повідомлення чату', exact: true });
	await toggle.click();
	await expect(toggle).toHaveAttribute('aria-checked', 'true');
	const slider = page.locator('#chat-transient-duration');
	await expect(slider).toHaveValue('10');
	await slider.evaluate((input: HTMLInputElement) => {
		input.value = '3';
		input.dispatchEvent(new Event('change', { bubbles: true }));
	});
	await expect(slider).toHaveValue('3');
	await expect
		.poll(() =>
			page.evaluate(
				() =>
					(window as unknown as { playerSettings: { chatTransientDurationSeconds: number } }).playerSettings.chatTransientDurationSeconds,
			),
		)
		.toBe(3);
	await page.keyboard.press('Escape');
	const history = page.locator('[data-chat-history]');
	const feed = page.locator('[data-chat-transient]');
	await expect(history).toBeHidden();
	await expect(feed.locator('article')).toHaveCount(0);
	await sendChat(page, message('transient:a', 2, 'Нове повідомлення А'));
	await expect(feed).toContainText('Нове повідомлення А');
	await page.waitForTimeout(1500);
	await sendChat(page, message('transient:b', 3, 'Нове повідомлення Б'));
	// Re-delivery must not restart A's lifetime.
	await sendChat(page, message('transient:a', 2, 'Нове повідомлення А'));
	await expect(feed.locator('article').filter({ hasText: 'Нове повідомлення А' })).toHaveCount(0, { timeout: 2500 });
	await expect(feed).toContainText('Нове повідомлення Б');
	await sendChat(page, [message('transient:snapshot', 4, 'Повідомлення із синхронізації')]);
	await expect(feed).not.toContainText('Повідомлення із синхронізації');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toBeVisible();
	for (const text of ['Старе повідомлення', 'Нове повідомлення А', 'Нове повідомлення Б', 'Повідомлення із синхронізації'])
		await expect(history).toContainText(text);
	await page.keyboard.press('Escape');
	await expect(history).toBeHidden();
	await expect(feed.locator('article')).toHaveCount(0, { timeout: 5000 });
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toContainText('Нове повідомлення А');
	await page.keyboard.press('Escape');
	await expect(feed.locator('article')).toHaveCount(0);
	await send(page, 'ui:notification', { type: 'info', title: 'Оператор', message: 'Новий персональний результат' });
	await expect(feed).toContainText('Новий персональний результат');
});

test('тимчасовий чат обмежує чергу, очищується під OOC і скидається між персонажами', async ({ page }) => {
	await game(page);
	await send(page, 'ui:user-settings', { chatTransientEnabled: true, chatTransientDurationSeconds: 3 });
	await page.evaluate(() => {
		for (let i = 1; i <= 40; i++)
			window.postMessage(
				{
					type: 'chat:message',
					payload: {
						recipientCharacterId: 'character-1',
						serverSessionId: 'test-session',
						message: {
							messageId: 'transient:burst:' + i,
							sequence: i,
							serverTime: '12:00:00',
							type: 'ic',
							text: 'Пакет повідомлень ' + i,
							author: { playerId: 2, displayName: 'Гравець' },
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
	const feed = page.locator('[data-chat-transient]');
	const history = page.locator('[data-chat-history]');
	await expect(history).toHaveAttribute('data-chat-history-count', '40');
	await expect(feed.locator('article')).toHaveCount(32);
	await expect(feed).toContainText('Пакет повідомлень 40');
	await expect(feed).not.toContainText('Пакет повідомлень 1\n');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(feed).toBeHidden();
	await expect(feed.locator('article')).toHaveCount(0, { timeout: 5000 });
	await page.keyboard.press('Escape');
	await expect(feed.locator('article')).toHaveCount(0);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toBeVisible();
	await expect(history).toContainText('Пакет повідомлень 40');
	await expect(history).toHaveAttribute('data-chat-history-count', '40');
	await page.keyboard.press('Escape');
	await send(page, 'ui:notification', { type: 'info', title: 'Оператор', message: 'Старий персонаж' });
	await expect(feed).toContainText('Старий персонаж');
	await send(page, 'chat:context', { characterId: 'character-2', serverSessionId: 'test-session' });
	await expect(feed.locator('article')).toHaveCount(0);
	await expect(history).toHaveAttribute('data-chat-history-count', '0');
	await send(page, 'ui:notification', { type: 'info', title: 'Оператор', message: 'Новий персонаж' });
	await expect(feed).toContainText('Новий персонаж');
	await expect(feed).not.toContainText('Старий персонаж');
});

test('тимчасовий режим зберігає віртуалізацію великого архіву і ручну прокрутку при відкритті форми', async ({ page }) => {
	await game(page);
	await page.setViewportSize({ width: 800, height: 600 });
	await send(page, 'ui:user-settings', { chatTransientEnabled: true, chatTransientDurationSeconds: 10 });
	await sendChat(
		page,
		Array.from({ length: 5000 }, (_, i) => ({
			messageId: 'transient:archive:' + i,
			sequence: i + 1,
			serverTime: '12:00:00',
			type: 'ic',
			text: 'Архівний рядок ' + i,
			author: { playerId: 2, displayName: 'Гравець' },
			metadata: {},
		})),
	);
	const history = page.locator('[data-chat-history]');
	const feed = page.locator('[data-chat-transient]');
	await expect(history).toHaveAttribute('data-chat-history-count', '5000');
	await expect(feed.locator('article')).toHaveCount(0);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toBeVisible();
	await expect(history).toContainText('Архівний рядок 4999');
	expect(await history.locator('article').count()).toBeLessThan(50);
	await history.hover();
	await page.mouse.wheel(0, -450);
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	const visibleRow = await history.evaluate((el) => {
		const box = el.getBoundingClientRect();
		return Array.from(el.querySelectorAll<HTMLElement>('article'))
			.find((row) => row.getBoundingClientRect().top >= box.top)
			?.getAttribute('data-chat-ui-key');
	});
	expect(visibleRow).toBeTruthy();
	await page.keyboard.press('Escape');
	await send(page, 'ui:notification', { type: 'info', title: 'Оператор', message: 'Новий результат поверх архіву' });
	await expect(feed).toContainText('Новий результат поверх архіву');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toBeVisible();
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	await expect(history.locator(`article[data-chat-ui-key="${visibleRow}"]`)).toBeAttached();
	expect(await history.locator('article').count()).toBeLessThan(50);
	await page.keyboard.press('Escape');
	await send(page, 'ui:user-settings', { chatTransientEnabled: false });
	await expect(history).toBeVisible();
	await expect(feed).toBeHidden();
	await send(page, 'ui:user-settings', { chatTransientEnabled: true });
	await expect(history).toBeHidden();
	await expect(feed.locator('article')).toHaveCount(0);
});

test('видимість серверних відігровок зберігається окремо від ручного RP, а приватна невдача показує toast', async ({ page }) => {
	await game(page);
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const toggle = page.getByRole('switch', { name: 'Приховувати автоматичні повідомлення', exact: true });
	await expect(toggle).toHaveAttribute('aria-checked', 'false');
	await toggle.click();
	await expect(toggle).toHaveAttribute('aria-checked', 'true');
	await expect
		.poll(() =>
			page.evaluate(
				() => (window as unknown as { playerSettings: { chatServerRoleplayEnabled: boolean } }).playerSettings.chatServerRoleplayEnabled,
			),
		)
		.toBe(false);
	await page.keyboard.press('Escape');
	await sendChat(page, {
		messageId: 'manual:visible',
		sequence: 1,
		serverTime: '12:00:00',
		type: 'me',
		text: 'ручна відігровка гравця.',
		author: { playerId: 2, displayName: 'Гравець' },
		metadata: {},
	});
	const history = page.locator('[data-chat-history]');
	await expect(history).toBeVisible();
	await expect(history).toContainText('ручна відігровка гравця.');
	await sendChat(page, {
		messageId: 'automatic:visible',
		sequence: 2,
		serverTime: '12:00:01',
		type: 'try',
		text: 'автоматично сісти за кермо.',
		automatic: true,
		author: { playerId: 2, displayName: 'Гравець' },
		metadata: { result: 'failure' },
	});
	await expect(history).toHaveAttribute('data-chat-history-count', '2');
	await expect(history).not.toContainText('автоматично сісти за кермо.');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toBeVisible();
	await expect(history).not.toContainText('автоматично сісти за кермо.');
	await expect(history).toContainText('ручна відігровка гравця.');
	await page.keyboard.press('Escape');
	await expect(history).not.toContainText('автоматично сісти за кермо.');
	await send(page, 'ui:notification', {
		type: 'error',
		title: 'Транспорт',
		message: 'Двері автомобіля замкнені; сісти на водійське місце не вдалося.',
	});
	const toast = page.locator('.ui-notification-surface').filter({ hasText: 'Двері автомобіля замкнені' });
	await expect(toast).toBeVisible();
	await expect(toast).toContainText('Транспорт');
	await expect(history).not.toContainText('Двері автомобіля замкнені');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(toggle).toHaveAttribute('aria-checked', 'true');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(toggle).toHaveAttribute('aria-checked', 'false');
	await page.keyboard.press('Escape');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toContainText('автоматично сісти за кермо.');
	await expect(history).toContainText('ручна відігровка гравця.');
	await expect(history).toHaveAttribute('data-chat-history-count', '2');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false, chatTransientEnabled: true });
	await expect(history).not.toContainText('автоматично сісти за кермо.');
	await page.keyboard.press('Escape');
	const preview = page.locator('[data-chat-transient]');
	await sendChat(page, {
		messageId: 'automatic:transient',
		sequence: 3,
		serverTime: '12:00:02',
		type: 'me',
		text: 'прихована тимчасова відігровка.',
		automatic: true,
		author: { playerId: 2, displayName: 'Гравець' },
		metadata: {},
	});
	await expect(preview).not.toContainText('прихована тимчасова відігровка.');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).not.toContainText('прихована тимчасова відігровка.');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(history).toContainText('прихована тимчасова відігровка.');
});

test('сповіщення про стан у HUD фільтруються разом з автоматичним RP, службові результати залишаються', async ({ page }) => {
	await game(page);
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false });
	const base = { serverTime: '12:00:00', type: 'system', author: { playerId: 0, displayName: 'Система' }, metadata: {} };
	await sendChat(page, { ...base, messageId: 'hud-state:1', sequence: 1, text: 'Ви в зеленій зоні.', automatic: true });
	await sendChat(page, { ...base, messageId: 'service:2', sequence: 2, text: 'Каталог збережено.' });
	const history = page.locator('[data-chat-history]');
	await expect(history).not.toContainText('Ви в зеленій зоні.');
	await expect(history).toContainText('Каталог збережено.');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).not.toContainText('Ви в зеленій зоні.');
	await expect(history).toContainText('Каталог збережено.');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(history).toContainText('Ви в зеленій зоні.');
	await expect(history).toHaveAttribute('data-chat-history-count', '2');
});

test('приховані серверні відігровки не залишають прогалин у великій історії та не зсувають ручну прокрутку', async ({ page }) => {
	await game(page);
	await page.setViewportSize({ width: 800, height: 600 });
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false });
	await sendChat(
		page,
		Array.from({ length: 5000 }, (_, i) => ({
			messageId: 'filtered:archive:' + i,
			sequence: i + 1,
			serverTime: '12:00:00',
			type: 'me',
			text: (i % 2 === 0 ? 'Автоматична дія ' : 'Ручна дія ') + i,
			...(i % 2 === 0 ? { automatic: true } : {}),
			author: { playerId: 2, displayName: 'Гравець' },
			metadata: {},
		})),
	);
	const history = page.locator('[data-chat-history]');
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect(history).toHaveAttribute('data-chat-history-count', '5000');
	await expect(history).toContainText('Ручна дія 4999');
	await expect(history).not.toContainText('Автоматична дія');
	expect(await history.locator('article').count()).toBeLessThan(50);
	await history.hover();
	await page.mouse.wheel(0, -450);
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	const anchor = await history.evaluate((el) => {
		const top = el.getBoundingClientRect().top;
		const row = Array.from(el.querySelectorAll<HTMLElement>('article')).find((row) => row.getBoundingClientRect().top >= top);
		return row ? { key: row.dataset.chatUiKey, offset: row.getBoundingClientRect().top - top } : null;
	});
	expect(anchor?.key).toBeTruthy();
	await sendChat(page, {
		messageId: 'filtered:live',
		sequence: 5001,
		serverTime: '12:00:01',
		type: 'do',
		text: 'Нова автоматична дія.',
		automatic: true,
		author: { playerId: 2, displayName: 'Гравець' },
		metadata: {},
	});
	await expect(history).toHaveAttribute('data-new-message-count', '0');
	const row = history.locator(`article[data-chat-ui-key="${anchor!.key}"]`);
	await expect(row).toBeAttached();
	await expect
		.poll(async () =>
			Math.abs(
				(await row.evaluate((el) => el.getBoundingClientRect().top)) -
					(await history.evaluate((el) => el.getBoundingClientRect().top)) -
					anchor!.offset,
			),
		)
		.toBeLessThan(3);
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(history).toContainText('Автоматична дія');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false });
	await expect(history).not.toContainText('Автоматична дія');
	await expect(history).not.toContainText('Нова автоматична дія.');
});

test('приховування серверних відігровок зберігає місце читання при скороченні історії', async ({ page }) => {
	await game(page);
	await page.setViewportSize({ width: 800, height: 600 });
	await sendChat(
		page,
		Array.from({ length: 200 }, (_, i) => ({
			messageId: 'anchor:' + i,
			sequence: i + 1,
			serverTime: '12:00:00',
			type: 'me',
			text: 'Рядок ' + i,
			...(i % 2 === 0 ? { automatic: true } : {}),
			author: { playerId: 2, displayName: 'Гравець' },
			metadata: {},
		})),
	);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const history = page.locator('[data-chat-history]');
	await history.hover();
	await page.mouse.wheel(0, -4500);
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	await page.waitForTimeout(250);
	const anchor = await history.evaluate((el) => {
		const box = el.getBoundingClientRect();
		const contentTop = box.top + el.clientTop + (Number.parseFloat(getComputedStyle(el).paddingTop) || 0);
		const row = Array.from(el.querySelectorAll<HTMLElement>('article')).find(
			(row) =>
				Number(row.dataset.chatMessageId?.split(':').at(-1)) % 2 === 1 &&
				row.getBoundingClientRect().top >= contentTop &&
				row.getBoundingClientRect().top < box.bottom,
		);
		return row ? { key: row.dataset.chatUiKey, offset: row.getBoundingClientRect().top - box.top } : null;
	});
	expect(anchor?.key).toBeTruthy();
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false });
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	const row = history.locator(`article[data-chat-ui-key="${anchor!.key}"]`);
	await expect(row).toBeAttached();
	await expect
		.poll(async () =>
			Math.abs(
				(await row.evaluate((el) => el.getBoundingClientRect().top)) -
					(await history.evaluate((el) => el.getBoundingClientRect().top)) -
					anchor!.offset,
			),
		)
		.toBeLessThan(3);
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	await expect(row).toBeAttached();
	await expect
		.poll(async () =>
			Math.abs(
				(await row.evaluate((el) => el.getBoundingClientRect().top)) -
					(await history.evaluate((el) => el.getBoundingClientRect().top)) -
					anchor!.offset,
			),
		)
		.toBeLessThan(3);
});

test('лічильник непрочитаного перераховується при приховуванні серверних відігровок', async ({ page }) => {
	await game(page);
	await page.setViewportSize({ width: 800, height: 600 });
	await sendChat(
		page,
		Array.from({ length: 100 }, (_, i) => ({
			messageId: 'read:' + i,
			sequence: i + 1,
			serverTime: '12:00:00',
			type: 'me',
			text: 'Рядок ' + i,
			author: { playerId: 2, displayName: 'Гравець' },
			metadata: {},
		})),
	);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const history = page.locator('[data-chat-history]');
	await history.hover();
	await page.mouse.wheel(0, -450);
	await expect(history).toHaveAttribute('data-follow-latest', 'false');
	const incoming = { serverTime: '12:00:00', type: 'me', author: { playerId: 2, displayName: 'Гравець' }, metadata: {} };
	await sendChat(page, { ...incoming, messageId: 'unread:auto', sequence: 101, text: 'Автоматична дія.', automatic: true });
	await expect(history).toHaveAttribute('data-new-message-count', '1');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false });
	await expect(history).toHaveAttribute('data-new-message-count', '0');
	await sendChat(page, { ...incoming, messageId: 'unread:manual', sequence: 102, text: 'Ручна дія.' });
	await expect(history).toHaveAttribute('data-new-message-count', '1');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(history).toHaveAttribute('data-new-message-count', '2');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: false });
	await expect(history).toHaveAttribute('data-new-message-count', '1');
	await page.getByRole('button', { name: 'До останніх повідомлень, нових: 1', exact: true }).click();
	await expect(history).toHaveAttribute('data-new-message-count', '0');
	await send(page, 'ui:user-settings', { chatServerRoleplayEnabled: true });
	await expect(history).toHaveAttribute('data-new-message-count', '0');
});

test('адреса перемикається між компасом і мапою, зони видимі без підкладки', async ({ page }) => {
	await game(page);
	const oldAddress = page.locator('.ui-address-panel');
	const compass = page.locator('.ui-compass');
	const district = compass.locator('.ui-compass-address-district');
	await expect(oldAddress).toBeVisible();
	await expect(district).toBeHidden();
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	const setting = page.getByRole('switch', { name: 'Адреса в компасі', exact: true });
	await setting.click();
	await expect(setting).toHaveAttribute('aria-checked', 'true');
	await page.getByRole('switch', { name: 'Показувати компас', exact: true }).click();
	await expect(setting).toBeHidden();
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await expect(oldAddress).toBeVisible();
	await send(page, 'ui:user-settings', { compassEnabled: true, compassAddressEnabled: true, hudPanelBackgroundEnabled: false });
	await expect(oldAddress).toBeHidden();
	await expect(district).toBeVisible();
	const colors: string[] = [];
	for (const type of ['yellow', 'green', 'normal']) {
		await send(page, 'ui:hud', { visible: true, zone: { type, id: 'test' } });
		await expect(compass).toHaveAttribute('data-zone', type);
		await expect(compass.locator('.ui-compass-backdrop')).toBeHidden();
		const color = await compass.locator('.ui-compass-heading').evaluate((el) => getComputedStyle(el).color);
		colors.push(color);
		if (type !== 'normal') {
			await expect(district).toHaveCSS('color', color);
			await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: true });
			await expect(compass.locator('.ui-compass-backdrop')).toBeVisible();
			await expect(district).toHaveCSS('color', color);
			await expect(compass.locator('.ui-compass-address-street')).toHaveCSS('color', color);
			await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
		}
	}
	expect(new Set(colors).size).toBe(3);
});

test('погода узгоджена з часом, без вигаданої температури та значка рації', async ({ page }) => {
	await game(page);
	const weather = page.getByRole('group', { name: 'Поточна погода', exact: true });
	await expect(weather).toBeHidden();
	for (const width of [800, 1920, 2560]) {
		await page.setViewportSize({ width, height: 1080 });
		await send(page, 'ui:hud', {
			visible: true,
			time: '00:25',
			date: 'Ср 04.11.2026',
			weather: { label: 'Похмуро', icon: 'lucide:cloud', temperature: '-7 °C' },
		});
		await expect(weather).toBeVisible();
		await expect(weather.locator('strong')).toHaveAttribute('aria-label', '-7 °C');
		const font = await page
			.locator('.ui-persistent-info-panel time')
			.first()
			.evaluate((el) => getComputedStyle(el).fontSize);
		await expect(weather.locator('strong')).toHaveCSS('font-size', font);
		const box = (await page.locator('.ui-persistent-header').boundingBox())!;
		expect(box.x).toBeGreaterThanOrEqual(0);
		expect(box.x + box.width).toBeLessThanOrEqual(width);
	}
	await send(page, 'ui:hud', { visible: true, weather: { label: 'Похмуро', icon: 'lucide:cloud' } });
	await expect(weather.locator('strong')).toBeHidden();
	await expect(page.locator('.ui-persistent-header iconify-icon[icon="lucide:radio-tower"]')).toHaveCount(0);
});

test('КД операторської дії показується лише тостом', async ({ page }) => {
	await game(page);
	const result = await page.evaluate(async () => {
		const original = window.fetch;
		window.fetch = async (input, options) =>
			String(input).endsWith('/operator-action') ? Response.json({ ok: false, cooldown: true }) : original(input, options);
		const { UiApplication } = await import('/core/application/ui-application.ts');
		const { NuiBridge } = await import('/core/nui-bridge.ts');
		let nui: import('../../src/UI/core/ui-module').UiModuleContext['nui'] | undefined;
		const app = new UiApplication(
			[
				{
					id: 'cooldown-test',
					register(context) {
						nui = context.nui;
					},
				},
			],
			new NuiBridge(),
		);
		app.initialize();
		let notices = 0;
		app.notifications.route((input) => {
			if (input.title === 'Оператор') {
				notices++;
				return 'chat';
			}
		});
		try {
			await nui!.post('operator-action', { action: 'zones-debug' });
			return { notices, toasts: app.notifications.snapshot().map(({ type, title, message }) => ({ type, title, message })) };
		} finally {
			app.destroy();
			window.fetch = original;
		}
	});
	expect(result).toEqual({
		notices: 0,
		toasts: [{ type: 'warning', title: 'Дія недоступна', message: 'Зачекайте перед наступною дією.' }],
	});
});

test('іконки потреб масштабують сам SVG, а не лише контейнер', async ({ page }) => {
	await game(page);
	const icons = page.locator('.ui-need iconify-icon');
	// Inline icon data makes the actual Iconify shadow SVG independent of its CDN.
	await icons.evaluateAll((elements) =>
		elements.forEach((element) => {
			(element as HTMLElement & { icon: unknown }).icon = { body: '<path d="M2 2h20v20H2z"/>', width: 24, height: 24 };
		}),
	);
	for (const [width, height, size] of [
		[1280, 720, 30],
		[1920, 1080, 34.56],
		[2560, 1440, 44],
	]) {
		await page.setViewportSize({ width: width!, height: height! });
		for (const icon of await icons.all()) {
			await expect.poll(async () => (await icon.locator('svg').boundingBox())?.width).toBeCloseTo(size!, 0);
			const svg = (await icon.locator('svg').boundingBox())!;
			expect(svg.height).toBeCloseTo(size!, 0);
		}
	}
});

test('стиль спідометра зберігається з меню й зберігає всі індикатори', async ({ page }, testInfo) => {
	await game(page);
	const panel = page.getByRole('group', { name: 'Спідометр', exact: true });
	const sample = {
		visible: true,
		speed: 128,
		gear: '4',
		previousGear: '3',
		nextGear: '5',
		fuel: { current: 12, capacity: 65 },
		status: { engine: true, seatbelt: true, locks: false, fuel: true },
	};
	await send(page, 'ui:vehicle-hud', sample);
	await expect(panel).toHaveAttribute('data-style', 'dial');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await page.getByRole('button', { name: 'Прямокутний', exact: true }).click();
	await expect(page.getByRole('button', { name: 'Прямокутний', exact: true })).toHaveAttribute('aria-pressed', 'true');
	await page.keyboard.press('Escape');
	await expect(panel).toBeVisible();
	await expect(panel).toHaveAttribute('data-style', 'rectangular');
	await expect(panel.locator('[data-vehicle-speed]')).toHaveText('128');
	await expect(panel.locator('[data-vehicle-gear]')).toHaveText('4');
	await expect(panel.locator('[data-vehicle-fuel-current]')).toHaveText('12');
	await expect(panel.locator('[data-vehicle-fuel-capacity]')).toHaveText('65 л');
	await expect(panel.locator('[data-vehicle-indicator="fuel"]')).toHaveCSS('color', 'rgb(255, 101, 104)');
	for (const [name, active] of [
		['engine', 'true'],
		['seatbelt', 'true'],
		['locks', 'false'],
	]) {
		await expect(panel.locator(`[data-vehicle-indicator="${name}"]`)).toHaveAttribute('data-active', active);
		await expect(panel.locator(`[data-vehicle-indicator="${name}"] kbd`)).not.toBeEmpty();
	}
	for (const [width, height] of [
		[1280, 720],
		[1920, 1080],
		[2560, 1440],
	]) {
		await page.setViewportSize({ width, height });
		const overflow = await panel.evaluate((element) => {
			const panel = element.getBoundingClientRect();
			return [
				...element.querySelectorAll('.ui-speedometer-speed, .ui-speedometer-gears, .ui-speedometer-fuel-reading, .ui-speedometer-statuses'),
			].some((child) => {
				const box = child.getBoundingClientRect();
				return box.left < panel.left || box.right > panel.right || box.top < panel.top || box.bottom > panel.bottom;
			});
		});
		expect(overflow).toBe(false);
	}
	await page.setViewportSize({ width: 1920, height: 1080 });
	await panel.screenshot({ path: testInfo.outputPath('speedometer-rectangular.png') });
	await send(page, 'ui:user-settings', { hudPanelBackgroundEnabled: false });
	await expect(panel).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
	await send(page, 'ui:vehicle-hud', {
		...sample,
		gear: 'R',
		previousGear: '',
		nextGear: 'N',
		status: { ...sample.status, seatbeltSupported: false },
	});
	await expect(panel.locator('[data-vehicle-gear]')).toHaveText('R');
	await expect(panel.locator('[data-vehicle-indicator="seatbelt"]')).toBeHidden();
	await send(page, 'ui:vehicle-hud', { visible: false });
	await expect(panel).toBeHidden();
	await send(page, 'ui:vehicle-hud', sample);
	await expect(panel).toHaveAttribute('data-style', 'rectangular');
	await send(page, 'ui:overlay-toggle', { id: 'game-menu' });
	await page.getByRole('button', { name: 'Круглий', exact: true }).click();
	await page.keyboard.press('Escape');
	await expect(panel).toHaveAttribute('data-style', 'dial');
	await expect(panel.locator('.ui-speedometer-dial')).toBeVisible();
});

test('спільний ticker рухає лише довгі адреси та оновлюється після зміни тексту', async ({ page }) => {
	await game(page);
	await send(page, 'ui:user-settings', { compassEnabled: true, compassAddressEnabled: true });
	const district = page.locator('.ui-compass-address-district');
	const street = page.locator('.ui-compass-address-street');
	const long = 'Дуже довга назва місцевості, яку потрібно прочитати повністю '.repeat(3);
	await send(page, 'ui:hud', { visible: true, address: { district: long, street: long, crossing: null } });
	for (const line of [district, street]) {
		await expect(line).toHaveAttribute('data-text-overflow', 'true');
		await expect.poll(() => line.locator('.ui-text-ticker-content').evaluate((el) => el.getAnimations().length)).toBe(1);
		await expect(line).toHaveText(long.trim());
	}
	const start = await district
		.locator('.ui-text-ticker-content')
		.evaluate((el) => (el.getAnimations()[0].effect as KeyframeEffect).getKeyframes()[0].transform);
	expect(start).not.toBe('translateX(0px)');
	await page.emulateMedia({ reducedMotion: 'reduce' });
	await expect.poll(() => street.locator('.ui-text-ticker-content').evaluate((el) => el.getAnimations().length)).toBe(0);
	await expect(street).toHaveCSS('overflow-x', 'auto');
	await page.emulateMedia({ reducedMotion: 'no-preference' });
	await expect.poll(() => street.locator('.ui-text-ticker-content').evaluate((el) => el.getAnimations().length)).toBe(1);
	await send(page, 'ui:hud', { visible: true, address: { district: 'Центр', street: 'Мирна', crossing: null } });
	for (const line of [district, street]) {
		await expect(line).toHaveAttribute('data-text-overflow', 'false');
		await expect(line).toHaveCSS('overflow-x', 'visible');
		await expect.poll(() => line.locator('.ui-text-ticker-content').evaluate((el) => el.getAnimations().length)).toBe(0);
	}
});

test('обидва стилі спідометра показують лівий, правий поворотники й аварійку', async ({ page }, testInfo) => {
	await game(page);
	const panel = page.getByRole('group', { name: 'Спідометр', exact: true });
	for (const style of ['dial', 'rectangular']) {
		await send(page, 'ui:user-settings', { speedometerStyle: style });
		for (const [turnLeft, turnRight] of [
			[true, false],
			[false, true],
			[true, true],
			[false, false],
		]) {
			await send(page, 'ui:vehicle-hud', {
				visible: true,
				speed: 87,
				gear: '3',
				fuel: { current: 48, capacity: 65 },
				status: { engine: true, turnLeft, turnRight },
			});
			await expect(panel.locator('[data-vehicle-indicator="turnLeft"]')).toHaveAttribute('data-active', String(turnLeft));
			await expect(panel.locator('[data-vehicle-indicator="turnRight"]')).toHaveAttribute('data-active', String(turnRight));
			for (const side of ['turnLeft', 'turnRight']) {
				const indicator = panel.locator(`[data-vehicle-indicator="${side}"]`);
				await expect(indicator).toBeVisible();
				const bounds = (await indicator.boundingBox())!;
				const parent = (await panel.boundingBox())!;
				expect(bounds.x).toBeGreaterThanOrEqual(parent.x);
				expect(bounds.x + bounds.width).toBeLessThanOrEqual(parent.x + parent.width);
				expect(bounds.y).toBeGreaterThanOrEqual(parent.y);
			}
		}
		await send(page, 'ui:vehicle-hud', {
			visible: true,
			speed: 87,
			gear: '3',
			fuel: { current: 48, capacity: 65 },
			status: { engine: true, turnLeft: true, turnRight: true },
		});
		await expect(panel.locator('[data-vehicle-indicator="turnLeft"]')).toHaveCSS('color', 'rgb(94, 233, 181)');
		const signals = panel.locator('.ui-speedometer-signals');
		await expect(signals).toHaveCSS('animation-name', 'ui-turn-signal');
		for (const [time, opacity] of [
			[0, '1'],
			[600, '0.2'],
		] as const) {
			await signals.evaluate((el, time) => {
				const animation = el.getAnimations()[0];
				animation.pause();
				animation.currentTime = time;
			}, time);
			for (const side of ['turnLeft', 'turnRight'])
				await expect(panel.locator(`[data-vehicle-indicator="${side}"]`)).toHaveCSS('opacity', opacity);
		}
		if (style === 'dial') {
			const gap = await panel.evaluate((el) => {
				const text = el.querySelector('.ui-speedometer-units')!;
				const unitBounds = text.getBoundingClientRect();
				for (const arrow of el.querySelectorAll('.ui-speedometer-signal')) {
					const bounds = arrow.getBoundingClientRect();
					if (Math.abs(bounds.y + bounds.height / 2 - unitBounds.y - unitBounds.height / 2) > 1)
						throw new Error('Signal/unit centers differ');
				}

				const range = document.createRange();
				range.selectNodeContents(text);
				const unit = range.getBoundingClientRect();
				const left = el.querySelector('[data-vehicle-indicator="turnLeft"]')!.getBoundingClientRect();
				const right = el.querySelector('[data-vehicle-indicator="turnRight"]')!.getBoundingClientRect();
				return Math.min(unit.left - left.right, right.left - unit.right);
			});
			expect(gap).toBeGreaterThan(4);
		}
		await signals.evaluate((el) => {
			const animation = el.getAnimations()[0];
			animation.currentTime = 0;
		});
		await panel.screenshot({ path: testInfo.outputPath(`signals-${style}.png`) });
		const engineHint = panel.locator('[data-vehicle-indicator="engine"] kbd');
		await expect(engineHint).toHaveText('Q');
		await expect(engineHint).toHaveAttribute('title', 'Утримуйте, щоб заглушити двигун');
		await send(page, 'ui:vehicle-hud', { visible: true, speed: 0, status: { engine: false } });
		await expect(engineHint).toHaveText('E');
		await expect(engineHint).toHaveAttribute('title', 'Запустити двигун');
		await send(page, 'ui:vehicle-hud', { visible: true, speed: 0, engineKey: 'J', status: { engine: true } });
		await expect(engineHint).toHaveText('J');
	}
});

test('стан фокусу повторно доставляється після збою, а новий стан скасовує застаріле повторення', async ({ page }) => {
	await game(page);
	await page.evaluate(() => {
		const original = window.fetch;
		const state = { failClose: false, focus: [] as boolean[] };
		Object.assign(window, { focusDeliveryTest: state });
		window.fetch = async (input, options) => {
			if (String(input).endsWith('/ui-interaction-state')) {
				const { focus } = JSON.parse(String(options?.body));
				state.focus.push(focus);
				if (!focus && state.failClose) {
					state.failClose = false;
					throw new TypeError('Temporary NUI transport failure');
				}
			}
			return original(input, options);
		};
	});
	const values = () => page.evaluate(() => (window as unknown as { focusDeliveryTest: { focus: boolean[] } }).focusDeliveryTest.focus);
	const arm = () =>
		page.evaluate(() => {
			const state = (window as unknown as { focusDeliveryTest: { failClose: boolean; focus: boolean[] } }).focusDeliveryTest;
			state.focus = [];
			state.failClose = true;
		});
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
	await expect.poll(async () => (await values()).at(-1)).toBe(true);
	await arm();
	await input.press('Escape');
	await expect.poll(values).toEqual([false, false]);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect.poll(async () => (await values()).at(-1)).toBe(true);
	await arm();
	await input.press('Escape');
	await expect.poll(values).toEqual([false]);
	await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
	await expect.poll(values).toEqual([false, true]);
	await page.waitForTimeout(700);
	expect(await values()).toEqual([false, true]);
});

test('ticker reaches both edges and keeps its animation through HUD updates', async ({ page }) => {
	await game(page);
	await send(page, 'ui:user-settings', { compassEnabled: true, compassAddressEnabled: true });
	const address = { district: 'Дуже довга назва району Маленький Сеул', street: 'Автострада Дель-Перро з довгою назвою', crossing: null };
	await send(page, 'ui:hud', { visible: true, address });
	for (const selector of ['.ui-compass-address-district', '.ui-compass-address-street']) {
		const line = page.locator(selector);
		await expect(line).toHaveAttribute('data-text-overflow', 'true');
		const result = await line.evaluate(async (el) => {
			await new Promise((resolve) => setTimeout(resolve, 100));
			const text = el.firstElementChild as HTMLElement;
			const animation = text.getAnimations()[0];
			animation.pause();
			const frames = (animation.effect as KeyframeEffect).getKeyframes();
			const duration = Number(animation.effect!.getTiming().duration);
			const positions = [];
			for (const index of [1, 2]) {
				animation.currentTime = duration * frames[index].computedOffset;
				await new Promise(requestAnimationFrame);
				const box = el.getBoundingClientRect(),
					content = text.getBoundingClientRect();
				const scale = box.width / (el as HTMLElement).offsetWidth;
				const css = getComputedStyle(el);
				positions.push({
					left: (content.left - box.left) / scale - parseFloat(css.paddingLeft),
					right: (content.right - box.right) / scale + parseFloat(css.paddingRight),
				});
			}
			for (let i = 0; i < 10; i++) {
				window.postMessage(
					{
						type: 'ui:hud',
						payload: {
							visible: true,
							address: {
								district: 'Дуже довга назва району Маленький Сеул',
								street: 'Автострада Дель-Перро з довгою назвою',
								crossing: null,
							},
						},
					},
					'*',
				);
				await new Promise((resolve) => setTimeout(resolve, 30));
			}
			return { positions, same: text.getAnimations()[0] === animation };
		});
		expect(result.same).toBe(true);
		expect(Math.min(...result.positions.map((p) => Math.abs(p.left)))).toBeLessThan(1);
		expect(Math.min(...result.positions.map((p) => Math.abs(p.right)))).toBeLessThan(1);
	}
});

test('ticker keeps its progress when its container is resized', async ({ page }) => {
	await game(page);
	await send(page, 'ui:user-settings', { compassEnabled: true, compassAddressEnabled: true });
	await send(page, 'ui:hud', {
		visible: true,
		address: { district: 'Центр', street: 'Автострада Дель-Перро з дуже довгою назвою', crossing: null },
	});
	const line = page.locator('.ui-compass-address-street');
	await expect(line).toHaveAttribute('data-text-overflow', 'true');
	const result = await line.evaluate(async (el) => {
		await new Promise((resolve) => setTimeout(resolve, 100));
		const text = el.firstElementChild as HTMLElement;
		const animation = text.getAnimations()[0];
		animation.pause();
		const frames = (animation.effect as KeyframeEffect).getKeyframes();
		const timing = Number(animation.effect!.getTiming().duration);
		animation.currentTime = (timing * (frames[1].computedOffset + frames[2].computedOffset)) / 2;
		await new Promise(requestAnimationFrame);
		const before = new DOMMatrix(getComputedStyle(text).transform).m41;
		(el as HTMLElement).style.width = `${(el as HTMLElement).clientWidth - 4}px`;
		await new Promise((resolve) => setTimeout(resolve, 60));
		const after = new DOMMatrix(getComputedStyle(text).transform).m41;
		return { before, after };
	});
	expect(result.before).toBeLessThan(-10);
	expect(Math.abs(result.after - result.before)).toBeLessThan(8);
});

test('speed restriction and unfastened belt are red in both speedometer styles', async ({ page }, testInfo) => {
	await game(page);
	const panel = page.getByRole('group', { name: 'Спідометр', exact: true });
	const sample = {
		visible: true,
		speed: 125,
		gear: '3',
		previousGear: '2',
		nextGear: '4',
		fuel: { current: 48, capacity: 65 },
		status: { engine: true, seatbelt: false, seatbeltSupported: true, locks: true },
		speedDebuff: { percent: 25, limitKmh: 150 },
	};
	for (const style of ['dial', 'rectangular']) {
		await send(page, 'ui:user-settings', { speedometerStyle: style });
		await send(page, 'ui:vehicle-hud', sample);
		const debuff = panel.locator('[data-vehicle-speed-debuff]');
		const belt = panel.locator('[data-vehicle-indicator="seatbelt"]');
		await expect(debuff).toBeVisible();
		await expect(debuff).toContainText('−25% · 150 км/год');
		const color = await debuff.evaluate((el) => getComputedStyle(el).color);
		await expect(belt).toHaveCSS('color', color);
		const boxes = await panel.evaluate((el) => {
			const rect = (selector: string) => el.querySelector(selector)!.getBoundingClientRect().toJSON();
			return {
				panel: el.getBoundingClientRect().toJSON(),
				badge: rect('[data-vehicle-speed-debuff]'),
				speed: rect('[data-vehicle-speed]'),
				gears: rect('.ui-speedometer-gears'),
			};
		});
		expect(boxes.badge.top).toBeGreaterThanOrEqual(boxes.speed.bottom);
		expect(boxes.badge.right).toBeLessThanOrEqual(boxes.panel.right);
		if (style === 'dial') expect(boxes.badge.bottom).toBeLessThanOrEqual(boxes.gears.top);
		await panel.screenshot({ path: testInfo.outputPath(`speed-debuff-${style}.png`) });
		await send(page, 'ui:vehicle-hud', { ...sample, speedDebuff: null, status: { ...sample.status, seatbelt: true } });
		await expect(debuff).toBeHidden();
		await expect(belt).not.toHaveCSS('color', color);
		await send(page, 'ui:vehicle-hud', { ...sample, speedDebuff: null, status: { ...sample.status, seatbeltSupported: false } });
		await expect(belt).toBeHidden();
	}
});

for (const transient of [false, true]) {
	test(`автозакриття чату не скидає позиції рядків (${transient ? 'тимчасовий' : 'постійний'})`, async ({ page }) => {
		await game(page);
		await send(page, 'ui:user-settings', {
			chatAutoCloseAfterSend: true,
			chatTransientEnabled: transient,
			chatTransientDurationSeconds: 30,
		});
		for (let i = 1; i <= 15; i++)
			await sendChat(page, {
				messageId: `jump:${i}`,
				sequence: i,
				serverTime: '12:00:00',
				type: 'ic',
				text: `Рядок ${i}`,
				author: { playerId: 2, displayName: 'Тестовий гравець' },
				metadata: {},
			});
		await page.evaluate(() => {
			(window as unknown as { chatSequence: number }).chatSequence = 15;
		});
		await send(page, 'ui:overlay-toggle', { id: 'chat-composer' });
		const input = page.getByRole('textbox', { name: 'Текст повідомлення' });
		await expect(input).toBeVisible();
		await expect
			.poll(() => page.locator('[data-chat-history]').evaluate((el) => el.scrollHeight - el.scrollTop - el.clientHeight))
			.toBeLessThan(2);
		await input.fill('Повідомлення, що закриває форму');
		await page.evaluate(() => {
			const trace: object[] = [];
			(window as unknown as { chatTrace: Promise<object[]> }).chatTrace = new Promise((resolve) => {
				let remaining = 45;
				const sample = () => {
					const history = document.querySelector<HTMLElement>('[data-chat-history]')!;
					const feed = document.querySelector<HTMLElement>('[data-chat-transient]')!;
					const active = getComputedStyle(history).visibility === 'hidden' ? feed : history;
					const row = active.querySelector<HTMLElement>('[data-chat-message-id="jump:15"]');
					trace.push({
						open: !!document.querySelector('[data-chat-composer-input]'),
						y: row?.getBoundingClientRect().y,
						historyY: history.getBoundingClientRect().y,
						h: history.clientHeight,
						scroll: history.scrollTop,
						sh: history.scrollHeight,
						active: active === history ? 'history' : 'feed',
					});
					if (--remaining) requestAnimationFrame(sample);
					else resolve(trace);
				};
				requestAnimationFrame(sample);
			});
		});
		await input.press('Enter');
		await expect(input).toBeHidden();
		const trace = await page.evaluate(() => (window as unknown as { chatTrace: Promise<object[]> }).chatTrace);
		const frames = trace as { open: boolean; y?: number; active: string }[];
		const closed = frames.filter((frame) => !frame.open);
		expect(closed.length).toBeGreaterThan(0);
		for (const frame of closed) expect(frame.y).toBeGreaterThan(100);
	});
}
