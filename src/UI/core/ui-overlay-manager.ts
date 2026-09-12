export type UiOverlayPresentation = 'dialog' | 'sheet' | 'subpage';

export interface UiOverlayDefinition {
	id: string;
	template: string;
	presentation: UiOverlayPresentation;
	closeOnBackdrop?: boolean;
	closeOnEscape?: boolean;
}

export interface UiOverlayState {
	instanceId: string;
	definitionId: string;
	template: string;
	presentation: UiOverlayPresentation;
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
			closeOnBackdrop: definition.closeOnBackdrop ?? definition.presentation === 'dialog',
			closeOnEscape: definition.closeOnEscape ?? true,
			data,
		});
		this.notify();

		return instanceId;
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
