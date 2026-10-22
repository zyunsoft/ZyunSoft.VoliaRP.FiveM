const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = 'txData/server/resources/volia';
const contracts = JSON.parse(fs.readFileSync(`${root}/shared/ui/contracts.json`, 'utf8'));
const files = (directory) =>
	fs
		.readdirSync(directory, { recursive: true })
		.filter((file) => /\.(lua|ts)$/.test(file))
		.map((file) => path.join(directory, file));
const callbacks = new Set();
for (const file of files(`${root}/client`)) {
	const source = fs.readFileSync(file, 'utf8');
	for (const [, name] of source.matchAll(/Volia\.UI\.(?:callback|serverCallback)\(['"]([^'"]+)['"]/g)) {
		assert(contracts.callbacks.includes(name), `${file}: missing callback contract ${name}`);
		assert(!callbacks.has(name), `Duplicate callback ${name}`);
		callbacks.add(name);
	}
	if (!file.endsWith('/transport.lua'))
		assert(!/\b(?:SendNUIMessage|RegisterNUICallback)\s*\(/.test(source), `${file}: bypasses NUI transport`);
	for (const [, name] of source.matchAll(/registerScreen\(['"]([^'"]+)['"]/g))
		assert(Object.hasOwn(contracts.screens, name), `${file}: unknown screen`);
}
assert.deepEqual([...callbacks].sort(), [...contracts.callbacks].sort());
const registrations = new Set();
for (const file of files('src/UI')) {
	const source = fs.readFileSync(file, 'utf8');
	if (!file.endsWith('/nui-bridge.ts'))
		assert(!/\bfetch\s*\(|addEventListener\(['"]message['"]/.test(source), `${file}: bypasses NUI bridge`);
	for (const [, id] of source.matchAll(/screens\.register\(\{\s*id:\s*['"]([^'"]+)['"]/g)) registrations.add(id);
}
assert.deepEqual([...registrations].sort(), Object.keys(contracts.screens).sort());
assert.deepEqual(
	files(`${root}/client`).filter((file) => /RegisterKeyMapping\(/.test(fs.readFileSync(file, 'utf8'))),
	[`${root}/client/core/ui/key-bindings.lua`],
);
for (const binding of contracts.keyBindings) assert(Object.hasOwn(contracts.screens, binding.screen));
console.log('PASS: screen contracts, callback coverage, transport boundaries and binding ownership');
const overlays = new Set();
for (const file of files('src/UI')) {
	const source = fs.readFileSync(file, 'utf8');
	for (const [, id] of source.matchAll(/overlays\.register\(\{\s*id:\s*['"]([^'"]+)['"]/g)) overlays.add(id);
	for (const [, endpoint] of source.matchAll(/(?:post|postNui)(?:<[^>]+>)?\(['"]([^'"]+)['"]/g))
		assert(contracts.callbacks.includes(endpoint), `${file}: unknown callback ${endpoint}`);
}
for (const binding of contracts.keyBindings) assert(overlays.has(binding.overlay), `Missing overlay for ${binding.command}`);
const manifest = fs.readFileSync(`${root}/fxmanifest.lua`, 'utf8');
for (const [, file] of manifest.matchAll(/['"]((?:shared|client|server)\/[^'"]+)['"]/g)) {
	if (!file.includes('*')) assert(fs.existsSync(`${root}/${file}`), `Manifest references missing file ${file}`);
}
for (const [before, after] of [
	['server/core/ui/request-fingerprint.js', 'server/core/ui/requests.lua'],
	['server/core/ui/requests.lua', 'server/features/player/character-selection.lua'],
	['shared/ui/contracts.lua', 'client/core/ui/transport.lua'],
	['server/core/player/state.lua', 'server/core/player/character-visual-state.lua'],
	['server/features/player/connection.lua', 'server/features/player/character-selection.lua'],
	['server/features/player/character-selection.lua', 'server/features/player/session.lua'],
	['client/features/player/spawn.lua', 'client/features/player/character-appearance.lua'],
	['client/features/player/user-settings.lua', 'client/features/synchronization/air-alert.lua'],
])
	assert(manifest.indexOf(before) < manifest.indexOf(after), `${before} must load before ${after}`);
console.log('PASS: overlay bindings, callback callers and manifest dependencies');

const serverOperations = new Set();
const clientOperations = new Set();
for (const file of files(`${root}/server`)) {
	const source = fs.readFileSync(file, 'utf8');
	for (const [, name] of source.matchAll(/(?:Volia\.UI\.)?Requests\.register\(['"]([^'"]+)['"]/g)) {
		assert(Object.hasOwn(contracts.operations, name), `${file}: unknown server operation ${name}`);
		assert(!serverOperations.has(name), `Duplicate server operation ${name}`);
		serverOperations.add(name);
	}
}
for (const file of files(`${root}/client`)) {
	for (const [, name] of fs.readFileSync(file, 'utf8').matchAll(/Volia\.UI\.serverCallback\(['"]([^'"]+)['"]/g)) clientOperations.add(name);
}
assert.deepEqual(
	[...serverOperations].sort(),
	Object.keys(contracts.operations)
		.filter((name) => contracts.operations[name].target !== 'client')
		.sort(),
);
assert.deepEqual(
	[...clientOperations].sort(),
	Object.keys(contracts.operations)
		.filter((name) => contracts.operations[name].target !== 'client' && !contracts.operations[name].internal)
		.sort(),
);
assert(contracts.transport.callbackTimeoutMs < contracts.transport.fetchTimeoutMs);
assert(contracts.transport.fetchTimeoutMs < contracts.transport.operationWaitMs);
for (const name of Object.keys(contracts.operations)) assert(contracts.operations[name].internal || contracts.callbacks.includes(name));
for (const name of Object.keys(contracts.feedback)) assert(contracts.callbacks.includes(name));
console.log('PASS: all server operations have matching NUI routes, owners and feedback contracts');
