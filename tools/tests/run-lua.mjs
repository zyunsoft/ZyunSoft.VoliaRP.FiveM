import { readFileSync, readdirSync, mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';

const temporary = mkdtempSync(join(tmpdir(), 'volia-lua-tests-'));
const literal = (value) => {
	if (Array.isArray(value)) return `{${value.map(literal).join(',')}}`;
	if (value !== null && typeof value === 'object')
		return `{${Object.entries(value)
			.map(([key, item]) => `[${JSON.stringify(key)}]=${literal(item)}`)
			.join(',')}}`;
	return JSON.stringify(value);
};
const contractPath = join(temporary, 'contracts.lua');
writeFileSync(
	contractPath,
	`return ${literal(JSON.parse(readFileSync('txData/server/resources/volia/shared/ui/contracts.json', 'utf8')))}`,
);
const chatTypesPath = join(temporary, 'chat-types.lua');
writeFileSync(
	chatTypesPath,
	`return ${literal(JSON.parse(readFileSync('txData/server/resources/volia/shared/player/chat-message-types.json', 'utf8')))}`,
);
const photoScenariosPath = join(temporary, 'photo-scenarios.lua');
writeFileSync(
	photoScenariosPath,
	`return ${literal(JSON.parse(readFileSync('txData/server/resources/volia/shared/player/photo-studio-scenarios.json', 'utf8')))}`,
);
const paths = (directory, suffix) =>
	readdirSync(directory, { recursive: true })
		.filter((path) => path.endsWith(suffix))
		.map((path) => `${directory}/${path}`);
const syntax = join(temporary, 'syntax.lua');
const modules = [...paths('txData/server/resources/volia', '.lua'), ...paths('txData/server/resources/volia-assets', '.lua')];
writeFileSync(
	syntax,
	`${modules.map((path) => `assert(loadfile(${JSON.stringify(path)}))`).join('\n')}\nprint('PASS: syntax of ${modules.length} Lua modules')`,
);
const tests =
	process.argv.length > 2
		? process.argv.slice(2)
		: [syntax, ...paths('tools/tests', '.lua').filter((path) => !path.endsWith('/ui-contracts.lua')), ...paths('tests/lua', '.spec.lua')];
let failures = 0;
try {
	for (const path of tests) {
		const result = spawnSync(process.execPath, ['node_modules/fengari-node-cli/src/lua-cli.js', path], {
			encoding: 'utf8',
			timeout: 60000,
			env: {
				...process.env,
				VOLIA_TEST_CONTRACT: contractPath,
				VOLIA_TEST_CHAT_TYPES: chatTypesPath,
				VOLIA_TEST_PHOTO_SCENARIOS: photoScenariosPath,
			},
		});
		console.log(`\n${path}\n${result.stdout.trim()}`);
		if (result.error || result.status !== 0 || result.stderr.trim()) {
			failures++;
			console.error(result.stderr || result.error);
		}
	}
} finally {
	rmSync(temporary, { recursive: true, force: true });
}
if (failures) {
	console.error(`${failures} Lua checks failed`);
	process.exit(1);
}

console.log(`${tests.length} Lua checks passed`);
