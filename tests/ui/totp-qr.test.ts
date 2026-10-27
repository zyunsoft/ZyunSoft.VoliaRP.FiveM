import assert from 'node:assert/strict';
import { test } from 'node:test';
import { renderTotpQr, totpSecret } from '../../src/UI/core/auth/totp-qr';

test('TOTP provisioning QR is generated locally and rejects non-TOTP URLs', async () => {
	const qr = await renderTotpQr('otpauth://totp/Volia%20RP:user?secret=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ&issuer=Volia%20RP');
	assert.match(qr, /^data:image\/svg\+xml;charset=utf-8,/);
	assert.match(decodeURIComponent(qr), /shape-rendering="crispEdges"/);
	await assert.rejects(renderTotpQr('https://example.com/?secret=AAA'));
	await assert.rejects(renderTotpQr('otpauth://hotp/user?secret=AAA'));
	await assert.rejects(renderTotpQr('otpauth://totp/user'));
	assert.throws(() => totpSecret('otpauth://totp/user?secret=AAA&secret=BBB'));
	assert.throws(() => totpSecret('otpauth://totp.evil/user?secret=AAA'));
	assert.throws(() => totpSecret('otpauth://totp/user?secret=ABC!'));
});

test('provisioning does not depend on URL hostname parsing for custom schemes', async () => {
	const OriginalURL = globalThis.URL;
	try {
		globalThis.URL = class extends OriginalURL {
			get hostname() {
				return '';
			}
		} as typeof URL;
		const uri = 'otpauth://totp/user?secret=JBSWY3DPEHPK3PXP';
		assert.equal(totpSecret(uri), 'JBSWY3DPEHPK3PXP');
		assert.match(await renderTotpQr(uri), /^data:image\/svg\+xml/);
	} finally {
		globalThis.URL = OriginalURL;
	}
});
