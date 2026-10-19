import '@fontsource-variable/montserrat';
import '@fontsource-variable/oswald';

import Alpine from 'alpinejs';
import mask from '@alpinejs/mask';
import persist from '@alpinejs/persist';
import 'iconify-icon';

import applicationTemplate from './core/application/application.njk?template';
import { registerUiApplication, UiApplication } from './core/application/ui-application';
import './styles.css';
import { characterSelectionModule } from './screens/character-selection/character-selection';
import { characterCreationModule } from './screens/character-creation/character-creation';
import { photoStudioModule } from './screens/photo-studio/photo-studio';

Alpine.plugin(persist);
Alpine.plugin(mask);

const application = new UiApplication([characterSelectionModule, characterCreationModule, photoStudioModule]);
const applicationHost = document.getElementById('app')!;
applicationHost.style.visibility = typeof GetParentResourceName === 'function' ? 'hidden' : 'visible';
applicationHost.innerHTML = applicationTemplate;
registerUiApplication(application);
Alpine.start();

const screenHost = document.getElementById('active-screen');
if (screenHost === null) {
	throw new Error('The active screen host is missing from the UI application template.');
}

let renderedScreenId: string | null = null;
let renderedScreenTemplate: string | null = null;
application.screens.subscribe((screen) => {
	const nextScreenId = screen?.id ?? null;
	const nextTemplate = screen?.template ?? null;
	if (nextScreenId === renderedScreenId && nextTemplate === renderedScreenTemplate) {
		return;
	}

	Alpine.destroyTree(screenHost);
	screenHost.replaceChildren();
	if (nextTemplate !== null) {
		screenHost.innerHTML = nextTemplate;
		Alpine.initTree(screenHost);
	}
	renderedScreenId = nextScreenId;
	renderedScreenTemplate = nextTemplate;
});

const postNui = (endpoint: string, payload: unknown = {}): void => {
	if (typeof GetParentResourceName !== 'function') {
		return;
	}

	void fetch(`https://${GetParentResourceName()}/${endpoint}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(payload),
	}).catch((error: unknown) => console.error(`NUI callback '${endpoint}' failed.`, error));
};

window.addEventListener('message', (event: MessageEvent<{ type?: string; payload?: unknown; visible?: boolean }>) => {
	if (event.data?.type === 'ui:notification') {
		const payload = event.data.payload;
		if (typeof payload !== 'object' || payload === null) return;

		const notification = payload as { type?: unknown; title?: unknown; message?: unknown };
		if (typeof notification.message !== 'string' || notification.message.trim() === '') return;

		const candidateType = notification.type;
		const type =
			candidateType === 'success' || candidateType === 'warning' || candidateType === 'error' || candidateType === 'info'
				? candidateType
				: 'info';
		application.notifications.push({
			type,
			message: notification.message,
			...(typeof notification.title === 'string' ? { title: notification.title } : {}),
		});
		return;
	}

	if (event.data?.type !== 'ui:screen') {
		return;
	}

	const state = event.data.payload;
	const screenId = typeof state === 'object' && state !== null && 'id' in state && typeof state.id === 'string' ? state.id : null;

	try {
		application.screens.applyServerState(state);
		applicationHost.style.visibility = event.data.visible === false ? 'hidden' : 'visible';
		if (screenId !== null) {
			requestAnimationFrame(() => {
				requestAnimationFrame(() => postNui('ui-screen-displayed', { screenId }));
			});
		}
	} catch (error: unknown) {
		console.error(`Failed to display server UI screen '${screenId ?? 'none'}'.`, error);
		postNui('ui-screen-error', {
			screenId: screenId ?? 'none',
			error: error instanceof Error ? error.message : String(error),
		});
	}
});

queueMicrotask(() => postNui('ui-ready'));

declare function GetParentResourceName(): string;
