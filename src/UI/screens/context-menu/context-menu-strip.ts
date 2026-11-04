import Alpine from 'alpinejs';
import type { UiModuleContext } from '../../core/ui-module';
import { ContextMenuSession } from '../../core/context-menu/session';
import template from './context-menu-strip.njk?template';
import { vehicleArcLayout } from './radial-layout';
interface Snapshot {
	menuId: string;
	allowed: boolean;
	open?: boolean;
	activateKey?: string;
	favoriteKey?: string;
	backKey?: string;
	context?: Readonly<Record<string, unknown>>;
}
export function registerContextMenuStrip(context: UiModuleContext) {
	context.data('contextMenuStrip', () => {
		const session = Alpine.reactive(
			new ContextMenuSession(
				context.contextMenus,
				context.settings,
				(message) => context.notifications.error(message),
				async (menu) => {
					const result = await context.nui.post<{ allowed: boolean }>('context-menu-validate', { menuId: menu.menuId });
					return result.ok === true && result.allowed === true;
				},
			),
		);
		session.wrap = false;
		const releases: (() => void)[] = [];
		let observer: ResizeObserver | undefined;
		let resizeFrame: number | undefined;
		let root: HTMLElement;
		let revision = 0;
		let destroyed = false;
		return {
			session,
			get layout() {
				return vehicleArcLayout(session.visibleRows.length);
			},
			activateKey: 'ЛКМ',
			favoriteKey: 'F4',
			backKey: 'ПКМ',
			receive(value: unknown) {
				const next = value as Snapshot | null;
				if (!next || typeof next.menuId !== 'string') return;
				if (!next.allowed) {
					if (session.context?.menuId === next.menuId) session.close();
					return;
				}
				const data = next.context ?? {};
				this.activateKey = next.activateKey ?? 'ЛКМ';
				this.favoriteKey = next.favoriteKey ?? 'F4';
				this.backKey = next.backKey ?? 'ПКМ';
				if (session.context?.menuId === next.menuId) {
					session.context.data = data;
					session.refresh();
				} else session.open(next.menuId, data);
			},
			mount(element: HTMLElement) {
				root = element;
				const resize = () => {
					session.pageSize = Math.max(1, Math.min(5, Math.floor(root.clientWidth / 140)));
					session.refresh();
				};
				observer = new ResizeObserver(() => {
					if (resizeFrame !== undefined) return;
					resizeFrame = requestAnimationFrame(() => {
						resizeFrame = undefined;
						if (!destroyed) resize();
					});
				});
				observer.observe(root);
				resize();
				releases.push(
					context.nui.on('ui:context-menu', (message) => {
						if ((message.payload as { presentation?: string })?.presentation === 'strip') {
							revision++;
							this.receive(message.payload);
						}
					}),
				);
				releases.push(
					context.nui.on('ui:context-menu-input', (message) => {
						const value = message.payload as { menuId: string; action: string; index?: number };
						if (session.context?.menuId !== value?.menuId) return;
						if (value.action === 'select' && Number.isInteger(value.index) && value.index! >= 1 && value.index! <= 5)
							session.selectVisible(value.index! - 1);
						else if (value.action === 'next') session.move(1);
						else if (value.action === 'previous') session.move(-1);
						else if (value.action === 'back') session.back();
						else if (value.action === 'favorite') void session.toggleFavorite();
						else if (value.action === 'activate') void session.activate();
					}),
				);
				releases.push(
					context.contextMenus.subscribe(() => session.refresh()),
					context.settings.subscribe(() => session.refresh()),
				);
				const version = revision;
				void context.nui
					.post<{ menu: unknown }>('context-menu-state')
					.then((result) => {
						if (!destroyed && version === revision && result.ok) this.receive(result.menu);
					})
					.catch(() => {});
			},
			destroy() {
				destroyed = true;
				observer?.disconnect();
				if (resizeFrame !== undefined) cancelAnimationFrame(resizeFrame);
				for (const dispose of releases) dispose();
				session.close();
			},
		};
	});
	context.hudComponents.register({ id: 'context-menu-strip', region: 'bottom-center', order: 10, template });
}
