import type { UiModuleContext } from '../../core/ui-module';
import type { ContextAction, ContextCategory } from '../../core/context-menu/registry';

export function category(
	context: UiModuleContext,
	id: string,
	label: string,
	icon: string,
	parentId?: string,
	order = 0,
	description?: string,
) {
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
export function placeholder(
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
