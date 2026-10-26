import type { UiModule } from '../../../core/ui-module';
import { uiContracts } from '../../../core/ui-contracts';
import { emptyVehicleHud, vehicleHudState, type VehicleHudState } from './speedometer-model';
import { createGearMotion } from './gear-motion';
import template from './speedometer.njk?template';

const gearPosition = (gear: string) => (gear === 'R' ? -1 : gear === 'N' ? 0 : Number(gear));
const gearItems = Array.from({ length: 22 }, (_, index) => ({
	index: index - 1,
	label: index === 0 ? 'R' : index === 1 ? 'N' : String(index - 1),
}));

export const speedometerModule: UiModule = {
	id: 'speedometer',
	register(context) {
		context.data('hudSpeedometer', () => {
			let root: HTMLElement | null = null;
			const motion = createGearMotion((position, moving) => {
				if (!root) return;
				const gears = root.querySelector<HTMLElement>('.ui-speedometer-gears');
				if (!gears) return;
				gears.style.setProperty('--gear-position', String(position));
				gears.dataset.gearPosition = String(position);
				gears.dataset.gearMoving = String(moving);
				for (const element of gears.querySelectorAll<HTMLElement>('[data-gear-index]')) {
					const distance = Math.abs(Number(element.dataset.gearIndex) - position);
					if (distance >= 1.6) {
						if (element.style.opacity !== '0') element.style.opacity = '0';
						continue;
					}
					const focus = Math.max(0, 1 - distance);
					element.style.setProperty('--gear-scale', String(0.68 + focus * 0.32));
					element.style.opacity = String(Math.max(0, Math.min(1, (1.6 - distance) / 0.45)));
					element.style.color = `rgb(${[16, 41, 35].map((channel) => Math.round(255 + (channel - 255) * focus)).join(' ')})`;
				}
			});
			return {
				vehicle: emptyVehicleHud(),
				gearDisplay: null as VehicleHudState | null,
				gearItems,
				gearLimit: 1,
				dialLimitKmh: 240,
				lowFuelRatio: 0.2,
				keyHints: uiContracts.hud.vehicle.keyHints,
				unsubscribe: undefined as (() => void) | undefined,
				mountGearMotion(element: HTMLElement) {
					root = element;
					motion.refresh();
				},
				updateGear(state: VehicleHudState, reset: boolean) {
					if (!state.visible || state.gear === '—') {
						this.gearDisplay = null;
						motion.reset(0);
						return;
					}
					const position = gearPosition(state.gear);
					const limit = Math.max(1, position, state.nextGear ? gearPosition(state.nextGear) : position);
					this.gearLimit = reset || !this.gearDisplay ? limit : Math.max(this.gearLimit, limit);
					if (reset || !this.gearDisplay) motion.reset(position);
					else motion.moveTo(position);
					this.gearDisplay = state;
				},
				init() {
					this.unsubscribe = context.nui.on('ui:vehicle-hud', (message) => {
						const next = vehicleHudState(message.payload);
						this.updateGear(next, !this.vehicle.visible || !next.visible);
						this.vehicle = next;
					});
				},
				destroy() {
					this.unsubscribe?.();
					this.unsubscribe = undefined;
					motion.destroy();
					root = null;
				},
			};
		});
		context.hudComponents.register({ id: 'speedometer', region: 'bottom-right', order: 0, template });
	},
};
