import type { UiModule } from '../../core/ui-module';
import template from './game-menu.njk?template';

export const gameMenuModule: UiModule = {
	id: 'game-menu',
	register(context) {
		context.overlays.register({
			id: 'game-menu',
			template,
			presentation: 'subpage',
			focus: true,
			hideRadar: true,
			hudVisibility: 'persistent-only',
			closeOnBackdrop: false,
			closeOnEscape: true,
		});
	},
};
