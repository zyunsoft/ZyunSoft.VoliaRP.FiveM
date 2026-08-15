export const sendServerRequest = async (action: string, payload?: unknown): Promise<void> => {
	const resourceName =
		(
			window as Window & {
				GetParentResourceName?: () => string;
			}
		).GetParentResourceName?.() ?? 'volia';

	await fetch(`https://${resourceName}/volia:request`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify({ action, payload }),
	});
};

const getResourceName = (): string =>
	(
		window as Window & { GetParentResourceName?: () => string }
	).GetParentResourceName?.() ?? 'volia';

export const sendClientCamera = async (
	yawDelta: number,
	distanceDelta: number,
	pitchDelta = 0,
): Promise<void> => {
	await fetch(`https://${getResourceName()}/volia:character:camera`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify({ yawDelta, distanceDelta, pitchDelta }),
	});
};

export const sendClientCharacterPreview = async (data: unknown): Promise<void> => {
	await fetch(`https://${getResourceName()}/volia:character:preview`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(data),
	});
};
