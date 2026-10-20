export type UiOverlayPresentation = 'dialog' | 'sheet' | 'subpage';
export type UiHudVisibility = 'all' | 'persistent-only' | 'none';

export interface UiOverlayRuntimeState {
	focus: boolean;
	hideRadar: boolean;
	hudVisibility: UiHudVisibility;
}

export interface UiOverlayDefinition {
	id: string;
	template: string;
	presentation: UiOverlayPresentation;
	focus?: boolean;
	hideRadar?: boolean;
	hudVisibility: UiHudVisibility;
	closeOnBackdrop?: boolean;
	closeOnEscape?: boolean;
}

export interface UiOverlayState {
	instanceId: string;
	definitionId: string;
	template: string;
	presentation: UiOverlayPresentation;
	focus: boolean;
	hideRadar: boolean;
	hudVisibility: UiHudVisibility;
	closeOnBackdrop: boolean;
	closeOnEscape: boolean;
	data: unknown;
}

type OverlayListener = (overlays: readonly UiOverlayState[]) => void;

export class UiOverlayManager {
	private readonly definitions = new Map<string, UiOverlayDefinition>();

	private readonly overlays: UiOverlayState[] = [];

	private readonly listeners = new Set<OverlayListener>();

	private nextInstanceId = 0;

	register(definition: UiOverlayDefinition): void {
		if (this.definitions.has(definition.id)) {
			throw new Error(`UI overlay '${definition.id}' is already registered.`);
		}

		this.definitions.set(definition.id, definition);
	}

	open(definitionId: string, data: unknown = undefined): string {
		const definition = this.definitions.get(definitionId);
		if (definition === undefined) {
			throw new Error(`UI overlay '${definitionId}' is not registered.`);
		}

		const instanceId = `${definitionId}:${++this.nextInstanceId}`;
		this.overlays.push({
			instanceId,
			definitionId,
			template: definition.template,
			presentation: definition.presentation,
			focus: definition.focus ?? true,
			hideRadar: definition.hideRadar ?? false,
			hudVisibility: definition.hudVisibility,
			closeOnBackdrop: definition.closeOnBackdrop ?? definition.presentation === 'dialog',
			closeOnEscape: definition.closeOnEscape ?? true,
			data,
		});
		this.notify();

		return instanceId;
	}

	toggle(definitionId: string, data: unknown = undefined): void {
		for (let index = this.overlays.length - 1; index >= 0; index -= 1) {
			if (this.overlays[index]?.definitionId !== definitionId) continue;

			this.overlays.splice(index, 1);
			this.notify();
			return;
		}

		this.open(definitionId, data);
	}

	close(instanceId?: string): void {
		if (this.overlays.length === 0) {
			return;
		}

		if (instanceId === undefined) {
			this.overlays.pop();
		} else {
			const index = this.overlays.findIndex((overlay) => overlay.instanceId === instanceId);
			if (index < 0) {
				return;
			}

			this.overlays.splice(index, 1);
		}

		this.notify();
	}

	closeAll(): void {
		if (this.overlays.length === 0) {
			return;
		}

		this.overlays.length = 0;
		this.notify();
	}

	closeTopOnEscape(): boolean {
		const overlay = this.overlays.at(-1);
		if (overlay === undefined || !overlay.closeOnEscape) {
			return false;
		}

		this.close(overlay.instanceId);
		return true;
	}

	get current(): UiOverlayState | null {
		return this.overlays.at(-1) ?? null;
	}

	get runtimeState(): UiOverlayRuntimeState {
		const hudVisibility: UiHudVisibility = this.overlays.some((overlay) => overlay.hudVisibility === 'none')
			? 'none'
			: this.overlays.some((overlay) => overlay.hudVisibility === 'persistent-only')
				? 'persistent-only'
				: 'all';

		return {
			focus: this.overlays.some((overlay) => overlay.focus),
			hideRadar: this.overlays.some((overlay) => overlay.hideRadar),
			hudVisibility,
		};
	}

	snapshot(): readonly UiOverlayState[] {
		return this.overlays;
	}

	subscribe(listener: OverlayListener): () => void {
		this.listeners.add(listener);
		listener(this.overlays);

		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		for (const listener of this.listeners) {
			listener(this.overlays);
		}
	}
}
