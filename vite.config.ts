import { resolve } from 'node:path';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig } from 'vite';
import { createHtmlPlugin } from 'vite-plugin-html';
import { frontendTargets, type FrontendTargetName } from './frontend.targets';

export default defineConfig(({ mode }) => {
	const target = frontendTargets[mode as FrontendTargetName];

	if (target === undefined) {
		throw new Error(`Невідома frontend-ціль: ${mode}`);
	}

	return {
		root: target.root,
		base: './',
		plugins: [
			tailwindcss(),
			createHtmlPlugin({
				minify: {
					collapseWhitespace: true,
					removeComments: true,
					removeEmptyAttributes: true,
					removeRedundantAttributes: true,
					useShortDoctype: true,
				},
			}),
		],
		build: {
			cssMinify: true,
			emptyOutDir: true,
			minify: true,
			outDir: target.outDir,
			sourcemap: false,
			rollupOptions: {
				input: Object.fromEntries(Object.entries(target.inputs).map(([name, path]) => [name, resolve(target.root, path)])),
			},
		},
	};
});
