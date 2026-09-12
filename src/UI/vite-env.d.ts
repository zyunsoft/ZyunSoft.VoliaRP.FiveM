/// <reference types="vite/client" />

declare module '*.njk?template' {
	const template: string;

	export default template;
}
