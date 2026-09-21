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
