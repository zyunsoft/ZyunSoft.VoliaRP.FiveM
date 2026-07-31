import { resolve } from 'node:path';

const projectRoot = __dirname;

export const frontendTargets = {
	client: {
		root: resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Client/UI'),
		outDir: resolve(projectRoot, 'txData/server/resources/volia/ui'),
		inputs: {
			index: 'index.html',
		},
	},
} as const;

export type FrontendTargetName = keyof typeof frontendTargets;
