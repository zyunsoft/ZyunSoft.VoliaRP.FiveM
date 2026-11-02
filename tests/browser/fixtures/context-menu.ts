import type { UiApplication } from '../../../src/UI/core/application/ui-application';
import type { UiModuleContext, UiModule } from '../../../src/UI/core/ui-module';
import type { ContextAction, ContextCategory } from '../../../src/UI/core/context-menu/registry';

export function registerContextMenuFixture(application: Pick<UiApplication, 'registerModule'>) {
	function category(context: UiModuleContext, id: string, label: string, icon: string, parentId?: string, order = 0, description?: string) {
		context.contextMenus.registerPolicy(`${id}.access`, () => true);
		const definition: ContextCategory = {
			kind: 'category',
			id,
			label,
			description,
			icon,
			menuId: 'personal',
			parentId,
			order,
			policy: `${id}.access`,
			...(!parentId ? { groupId: 'personal.main' } : {}),
		};
		context.contextMenus.register(definition);
	}
	function placeholder(
		context: UiModuleContext,
		id: string,
		parentId: string,
		label: string,
		icon: string,
		extra: Partial<Omit<ContextAction, 'id' | 'kind' | 'menuId' | 'parentId' | 'run'>> = {},
	) {
		context.contextMenus.registerPolicy(`${id}.access`, () => true);
		context.contextMenus.register({
			kind: 'action',
			policy: `${id}.access`,
			id,
			parentId,
			menuId: 'personal',
			label,
			icon,
			favoritable: true,
			...extra,
			run: () => {
				context.notifications.info('Функція поки недоступна', { title: label });
			},
		});
	}

	const demoDocumentsMenuModule: UiModule = {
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

	const demoActionsMenuModule: UiModule = {
		id: 'demo-actions-menu',
		register(context) {
			category(context, 'actions', 'Дії', 'lucide:person-standing', undefined, 20, 'Анімації, жести та повсякденні дії персонажа.');
			category(context, 'actions.animations', 'Анімації', 'lucide:clapperboard', 'actions', 10, 'Виберіть анімацію для свого персонажа.');
			for (const [index, label] of [
				'Привітатися',
				'Помахати рукою',
				'Подякувати',
				'Погодитися',
				'Заперечити',
				'Потиснути плечима',
				'Оплески',
				'Чекати',
				'Озирнутися',
				'Схрестити руки',
				'Роздивлятися',
				'Відпочивати',
			].entries())
				placeholder(context, `actions.animations.demo-${index}`, 'actions.animations', label, 'lucide:person-standing', { order: index });
			category(context, 'actions.gestures', 'Жести', 'lucide:hand', 'actions', 20);
			placeholder(context, 'actions.gestures.point', 'actions.gestures', 'Вказати рукою', 'lucide:pointer');
			placeholder(context, 'actions.sit', 'actions', 'Сісти', 'lucide:armchair', { order: 30 });
		},
	};

	const demoSocialMenuModule: UiModule = {
		id: 'demo-social-menu',
		register(context) {
			category(context, 'social', 'Спілкування', 'lucide:users', undefined, 30);
			placeholder(context, 'social.introduce', 'social', 'Познайомитися', 'lucide:handshake');
			placeholder(context, 'social.transfer', 'social', 'Передати предмет', 'lucide:package', { order: 10, enabled: false });
			category(context, 'preferences', 'Параметри', 'lucide:settings-2', undefined, 40);
			placeholder(context, 'preferences.additional', 'preferences', 'Додаткові параметри', 'lucide:sliders-horizontal', {
				favoritable: false,
			});
		},
	};

	for (const module of [demoDocumentsMenuModule, demoActionsMenuModule, demoSocialMenuModule]) application.registerModule(module);
}
