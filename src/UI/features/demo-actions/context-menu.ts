import type { UiModule } from '../../core/ui-module';
import { category, placeholder } from '../demo-context-menus/helpers';

export const demoActionsMenuModule: UiModule = {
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
