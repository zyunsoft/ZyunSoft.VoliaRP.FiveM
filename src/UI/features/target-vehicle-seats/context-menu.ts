import type { UiModule } from '../../core/ui-module';

const menuId = 'target-vehicle-seats';
const accessPolicy = `${menuId}.access`;

const seats = [
	{ seat: -1, id: 'driver', label: 'Водійське місце', icon: 'mdi:steering', order: 10 },
	{ seat: 0, id: 'front-passenger', label: 'Пасажирське місце 1', icon: 'lucide:armchair', order: 20 },
	...Array.from({ length: 15 }, (_, index) => ({
		seat: index + 1,
		id: `passenger-${index + 1}`,
		label: `Пасажирське місце ${index + 2}`,
		icon: 'lucide:armchair',
		order: (index + 2) * 10,
	})),
];

export const targetVehicleSeatsMenuModule: UiModule = {
	id: 'target-vehicle-seats-context-menu',
	register(context) {
		context.contextMenus.registerPolicy(accessPolicy, ({ data }) => data.kind === 'vehicle' && Array.isArray(data.availableSeats));
		context.contextMenus.registerMenu({
			id: menuId,
			label: 'Місце в транспорті',
			title: ({ data }) => (typeof data.vehicleLabel === 'string' ? data.vehicleLabel : 'Місце в транспорті'),
			policy: accessPolicy,
		});

		for (const item of seats) {
			context.contextMenus.register({
				kind: 'action',
				id: `target.vehicle.seat.${item.id}`,
				menuId,
				label: item.label,
				shortLabel: item.seat === -1 ? '' : String(item.seat + 1),
				description: item.seat === -1 ? 'Сісти за кермо транспорту.' : 'Сісти на це місце в транспорті.',
				icon: item.icon,
				order: item.order,
				policy: accessPolicy,
				visible: ({ data }) =>
					Array.isArray(data.availableSeats) &&
					data.availableSeats.some(
						(candidate) => typeof candidate === 'object' && candidate !== null && 'seat' in candidate && candidate.seat === item.seat,
					),
				run: async (menuContext) => {
					const networkId = menuContext.data.networkId;
					if (typeof networkId !== 'number' || !Number.isSafeInteger(networkId) || networkId < 1) {
						context.notifications.error('Транспорт більше недоступний.', { title: 'Посадка' });
						return;
					}
					const result = await context.nui.post<{ cooldown?: boolean }>('vehicle-enter-seat', {
						networkId,
						seat: item.seat,
					});
					if (result.cooldown) return;
					if (result.ok) {
						context.overlays.closeByDefinition('context-menu');
						return;
					}
				},
			});
		}
	},
};
