import QRCode from 'qrcode';

/** CEF does not consistently expose the hostname of non-HTTP URL schemes. */
export function totpSecret(uri: string): string {
	const match = /^otpauth:\/\/totp\/[^?#]+\?([^#]+)$/.exec(uri);
	if (!match) throw new TypeError('Invalid TOTP provisioning URI');
	const secrets = new URLSearchParams(match[1]).getAll('secret');
	if (secrets.length !== 1 || !/^[A-Z2-7]+$/.test(secrets[0])) throw new TypeError('Invalid TOTP provisioning URI');
	return secrets[0];
}

/** Render a server-issued TOTP provisioning URI locally, without an external QR service. */
export async function renderTotpQr(uri: string): Promise<string> {
	totpSecret(uri);
	// Build SVG from the QR matrix locally. This does not depend on CEF canvas support.
	const matrix = QRCode.create(uri, { errorCorrectionLevel: 'M' }).modules;
	const margin = 4;
	const size = matrix.size + margin * 2;
	let path = '';
	for (let row = 0; row < matrix.size; row += 1) {
		for (let column = 0; column < matrix.size; column += 1) {
			if (matrix.get(row, column)) path += `M${column + margin} ${row + margin}h1v1h-1z`;
		}
	}
	const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${size} ${size}" shape-rendering="crispEdges"><path fill="white" d="M0 0h${size}v${size}H0z"/><path fill="black" d="${path}"/></svg>`;
	return `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`;
}
