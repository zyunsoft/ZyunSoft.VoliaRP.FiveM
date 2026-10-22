import { uiContracts, type NuiMessage, type NuiResponse } from './ui-contracts';

export interface UiPageContext {
	id: string;
	revision: number;
}

type MessageHandler = (message: NuiMessage) => void;

/** The only browser boundary for FiveM messages and callback requests. */
export class NuiBridge {
	private readonly handlers = new Map<string, Set<MessageHandler>>();
	private readonly requests = new Set<AbortController>();
	private readonly operations = new Map<
		string,
		{ id: string; createdAt: number; fingerprint: string; payload: unknown; page?: UiPageContext; result?: NuiResponse }
	>();
	private readonly resultListeners = new Set<(endpoint: string, result: NuiResponse) => void>();

	onOperationResult(listener: (endpoint: string, result: NuiResponse) => void): () => void {
		this.resultListeners.add(listener);
		return () => this.resultListeners.delete(listener);
	}
	private pageRevision = -1;
	private page: UiPageContext | undefined;
	get pageContext(): UiPageContext | undefined {
		return this.page;
	}
	private started = false;
	private disposed = false;
	private errorHandler: ((message: string) => void) | null = null;
	readonly isGame = typeof GetParentResourceName === 'function';

	private readonly receive = (event: MessageEvent<unknown>): void => {
		this.dispatch(event.data);
	};

	start(): void {
		if (this.started) return;
		this.started = true;
		this.disposed = false;
		window.addEventListener('message', this.receive);
	}

	onError(handler: (message: string) => void): () => void {
		this.errorHandler = handler;
		return () => {
			if (this.errorHandler === handler) this.errorHandler = null;
		};
	}

	dispatch(value: unknown): void {
		if (typeof value !== 'object' || value === null || !('type' in value) || typeof value.type !== 'string') return;
		if (!uiContracts.messages.includes(value.type)) return;
		if ('revision' in value && (!Number.isSafeInteger(value.revision) || (value.revision as number) < 0)) return;
		if ('visible' in value && typeof value.visible !== 'boolean') return;
		if ('active' in value && typeof value.active !== 'boolean') return;
		// FiveM encodes an empty Lua table as [], although screen data is an object.
		// Normalize only that ambiguous empty value; nonempty arrays remain invalid.
		if (
			value.type === 'ui:screen' &&
			'payload' in value &&
			typeof value.payload === 'object' &&
			value.payload !== null &&
			!Array.isArray(value.payload) &&
			'data' in value.payload &&
			Array.isArray(value.payload.data) &&
			value.payload.data.length === 0
		) {
			value = { ...value, payload: { ...value.payload, data: {} } };
		}
		const message = value as Record<string, unknown>;
		if (message.type === 'ui:screen' && typeof message.revision === 'number' && message.revision >= this.pageRevision) {
			this.pageRevision = message.revision;
			const payload = message.payload as { id?: unknown } | null;
			this.page = payload && typeof payload.id === 'string' ? { id: payload.id, revision: message.revision } : undefined;
		}
		if (message.type === 'ui:operation-result') {
			const payload = message.payload as { id?: string; name?: string; result?: NuiResponse } | undefined;
			const operation = payload?.name ? this.operations.get(payload.name) : undefined;
			if (operation && !operation.result && payload?.id === operation.id && typeof payload.result?.ok === 'boolean') {
				operation.result = { ...payload.result, operationId: operation.id };
				for (const listener of this.resultListeners) listener(payload.name!, operation.result);
			}
		}
		for (const handler of this.handlers.get(message.type as string) ?? []) {
			try {
				handler(message as unknown as NuiMessage);
			} catch (error: unknown) {
				console.error(`NUI message '${message.type}' failed.`, error);
				this.errorHandler?.('Не вдалося обробити повідомлення інтерфейсу.');
			}
		}
	}

	on(type: string, handler: MessageHandler): () => void {
		if (!uiContracts.messages.includes(type)) throw new Error(`Unknown NUI message '${type}'.`);
		let handlers = this.handlers.get(type);
		if (handlers === undefined) {
			handlers = new Set();
			this.handlers.set(type, handlers);
		}
		handlers.add(handler);
		return () => {
			handlers.delete(handler);
			if (handlers.size === 0) this.handlers.delete(type);
		};
	}

