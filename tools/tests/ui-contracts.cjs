const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = 'txData/server/resources/volia';
const contracts = JSON.parse(fs.readFileSync(`${root}/shared/ui/contracts.json`, 'utf8'));
const chatContract = JSON.parse(fs.readFileSync(`${root}/shared/player/chat-message-types.json`, 'utf8'));
assert.equal(chatContract.rollback.windowSeconds, 60);
assert(Object.hasOwn(contracts.operations, chatContract.rollback.operation));
assert(contracts.callbacks.includes(chatContract.rollback.operation));
assert(contracts.messages.includes('chat:message-rolled-back'));
assert.deepEqual(chatContract.rollback.deliveryPolicies, ['global', 'recipients', 'disabled']);
for (const type of chatContract.types.filter(({ source }) => source === 'player')) {
	assert.equal(typeof type.allowRollback, 'boolean', `${type.id}: rollback policy required`);
	assert(chatContract.rollback.deliveryPolicies.includes(type.rollbackDelivery), `${type.id}: rollback delivery policy required`);
}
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
for (const binding of contracts.keyBindings) {
	assert(Object.hasOwn(contracts.screens, binding.screen));
	assert.equal(typeof binding.key, 'string');
	assert(
		binding.overlay !== undefined || typeof binding.event === 'string' || Array.isArray(binding.actions),
		`Missing action for ${binding.command}`,
	);
	if (binding.actions !== undefined) {
		assert.equal(binding.overlay, undefined);
		assert.equal(binding.event, undefined);
		assert(binding.actions.length > 0);
		const contexts = new Set();
		for (const action of binding.actions) {
			assert.equal(typeof action.event, 'string');
			assert((action.onFoot === true) !== (action.inVehicle === true));
			const context = action.onFoot ? 'onFoot' : 'inVehicle';
			assert(!contexts.has(context));
			contexts.add(context);
		}
	}
	assert(!/[іІ]/u.test(binding.label), 'GTA binding labels use Latin i/I for font compatibility');
	if (binding.control !== undefined) assert(Number.isInteger(binding.control));
	if (binding.trigger !== undefined) assert(['pressed', 'released'].includes(binding.trigger));
	for (const condition of ['onFoot', 'inVehicle']) {
		if (binding[condition] !== undefined) assert.equal(typeof binding[condition], 'boolean');
	}
	assert(!(binding.onFoot && binding.inVehicle), 'A binding cannot require both vehicle and on-foot contexts');
	if (binding.blockedControl !== undefined) assert(Number.isInteger(binding.blockedControl));
	if (binding.releaseEvent !== undefined) {
		assert.equal(typeof binding.releaseEvent, 'string');
		assert(binding.control !== undefined || typeof binding.command === 'string');
		if (binding.control !== undefined) assert.equal(binding.trigger, 'pressed');
		assert.equal(binding.overlay, undefined);
	}
}
console.log('PASS: screen contracts, callback coverage, transport boundaries and binding ownership');
const overlays = new Set();
for (const file of files('src/UI')) {
	const source = fs.readFileSync(file, 'utf8');
	for (const [, id] of source.matchAll(/overlays\.register\(\{\s*id:\s*['"]([^'"]+)['"]/g)) overlays.add(id);
	for (const [, endpoint] of source.matchAll(/(?:post|postNui)(?:<[^>]+>)?\(['"]([^'"]+)['"]/g))
		assert(contracts.callbacks.includes(endpoint), `${file}: unknown callback ${endpoint}`);
}
for (const binding of contracts.keyBindings) {
	if (binding.overlay !== undefined) assert(overlays.has(binding.overlay), `Missing overlay for ${binding.command}`);
}
const manifest = fs.readFileSync(`${root}/fxmanifest.lua`, 'utf8');
for (const [, file] of manifest.matchAll(/['"]((?:shared|client|server)\/[^'"]+)['"]/g)) {
	if (!file.includes('*')) assert(fs.existsSync(`${root}/${file}`), `Manifest references missing file ${file}`);
}
for (const [before, after] of [
	['server/core/ui/request-fingerprint.js', 'server/core/ui/requests.lua'],
	['server/core/ui/requests.lua', 'server/features/player/character-selection.lua'],
	['shared/ui/contracts.lua', 'client/core/ui/transport.lua'],
	['client/core/ui/control-labels.lua', 'client/core/minigames/service.lua'],
	['client/core/ui/control-labels.lua', 'client/core/ui/key-bindings.lua'],
	['shared/player/chat-contract.lua', 'client/features/player/chat.lua'],
	['shared/ui/contracts.lua', 'client/core/ui/action-feedback.lua'],
	['client/core/player/character-session.lua', 'client/core/ui/action-feedback.lua'],
	['server/core/player/action-feedback.lua', 'server/features/player/chat.lua'],
	['server/features/player/chat-acquaintance-resolver.lua', 'server/features/player/chat.lua'],
	['server/core/player/state.lua', 'server/core/player/character-visual-state.lua'],
	['server/features/player/connection.lua', 'server/features/player/character-selection.lua'],
	['server/features/player/character-selection.lua', 'server/features/player/session.lua'],
	['server/core/ui/screens.lua', 'server/features/player/voice.lua'],
	['server/features/player/session.lua', 'server/features/player/voice.lua'],
	['client/features/player/spawn.lua', 'client/features/player/character-appearance.lua'],
	['client/features/player/user-settings.lua', 'client/features/synchronization/air-alert.lua'],
	['client/features/player/hud.lua', 'client/features/player/voice-status.lua'],
])
	assert(manifest.indexOf(before) < manifest.indexOf(after), `${before} must load before ${after}`);
console.log('PASS: overlay bindings, callback callers and manifest dependencies');

// server.cfg belongs to the deployment and is not committed to the repository.
const serverConfigPath = 'txData/server/server.cfg';
if (fs.existsSync(serverConfigPath)) {
	const serverConfig = fs.readFileSync(serverConfigPath, 'utf8');
	assert.match(serverConfig, /^\s*set\s+sv_voiceChat\s+true\s*$/m, 'Для індикатора голосу потрібно ввімкнути голосовий чат FiveM Enhanced');
	assert.match(serverConfig, /^\s*voice_internal\s*$/m, 'Потрібно запустити вбудований голосовий сервер FiveM Enhanced');
	assert(serverConfig.indexOf('voice_internal') < serverConfig.indexOf('ensure volia'), 'Голосовий сервер запускається перед volia');
	console.log('Успішно: налаштування голосового сервера Enhanced у server.cfg');
}

const serverOperations = new Set();
const clientOperations = new Set();
for (const file of files(`${root}/server`)) {
	const source = fs.readFileSync(file, 'utf8');
	for (const [, name] of source.matchAll(/(?<![\w.])(?:Volia\.UI\.)?Requests\.register\(['"]([^'"]+)['"]/g)) {
		assert(Object.hasOwn(contracts.operations, name), `${file}: unknown server operation ${name}`);
		assert(!serverOperations.has(name), `Duplicate server operation ${name}`);
		serverOperations.add(name);
	}
}
for (const file of files(`${root}/client`)) {
	const source = fs.readFileSync(file, 'utf8');
	for (const [, name] of source.matchAll(/Volia\.UI\.serverCallback\(['"]([^'"]+)['"]/g)) clientOperations.add(name);
	// A domain adapter can normalize its response while retaining the shared RPC.
	const forwarded = new Set([...source.matchAll(/Volia\.UI\.requestServer\(['"]([^'"]+)['"]/g)].map(([, name]) => name));
	for (const [, name] of source.matchAll(/Volia\.UI\.callback\(['"]([^'"]+)['"]/g)) {
		if (forwarded.has(name) && contracts.operations[name]?.target !== 'client' && !contracts.operations[name]?.internal)
			clientOperations.add(name);
	}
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

for (const [id, policy] of Object.entries(contracts.screens)) {
	for (const field of ['focus', 'hideRadar', 'disableControls', 'suppressNativeFrontend', 'gameplayHud'])
		assert.equal(typeof policy[field], 'boolean', `${id}: missing page policy ${field}`);
	assert(['private', 'shared', 'preserve'].includes(policy.isolation), `${id}: unknown isolation policy`);
}
for (const file of [
	'client/features/player/character-selection.lua',
	'client/features/player/character-creation.lua',
	'client/features/admin/photo-studio.lua',
]) {
	const source = fs.readFileSync(`${root}/${file}`, 'utf8');
	assert(
		!/\b(?:SetNuiFocus|DisplayRadar|FreezeEntityPosition|SetPlayerInvincible|SetEntityVisible)\s*\(|Presentation\.(?:start|stop)\(|World\.(?:Time|Weather)\.(?:set|clear)PresentationOverride\(/.test(
			source,
		),
		`${file}: page bypasses resource ownership`,
	);
}
for (const file of ['server/features/player/character-selection.lua', 'server/features/admin/photo-studio.lua'])
	assert(
		!/Dimension\.enter(?:Private|Shared)\(/.test(fs.readFileSync(`${root}/${file}`, 'utf8')),
		`${file}: page bypasses server isolation`,
	);
assert(manifest.indexOf('client/core/ui/page-scope.lua') < manifest.indexOf('client/core/ui/screens.lua'));
assert(manifest.indexOf('server/core/player/dimension.lua') < manifest.indexOf('server/core/ui/screens.lua'));
for (const file of fs.readdirSync('src/UI/screens', { recursive: true }).filter((file) => file.endsWith('.njk')))
	assert(!/brandHeader|>VOLIA<|>RP</.test(fs.readFileSync(`src/UI/screens/${file}`, 'utf8')), `${file}: duplicates global branding`);
assert(fs.readFileSync('src/UI/core/application/application.njk', 'utf8').includes("include 'core/application/persistent-hud.njk'"));
console.log('PASS: root layout ownership, page requirements and centralized native/server resource boundaries');

// Both resource manifests are part of the UI/game integration boundary.
for (const resource of [root, 'txData/server/resources/volia-assets']) {
	const source = fs.readFileSync(`${resource}/fxmanifest.lua`, 'utf8');
	for (const [, block] of source.matchAll(/(?:shared_scripts|client_scripts|server_scripts|files)\s*\(?\s*\{([\s\S]*?)\}/g)) {
		for (const [, reference] of block.matchAll(/['"]([^'"]+)['"]/g)) {
			if (reference.startsWith('@')) continue;
			assert(fs.globSync(reference, { cwd: resource }).length > 0, `${resource}: unresolved manifest path ${reference}`);
		}
	}
	const paths = fs.readdirSync(resource, { recursive: true });
	const lower = paths.map((value) => value.toLowerCase());
	assert.equal(new Set(lower).size, paths.length, `${resource}: case-sensitive path collision`);
}
console.log('PASS: volia and volia-assets manifest paths, globs and path casing');
