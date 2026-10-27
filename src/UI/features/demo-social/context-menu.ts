import type { UiModule } from '../../core/ui-module';
import { category, placeholder } from '../demo-context-menus/helpers';

export const demoSocialMenuModule: UiModule = {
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
