import { readdirSync } from 'node:fs';
import { resolve } from 'node:path';

const projectRoot = __dirname;

function getTypeScriptEntries(root: string): Record<string, string> {
	const entriesDirectory = resolve(root, 'Entries');
	const entries = readdirSync(entriesDirectory, { recursive: true })
		.filter((path): path is string => typeof path === 'string' && path.endsWith('.ts') && !path.endsWith('.d.ts'))
		.map(path => [`Entries/${path.slice(0, -'.ts'.length)}`, `Entries/${path}`] as const);

	return Object.fromEntries(entries);
}

export const frontendTargets = {
	client: {
		base: './',
		manifest: false,
		root: resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Client/UI'),
		outDir: resolve(projectRoot, 'txData/server/resources/volia/ui'),
		inputs: {
			index: 'index.html',
		},
	},
	service: {
		base: '/',
		manifest: 'manifest.json',
		root: resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Service/Frontend'),
		outDir: resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Service/wwwroot'),
		inputs: getTypeScriptEntries(resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Service/Frontend')),
	},
} as const;

export type FrontendTargetName = keyof typeof frontendTargets;
