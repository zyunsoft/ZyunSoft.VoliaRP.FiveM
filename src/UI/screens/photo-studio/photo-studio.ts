import type { NuiResponse } from '../../core/ui-contracts';
import Alpine from 'alpinejs';
import { CameraControls, type CameraKeyboardAction } from '../../core/camera-controls';
import type { UiModule, UiModuleContext } from '../../core/ui-module';
import type { UiNotificationManager } from '../../core/ui-notification-manager';
import template from './photo-studio.njk?template';
import scenarioCatalog from '../../../../txData/server/resources/volia/shared/player/photo-studio-scenarios.json';

interface CameraState {
	focus?: string;
	distance: number;
	horizontalOffset: number;
	angle: number;
	elevation: number;
	fov: number;
	height: number;
}
interface CameraField {
	id: Exclude<keyof CameraState, 'focus'>;
	label: string;
	min: number;
	max: number;
	step: number;
}
interface CameraGroup {
	label: string;
	fields: CameraField[];
}
interface StudioResponse extends NuiResponse {
	ok: boolean;
	options?: { value: string; label: string }[];
	code?: string;
	camera?: CameraState;
	path?: string;
}
interface CaptureImageMessage {
	type?: string;
	payload?: { captureId?: number; data?: string };
}
interface CharacterScenarioDefinition {
	kind: 'character';
	id: string;
	label: string;
	icon: string;
	subject: string;
	genderOptions: number[];
	assetKind?: string;
	focus?: string;
}
interface VehicleScenarioDefinition {
	kind: 'vehicle';
	id: string;
	label: string;
	icon: string;
	vehicleClass: string;
}
type ScenarioDefinition = CharacterScenarioDefinition | VehicleScenarioDefinition;
interface CharacterBatchScenario {
	kind: 'character';
	id: string;
	definitionId: string;
	gender: number;
	subject: string;
	camera?: CameraState;
	variantCount: number | null;
}
interface VehicleBatchScenario {
	kind: 'vehicle';
	id: string;
	definitionId: string;
	vehicleClass: string;
	variantCount: number | null;
}
type BatchScenario = CharacterBatchScenario | VehicleBatchScenario;

class PhotoStudioController {
	private readonly requests = new AbortController();
	private post(endpoint: string, payload: unknown = {}) {
		return this.bridge.post<StudioResponse>(endpoint, payload, this.requests.signal);
	}

	readonly scenarioDefinitions: ScenarioDefinition[] = scenarioCatalog.map((item) => ({ ...item, kind: 'character' }));
	readonly cameraGroups: CameraGroup[] = [
		{
			label: 'Кадрування',
			fields: [
				{ id: 'distance', label: 'Відстань', min: 0.3, max: 15, step: 0.05 },
				{ id: 'fov', label: 'Поле зору', min: 10, max: 90, step: 1 },
			],
		},
		{
			label: 'Позиція',
			fields: [
				{ id: 'horizontalOffset', label: 'Горизонтальний зсув', min: -3, max: 3, step: 0.01 },
				{ id: 'height', label: 'Вертикальний зсув', min: -3, max: 3, step: 0.01 },
			],
		},
		{
			label: 'Напрямок',
			fields: [
				{ id: 'angle', label: 'Обертання', min: -180, max: 180, step: 1 },
				{ id: 'elevation', label: 'Нахил', min: -45, max: 68, step: 1 },
			],
		},
	];
	gender = 1;
	subject = 'hair';
	readonly noBlink = true;
	options: { value: string; label: string }[] = [];
	code = '';
	busy = false;
	ready = false;
	capturing = false;
	closing = false;
	lastPath = '';
	batchScenarios: BatchScenario[] = [];
	selectedScenarioId = '';
	selectedDefinitionId = 'hair';
	batchRunning = false;
	batchStopRequested = false;
	batchProgress = 0;
	batchTotal = 0;
	camera: CameraState = { distance: 1.25, horizontalOffset: 0, angle: 0, elevation: 0, fov: 35, height: 0 };
	private disposed = false;
	private cameraRevision = 0;
	private readonly pendingCameraActions = new Set<Promise<boolean>>();
	private cameraTimer: ReturnType<typeof setTimeout> | null = null;
	private pendingCamera: Partial<CameraState> = {};
	private controls!: CameraControls;

