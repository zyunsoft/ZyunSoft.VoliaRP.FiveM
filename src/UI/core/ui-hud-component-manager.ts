export const hudRegions = [
	'foreground',
	'top-center',
	'top-left',
	'top-right',
	'bottom-left',
	'bottom-right',
	'bottom-center',
	'center',
	'radar-right',
	'radar-top',
] as const;
export type UiHudRegion = (typeof hudRegions)[number];

export interface UiHudComponentDefinition {
	id: string;
	region: UiHudRegion;
	order?: number;
	template: string;
}

type UiHudComponentListener = (components: readonly UiHudComponentDefinition[]) => void;

export class UiHudComponentManager {
	private readonly components = new Map<string, UiHudComponentDefinition>();

	private readonly listeners = new Set<UiHudComponentListener>();

	register(definition: UiHudComponentDefinition): () => void {
		if (!hudRegions.includes(definition.region) || !Number.isFinite(definition.order ?? 0))
			throw new Error('Некоректний регіон HUD або порядок компонента.');
		if (this.components.has(definition.id)) {
			throw new Error(`Компонент HUD '${definition.id}' уже зареєстровано.`);
		}

		this.components.set(definition.id, definition);
		this.notify();

		return () => {
			if (this.components.get(definition.id) !== definition) return;

			this.components.delete(definition.id);
			this.notify();
		};
	}

	snapshot(): readonly UiHudComponentDefinition[] {
		return [...this.components.values()].sort((a, b) => (a.order ?? 0) - (b.order ?? 0) || a.id.localeCompare(b.id));
	}

	subscribe(listener: UiHudComponentListener): () => void {
		this.listeners.add(listener);
		listener(this.snapshot());
		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		const components = this.snapshot();
		for (const listener of this.listeners) {
			listener(components);
		}
	}
}
