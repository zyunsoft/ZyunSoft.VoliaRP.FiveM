import Alpine from 'alpinejs';
import { CameraControls, type CameraKeyboardAction } from '../../core/camera-controls';
import type { UiModule, UiModuleContext } from '../../core/ui-module';
import type { UiNotificationManager } from '../../core/ui-notification-manager';
import template from './photo-studio.njk?template';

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
interface StudioResponse {
	ok: boolean;
	error?: string;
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

const postNui = async (endpoint: string, payload: unknown = {}): Promise<StudioResponse> => {
	if (typeof GetParentResourceName !== 'function') return { ok: false, error: 'Режим зйомки доступний лише у грі.' };
	try {
		const response = await fetch(`https://${GetParentResourceName()}/${endpoint}`, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify(payload),
		});
		if (!response.ok) throw new Error('NUI');
		return (await response.json()) as StudioResponse;
	} catch {
		return { ok: false, error: 'Не вдалося отримати відповідь гри.' };
	}
};

class PhotoStudioController {
	readonly scenarioDefinitions: ScenarioDefinition[] = [
		{ kind: 'character', id: 'hair', label: 'Зачіски', icon: 'lucide:scissors', subject: 'hair', genderOptions: [1, 2] },
		{ kind: 'character', id: 'eyebrows', label: 'Брови', icon: 'lucide:eye', subject: 'eyebrows', genderOptions: [1, 2] },
		{ kind: 'character', id: 'beard', label: 'Бороди', icon: 'lucide:user-round', subject: 'beard', genderOptions: [1] },
		{ kind: 'character', id: 'chestHair', label: 'Волосся на грудях', icon: 'lucide:shirt', subject: 'chestHair', genderOptions: [1] },
		{ kind: 'character', id: 'ageing', label: 'Вікові зміни', icon: 'lucide:clock', subject: 'ageing', genderOptions: [1, 2] },
	];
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
	batchProgress = 0;
	batchTotal = 0;
	camera: CameraState = { distance: 1.25, horizontalOffset: 0, angle: 0, elevation: 0, fov: 35, height: 0 };
	private disposed = false;
	private cameraRevision = 0;
	private readonly pendingCameraActions = new Set<Promise<boolean>>();
	private cameraTimer: ReturnType<typeof setTimeout> | null = null;
	private pendingCamera: Partial<CameraState> = {};
	private controls!: CameraControls;

	constructor(private readonly notifications?: UiNotificationManager) {}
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
	get selectedGenderOptions(): number[] {
		return this.selectedDefinition?.kind === 'character' ? this.selectedDefinition.genderOptions : [];
	}