	constructor(
		private readonly bridge: UiModuleContext['nui'],
		private readonly notifications?: UiNotificationManager,
	) {}
	private notifyError(message: string): void {
		this.notifications?.error(message, { title: 'Зйомка сценаріїв' });
	}
	get blocked(): boolean {
		return this.busy || this.capturing || this.closing;
	}
	get optionIndex(): number {
		return this.options.findIndex((option) => option.value === this.code);
	}
	get optionLabel(): string {
		return this.options[this.optionIndex]?.label ?? 'Завантаження…';
	}
	get selectedDefinition(): ScenarioDefinition | undefined {
		return this.scenarioDefinitions.find((item) => item.id === this.selectedDefinitionId);
	}
	get selectedCharacterDefinition(): CharacterScenarioDefinition | undefined {
		const definition = this.selectedDefinition;
		return definition?.kind === 'character' ? definition : undefined;
	}
	get selectedGenderOptions(): number[] {
		return this.selectedDefinition?.kind === 'character' ? this.selectedDefinition.genderOptions : [];
	}

	async initialize(): Promise<void> {
		this.controls = new CameraControls({
			initialFocus: 'head',
			focusCycle: [],
			canControl: () => !this.blocked && !this.batchRunning,
			onFocus: () => {},
			onOrbit: (deltaX, deltaY) => {
				void this.cameraAction('preview-camera-orbit', { deltaX, deltaY });
			},
			onPanVertical: (delta) => {
				const height = Math.max(-3, Math.min(3, this.camera.height + delta));
				this.queueCameraValue('height', String(height));
			},
			onZoom: (delta) => {
				void this.cameraAction('preview-camera-zoom', { delta });
			},
			onReset: () => {
				void this.cameraAction('preview-camera-reset');
			},
		});
		await this.refresh();
	}

