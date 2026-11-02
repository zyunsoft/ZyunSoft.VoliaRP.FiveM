import type { UiModule } from '../../core/ui-module';

export const operatorMenuModule: UiModule = {
	id: 'operator-menu',
	register(context) {
		for (const menuId of ['personal', 'vehicle-interior']) {
			const root = `operator.${menuId}`;
			context.contextMenus.register({
				id: root,
				menuId,
				kind: 'category',
				label: 'Оператор',
				icon: 'lucide:shield-check',
				order: 100,
				visible: ({ data }) => (data.operator as { allowed?: boolean } | undefined)?.allowed === true,
			});
			for (const [action, label, icon, shortLabel, description] of [
				['catalog-export', 'Експорт каталогів', 'lucide:download', 'Каталоги', 'Експорт каталогів гри для перевірки даних.'],
				['photo-studio', 'Фотостудія', 'lucide:camera', 'Студія', 'Відкрити фотостудію персонажа.'],
				['appearance-inspect', 'Перевірити зовнішність', 'lucide:scan-face', 'Зовнішність', 'Переглянути дані зовнішності персонажа.'],
				['zones-debug', 'Межі зон', 'lucide:map', 'Зони', 'Показати або приховати межі ігрових зон.'],
			])
				context.contextMenus.register({
					id: `${root}.${action}`,
					menuId,
					parentId: root,
					kind: 'action',
					label: label!,
					shortLabel,
					description,
					icon: icon!,
					run: async () => {
						await context.nui.post('operator-action', { action });
					},
				});
			context.contextMenus.register({
				id: `${root}.recreate-character`,
				menuId,
				parentId: root,
				kind: 'action',
				label: 'Режим створення',
				shortLabel: 'Створення',
				description: 'Відкрити створення персонажа після підтвердження.',
				icon: 'lucide:user-pen',
				order: 100,
				run: async () => {
					await context.nui.post('operator-recreate-confirm');
				},
			});
		}
	},
};
