import type { UiModule } from '../../../core/ui-module';
import { uiContracts } from '../../../core/ui-contracts';
import template from './address.njk?template';
export const addressModule: UiModule = {
	id: 'address',
	register(context) {
		context.data('addressTicker', () => ({ compassAvailable: uiContracts.hud.compass.enabled }));
		context.hudComponents.register({ id: 'address', region: 'radar-top', order: 10, template });
	},
};
