'use strict';

(() => {

	// Pure TOTP and authenticated encryption primitives. Authorization, rate limits,
	// single-use verification, persistence and setup lifetime belong to the server flow.
	const { createCipheriv, createDecipheriv, createHmac, randomBytes, timingSafeEqual } = require('node:crypto');
	const { URLSearchParams } = require('node:url');
	const ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

	function base32(bytes) {
		let buffer = 0;
		let bits = 0;
		let result = '';
		for (const byte of bytes) {
			buffer = (buffer << 8) | byte;
			bits += 8;
			while (bits >= 5) {
				bits -= 5;
				result += ALPHABET[(buffer >>> bits) & 31];
			}
			buffer &= (1 << bits) - 1;
		}
		if (bits > 0) result += ALPHABET[(buffer << (5 - bits)) & 31];
		return result;
	}

	function generateSecret() { return randomBytes(20); }
	function provisioningUri(secret, account, issuer = 'Volia RP') {
		if (!Buffer.isBuffer(secret) || secret.length < 20 || typeof account !== 'string' || !account || typeof issuer !== 'string' || !issuer) {
			throw new TypeError('Invalid TOTP enrollment');
		}
		const params = new URLSearchParams({ secret: base32(secret), issuer, algorithm: 'SHA1', digits: '6', period: '30' });
		return `otpauth://totp/${encodeURIComponent(issuer)}:${encodeURIComponent(account)}?${params}`;
	}

	function codeAt(secret, counter, digits = 6) {
		if (!Buffer.isBuffer(secret) || secret.length < 20 || !Number.isSafeInteger(counter) || counter < 0 || ![6, 8].includes(digits)) {
			throw new TypeError('Invalid TOTP input');
		}
		const moving = Buffer.alloc(8);
		moving.writeBigUInt64BE(BigInt(counter));
		const digest = createHmac('sha1', secret).update(moving).digest();
		const offset = digest[digest.length - 1] & 0x0f;
		const value = (digest.readUInt32BE(offset) & 0x7fffffff) % 10 ** digits;
		return String(value).padStart(digits, '0');
	}

	function verify(secret, code, nowSeconds, window = 1) {
		if (typeof code !== 'string' || !/^\d{6}$/.test(code) || !Number.isSafeInteger(nowSeconds) || nowSeconds < 0 || !Number.isInteger(window) || window < 0 || window > 1) return null;
		const current = Math.floor(nowSeconds / 30);
		let matched = null;
		const supplied = Buffer.from(code, 'ascii');
		for (let delta = -window; delta <= window; delta++) {
			const counter = current + delta;
			if (counter < 0) continue;
			const candidate = Buffer.from(codeAt(secret, counter), 'ascii');
			if (timingSafeEqual(supplied, candidate)) matched = counter;
		}
		return matched;
	}

	function validateEncryption(key, userId) {
		if (!Buffer.isBuffer(key) || key.length !== 32 || typeof userId !== 'string' || !userId || userId.length > 128) {
			throw new TypeError('Invalid TOTP encryption context');
		}
	}
	function seal(secret, key, userId) {
		validateEncryption(key, userId);
		if (!Buffer.isBuffer(secret) || secret.length !== 20) throw new TypeError('Invalid TOTP secret');
		const nonce = randomBytes(12);
		const cipher = createCipheriv('aes-256-gcm', key, nonce);
		cipher.setAAD(Buffer.from(`volia:totp:v1:${userId}`, 'utf8'));
		const ciphertext = Buffer.concat([cipher.update(secret), cipher.final()]);
		return { version: 1, nonce: nonce.toString('base64'), ciphertext: ciphertext.toString('base64'), tag: cipher.getAuthTag().toString('base64') };
	}
	function unseal(record, key, userId) {
		validateEncryption(key, userId);
		if (!record || record.version !== 1 || typeof record.nonce !== 'string' || typeof record.ciphertext !== 'string' || typeof record.tag !== 'string') throw new TypeError('Invalid TOTP record');
		const nonce = Buffer.from(record.nonce, 'base64');
		const ciphertext = Buffer.from(record.ciphertext, 'base64');
		const tag = Buffer.from(record.tag, 'base64');
		if (nonce.length !== 12 || ciphertext.length !== 20 || tag.length !== 16) throw new TypeError('Invalid TOTP record');
		const cipher = createDecipheriv('aes-256-gcm', key, nonce);
		cipher.setAAD(Buffer.from(`volia:totp:v1:${userId}`, 'utf8'));
		cipher.setAuthTag(tag);
		return Buffer.concat([cipher.update(ciphertext), cipher.final()]);
	}
	const api = { base32, generateSecret, provisioningUri, codeAt, verify, seal, unseal };
	globalThis[Symbol.for('volia.server.totp')] = api;
	if (typeof module !== 'undefined' && module.exports) module.exports = api;
})();
