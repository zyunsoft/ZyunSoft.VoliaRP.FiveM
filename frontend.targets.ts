import { resolve } from 'node:path';

const projectRoot = __dirname;

export const frontendTargets = {
	client: {
		base: './',
		manifest: false,
		root: resolve(projectRoot, 'src/UI'),
		outDir: resolve(projectRoot, 'txData/server/resources/volia/ui'),
		inputs: {
			index: 'index.html',
			loading: 'loading/index.html',
		},
	},
	render: {
		base: './',
		manifest: false,
		root: resolve(projectRoot, 'src/RenderUI'),
		outDir: resolve(projectRoot, 'txData/server/resources/volia-render/ui'),
		inputs: {
			index: 'index.html',
		},
	},
	service: {
		base: '/',
		manifest: 'manifest.json',
		root: resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Service/Presentation/Razor'),
		outDir: resolve(projectRoot, 'src/ZyunSoft.VoliaRP.FiveM.Service/Presentation/Razor/wwwroot'),
		inputs: {
			main: 'Pages/main.ts',
		},
	},
} as const;

export type FrontendTargetName = keyof typeof frontendTargets;