	async refresh(code?: string, preserveCamera = false): Promise<boolean> {
		if (this.blocked || this.disposed) return false;
		if (!preserveCamera) {
			this.controls?.rememberFocus(this.selectedCharacterDefinition?.focus ?? 'head');
		}
		this.cancelCameraMotion();
		this.busy = true;
		this.ready = false;
		const response = await this.post('photo-studio-subject', {
			subject: this.subject,
			gender: this.gender,
			noBlink: this.noBlink,
			code,
			preserveCamera,
			includeOptions: code === undefined,
		});
		if (this.disposed) return false;
		this.busy = false;
		if (!response.ok) {
			this.options = [];
			this.code = '';
			return false;
		}
		if (Array.isArray(response.options)) this.options = response.options;
		else if (code === undefined) this.options = [];
		this.code = response.code ?? '';
		this.ready = this.options.length > 0 && this.options.some((option) => option.value === this.code);
		if (!this.ready) this.notifyError('Сцена повернула некоректні варіанти для зйомки.');
		if (response.camera !== undefined) {
			this.camera = response.camera;
			this.controls?.rememberFocus(response.camera.focus ?? this.selectedCharacterDefinition?.focus ?? 'head');
		}
		return this.ready;
	}
	async addScenario(): Promise<void> {
		if (this.blocked || this.batchRunning || !this.ready) return;
		const definition = this.selectedDefinition;
		if (definition?.kind !== 'character') {
			this.notifyError('Цей тип сценарію поки не налаштований для зйомки.');
			return;
		}
		await this.flushCamera();
		await Promise.all([...this.pendingCameraActions]);
		if (this.blocked || this.batchRunning || !this.ready) return;
		const id = `${this.subject}_${this.gender === 1 ? 'male' : 'female'}`;
		const scenario: BatchScenario = {
			id,
			kind: 'character',
			definitionId: definition.id,
			gender: this.gender,
			subject: this.subject,
			camera: { ...this.camera },
			variantCount: this.options.length,
		};
		const index = this.batchScenarios.findIndex((item) => item.id === id);
		if (index >= 0) this.batchScenarios[index] = scenario;
		else this.batchScenarios.push(scenario);
		this.selectedScenarioId = id;
		this.batchScenarios = [...this.batchScenarios];
	}
	getScenarioLabel(scenario: BatchScenario): string {
		const definition = this.scenarioDefinitions.find((item) => item.id === scenario.definitionId);
		const label = definition?.label ?? scenario.definitionId;
		if (scenario.kind === 'vehicle') return label;
		return `${label} · ${scenario.gender === 1 ? 'Чоловік' : 'Жінка'}`;
	}
	async previewScenario(id: string): Promise<void> {
		if (this.blocked || this.batchRunning) return;
		const scenario = this.batchScenarios.find((item) => item.id === id);
		if (!scenario) return;
		await this.flushCamera();
		await Promise.all([...this.pendingCameraActions]);
		if (this.blocked || this.batchRunning) return;
		const cameraResponse = await this.post('photo-studio-camera-state');
		if (!cameraResponse.ok) return;
		if (cameraResponse.camera === undefined) {
			this.notifyError(cameraResponse.error ?? 'Не вдалося зчитати положення камери.');
			return;
		}
		const sharedCamera = cameraResponse.camera;
		this.camera = sharedCamera;
		this.selectedScenarioId = scenario.id;
		if (scenario.kind !== 'character') {
			this.notifyError('Попередній перегляд цього типу сценарію ще не налаштований.');
			return;
		}
		this.selectedDefinitionId = scenario.definitionId;
		this.subject = scenario.subject;
		this.gender = scenario.gender;
		if (!(await this.refresh(undefined, true))) return;
		scenario.variantCount = this.options.length;
		this.batchScenarios = [...this.batchScenarios];
		await this.cameraAction(
			'photo-studio-camera',
			scenario.camera ?? (this.selectedCharacterDefinition?.assetKind ? this.camera : sharedCamera),
		);
	}
	async updateScenarioGender(id: string, gender: number): Promise<void> {
		if (this.batchRunning || (gender !== 1 && gender !== 2)) return;
		const scenario = this.batchScenarios.find((item) => item.id === id);
		const definition =
			scenario?.kind === 'character' ? this.scenarioDefinitions.find((item) => item.id === scenario.definitionId) : undefined;
		if (
			scenario?.kind !== 'character' ||
			definition?.kind !== 'character' ||
			!definition.genderOptions.includes(gender) ||
			scenario.gender === gender
		)
			return;
		const nextId = `${scenario.subject}_${gender === 1 ? 'male' : 'female'}`;
		if (this.batchScenarios.some((item) => item.id === nextId)) {
			this.batchScenarios = [...this.batchScenarios];
			this.notifyError('Сценарій для цієї статі вже доданий.');
			return;
		}
		scenario.gender = gender;
		scenario.id = nextId;
		scenario.variantCount = null;
		scenario.camera = undefined;
		this.batchScenarios = [...this.batchScenarios];
		const isSelected = this.selectedScenarioId === id;
		if (isSelected) {
			this.selectedScenarioId = nextId;
			await this.previewScenario(nextId);
		}
	}
	removeScenario(id: string): void {
		if (this.batchRunning) return;
		this.batchScenarios = this.batchScenarios.filter((item) => item.id !== id);
	}
	async captureBatch(): Promise<void> {
		if (this.blocked || this.batchRunning || this.batchScenarios.length === 0) return;
		this.batchRunning = true;
		this.batchStopRequested = false;
		this.batchProgress = 0;
		this.batchTotal = 0;
		let completed = 0;
		try {
			await this.flushCamera();
			await Promise.all([...this.pendingCameraActions]);
			const cameraResponse = await this.post('photo-studio-camera-state');
			if (!cameraResponse.ok) return;
			if (cameraResponse.camera === undefined) {
				throw new Error(cameraResponse.error ?? 'Не вдалося зчитати спільні налаштування камери.');
			}
			const sharedCamera = cameraResponse.camera;
			this.camera = sharedCamera;
			for (const scenario of [...this.batchScenarios]) {
				if (this.disposed || this.batchStopRequested) return;
				switch (scenario.kind) {
					case 'character':
						if (
							!(await this.captureCharacterScenario(
								scenario,
								sharedCamera,
								(count) => {
									this.batchTotal += count;
								},
								() => {
									this.batchProgress = ++completed;
								},
							))
						)
							return;
						break;
					case 'vehicle':
						throw new Error('Сценарії транспорту ще не підключені до захоплення.');
					default: {
						const neverScenario: never = scenario;
						throw new Error(`Невідомий тип сценарію: ${String(neverScenario)}`);
					}
				}
			}
			if (this.disposed || this.batchStopRequested) return;
			this.notifications?.success(`Збережено ${completed} знімків у ${this.batchScenarios.length} сценаріях.`, {
				title: 'Зйомка сценаріїв',
			});
		} catch (error) {
			this.notifyError(error instanceof Error ? error.message : 'Не вдалося завершити пакетну зйомку.');
		} finally {
			this.batchRunning = false;
			if (this.batchStopRequested && !this.disposed)
				this.notifications?.success(`Зйомку зупинено. Збережено ${completed} знімків.`, { title: 'Зйомка сценаріїв' });
		}
	}
	stopBatch(): void {
		if (this.batchRunning) this.batchStopRequested = true;
	}
	private async captureCharacterScenario(
		scenario: CharacterBatchScenario,
		sharedCamera: CameraState,
		setTotal: (count: number) => void,
		markComplete: () => void,
	): Promise<boolean> {
		this.selectedDefinitionId = scenario.definitionId;
		this.selectedScenarioId = scenario.id;
		this.gender = scenario.gender;
		this.subject = scenario.subject;
		if (!(await this.refresh(undefined, true))) {
			return false;
		}
		if (
			!(await this.cameraAction(
				'photo-studio-camera',
				scenario.camera ?? (this.selectedCharacterDefinition?.assetKind ? this.camera : sharedCamera),
			))
		) {
			return false;
		}
		const options = [...this.options];
		scenario.variantCount = options.length;
		setTotal(options.length);
		if (this.disposed || this.batchStopRequested) return false;
		const initialized = await this.post('photo-studio-batch-start', { subject: scenario.subject, gender: scenario.gender });
		if (!initialized.ok) return false;
		for (const option of options) {
			if (this.disposed || this.batchStopRequested) return false;
			if (!(await this.refresh(option.value, true))) return false;
			if (this.code !== option.value) {
				throw new Error(`Не вдалося застосувати варіант ${option.label}.`);
			}
			await new Promise((resolve) => setTimeout(resolve, 300));
			if (this.disposed || this.batchStopRequested) return false;
			if (!(await this.capture(scenario.id))) return false;
			markComplete();
		}
		return true;
	}
	async chooseScenario(id: string): Promise<void> {
		if (this.blocked) return;
		const definition = this.scenarioDefinitions.find((item) => item.id === id);
		if (!definition || definition.kind !== 'character') {
			this.notifyError('Цей сценарій поки не налаштований для перегляду.');
			return;
		}
		this.selectedDefinitionId = id;
		this.subject = definition.subject;
		if (!definition.genderOptions.includes(this.gender)) this.gender = definition.genderOptions[0] ?? 1;
		this.selectedScenarioId = '';
		await this.refresh();
	}
	async chooseGender(gender: number): Promise<void> {
		if (this.blocked || gender === this.gender) return;
		if (!this.selectedGenderOptions.includes(gender)) return;
		this.gender = gender;
		this.selectedScenarioId = '';
		await this.refresh();
	}
	async selectIndex(index: number): Promise<void> {
		if (!Number.isInteger(index) || this.options[index] === undefined || this.blocked) return;
		await this.refresh(this.options[index]!.value, true);
	}
	async step(direction: number): Promise<void> {
		const count = this.options.length;
		if (count < 2) return;
		await this.selectIndex((this.optionIndex + direction + count) % count);
	}
	private cameraAction(endpoint: string, payload: unknown = {}): Promise<boolean> {
		if (this.blocked || this.disposed) return Promise.resolve(false);
		const revision = ++this.cameraRevision;
		const requestPayload = endpoint.startsWith('preview-camera-') ? { owner: 'photo-studio', ...(payload as object) } : payload;
		const operation = this.post(endpoint, requestPayload).then((response) => {
			if (revision === this.cameraRevision && !this.disposed && response.camera !== undefined) {
				this.camera = response.camera;
				const scenario = this.batchScenarios.find((item) => item.id === this.selectedScenarioId);
				if (scenario?.kind === 'character' && scenario.definitionId === this.selectedDefinitionId && scenario.gender === this.gender)
					scenario.camera = { ...response.camera };
			}
			return response.ok;
		});
		this.pendingCameraActions.add(operation);
		void operation.then(
			() => this.pendingCameraActions.delete(operation),
			() => this.pendingCameraActions.delete(operation),
		);
		return operation;
	}
	queueCameraValue(field: Exclude<keyof CameraState, 'focus'>, rawValue: string): void {
		if (this.blocked) return;
		const value = Number(rawValue);
		const definition = this.cameraGroups.flatMap((group) => group.fields).find((item) => item.id === field);
		if (!definition) return;
		if (!Number.isFinite(value) || value < definition.min || value > definition.max) return;
		this.camera[field] = value;
		this.pendingCamera[field] = value;
		if (this.cameraTimer !== null) clearTimeout(this.cameraTimer);
		this.cameraTimer = setTimeout(() => {
			void this.flushCamera();
		}, 50);
	}
	stepCameraValue(field: Exclude<keyof CameraState, 'focus'>, direction: number): void {
		const definition = this.cameraGroups.flatMap((group) => group.fields).find((item) => item.id === field);
		if (!definition || !Number.isFinite(direction) || direction === 0) return;
		const nextValue = Math.max(definition.min, Math.min(definition.max, this.camera[field] + Math.sign(direction) * definition.step));
		this.queueCameraValue(field, String(Number(nextValue.toFixed(2))));
	}
	private async flushCamera(): Promise<void> {
		if (this.cameraTimer !== null) clearTimeout(this.cameraTimer);
		this.cameraTimer = null;
		const values = this.pendingCamera;
		this.pendingCamera = {};
		if (Object.keys(values).length === 0 || this.disposed) return;
		await this.cameraAction('photo-studio-camera', values);
	}
	resetCamera(): void {
		this.controls?.rememberFocus(this.selectedCharacterDefinition?.focus ?? 'head');
		void this.cameraAction('preview-camera-reset');
	}
	navigate(event: KeyboardEvent, action: CameraKeyboardAction): boolean {
		return this.controls.navigateWithKey(event, action);
	}
	startDrag(event: PointerEvent): void {
		if (!this.blocked && !this.batchRunning) this.controls.startDrag(event);
	}
	moveDrag(event: PointerEvent): void {
		if (!this.blocked && !this.batchRunning) this.controls.moveDrag(event);
	}
	endDrag(event: PointerEvent): void {
		this.controls.endDrag(event);
	}
	zoom(event: WheelEvent): void {
		if (!this.blocked && !this.batchRunning) this.controls.zoomWithWheel(event);
	}
	async capture(batchScenarioId?: string): Promise<boolean> {
		if (this.blocked || !this.ready || (this.batchRunning && batchScenarioId === undefined)) return false;
		await this.flushCamera();
		if (this.blocked || this.disposed) return false;
		this.capturing = true;
		try {
			await new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve())));
			await new Promise<void>((resolve) => setTimeout(resolve, 150));
			if (this.disposed) return false;
			const response = await this.post('photo-studio-capture', {
				subject: this.subject,
				code: this.code,
				gender: this.gender,
				noBlink: true,
				batchScenarioId,
			});
			if (!response.ok) {
				return false;
			} else {
				if (typeof response.path !== 'string' || !response.path.trim()) {
					this.notifyError('Сервіс не підтвердив шлях збереженого знімка.');
					return false;
				}
				this.lastPath = response.path;
				if (batchScenarioId === undefined) {
					const location = response.path ? `: ${response.path}` : '.';
					this.notifications?.success(`Знімок збережено${location}`, { title: 'Зйомка сценаріїв' });
				}
				return true;
			}
		} finally {
			this.capturing = false;
		}
		return false;
	}
	async processCaptureImage(captureId: number, source: string): Promise<void> {
		try {
			const image = new Image();
			image.src = source;
			await image.decode();
			const sourceSide = Math.min(image.naturalWidth, image.naturalHeight) * 0.62;
			const canvas = document.createElement('canvas');
			canvas.width = 1024;
			canvas.height = 1024;
			const context = canvas.getContext('2d');
			if (context === null) throw new Error('Canvas недоступний');
			context.imageSmoothingEnabled = true;
			context.imageSmoothingQuality = 'high';
			context.drawImage(
				image,
				(image.naturalWidth - sourceSide) / 2,
				(image.naturalHeight - sourceSide) / 2,
				sourceSide,
				sourceSide,
				0,
				0,
				canvas.width,
				canvas.height,
			);
			const result = canvas.toDataURL('image/webp', 0.9);
			if (result.length > 4 * 1024 * 1024) throw new Error('Квадратний кадр завеликий');
			await this.post('photo-studio-crop-result', { captureId, image: result });
		} catch (error) {
			await this.post('photo-studio-crop-result', {
				captureId,
				error: error instanceof Error ? error.message : String(error),
			});
		}
	}
	async close(): Promise<void> {
		if (this.batchRunning) {
			this.stopBatch();
			return;
		}
		if (this.blocked) return;
		this.closing = true;
		const response = await this.post('photo-studio-close');
		if (this.disposed) return;
		if (!response.ok) {
			this.closing = false;
		}
	}
	private cancelCameraMotion(): void {
		++this.cameraRevision;
		if (this.cameraTimer !== null) clearTimeout(this.cameraTimer);
		this.cameraTimer = null;
		this.pendingCamera = {};
		this.controls?.cancelPendingMotion();
	}
	destroy(): void {
		if (this.disposed) return;
		this.batchStopRequested = true;
		this.requests.abort();
		this.disposed = true;
		this.cancelCameraMotion();
		this.controls?.destroy();
	}
}

