import '@fontsource-variable/montserrat';
import '@fontsource-variable/oswald';
import Alpine from 'alpinejs';

import './styles.css';

type Scenario = { id: string; label: string };
type PreviewMessage = {
	action?: string;
	scenarios?: Scenario[];
	status?: string;
	current?: number;
	total?: number;
	data?: string;
	crop?: CaptureCrop;
};
type CaptureCrop = { width?: number; height?: number; centerX?: number; centerY?: number; zoom?: number; quality?: number };
type NuiResult = { ok?: boolean; error?: string };

const resourceName = (): string =>
	(window as Window & { GetParentResourceName?: () => string }).GetParentResourceName?.() ?? 'volia-render';

const post = async (endpoint: string, body: unknown = {}): Promise<NuiResult> => {
	const response = await fetch(`https://${resourceName()}/${endpoint}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(body),
	});
	if (!response.ok) throw new Error(`HTTP ${response.status}`);
	const result = (await response.json()) as NuiResult;
	if (result.ok === false) throw new Error(result.error ?? 'Операцію відхилено');
	return result;
};

const processCapture = async (data: string, crop: CaptureCrop = {}): Promise<void> => {
	try {
		const image = new Image();
		image.src = data;
		await image.decode();
		const width = Math.max(64, Math.min(2048, Number(crop.width) || 512));
		const height = Math.max(64, Math.min(2048, Number(crop.height) || 512));
		const targetRatio = width / height;
		const sourceRatio = image.naturalWidth / image.naturalHeight;
		let sourceWidth = image.naturalWidth;
		let sourceHeight = image.naturalHeight;
		if (sourceRatio > targetRatio) sourceWidth = sourceHeight * targetRatio;
		else sourceHeight = sourceWidth / targetRatio;
		const zoom = Math.max(1, Math.min(8, Number(crop.zoom) || 1));
		sourceWidth /= zoom;
		sourceHeight /= zoom;
		const centerX = Math.min(1, Math.max(0, Number(crop.centerX) || 0.5)) * image.naturalWidth;
		const centerY = Math.min(1, Math.max(0, Number(crop.centerY) || 0.5)) * image.naturalHeight;
		const sourceX = Math.min(image.naturalWidth - sourceWidth, Math.max(0, centerX - sourceWidth / 2));
		const sourceY = Math.min(image.naturalHeight - sourceHeight, Math.max(0, centerY - sourceHeight / 2));
		const canvas = document.createElement('canvas');
		canvas.width = width;
		canvas.height = height;
		const context = canvas.getContext('2d');
		if (context === null) throw new Error('Canvas недоступний');
		context.imageSmoothingEnabled = true;
		context.imageSmoothingQuality = 'high';
		context.drawImage(image, sourceX, sourceY, sourceWidth, sourceHeight, 0, 0, width, height);
		const preview = document.createElement('canvas');
		preview.width = 16;
		preview.height = 16;
		const previewContext = preview.getContext('2d');
		if (previewContext === null) throw new Error('Canvas недоступний');
		previewContext.drawImage(canvas, 0, 0, 16, 16);
		const pixels = previewContext.getImageData(0, 0, 16, 16).data;
		let brightest = 0;
		for (let index = 0; index < pixels.length; index += 4)
			brightest = Math.max(brightest, pixels[index], pixels[index + 1], pixels[index + 2]);
		if (brightest < 8) throw new Error('Screencapture повернув чорний кадр');
		const encoded = canvas.toDataURL('image/webp', Math.min(1, Math.max(0.1, Number(crop.quality) || 0.9)));
		if (encoded.length < 2048) throw new Error('Закодований кадр порожній');
		await post('processedCapture', { data: encoded });
	} catch (error) {
		await post('captureError', { message: error instanceof Error ? error.message : String(error) });
	}
};

Alpine.data('previewGenerator', () => ({
	availableScenarios: [] as Scenario[],
	selected: new Set<string>(),
	query: '',
	status: '',
	open: false,
	progressVisible: false,
	progressCurrent: 0,
	progressTotal: 0,
	starting: false,
	onMessage: null as ((event: MessageEvent<PreviewMessage>) => void) | null,
	onKeydown: null as ((event: KeyboardEvent) => void) | null,
	get filteredScenarios(): Scenario[] {
		const query = this.query.trim().toLocaleLowerCase('uk');
		return this.availableScenarios.filter(({ label }) => label.toLocaleLowerCase('uk').includes(query));
	},
	get progressPercent(): number {
		return this.progressTotal > 0 ? Math.round((this.progressCurrent / this.progressTotal) * 100) : 0;
	},
	get progressLabel(): string {
		return this.progressTotal > 0 ? `Фотографування ${this.progressCurrent} з ${this.progressTotal}` : 'Підготовка…';
	},
	init() {
		this.onMessage = ({ data }: MessageEvent<PreviewMessage>) => {
			if (data.action === 'processCapture' && typeof data.data === 'string') {
				void processCapture(data.data, data.crop).catch(() => undefined);
			}
			if (data.action === 'open') {
				this.open = true;
				this.progressVisible = false;
				this.status = data.status ?? '';
			}
			if (Array.isArray(data.scenarios)) {
				this.availableScenarios = data.scenarios;
				this.selected = new Set();
				this.query = '';
			}
			if (data.action === 'progress') {
				this.open = false;
				this.progressVisible = true;
				this.progressCurrent = Number(data.current) || 0;
				this.progressTotal = Number(data.total) || 0;
			}
			if (data.action === 'close' || data.action === 'done') {
				this.open = false;
				this.progressVisible = false;
				this.starting = false;
			}
		};
		this.onKeydown = (event: KeyboardEvent) => {
			if (event.key === 'Escape' && this.open) void this.close();
		};
		window.addEventListener('message', this.onMessage);
		window.addEventListener('keydown', this.onKeydown);
		void post('ready').catch(() => undefined);
	},
	destroy() {
		if (this.onMessage !== null) window.removeEventListener('message', this.onMessage);
		if (this.onKeydown !== null) window.removeEventListener('keydown', this.onKeydown);
		this.onMessage = null;
		this.onKeydown = null;
	},
	isSelected(id: string): boolean {
		return this.selected.has(id);
	},
	toggle(id: string) {
		if (this.selected.has(id)) this.selected.delete(id);
		else this.selected.add(id);
		this.selected = new Set(this.selected);
	},
	async start() {
		if (this.selected.size === 0 || this.starting) return;
		this.starting = true;
		try {
			await post('start', { scenarioIds: [...this.selected] });
			this.open = false;
		} catch (error) {
			this.status = error instanceof Error ? error.message : 'Клієнт гри не відповідає. Спробуйте ще раз.';
		} finally {
			this.starting = false;
		}
	},
	async close() {
		this.open = false;
		this.progressVisible = false;
		try {
			await post('close');
		} catch {
			// UI вже закрито локально; focus додатково скидає Lua callback.
		}
	},
}));

Alpine.start();