	async post<T extends object = NuiResponse>(
		endpoint: string,
		payload: unknown = {},
		signal?: AbortSignal,
		page?: UiPageContext,
	): Promise<T & NuiResponse> {
		if (!Object.hasOwn(uiContracts.operations, endpoint) || !this.isGame)
			return this.exchange<T>(endpoint, page ? { ...(payload as object), __page: page } : payload, signal);
		if (this.disposed || signal?.aborted) return { ok: false, cancelled: true } as T & NuiResponse;
		const fingerprint = JSON.stringify(payload);
		let operation = this.operations.get(endpoint);
		if (operation && operation.fingerprint !== fingerprint && !operation.result) {
			return { ok: false, pending: true, error: 'Попередня дія ще виконується. Повторіть її, щоб отримати результат.' } as T & NuiResponse;
		}
		if (!operation || operation.fingerprint !== fingerprint) {
			operation = { id: crypto.randomUUID(), createdAt: Date.now(), fingerprint, payload: JSON.parse(fingerprint), page };
			this.operations.set(endpoint, operation);
		}
		const deadline = Date.now() + uiContracts.transport.operationWaitMs;
		while (!this.disposed && !signal?.aborted) {
			let response =
				operation.result ??
				(await this.exchange<T>(
					endpoint,
					{
						...(operation.payload as object),
						__operation: { id: operation.id, createdAt: operation.createdAt },
						...(operation.page ? { __page: operation.page } : {}),
					},
					signal,
				));
			if (typeof response.ok !== 'boolean' && response.pending !== true) response = { transportFailure: true };
			if (signal?.aborted || response.cancelled) return { ok: false, cancelled: true } as T & NuiResponse;
			if (!response.pending && !response.transportFailure) {
				if (this.operations.get(endpoint) === operation) this.operations.delete(endpoint);
				return { ...response, operationId: operation.id } as T & NuiResponse;
			}
			if (Date.now() >= deadline)
				return {
					ok: false,
					pending: true,
					operationId: operation.id,
					error: 'Дія ще виконується або її результат поки недоступний. Повторна спроба перевірить ту саму дію.',
				} as T & NuiResponse;
			await new Promise<void>((resolve) => {
				const finish = (): void => {
					clearTimeout(timer);
					signal?.removeEventListener('abort', finish);
					resolve();
				};
				const timer = setTimeout(finish, uiContracts.transport.pollIntervalMs);
				signal?.addEventListener('abort', finish, { once: true });
			});
		}
		return { ok: false, cancelled: true } as T & NuiResponse;
	}

	private async exchange<T extends object = NuiResponse>(
		endpoint: string,
		payload: unknown = {},
		signal?: AbortSignal,
	): Promise<T & NuiResponse> {
		if (!uiContracts.callbacks.includes(endpoint)) throw new Error(`Unknown NUI callback '${endpoint}'.`);
		if (this.disposed || signal?.aborted) return { ok: false, cancelled: true } as T & NuiResponse;
		if (!this.isGame) return { ok: true } as T & NuiResponse;
		const controller = new AbortController();
		this.requests.add(controller);
		const abort = (): void => controller.abort();
		if (signal?.aborted) controller.abort();
		else signal?.addEventListener('abort', abort, { once: true });
		const timeout = setTimeout(() => controller.abort(), uiContracts.transport.fetchTimeoutMs);
		try {
			const response = await fetch(`https://${GetParentResourceName()}/${endpoint}`, {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify(payload),
				signal: controller.signal,
			});
			if (!response.ok) throw new Error(`HTTP ${response.status}`);
			const result: unknown = await response.json();
			if (typeof result !== 'object' || result === null || Array.isArray(result)) throw new Error('Invalid callback response');
			if ('ok' in result && typeof result.ok !== 'boolean') throw new Error('Invalid callback result');
			return result as T & NuiResponse;
		} catch (error: unknown) {
			if (signal?.aborted || this.disposed) return { ok: false, cancelled: true } as T & NuiResponse;
			console.error(`NUI callback '${endpoint}' failed.`, error);
			return { ok: false, transportFailure: true, error: 'Не вдалося зв’язатися з грою. Спробуйте ще раз.' } as T & NuiResponse;
		} finally {
			clearTimeout(timeout);
			signal?.removeEventListener('abort', abort);
			this.requests.delete(controller);
		}
	}

	destroy(): void {
		this.disposed = true;
		window.removeEventListener('message', this.receive);
		this.started = false;
		for (const controller of this.requests) controller.abort();
		this.requests.clear();
		this.handlers.clear();
		this.resultListeners.clear();
	}
}

declare function GetParentResourceName(): string;
