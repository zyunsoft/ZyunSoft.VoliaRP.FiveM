export class ReticleState {
	active = false;
	paused = false;
	id: string | null = null;
	label = '';

	get visible(): boolean {
		return this.active && !this.paused && this.id === 'interaction';
	}

	receive(value: unknown): void {
		const state = value as { visible?: unknown; id?: unknown; label?: unknown } | null;
		if (typeof state !== 'object' || state === null || state.visible !== true || typeof state.id !== 'string') {
			this.id = null;
			this.label = '';
			return;
		}
		this.id = state.id;
		this.label = typeof state.label === 'string' ? state.label : '';
	}

	setActive(value: boolean): void {
		this.active = value;
	}
}
