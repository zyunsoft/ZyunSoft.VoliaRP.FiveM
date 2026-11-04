import type { UiModule } from '../../core/ui-module';

export const operatorMenuModule: UiModule = {
	id: 'operator-menu',
	register(context) {
		let recreating = false;
		const recreateCharacter = async () => {
			if (recreating || context.screens.current?.id !== 'game') return;
			const screen = context.screens.current;
			recreating = true;
			try {
				const confirmed = await context.confirmations.confirm({
					title: 'Повернути персонажа до створення?',
					message: 'Поточний стан, позицію та одяг буде збережено. Ви зможете повторно змінити зовнішність персонажа.',
					confirmLabel: 'До створення',
					cancelLabel: 'Скасувати',
				});
				const current = context.screens.current;
				if (confirmed && current?.id === 'game' && current.data === screen.data) await context.nui.post('operator-recreate-confirm');
			} finally {
				recreating = false;
			}
		};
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
				[
					'voice-inspect',
					'Перевірити голос',
					'lucide:mic',
					'Голос',
					'Перевірити кнопку мікрофона та стан голосового каналу протягом 10 секунд.',
				],
				['appearance-inspect', 'Перевірити зовнішність', 'lucide:scan-face', 'Зовнішність', 'Переглянути дані зовнішності персонажа.'],
				['vehicle-inspect', 'Перевірити стан авто', 'lucide:car', 'Стан авто', 'Порівняти пошкодження найближчого авто до й після перезапуску. Результат у F8.'],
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
				run: recreateCharacter,
			});
		}
	},
};
