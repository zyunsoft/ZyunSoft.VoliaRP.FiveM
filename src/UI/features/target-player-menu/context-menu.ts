import type { UiModule } from '../../core/ui-module';

const menuId = 'target-player';
const accessPolicy = `${menuId}.access`;

export const targetPlayerMenuModule: UiModule = {
	id: 'target-player-context-menu',
	register(context) {
		context.contextMenus.registerPolicy(
			accessPolicy,
			({ data }) => data.kind === 'player' && Number.isSafeInteger(data.playerServerId) && Number(data.playerServerId) > 0,
		);
		context.contextMenus.registerMenu({
			id: menuId,
			label: 'Меню персонажа',
			title: ({ data }) => (typeof data.targetLabel === 'string' ? data.targetLabel : 'Меню персонажа'),
			policy: accessPolicy,
		});
	},
};
