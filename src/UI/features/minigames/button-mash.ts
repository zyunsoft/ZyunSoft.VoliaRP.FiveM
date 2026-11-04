import type { UiModule } from '../../core/ui-module';
import template from './button-mash.njk?template';

interface Snapshot {
	visible: boolean;
	id: string;
	type: string;
	title: string;
	description: string;
	key: string;
	progress: number;
	holdThreshold?: number;
	holdProgress?: number;
	status?: string;
}

export const buttonMashModule: UiModule = {
	id: 'minigame-button-mash',
	register(context) {
		context.data('buttonMashHud', () => {
			let revision = 0;
			let disposed = false;
			let unsubscribe: (() => void) | undefined;
			return {
				state: null as Snapshot | null,
				receive(value: unknown) {
					if (!value || typeof value !== 'object') return;
					const next = value as Partial<Snapshot>;
					if (next.visible !== true) {
						this.state = null;
						return;
					}
					if (
						(next.type !== 'button-mash' && next.type !== 'timed-action') ||
						typeof next.id !== 'string' ||
						typeof next.progress !== 'number' ||
						!Number.isFinite(next.progress)
					) {
						this.state = null;
						return;
					}
					this.state = {
						visible: true,
						id: next.id,
						type: next.type,
						title: next.title ?? '',
						description: next.description ?? '',
						key: next.type === 'timed-action' ? '' : next.key ?? 'E',
						progress: Math.max(0, Math.min(100, next.progress)),
						status: next.status,
						holdThreshold: Number.isFinite(next.holdThreshold) ? Math.max(0, Math.min(100, next.holdThreshold!)) : undefined,
						holdProgress: Number.isFinite(next.holdProgress) ? Math.max(0, Math.min(100, next.holdProgress!)) : undefined,
					};
				},
				mount() {
					unsubscribe = context.nui.on('ui:minigame', (message) => {
						revision++;
						this.receive(message.payload);
					});
					const requestedAt = revision;
					void context.nui
						.post<{ minigame?: unknown }>('minigame-state')
						.then((response) => {
							if (!disposed && revision === requestedAt && response.ok) this.receive(response.minigame);
						})
						.catch(() => {});
				},
				destroy() {
					disposed = true;
					unsubscribe?.();
				},
			};
		});
		context.hudComponents.register({ id: 'minigame-button-mash', region: 'center', order: 10, template });
	},
};
