import type { UiModule } from '../../core/ui-module';
import { category, placeholder } from '../demo-context-menus/helpers';

export const demoDocumentsMenuModule: UiModule = {
	id: 'demo-documents-menu',
	register(context) {
		category(context, 'documents', 'Документи', 'lucide:files', undefined, 10, 'Особисті документи, посвідчення та ліцензії.');
		category(
			context,
			'documents.identity',
			'Посвідчення особи',
			'lucide:id-card',
			'documents',
			10,
			'Перегляньте посвідчення або покажіть його іншому гравцю.',
		);
		placeholder(context, 'documents.identity.view', 'documents.identity', 'Переглянути', 'lucide:eye', {
			favoriteLabel: 'Переглянути посвідчення',
			description: 'Відкрити власне посвідчення особи.',
			order: 10,
		});
		placeholder(context, 'documents.identity.show', 'documents.identity', 'Показати', 'lucide:contact', {
			favoriteLabel: 'Показати посвідчення',
			description: 'Показати посвідчення гравцю поруч.',
			order: 20,
		});
		placeholder(context, 'documents.driving', 'documents', 'Водійське посвідчення', 'lucide:car', { order: 20 });
		placeholder(context, 'documents.licenses', 'documents', 'Ліцензії', 'lucide:badge-check', { enabled: false, order: 30 });
		placeholder(context, 'documents.hidden-demo', 'documents', 'Прихована тестова дія', 'lucide:eye-off', {
			visible: (ctx) => ctx.data.showHiddenDemo === true,
		});
	},
};
