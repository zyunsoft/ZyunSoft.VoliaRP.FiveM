export interface UiScreenDefinition {
	id: string;
	template: string;
}

export interface UiScreenState extends UiScreenDefinition {}

type ScreenListener = (screen: UiScreenState | null) => void;

export class UiScreenManager {
	private readonly definitions = new Map<string, UiScreenDefinition>();

	private readonly listeners = new Set<ScreenListener>();

	private activeScreen: UiScreenState | null = null;

	register(definition: UiScreenDefinition): void {
		if (this.definitions.has(definition.id)) {
			throw new Error(`UI screen '${definition.id}' is already registered.`);
		}

		this.definitions.set(definition.id, definition);
	}

	activate(id: string): void {
		const definition = this.definitions.get(id);
		if (definition === undefined) {
			throw new Error(`UI screen '${id}' is not registered.`);
		}

		this.activeScreen = definition;
		this.notify();
	}

	deactivate(): void {
		if (this.activeScreen === null) {
			return;
		}

		this.activeScreen = null;
		this.notify();
	}

	get current(): UiScreenState | null {
		return this.activeScreen;
	}

	subscribe(listener: ScreenListener): () => void {
		this.listeners.add(listener);
		listener(this.activeScreen);

		return () => this.listeners.delete(listener);
	}

	private notify(): void {
		for (const listener of this.listeners) {
			listener(this.activeScreen);
		}
	}
}
