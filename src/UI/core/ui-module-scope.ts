export class UiModuleScope {
	private readonly disposers: (() => void)[] = [];
	private disposed = false;

	constructor(private readonly reportError?: (message: string) => void) {}
	readonly controller = new AbortController();

	own<T extends () => void>(dispose: T): T {
		if (this.disposed) dispose();
		else this.disposers.push(dispose);
		return dispose;
	}

	destroy(): void {
		if (this.disposed) return;
		this.disposed = true;
		this.controller.abort();
		for (const dispose of this.disposers.reverse()) {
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
