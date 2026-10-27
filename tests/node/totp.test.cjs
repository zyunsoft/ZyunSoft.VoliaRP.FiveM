'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { randomBytes } = require('node:crypto');
const totp = require('../../txData/server/resources/volia/server/core/auth/totp');

test('RFC 6238 SHA-1 test vectors', () => {
	const secret = Buffer.from('12345678901234567890');
	for (const [time, expected] of [[59,'94287082'], [1111111109,'07081804'], [1111111111,'14050471'], [1234567890,'89005924'], [2000000000,'69279037'], [20000000000,'65353130']]) {
		assert.equal(totp.codeAt(secret, Math.floor(time / 30), 8), expected);
	}
});
test('provisioning, clock tolerance and malformed inputs', () => {
	const secret = Buffer.from('12345678901234567890');
	assert.equal(totp.base32(secret), 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
	const uri = new URL(totp.provisioningUri(secret, 'user@example.com'));
	assert.equal(uri.protocol, 'otpauth:');
	assert.equal(uri.searchParams.get('secret'), totp.base32(secret));
	assert.equal(uri.searchParams.get('issuer'), 'Volia RP');
	const code = totp.codeAt(secret, 10);
	assert.equal(totp.verify(secret, code, 300), 10);
	assert.equal(totp.verify(secret, code, 330), 10);
	assert.equal(totp.verify(secret, code, 360), null);
	assert.equal(totp.verify(secret, '12345', 300), null);
});
test('encrypted secrets are user-bound, authenticated and use fresh nonces', () => {
	const secret = totp.generateSecret();
	const key = randomBytes(32);
	const first = totp.seal(secret, key, 'user-1');
	const second = totp.seal(secret, key, 'user-1');
	assert.notEqual(first.nonce, second.nonce);
	assert.deepEqual(totp.unseal(first, key, 'user-1'), secret);
	assert.throws(() => totp.unseal(first, key, 'user-2'));
	assert.throws(() => totp.unseal(first, randomBytes(32), 'user-1'));
	assert.throws(() => totp.unseal({...first, tag: Buffer.alloc(16).toString('base64')}, key, 'user-1'));
	assert.throws(() => totp.seal(secret, Buffer.alloc(16), 'user-1'));
});
