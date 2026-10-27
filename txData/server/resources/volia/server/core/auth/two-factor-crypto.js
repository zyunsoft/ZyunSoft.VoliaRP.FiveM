'use strict';

(() => {
	const { randomBytes } = require('node:crypto');
	const totp = globalThis[Symbol.for('volia.server.totp')];
	if (!totp) throw new Error('TOTP primitives are not initialized');

	function encryptionKey() {
		const value = GetConvar('TwoFactor__EncryptionKey', '');
		if (!/^[A-Za-z0-9+/]{43}=$/.test(value)) return null;
		const key = Buffer.from(value, 'base64');
		return key.length === 32 && key.toString('base64') === value ? key : null;
	}
	global.exports('twoFactorAvailable', () => encryptionKey() !== null);
	global.exports('twoFactorNonce', () => randomBytes(16).toString('hex'));
	global.exports('twoFactorPrepare', (userId) => {
		const key = encryptionKey();
		if (!key || typeof userId !== 'string' || !userId) return null;
		const secret = totp.generateSecret();
		const record = { id: randomBytes(16).toString('hex'), secret: totp.seal(secret, key, userId) };
		return { record, uri: totp.provisioningUri(secret, userId) };
	});
	global.exports('twoFactorCheck', (userId, record, code, now) => {
		const key = encryptionKey();
		if (!key || typeof userId !== 'string' || !record || !/^[0-9a-f]{32}$/.test(record.id || '')) return -1;
		try {
			return totp.verify(totp.unseal(record.secret, key, userId), code, now);
		} catch {
			// Distinguish an unavailable/corrupt credential from an incorrect code.
			return -1;
		}
	});
})();
