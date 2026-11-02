import type { UiModule } from '../../core/ui-module';

const menuId = 'target-vehicle';
const accessPolicy = `${menuId}.access`;

export const targetVehicleMenuModule: UiModule = {
	id: 'target-vehicle-context-menu',
	register(context) {
		let options: { networkId?: number; flip?: boolean; push?: boolean; active?: boolean; kind?: string } = {};
		context.nui.on('ui:vehicle-maneuver-options', (message) => {
			options = typeof message.payload === 'object' && message.payload !== null ? message.payload : {};
			context.contextMenus.invalidate();
		});
		context.contextMenus.registerPolicy(accessPolicy, ({ data }) => data.kind === 'vehicle');
		context.contextMenus.registerMenu({
			id: menuId,
			label: 'Меню транспорту',
			title: ({ data }) => (typeof data.vehicleLabel === 'string' ? data.vehicleLabel : 'Меню транспорту'),
			policy: accessPolicy,
		});
		for (const [kind, label, icon, order] of [
			['flip', 'Перевернути', 'lucide:rotate-ccw', 1],
			['push', 'Штовхати', 'lucide:hand', 2],
		] as const) {
			context.contextMenus.register({
				kind: 'action',
				id: `target.vehicle.${kind}`,
				menuId,
				label,
				description: kind === 'flip' ? 'Спробувати поставити транспорт на колеса.' : 'Почати штовхання транспорту вручну.',
				icon,
				order,
				policy: accessPolicy,
				visible: ({ data }) => data.networkId === options.networkId && options[kind] === true,
				run: async ({ data }) => {
					const result = await context.nui.post<{ cooldown?: boolean }>('vehicle-maneuver-start', {
						action: kind,
						networkId: data.networkId,
					});
					if (result.ok && !result.cooldown) context.overlays.closeByDefinition('context-menu');
				},
			});
		}
	},
};
