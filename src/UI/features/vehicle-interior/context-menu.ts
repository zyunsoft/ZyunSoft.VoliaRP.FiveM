import { registerExtractionMenu } from '../vehicle-extraction/menu';
import { registerDoorMenu } from '../vehicle-doors/menu';
import type { UiModule } from '../../core/ui-module';
const menuId = 'vehicle-interior';
function status(data: Readonly<Record<string, unknown>>, seat: number) {
	const seats = data.seats as { seat: number; state: string }[] | undefined;
	return seats?.find((item) => item.seat === seat)?.state;
}
export const vehicleInteriorMenuModule: UiModule = {
	id: 'vehicle-interior-menu',
	register(context) {
		registerDoorMenu(context, menuId, 'vehicle-interior.access', 'driver');
		registerExtractionMenu(context, menuId, 'vehicle.interior.extract', 'vehicle-interior.access', 'driver');
		context.contextMenus.registerPolicy(
			'vehicle-interior.access',
			({ data }) => Number.isSafeInteger(data.networkId) && Array.isArray(data.seats),
		);
		context.contextMenus.registerMenu({
			id: menuId,
			label: 'Транспорт',
			title: ({ data }) => (typeof data.vehicleLabel === 'string' ? data.vehicleLabel : 'Транспорт'),
			policy: 'vehicle-interior.access',
			favorites: true,
		});
		context.contextMenus.register({
			id: 'vehicle.interior.hotwire',
			menuId,
			kind: 'action',
			label: 'Зламати запалювання',
			icon: 'lucide:cable',
			order: 1,
			favoritable: true,
			description: 'Спробувати запустити двигун без ключа.',
			visible: ({ data }) => data.hotwire === true,
			run: async ({ data }) => {
				await context.nui.post('vehicle-hotwire-start', { networkId: data.networkId });
			},
		});
		context.contextMenus.register({
			id: 'vehicle.interior.seats',
			menuId,
			kind: 'category',
			label: 'Пересісти',
			icon: 'lucide:armchair',
			order: 0,
		});
		for (let seat = -1; seat <= 15; seat++) {
			context.contextMenus.register({
				id: `vehicle.interior.seat.${seat + 1}`,
				menuId,
				parentId: 'vehicle.interior.seats',
				kind: 'action',
				order: seat,
				label: seat === -1 ? 'Водійське місце' : `Пасажирське місце ${seat + 1}`,
				shortLabel: seat === -1 ? '' : String(seat + 1),
				icon: seat === -1 ? 'mdi:steering' : 'lucide:armchair',
				favoritable: true,
				description: ({ data }) =>
					({ current: 'Ваше місце', free: 'Вільне', player: 'Запропонувати обмін місцями', npc: 'Зайнято NPC' })[
						status(data, seat) ?? ''
					] ?? '',
				visible: ({ data }) => status(data, seat) !== undefined,
				enabled: ({ data }) => ['free', 'player'].includes(status(data, seat) ?? ''),
				run: async ({ data }) => {
					await context.nui.post('vehicle-seat-transfer', { networkId: data.networkId, seat });
				},
			});
		}
	},
};
