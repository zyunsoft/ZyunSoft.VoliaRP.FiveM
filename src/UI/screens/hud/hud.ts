import type { UiModule } from '../../core/ui-module';

export const gameplayModule: UiModule = {
	id: 'gameplay',
	register(context) {
		context.screens.register({ id: 'game', template: '' });
	},
};
