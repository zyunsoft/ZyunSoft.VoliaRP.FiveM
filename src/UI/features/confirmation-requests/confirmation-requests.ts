import type { UiModule } from '../../core/ui-module';
import template from './confirmation-requests.njk?template';
interface Request {
	id: string;
	title: string;
	message: string;
	remainingMs: number;
	durationMs: number;
	hold: number;
	acceptKey: string;
	declineKey: string;
}
interface State {
	prompt?: Request;
	outgoing: number;
	cancelKey: string;
}
export const confirmationRequestsModule: UiModule = {
	id: 'confirmation-requests',
	register(context) {
		context.data('confirmationRequestsHud', () => {
			let dispose: (() => void) | undefined;
			let revision = 0;
			let destroyed = false;
			return {
				state: null as State | null,
				mount() {
					dispose = context.nui.on('ui:confirmation-request', (message) => {
						revision++;
						this.state = message.payload as State;
					});
					const version = revision;
					void context.nui
						.post<{ state: State }>('confirmation-state')
						.then((result) => {
							if (!destroyed && revision === version && result.ok) this.state = result.state;
						})
						.catch(() => {});
				},
				destroy() {
					destroyed = true;
					dispose?.();
				},
			};
		});
		context.hudComponents.register({ id: 'confirmation-requests', region: 'bottom-center', order: 20, template });
	},
};
