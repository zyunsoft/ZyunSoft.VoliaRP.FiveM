import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const script = resolve('tools/set-ui-mode.sh');
const relativeManifest = 'txData/server/resources/volia/fxmanifest.lua';
const host = 'ui-dev.example.test:5173';

for (const declaration of ["ui_page('ui/index.html')", "ui_page 'ui/index.html'", 'ui_page("ui/index.html")', 'ui_page "ui/index.html"']) {
	test(`перемикання UI підтримує ${declaration}, повторний запуск і права маніфесту`, (context) => {
		const directory = mkdtempSync(join(tmpdir(), 'volia-ui-mode-'));
		context.after(() => rmSync(directory, { recursive: true, force: true }));
		const manifest = join(directory, relativeManifest);
		mkdirSync(resolve(manifest, '..'), { recursive: true });
		const prefix = "fx_version('cerulean')\ngame('gta5')\n\n";
		writeFileSync(manifest, `${prefix}-- ui-mode: prod\n${declaration}\n`, { mode: 0o644 });

		for (const mode of ['dev', 'dev', 'prod', 'prod']) {
			const result = spawnSync('bash', [script, mode], {
				cwd: directory,
				env: { ...process.env, UI_DEV_HOST: host },
				encoding: 'utf8',
			});
			assert.equal(result.status, 0, result.stderr);
			const page = mode === 'dev' ? `https://${host}` : 'ui/index.html';
			assert.equal(readFileSync(manifest, 'utf8'), `${prefix}-- ui-mode: ${mode}\nui_page('${page}')\n`);
			assert.equal(statSync(manifest).mode & 0o777, 0o644);
		}
	});
}

test('помилка маніфесту зберігає початковий файл і прибирає тимчасові файли', (context) => {
	const directory = mkdtempSync(join(tmpdir(), 'volia-ui-mode-'));
	context.after(() => rmSync(directory, { recursive: true, force: true }));
	const manifest = join(directory, relativeManifest);
	const parent = resolve(manifest, '..');
	mkdirSync(parent, { recursive: true });
	for (const source of ['-- ui-mode: prod\nui_page(config.page)\n', "ui_page('ui/index.html')\n"]) {
		writeFileSync(manifest, source);
		const result = spawnSync('bash', [script, 'dev'], {
			cwd: directory,
			env: { ...process.env, UI_DEV_HOST: host },
			encoding: 'utf8',
		});
		assert.notEqual(result.status, 0);
		assert.equal(readFileSync(manifest, 'utf8'), source);
		assert.deepEqual(readdirSync(parent), ['fxmanifest.lua']);
	}
});
