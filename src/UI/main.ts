import { UiRuntime } from './core/application/ui-runtime';
import '@fontsource-variable/montserrat';
import '@fontsource-variable/oswald';

import Alpine from 'alpinejs';
import mask from '@alpinejs/mask';
import 'iconify-icon';

import applicationTemplate from './core/application/application.njk?template';
import { registerUiApplication, UiApplication } from './core/application/ui-application';
import './styles.css';
import { characterSelectionModule } from './screens/character-selection/character-selection';
import { characterCreationModule } from './screens/character-creation/character-creation';
import { photoStudioModule } from './screens/photo-studio/photo-studio';
import { gameplayModule } from './screens/hud/hud';
import { gameMenuModule } from './screens/hud/game-menu/game-menu';
import { chatModule } from './screens/hud/chat/chat';
import { mapStatusModule } from './screens/hud/map-status/map-status';
import { addressModule } from './screens/hud/address/address';
import { compassModule } from './screens/hud/compass/compass';
import { speedometerModule } from './screens/hud/speedometer/speedometer';
import { bodycamModule } from './screens/hud/bodycam/bodycam';
import { reticlesModule } from './screens/hud/reticles/reticles';

Alpine.plugin(mask);

const application = new UiApplication([
	gameplayModule,
	gameMenuModule,
	chatModule,
	mapStatusModule,
	bodycamModule,
	reticlesModule,
	compassModule,
	speedometerModule,
	addressModule,
	characterSelectionModule,
	characterCreationModule,
	photoStudioModule,
]);
const applicationHost = document.getElementById('app')!;
applicationHost.style.visibility = 'hidden';
applicationHost.innerHTML = applicationTemplate;
registerUiApplication(application);
Alpine.start();

const runtime = new UiRuntime(application, applicationHost, document.getElementById('active-screen')!);
void runtime.start();
if (import.meta.hot) import.meta.hot.dispose(() => runtime.destroy());
