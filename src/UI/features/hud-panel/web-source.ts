import type { PanelSourceProvider } from '../../core/ui-hud-panel';

export function validPanelUrl(value: unknown): value is string {
	if (typeof value !== 'string' || new TextEncoder().encode(value).length > 2048 || /[\s\\\x00-\x1f\x7f]/.test(value)) return false;
	if (value === '') return true;
	if (!value.startsWith('https://')) return false;
	try {
		const url = new URL(value);
		return url.protocol === 'https:' && !!url.hostname && !url.username && !url.password && !url.hostname.startsWith('cfx-nui-');
	} catch {
		return false;
	}
}
export const webPanelSource: PanelSourceProvider = {
	validate(source) {
		return source.kind === 'web' && Object.keys(source).length === 2 && validPanelUrl(source.url);
	},
	ready(source) {
		return typeof source.url === 'string' && source.url !== '';
	},
	create(source) {
		const frame = document.createElement('iframe');
		frame.title = 'Вебсторінка інформаційної панелі';
		frame.setAttribute('sandbox', 'allow-scripts');
		frame.setAttribute(
			'allow',
			"camera 'none'; microphone 'none'; geolocation 'none'; autoplay 'none'; clipboard-read 'none'; clipboard-write 'none'",
		);
		frame.referrerPolicy = 'no-referrer';
		frame.tabIndex = -1;
		frame.src = String(source.url);
		frame.className = 'ui-hud-panel-content';
		return frame;
	},
};
