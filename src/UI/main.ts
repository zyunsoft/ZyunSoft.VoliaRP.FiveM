import { confirmationRequestsModule } from './features/confirmation-requests/confirmation-requests';
import { vehicleInteriorMenuModule } from './features/vehicle-interior/context-menu';
import { contextMenuModule } from './screens/context-menu/context-menu';
import { personalMenuModule } from './features/personal-menu/personal-menu';
import { demoDocumentsMenuModule } from './features/demo-documents/context-menu';
import { demoActionsMenuModule } from './features/demo-actions/context-menu';
import { demoSocialMenuModule } from './features/demo-social/context-menu';
import { targetPlayerMenuModule } from './features/target-player-menu/context-menu';
import { targetVehicleMenuModule } from './features/target-vehicle-menu/context-menu';
import { targetVehicleSeatsMenuModule } from './features/target-vehicle-seats/context-menu';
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
import { injuriesModule } from './features/injuries/injuries';
import { twoFactorModule } from './features/two-factor/two-factor';
import { buttonMashModule } from './features/minigames/button-mash';

Alpine.plugin(mask);

const application = new UiApplication([
	gameplayModule,
	injuriesModule,
	twoFactorModule,
	contextMenuModule,
	confirmationRequestsModule,
	vehicleInteriorMenuModule,
	personalMenuModule,
	demoDocumentsMenuModule,
	demoActionsMenuModule,
	demoSocialMenuModule,
	targetPlayerMenuModule,
	targetVehicleMenuModule,
	targetVehicleSeatsMenuModule,
	gameMenuModule,
	chatModule,
	mapStatusModule,
	bodycamModule,
	reticlesModule,
	buttonMashModule,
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
