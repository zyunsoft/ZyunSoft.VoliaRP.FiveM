import type { UiModule } from '../../core/ui-module';

export const hudModule: UiModule = {
	id: 'hud',
	register(context) {
		context.screens.register({ id: 'game', template: '' });
	},
};
