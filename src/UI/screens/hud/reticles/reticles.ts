import type { UiModule } from '../../../core/ui-module';
import template from './interaction.njk?template';
import './reticles.css';
import { ReticleState } from './reticle-state';
import { addIcon } from 'iconify-icon';
import pointerIcon from './icons/pointer.json';

export const reticlesModule: UiModule = {
	id: 'reticles',
	register(context) {
		addIcon('lucide:pointer', pointerIcon);
		context.data('hudReticles', () => {
			const unsubscribe: (() => void)[] = [];
			let revision = 0;
			let disposed = false;
			return new (class extends ReticleState {
				mount() {
					unsubscribe.push(
						context.nui.on('ui:reticle', (message) => {
							revision++;
							this.receive(message.payload);
						}),
					);
					unsubscribe.push(
						context.nui.on('ui:pause-state', (message) => {
							this.paused = message.active === true;
						}),
					);
					const requestedAt = revision;
					void context.nui
						.post<{ reticle?: unknown }>('reticle-state')
						.then((response) => {
							if (!disposed && revision === requestedAt && response.ok) this.receive(response.reticle);
						})
						.catch(() => {
							/* Live updates remain available if the initial snapshot fails. */
						});
				}
				destroy() {
					disposed = true;
					for (const dispose of unsubscribe) dispose();
				}
			})();
		});
		context.hudComponents.register({ id: 'reticles', region: 'foreground', order: 0, template });
	},
};