	async initialize(): Promise<void> {
		this.controls = new CameraControls({
			initialFocus: 'head',
			focusCycle: [],
			canControl: () => !this.blocked,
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
			this.controls?.rememberFocus('head');
		}
		this.cancelCameraMotion();
		this.busy = true;
		this.ready = false;
		const response = await postNui('photo-studio-subject', {
			subject: this.subject,
			gender: this.gender,
			noBlink: this.noBlink,
			code,
			preserveCamera,
		});
		if (this.disposed) return false;
		this.busy = false;
		if (!response.ok) {
			this.options = [];
			this.code = '';
			this.notifyError(response.error ?? 'Не вдалося підготувати сцену.');
			return false;
		}
		this.options = response.options ?? [];
		this.code = response.code ?? '';
		this.ready = this.options.length > 0;
		if (response.camera !== undefined) this.camera = response.camera;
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
		const cameraResponse = await postNui('photo-studio-camera-state');
		if (!cameraResponse.ok || cameraResponse.camera === undefined) {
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
		await this.cameraAction('photo-studio-camera', sharedCamera);
	}
	async updateScenarioGender(id: string, gender: number): Promise<void> {
		if (this.batchRunning || (gender !== 1 && gender !== 2)) return;
		const scenario = this.batchScenarios.find((item) => item.id === id);
		const definition = scenario?.kind === 'character'
			? this.scenarioDefinitions.find((item) => item.id === scenario.definitionId)
			: undefined;
		if (scenario?.kind !== 'character' || definition?.kind !== 'character' || !definition.genderOptions.includes(gender)
			|| scenario.gender === gender) return;
		const nextId = `${scenario.subject}_${gender === 1 ? 'male' : 'female'}`;
		if (this.batchScenarios.some((item) => item.id === nextId)) {
			this.batchScenarios = [...this.batchScenarios];
			this.notifyError('Сценарій для цієї статі вже доданий.');
			return;
		}
		scenario.gender = gender;
		scenario.id = nextId;
		scenario.variantCount = null;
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
		this.batchProgress = 0;
		this.batchTotal = 0;
		let completed = 0;
		try {
			await this.flushCamera();
			await Promise.all([...this.pendingCameraActions]);
			const cameraResponse = await postNui('photo-studio-camera-state');
			if (!cameraResponse.ok || cameraResponse.camera === undefined) {
				throw new Error(cameraResponse.error ?? 'Не вдалося зчитати спільні налаштування камери.');
			}
			const sharedCamera = cameraResponse.camera;
			this.camera = sharedCamera;
			for (const scenario of this.batchScenarios) {
				switch (scenario.kind) {
					case 'character':
						await this.captureCharacterScenario(
							scenario,
							sharedCamera,
							(count) => {
								this.batchTotal += count;
							},
							() => {
								this.batchProgress = ++completed;
							},
						);
						break;
					case 'vehicle':
						throw new Error('Сценарії транспорту ще не підключені до захоплення.');
					default: {
						const neverScenario: never = scenario;
						throw new Error(`Невідомий тип сценарію: ${String(neverScenario)}`);
					}
				}
			}
			this.notifications?.success(`Збережено ${completed} знімків у ${this.batchScenarios.length} сценаріях.`, {
				title: 'Зйомка сценаріїв',
			});
		} catch (error) {
			this.notifyError(error instanceof Error ? error.message : 'Не вдалося завершити пакетну зйомку.');
		} finally {
			this.batchRunning = false;
		}
	}
	private async captureCharacterScenario(
		scenario: CharacterBatchScenario,
		sharedCamera: CameraState,
		setTotal: (count: number) => void,
		markComplete: () => void,
	): Promise<void> {
		this.selectedDefinitionId = scenario.definitionId;
		this.gender = scenario.gender;
		this.subject = scenario.subject;
		if (!(await this.refresh(undefined, true))) {
			throw new Error(`Не вдалося підготувати сценарій «${this.getScenarioLabel(scenario)}».`);
		}
		if (!(await this.cameraAction('photo-studio-camera', sharedCamera))) {
			throw new Error(`Не вдалося застосувати спільне положення камери для «${this.getScenarioLabel(scenario)}».`);
		}
		const options = [...this.options];
		scenario.variantCount = options.length;
		setTotal(options.length);
		const initialized = await postNui('photo-studio-batch-start', { subject: scenario.subject, gender: scenario.gender });
		if (!initialized.ok) throw new Error(initialized.error ?? `Не вдалося почати сценарій «${this.getScenarioLabel(scenario)}».`);
		for (const option of options) {
			if (!(await this.refresh(option.value, true)) || this.code !== option.value) {
				throw new Error(`Не вдалося застосувати варіант ${option.label}.`);
			}
			await new Promise((resolve) => setTimeout(resolve, 300));
			if (!(await this.capture(scenario.id))) throw new Error(`Зйомку зупинено на варіанті ${option.label}.`);
			markComplete();
		}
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
		const operation = postNui(endpoint, requestPayload).then((response) => {
			if (revision === this.cameraRevision && !this.disposed && response.camera !== undefined) {
				this.camera = response.camera;
			}
			if (!response.ok && revision === this.cameraRevision && !this.disposed) {
				this.notifyError(response.error ?? 'Не вдалося налаштувати камеру.');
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
		this.controls?.rememberFocus('head');
		void this.cameraAction('preview-camera-reset');
	}
	navigate(event: KeyboardEvent, action: CameraKeyboardAction): boolean {
		return this.controls.navigateWithKey(event, action);
	}
	startDrag(event: PointerEvent): void {
		if (!this.blocked) this.controls.startDrag(event);
	}
	moveDrag(event: PointerEvent): void {
		if (!this.blocked) this.controls.moveDrag(event);
	}
	endDrag(event: PointerEvent): void {
		this.controls.endDrag(event);
	}
	zoom(event: WheelEvent): void {
		if (!this.blocked) this.controls.zoomWithWheel(event);
	}
	async capture(batchScenarioId?: string): Promise<boolean> {
		if (this.blocked || !this.ready) return false;
		await this.flushCamera();
		if (this.blocked || this.disposed) return false;
		this.capturing = true;
		try {
			await new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve())));
			await new Promise<void>((resolve) => setTimeout(resolve, 150));
			if (this.disposed) return false;
			const response = await postNui('photo-studio-capture', {
				subject: this.subject,
				code: this.code,
				gender: this.gender,
				noBlink: true,
				batchScenarioId,
			});
			if (!response.ok) {
				this.notifyError(response.error ?? 'Не вдалося зняти кадр.');
				return false;
			} else {
				this.lastPath = response.path ?? '';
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
			await postNui('photo-studio-crop-result', { captureId, image: result });
		} catch (error) {
			await postNui('photo-studio-crop-result', {
				captureId,
				error: error instanceof Error ? error.message : String(error),
			});
		}
	}
	async close(): Promise<void> {
		if (this.batchRunning) {
			this.notifyError('Дочекайтеся завершення пакетної зйомки.');
			return;
		}
		if (this.blocked) return;
		this.closing = true;
		const response = await postNui('photo-studio-close');
		if (!response.ok) {
			this.notifyError(response.error ?? 'Не вдалося завершити режим зйомки.');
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
		this.disposed = true;
		this.cancelCameraMotion();
		this.controls?.destroy();
	}
}

export const photoStudioModule: UiModule = {
	id: 'photo-studio',
	register(context: UiModuleContext): void {
		let controller: PhotoStudioController | null = null;
		window.addEventListener('message', (event: MessageEvent<CaptureImageMessage>) => {
			if (
				event.data?.type !== 'photo-studio:capture' ||
				typeof event.data.payload?.captureId !== 'number' ||
				typeof event.data.payload.data !== 'string'
			)
				return;
			void controller?.processCaptureImage(event.data.payload.captureId, event.data.payload.data);
		});
		context.screens.register({
			id: 'photo-studio',
			template,
			onClose: () => {
				controller?.destroy();
				controller = null;
			},
		});
		Alpine.data('photoStudio', () => {
			const instance = Alpine.reactive(new PhotoStudioController(context.notifications));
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

declare function GetParentResourceName(): string;