export const photoStudioModule: UiModule = {
	id: 'photo-studio',
	register(context: UiModuleContext): void {
		let controller: PhotoStudioController | null = null;
		context.scope.own(() => {
			controller?.destroy();
			controller = null;
		});
		context.nui.on('photo-studio:capture', (message) => {
			const payload = message.payload as CaptureImageMessage['payload'];
			if (typeof payload?.captureId !== 'number' || typeof payload.data !== 'string') return;
			void controller?.processCaptureImage(payload.captureId, payload.data);
		});
		context.screens.register({
			id: 'photo-studio',
			template,
			onClose: () => {
				controller?.destroy();
				controller = null;
			},
		});
		context.data('photoStudio', () => {
			const instance = Alpine.reactive(new PhotoStudioController(context.nui, context.notifications));
			controller = instance;
			return instance;
		});
		const when = () => context.screens.current?.id === 'photo-studio';
		context.keyboard.subscribe(
			'Escape',
			() => {
				void controller?.close();
			},
			{ when, allowInteractiveElement: true },
		);
		context.keyboard.subscribe(
			'Enter',
			() => {
				void controller?.capture();
			},
			{ when },
		);
		for (const [key, action] of [
			['a', 'right'],
			['d', 'left'],
			['w', 'pan-up'],
			['s', 'pan-down'],
			['q', 'zoom-out'],
			['e', 'zoom-in'],
			['t', 'reset'],
		] as const)
			context.keyboard.subscribe(key, (event) => controller?.navigate(event, action) ?? false, { when, allowInteractiveElement: true });
	},
};
