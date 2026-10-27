import type { UiModule } from '../../core/ui-module';

const menuId = 'target-vehicle';
const accessPolicy = `${menuId}.access`;

export const targetVehicleMenuModule: UiModule = {
	id: 'target-vehicle-context-menu',
	register(context) {
		context.contextMenus.registerPolicy(accessPolicy, ({ data }) => data.kind === 'vehicle');
		context.contextMenus.registerMenu({ id: menuId, label: 'Меню транспорту', policy: accessPolicy });

		for (const [id, label, icon, order] of [
			['target.vehicle.inspect', 'Оглянути транспорт', 'lucide:search', 10],
			['target.vehicle.access', 'Запросити доступ', 'lucide:key-round', 20],
			['target.vehicle.ride', 'Запропонувати поїздку', 'lucide:car-front', 30],
		] as const) {
			context.contextMenus.register({
				kind: 'action',
				id,
				menuId,
				label,
				icon,
				order,
				policy: accessPolicy,
				run: () => {
					context.notifications.info('Ця взаємодія поки недоступна.', { title: label });
				},
			});
		}
	},
};
