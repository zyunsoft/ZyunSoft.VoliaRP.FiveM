/** Shared presentation state; each mounted loader owns and releases its token. */
export class UiLoadingState {
	active = false;
	private readonly owners = new Set<symbol>();

	acquire(): () => void {
		const owner = Symbol('loading');
		this.owners.add(owner);
		this.active = true;
		return () => {
			this.owners.delete(owner);
			this.active = this.owners.size > 0;
		};
	}

	clear(): void {
		this.owners.clear();
		this.active = false;
	}
}

export class UiLoadingOverlayController {
	private release?: () => void;
	constructor(private readonly state: UiLoadingState) {}

	setVisible(visible: boolean): void {
		if (visible && !this.release) this.release = this.state.acquire();
		if (!visible) this.destroy();
	}

	destroy(): void {
		this.release?.();
		this.release = undefined;
	}
}
