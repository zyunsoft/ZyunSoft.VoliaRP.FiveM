import '@fontsource-variable/montserrat';
import '@fontsource-variable/oswald';
import Alpine from 'alpinejs';
import 'iconify-icon';

import { registerApplication } from './app/application';
import applicationTemplate from './templates/application.njk?template';
import './styles.css';

document.body.innerHTML = applicationTemplate;
registerApplication();
Alpine.start();
