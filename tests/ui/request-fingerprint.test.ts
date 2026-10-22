import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import vm from 'node:vm';

test('production server fingerprint is immutable, canonical and bounded', () => {
	let fingerprint!: (encoded: string) => string;
	vm.runInNewContext(readFileSync('txData/server/resources/volia/server/core/ui/request-fingerprint.js', 'utf8'), {
		require: createRequire(import.meta.url),
		Buffer,
		global: {
			exports: (name: string, handler: typeof fingerprint) => {
				assert.equal(name, 'fingerprintUiRequest');
				fingerprint = handler;
			},
		},
	});
	assert.equal(fingerprint('{"a":1,"b":{"c":2}}'), fingerprint('{"b":{"c":2},"a":1}'));
	assert.notEqual(fingerprint('{"a":"1"}'), fingerprint('{"a":1}'));
	const payload = { image: 'x'.repeat(1024 * 1024) };
	const original = fingerprint(JSON.stringify(payload));
	payload.image = '';
	assert.notEqual(original, fingerprint(JSON.stringify(payload)));
	assert.equal(original.length, 64);
	assert.throws(() => fingerprint('['.repeat(34) + '1' + ']'.repeat(34)));
	assert.throws(() => fingerprint(JSON.stringify('x'.repeat(5 * 1024 * 1024))));
});
