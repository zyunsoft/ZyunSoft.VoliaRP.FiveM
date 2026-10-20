import type { UiModule } from '../../core/ui-module';

export const gameModule: UiModule = {
	id: 'game',
	register(context) {
		context.screens.register({ id: 'game', template: '' });
	},
};
