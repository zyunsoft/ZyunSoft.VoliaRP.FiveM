import { relative, resolve } from 'node:path';
import { minify } from 'html-minifier-terser';
import * as nunjucks from 'nunjucks';
import { defineConfig, type Plugin } from 'vite';
import tailwindcss from '@tailwindcss/vite';
import { createHtmlPlugin } from 'vite-plugin-html';
import { frontendTargets, type FrontendTargetName } from './frontend.targets';

const htmlMinifyOptions = {
	collapseWhitespace: true,
	removeComments: true,
	removeEmptyAttributes: true,
	removeRedundantAttributes: true,
	useShortDoctype: true,
};

function htmlTemplatePlugin(templateRoot: string, isProductionBuild: boolean): Plugin {
	const templateDependencies = new Map<string, Set<string>>();

	return {
		name: 'voliarp-html-template',
		enforce: 'pre',
		async load(id) {
			const templateSuffix = '?template';

			if (!id.endsWith(templateSuffix)) {
				return null;
			}

			const templatePath = id.slice(0, -templateSuffix.length);
			const templateBaseDirectory = templatePath.startsWith(`${templateRoot}/`)
				? templateRoot
				: resolve(templateRoot, '..');
			const templateName = relative(templateBaseDirectory, templatePath);
			const dependencies = new Set<string>([templatePath]);
			const loader = new nunjucks.FileSystemLoader(templateBaseDirectory, { noCache: true });

			loader.on('load', (_name: string, source: { path?: string }) => {
				if (source.path !== undefined) {
					dependencies.add(source.path);
				}
			});

			const environment = new nunjucks.Environment(loader, { autoescape: true });
			const source = environment.render(templateName);
			const template = isProductionBuild ? await minify(source, htmlMinifyOptions) : source;

			templateDependencies.set(id, dependencies);

			for (const dependency of dependencies) {
				this.addWatchFile(dependency);
			}

			return `export default ${JSON.stringify(template)};`;
		},
		handleHotUpdate({ file, server }) {
			return [...templateDependencies.entries()]
				.filter(([, dependencies]) => dependencies.has(file))
				.flatMap(([id]) => server.moduleGraph.getModuleById(id) ?? []);
		},
	};
}

export default defineConfig(({ command, mode }) => {
	const target = frontendTargets[mode as FrontendTargetName];
	const hmrHost = process.env.VITE_HMR_HOST;

	if (target === undefined) {
		throw new Error(`Невідома frontend-ціль: ${mode}`);
	}

	return {
		root: target.root,
		base: target.base,
		plugins: [
			tailwindcss(),
			htmlTemplatePlugin(target.root, command === 'build'),
			createHtmlPlugin({
				minify: htmlMinifyOptions,
			}),
		],
		optimizeDeps: {
			exclude: ['@alpinejs/persist', 'alpinejs', 'iconify-icon'],
		},
		server: {
			allowedHosts: hmrHost === undefined ? undefined : [hmrHost],
			headers: {
				'Cache-Control': 'no-store',
			},
			// FiveM CEF інжектує власні `nui://patches`. Разом із Vite HMR це
			// створює повторні observer-и та ламає виконання NUI. Для ігрового
			// клієнта dev-сервер лишається доступним, але без HMR.
			hmr:
				target === frontendTargets.client
					? false
					: hmrHost === undefined
						? undefined
						: {
								clientPort: 443,
								host: hmrHost,
								protocol: 'wss',
							},
			host: '0.0.0.0',
			port: 5173,
			strictPort: true,
		},
		build: {
			cssMinify: true,
			emptyOutDir: true,
			manifest: target.manifest,
			minify: true,
			outDir: target.outDir,
			sourcemap: false,
			rollupOptions: {
				input: Object.fromEntries(Object.entries(target.inputs).map(([name, path]) => [name, resolve(target.root, path)])),
			},
		},
	};
});
