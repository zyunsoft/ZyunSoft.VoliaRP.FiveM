import type { UiModule } from '../../../core/ui-module';
import { uiContracts } from '../../../core/ui-contracts';
import { emptyVehicleHud, vehicleHudState } from './speedometer-model';
import template from './speedometer.njk?template';

export const speedometerModule: UiModule = {
	id: 'speedometer',
	register(context) {
		context.data('hudSpeedometer', () => ({
			vehicle: emptyVehicleHud(),
			// Межа лише візуальної шкали; саме число швидкості не обмежується.
			dialLimitKmh: 240,
			lowFuelRatio: 0.2,
			keyHints: uiContracts.hud.vehicle.keyHints,
			unsubscribe: undefined as (() => void) | undefined,
			init() {
				this.unsubscribe = context.nui.on('ui:vehicle-hud', (message) => {
					this.vehicle = vehicleHudState(message.payload);
				});
			},
			destroy() {
				this.unsubscribe?.();
				this.unsubscribe = undefined;
			},
		}));
		context.hudComponents.register({ id: 'speedometer', region: 'bottom-right', order: 0, template });
	},
};
