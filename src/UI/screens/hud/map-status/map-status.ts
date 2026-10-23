import type { UiModule } from '../../../core/ui-module';
import template from './map-status.njk?template';

export const mapStatusModule: UiModule = {
	id: 'map-status',
	register(context) {
		context.hudComponents.register({ id: 'map-status', region: 'radar-right', order: 0, template });
	},
};
