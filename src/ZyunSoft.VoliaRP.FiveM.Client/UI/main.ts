import '@fontsource-variable/montserrat';
import '@fontsource-variable/oswald';
import Alpine from 'alpinejs';
import persist from '@alpinejs/persist';
import 'iconify-icon';
import hudTemplate from './HUD.njk?template';
import './styles.css';

Alpine.plugin(persist);

interface NuiMessage {
	action?: string;
}

Alpine.store('hud', {
	visible: false,
});

document.querySelector<HTMLDivElement>('#app')!.innerHTML = hudTemplate;

window.addEventListener('message', (event: MessageEvent<NuiMessage>) => {
	if (event.data.action === 'volia:hud:show') {
		const hud = Alpine.store('hud') as { visible: boolean };
		hud.visible = true;
	}
});

Alpine.start();
