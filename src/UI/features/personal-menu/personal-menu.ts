import type { UiModule } from '../../core/ui-module';

export const personalMenuModule: UiModule = {
	id: 'personal-context-menu',
	register(context) {
		context.contextMenus.registerPolicy('personal.access', () => true);
		context.contextMenus.registerMenu({ id: 'personal', label: 'Персональне меню', favorites: true, policy: 'personal.access' });
		context.contextMenus.register({ kind: 'group', id: 'personal.main', menuId: 'personal', label: 'Особисте', order: 10 });
	},
	initialize(context) {
		if (!context.nui.isGame)
			context.keyboard.subscribe(
				'M',
				() => {
					if (context.overlays.current === null) context.overlays.open('context-menu', { menuId: 'personal', toggleKey: 'M' });
				},
				{ when: () => context.screens.current?.id === 'game' },
			);
	},
};
