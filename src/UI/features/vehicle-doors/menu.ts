import type { UiModuleContext } from '../../core/ui-module';

export function registerDoorMenu(context: UiModuleContext, menuId: string, policy: string, mode: 'driver' | 'outside') {
	const categoryId = `${menuId}.doors`;
	let options: { networkId?: number; mode?: string; items?: { index: number; label: string; open: boolean }[] } = {};
	context.nui.on('ui:vehicle-door-options', (message) => {
		options = typeof message.payload === 'object' && message.payload !== null ? message.payload : {};
		context.contextMenus.invalidate();
	});
	const items = () =>
		Array.isArray(options.items) ? options.items.filter((item) => Number.isInteger(item.index) && item.index >= 0 && item.index <= 5) : [];
	const matches = (data: Readonly<Record<string, unknown>>) => data.networkId === options.networkId && options.mode === mode;
	if (mode === 'driver')
		context.contextMenus.register({
			id: categoryId,
			menuId,
			policy,
			kind: 'category',
			label: 'Двері, капот і багажник',
			icon: 'lucide:door-open',
			order: 3,
			visible: ({ data }) => matches(data) && items().length > 0,
		});
	for (let index = 0; index <= 5; index++) {
		const item = () => items().find((entry) => entry.index === index);
		context.contextMenus.register({
			id: `${categoryId}.${index}`,
			menuId,
			policy,
			parentId: mode === 'driver' ? categoryId : undefined,
			kind: 'action',
			order: mode === 'driver' ? index : 10 + index,
			icon: 'lucide:door-open',
			favoritable: mode === 'driver',
			label: () => `${item()?.open ? 'Зачинити' : 'Відчинити'} ${(item()?.label ?? '').toLocaleLowerCase('uk-UA')}`,
			description: () => (item()?.open ? 'Зараз відчинено' : 'Зараз зачинено'),
			visible: ({ data }) => matches(data) && item() !== undefined,
			run: async ({ data }) => {
				const current = item();
				if (!matches(data) || !current) return;
				await context.nui.post('vehicle-door-toggle', { networkId: data.networkId, index, open: !current.open });
			},
		});
	}
}
