export type NuiMessage = {
	action?: string;
	state?: unknown;
	data?: unknown;
	result?: unknown;
};

type NuiMessageListener = (message: NuiMessage) => void;

const listeners = new Set<NuiMessageListener>();
let listening = false;

const handleWindowMessage = (event: MessageEvent<unknown>): void => {
	if (typeof event.data !== 'object' || event.data === null) return;
	dispatchNuiMessage(event.data as NuiMessage);
};

const updateWindowSubscription = (): void => {
	if (listeners.size > 0 && !listening) {
		window.addEventListener('message', handleWindowMessage);
		listening = true;
		return;
	}

	if (listeners.size === 0 && listening) {
		window.removeEventListener('message', handleWindowMessage);
		listening = false;
	}
};

export const subscribeNuiMessages = <TMessage extends NuiMessage>(listener: (message: TMessage) => void): (() => void) => {
	const untypedListener = listener as NuiMessageListener;
	listeners.add(untypedListener);
	updateWindowSubscription();

	let active = true;
	return () => {
		if (!active) return;
		active = false;
		listeners.delete(untypedListener);
		updateWindowSubscription();
	};
};

export const dispatchNuiMessage = (message: NuiMessage): void => {
	for (const listener of [...listeners]) {
		try {
			listener(message);
		} catch (error) {
			window.setTimeout(() => {
				throw error;
			}, 0);
		}
	}
};
