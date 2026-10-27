export class UiModuleScope {
	private readonly disposers: (() => void)[] = [];
	private disposed = false;

	constructor(private readonly reportError?: (message: string) => void) {}
	readonly controller = new AbortController();

	own<T extends () => void>(dispose: T): T {
		let released = false;
		const release = () => {
			if (released) return;
			released = true;
			const index = this.disposers.indexOf(release);
			if (index >= 0) this.disposers.splice(index, 1);
			dispose();
		};
		if (this.disposed) release();
		else this.disposers.push(release);
		return release as T;
	}

	destroy(): void {
		if (this.disposed) return;
		this.disposed = true;
		this.controller.abort();
		for (const dispose of this.disposers.splice(0).reverse()) {
			try {
				dispose();
			} catch (error: unknown) {
				console.error('Не вдалося очистити модуль UI.', error);
				this.reportError?.('Не вдалося завершити модуль інтерфейсу.');
			}
		}
		this.disposers.length = 0;
	}
}
