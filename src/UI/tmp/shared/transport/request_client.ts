import { dispatchNuiMessage } from './nui_messages';

type NuiCallbackResponse = { accepted?: boolean; message?: string };

const requestTimeoutMilliseconds = 5000;

const getResourceName = (): string => (window as Window & { GetParentResourceName?: () => string }).GetParentResourceName?.() ?? 'volia';

const postNui = async (endpoint: string, body: unknown): Promise<NuiCallbackResponse> => {
	const controller = new AbortController();
	const timeout = window.setTimeout(() => controller.abort(), requestTimeoutMilliseconds);
	try {
		const response = await fetch(`https://${getResourceName()}/${endpoint}`, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify(body),
			signal: controller.signal,
		});
		if (!response.ok) throw new Error(`HTTP ${response.status}`);
		return (await response.json()) as NuiCallbackResponse;
	} finally {
		window.clearTimeout(timeout);
	}
};

export const sendServerRequest = async (action: string, payload?: unknown): Promise<void> => {
	try {
		const response = await postNui('volia:request', { action, payload });
		if (response.accepted === false) throw new Error(response.message || 'Запит відхилено клієнтом гри');
	} catch (error) {
		dispatchNuiMessage({
			action: 'requestResult',
			result: {
				action,
				success: false,
				message: error instanceof Error && error.name !== 'AbortError' ? error.message : 'Клієнт гри не відповідає. Спробуйте ще раз.',
				data: { code: 'nui_transport_failed' },
			},
		});
	}
};

export const notifyNuiReady = async (): Promise<void> => {
	try {
		await postNui('volia:uiReady', {});
	} catch {
		// Якщо NUI працює поза FiveM, callback навмисно недоступний.
	}
};

export const sendClientCamera = async (yawDelta: number, distanceDelta: number, pitchDelta = 0): Promise<void> => {
	await postNui('volia:character:camera', { yawDelta, distanceDelta, pitchDelta });
};

export const sendClientCharacterPreview = async (data: unknown, revision: number): Promise<void> => {
	await postNui('volia:character:preview', { data, revision });
};
