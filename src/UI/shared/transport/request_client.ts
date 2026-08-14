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
