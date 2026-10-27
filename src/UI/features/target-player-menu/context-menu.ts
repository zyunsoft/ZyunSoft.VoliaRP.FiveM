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
		context.contextMenus.registerMenu({ id: menuId, label: 'Меню гравця', policy: accessPolicy });

		for (const [id, label, icon, order] of [
			['target.player.introduce', 'Познайомитися', 'lucide:handshake', 10],
			['target.player.show-id', 'Показати посвідчення', 'lucide:id-card', 20],
			['target.player.transfer', 'Передати предмет', 'lucide:package', 30],
		] as const) {
			context.contextMenus.register({
				kind: 'action',
				id,
				menuId,
				label,
				icon,
				order,
				policy: accessPolicy,
				run: () => {
					context.notifications.info('Ця взаємодія поки недоступна.', { title: label });
				},
			});
		}
	},
};
