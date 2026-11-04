import type { UiScreenId } from './ui-contracts';

export type UiOverlayPresentation = 'dialog' | 'sheet' | 'subpage' | 'floating';
export type UiHudVisibility = 'all' | 'persistent-only';

export interface UiOverlayRuntimeState {
	focus: boolean;
	hideRadar: boolean;
	hudVisibility: UiHudVisibility;
}

export interface UiOverlayDefinition {
	id: string;
	screens?: readonly UiScreenId[];
	template?: string;
	presentation: UiOverlayPresentation;
	exclusive?: boolean;
	allowOverExclusive?: boolean;
	focus?: boolean;
	hideRadar?: boolean;
	hideHudPanelBackground?: boolean;
	hudVisibility: UiHudVisibility;
	closeOnBackdrop?: boolean;
	closeOnEscape?: boolean;
}

export interface UiOverlayState {
	hideHudPanelBackground: boolean;
	instanceId: string;
	definitionId: string;
	template?: string;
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
	private activeScreen: UiScreenId | null = null;

	setScreen(id: UiScreenId | null): void {
		if (this.activeScreen === id) return;
		this.activeScreen = id;
		this.closeAll();
	}

	register(definition: UiOverlayDefinition): () => void {
		if (this.definitions.has(definition.id)) {
			throw new Error(`Накладку UI '${definition.id}' уже зареєстровано.`);
		}

		this.definitions.set(definition.id, definition);
		return () => {
			if (this.definitions.get(definition.id) !== definition) return;
			this.definitions.delete(definition.id);
			for (let index = this.overlays.length - 1; index >= 0; index -= 1) {
				if (this.overlays[index]?.definitionId === definition.id) this.overlays.splice(index, 1);
			}
			this.notify();
		};
	}

	open(definitionId: string, data: unknown = undefined): string | null {
		const definition = this.definitions.get(definitionId);
		if (definition === undefined) {
			throw new Error(`Накладку UI '${definitionId}' не зареєстровано.`);
		}

		if (definition.screens !== undefined && (this.activeScreen === null || !definition.screens.includes(this.activeScreen))) return null;
		if (
			!definition.exclusive &&
			!definition.allowOverExclusive &&
			this.overlays.some((overlay) => this.definitions.get(overlay.definitionId)?.exclusive)
		)
			return null;
		const existing = this.overlays.find((overlay) => overlay.definitionId === definitionId);
		if (existing !== undefined) return existing.instanceId;
		if (definition.exclusive) this.overlays.length = 0;
		const instanceId = `${definitionId}:${++this.nextInstanceId}`;
		this.overlays.push(this.createState(definition, data, instanceId));
		this.notify();

		return instanceId;
	}

	toggle(definitionId: string, data: unknown = undefined): void {
		const definition = this.definitions.get(definitionId);
		if (definition === undefined) {
			throw new Error(`Накладку UI '${definitionId}' не зареєстровано.`);
		}

		if (this.closeByDefinition(definitionId)) return;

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

	handleEscape(): boolean {
		const overlay = this.overlays.at(-1);
		if (overlay === undefined) return false;
		if (!overlay.closeOnEscape) return true;

		this.close(overlay.instanceId);
		return true;
	}

	closeByDefinition(definitionId: string): boolean {
		for (let index = this.overlays.length - 1; index >= 0; index -= 1) {
			const overlay = this.overlays[index];
			if (overlay?.definitionId !== definitionId) continue;

			this.close(overlay.instanceId);
			return true;
		}

		return false;
	}

	/** Change presentation for an editor mode while retaining its instance and focus ownership. */
	setPresentation(
		instanceId: string,
		presentation: Partial<Pick<UiOverlayState, 'presentation' | 'hideRadar' | 'hudVisibility' | 'hideHudPanelBackground'>>,
	): void {
		const index = this.overlays.findIndex((value) => value.instanceId === instanceId);
		if (index < 0) return;
		this.overlays[index] = { ...this.overlays[index]!, ...presentation };
		this.notify();
	}

	get current(): UiOverlayState | null {
		return this.overlays.at(-1) ?? null;
	}

	get runtimeState(): UiOverlayRuntimeState {
		const hudVisibility: UiHudVisibility = this.overlays.some((overlay) => overlay.hudVisibility === 'persistent-only')
			? 'persistent-only'
			: 'all';

		return {
			focus: this.overlays.some((overlay) => overlay.focus),
			hideRadar: this.overlays.some((overlay) => overlay.hideRadar),
			hudVisibility,
		};
	}

	snapshot(): readonly UiOverlayState[] {
		return [...this.overlays];
	}

	subscribe(listener: OverlayListener): () => void {
		this.listeners.add(listener);
		listener(this.snapshot());

		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		for (const listener of this.listeners) {
			listener(this.snapshot());
		}
	}

	private createState(
		definition: UiOverlayDefinition,
		data: unknown,
		instanceId = `${definition.id}:${++this.nextInstanceId}`,
	): UiOverlayState {
		return {
			instanceId,
			definitionId: definition.id,
			hideHudPanelBackground: definition.hideHudPanelBackground ?? false,
			template: definition.template,
			presentation: definition.presentation,
			focus: definition.focus ?? true,
			hideRadar: definition.hideRadar ?? false,
			hudVisibility: definition.hudVisibility,
			closeOnBackdrop: definition.closeOnBackdrop ?? definition.presentation === 'dialog',
			closeOnEscape: definition.closeOnEscape ?? true,
			data,
		};
	}
}
