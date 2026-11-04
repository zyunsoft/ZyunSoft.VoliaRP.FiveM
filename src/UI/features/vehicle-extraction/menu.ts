import type { UiModuleContext } from '../../core/ui-module';

export function registerExtractionMenu(
	context: UiModuleContext,
	menuId: string,
	categoryId: string,
	accessPolicy: string,
	mode: 'outside' | 'driver',
) {
	let extraction: { networkId?: number; mode?: string; occupants?: { seat: number; targetId: number; label: string }[] } = {};
	context.nui.on('ui:vehicle-extract-options', (message) => {
		extraction = typeof message.payload === 'object' && message.payload !== null ? message.payload : {};
		context.contextMenus.invalidate();
	});
	const occupants = () => (Array.isArray(extraction.occupants) ? extraction.occupants : []);
	context.contextMenus.register({
		kind: 'category',
		id: categoryId,
		menuId,
		label: mode === 'driver' ? 'Викинути пасажира' : 'Висадити людину',
		icon: 'lucide:user-minus',
		order: 4,
		policy: accessPolicy,
		visible: ({ data }) =>
			data.networkId === extraction.networkId &&
			extraction.mode === mode &&
			(mode !== 'driver' || data.driver === true) &&
			occupants().length > 0,
	});
	for (let seat = mode === 'driver' ? 0 : -1; seat <= 15; seat++) {
		context.contextMenus.register({
			kind: 'action',
			id: `${categoryId}.${seat + 1}`,
			parentId: categoryId,
			menuId,
			label: () => `${seat === -1 ? 'Водій' : `Пасажир ${seat + 1}`} · ${occupants().find((item) => item.seat === seat)?.label ?? ''}`,
			description: mode === 'driver' ? 'Виштовхнути пасажира з транспорту.' : 'Підійти до місця та витягнути людину з транспорту.',
			icon: 'lucide:user-minus',
			order: seat + 1,
			policy: accessPolicy,
			visible: ({ data }) => data.networkId === extraction.networkId && occupants().some((item) => item.seat === seat),
			run: async ({ data }) => {
				const occupant = occupants().find((item) => item.seat === seat);
				if (data.networkId !== extraction.networkId || !occupant) return;
				await context.nui.post('vehicle-extract-start', { networkId: data.networkId, seat, targetId: occupant.targetId });
			},
		});
	}
}
