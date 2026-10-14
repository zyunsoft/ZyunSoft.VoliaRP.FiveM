import '@fontsource-variable/montserrat';
import '@fontsource-variable/oswald';

import Alpine from 'alpinejs';
import persist from '@alpinejs/persist';
import 'iconify-icon';

import applicationTemplate from './core/application/application.njk?template';
import { registerUiApplication, UiApplication } from './core/application/ui-application';
import './styles.css';
import { characterSelectionModule } from './screens/character-selection/character-selection';

Alpine.plugin(persist);

const application = new UiApplication([characterSelectionModule]);
document.getElementById('app')!.innerHTML = applicationTemplate;
registerUiApplication(application);
Alpine.start();

const postNui = (endpoint: string, payload: unknown = {}): void => {
	if (typeof GetParentResourceName !== 'function') {
		return;
	}

	void fetch(`https://${GetParentResourceName()}/${endpoint}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(payload),
	});
};

window.addEventListener('message', (event: MessageEvent<{ type?: string; payload?: unknown }>) => {
	if (event.data?.type !== 'ui:screen') {
		return;
	}

	const state = event.data.payload;
	application.screens.applyServerState(state);
	if (typeof state === 'object' && state !== null && 'id' in state && typeof state.id === 'string') {
		requestAnimationFrame(() => {
			requestAnimationFrame(() => postNui('ui-screen-displayed', { screenId: state.id }));
		});
	}
});

queueMicrotask(() => postNui('ui-ready'));

declare function GetParentResourceName(): string;
