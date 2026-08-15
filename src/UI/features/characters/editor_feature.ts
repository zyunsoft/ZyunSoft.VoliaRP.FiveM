import Alpine from 'alpinejs';

import { sendClientCamera, sendClientCharacterPreview, sendServerRequest } from '../../shared/transport/request_client';
import type { CharacterDraftSummary } from './ui_state';

type HeritageType = 'mother' | 'father';
export type HeritageOption = { id: number; name: string; row: number; column: number; type: HeritageType; key: string; spriteCenter: readonly [number, number] };

const motherSpriteCenters: readonly (readonly [number, number])[] = [
	[132, 128], [405, 133], [645, 135], [897, 134], [1173, 130], [1429, 131], [1676, 134],
	[148, 387], [383, 387], [653, 389], [915, 391], [1163, 391], [1422, 389], [1676, 389],
	[141, 646], [407, 647], [645, 646], [914, 647], [1149, 644], [1434, 648], [1675, 645],
	[144, 905],
];

const fatherSpriteCenters: readonly (readonly [number, number])[] = [
	[134, 130], [398, 130], [656, 130], [910, 130], [1164, 130], [1430, 130], [1688, 130],
	[147, 390], [399, 390], [656, 390], [918, 390], [1176, 390], [1420, 390], [1682, 390],
	[136, 645], [399, 645], [656, 645], [918, 645], [1175, 645], [1430, 645], [1688, 645],
	[138, 900], [405, 900], [660, 900],
];

const createHeritageOptions = (
	rows: readonly (readonly string[])[],
	ids: readonly number[],
	type: HeritageType,
	spriteCenters: readonly (readonly [number, number])[],
): readonly HeritageOption[] => rows.flatMap((row, rowIndex) =>
	row.map((name, column) => {
		const spriteIndex = rowIndex * 7 + column;
		const id = ids[spriteIndex];
		return { id, name, row: rowIndex, column, type, key: `${type}:${id}`, spriteCenter: spriteCenters[spriteIndex] };
	}),
);

export const heritageMothers: readonly HeritageOption[] = createHeritageOptions(
	[
		['Ганна', 'Одрі', 'Джасмін', 'Жизель', 'Амелія', 'Ізабелла', 'Зої'],
		['Ава', 'Каміла', 'Вайолет', 'Софія', 'Евелін', 'Ніколь', 'Ешлі'],
		['Грейс', 'Бріанна', 'Наталі', 'Олівія', 'Елізабет', 'Шарлотта', 'Емма'],
		['Місті'],
	],
	[21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 45],
	'mother',
	motherSpriteCenters,
);

export const heritageFathers: readonly HeritageOption[] = createHeritageOptions(
	[
		['Бенджамін', 'Деніел', 'Джошуа', 'Ной', 'Ендрю', 'Хуан', 'Алекс'],
		['Айзек', 'Еван', 'Ітан', 'Вінсент', 'Енджел', 'Дієго', 'Едріан'],
		['Габріель', 'Майкл', 'Сантьяго', 'Кевін', 'Луїс', 'Семюел', 'Ентоні'],
		['Клод', 'Ніко', 'Джон'],
	],
	[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 44, 43, 42],
	'father',
	fatherSpriteCenters,
);

const heritageSpriteUrls: Record<HeritageType, string> = {
	mother: new URL('../../images/heritages-mothers.png', import.meta.url).href,
	father: new URL('../../images/heritages-fathers.png', import.meta.url).href,
};
const allHeritageOptions: readonly HeritageOption[] = [...heritageMothers, ...heritageFathers];
const heritageSpriteCropSize = 240;
const heritageSpriteScaleX = (1920 / heritageSpriteCropSize) * 100;
const heritageSpriteScaleY = (1080 / heritageSpriteCropSize) * 100;

type SelectionPayload = { status?: string; draft?: CharacterDraftSummary | null };
type CharacterMessage = {
	action?: string;
	data?: SelectionPayload;
	result?: { action?: string; success?: boolean; message?: string; data?: SelectionPayload };
};

export const faceFeatureNames = [
	['noseWidth', 'Ширина носа'],
	['nosePeakHeight', 'Висота кінчика носа'],
	['nosePeakLength', 'Довжина кінчика носа'],
	['noseBoneHeight', 'Висота перенісся'],
	['nosePeakLowering', 'Опущення кінчика носа'],
	['noseBoneTwist', 'Викривлення носа'],
	['eyebrowHeight', 'Висота брів'],
	['eyebrowDepth', 'Глибина брів'],
	['cheekboneHeight', 'Висота вилиць'],
	['cheekboneWidth', 'Ширина вилиць'],
	['cheekWidth', 'Ширина щік'],
	['eyesSize', 'Розмір очей'],
	['lipsThickness', 'Товщина губ'],
	['jawBoneWidth', 'Ширина щелепи'],
	['jawBoneBackLength', 'Довжина щелепи'],
	['chinBoneLowering', 'Висота підборіддя'],
	['chinBoneLength', 'Довжина підборіддя'],
	['chinBoneWidth', 'Ширина підборіддя'],
	['chinDimple', 'Ямка на підборідді'],
	['neckThickness', 'Товщина шиї'],
] as const;

export const faceFeatureGroups = [
	{ id: 'shape', label: 'Форма обличчя', fields: [] as readonly string[] },
	{
		id: 'nose',
		label: 'Ніс',
		fields: ['noseWidth', 'nosePeakHeight', 'nosePeakLength', 'noseBoneHeight', 'nosePeakLowering', 'noseBoneTwist'],
	},
	{ id: 'eyes', label: 'Очі та брови', fields: ['eyebrowHeight', 'eyebrowDepth', 'eyesSize'] },
	{
		id: 'cheeks',
		label: 'Щоки та щелепа',
		fields: [
			'cheekboneHeight',
			'cheekboneWidth',
			'cheekWidth',
			'jawBoneWidth',
			'jawBoneBackLength',
			'chinBoneLowering',
			'chinBoneLength',
			'chinBoneWidth',
			'chinDimple',
			'neckThickness',
		],
	},
] as const;

const headBlendIndexNames = new Set(['shapeFirst', 'shapeSecond', 'shapeThird', 'skinFirst', 'skinSecond', 'skinThird']);

type NumericValue = number | { value?: number } | null | undefined;
type EditorStep = 'face' | 'name';
type EditorMode = 'create' | 'edit';
type HeritageSlot = 'shapeMother' | 'shapeFather' | 'shapeThird' | 'skinMother' | 'skinFather' | 'skinThird';
type HeritageSlotDefinition = { id: HeritageSlot; label: string; key: string; optional?: boolean };

export type CharacterEditorUiState = {
	draft: CharacterDraftSummary | null;
	mode: EditorMode;
	featureNames: readonly (readonly [string, string])[];
	featureGroups: typeof faceFeatureGroups;
	featureLabels: Record<string, string>;
	activeGroup: string;
	activeSection: string;
	sections: readonly { id: string; label: string; icon: string; disabled?: boolean; availableModes?: readonly EditorMode[] }[];
	heritageMothers: readonly HeritageOption[];
	heritageFathers: readonly HeritageOption[];
	heritageSelections: Record<HeritageSlot, string>;
	heritageSlots: readonly HeritageSlotDefinition[];
	useThirdHeritage: boolean;
	heritagePickerOpen: boolean;
	cancelConfirmOpen: boolean;
	activeHeritageSlot: HeritageSlot;
	activeHeritageGender: 'female' | 'male';
	step: EditorStep;
	firstName: string;
	currentSurname: string;
	headBlend: Record<string, number>;
	features: Record<string, number>;
	eyeColor: number;
	loading: boolean;
	error: boolean;
	messages: string;
	pendingFinalize: boolean;
	pendingNaming: boolean;
	/** Локальна редакція даних, яка ще не підтверджена Service. */
	editRevision: number;
	inFlightRevision: number | null;
	saving: boolean;
	saveAgain: boolean;
	dirty: boolean;
	syncing: boolean;
	autosaveTimer: ReturnType<typeof setTimeout> | null;
	previewTimer: ReturnType<typeof setTimeout> | null;
	cameraDragging: boolean;
	cameraLastX: number;
	cameraLastY: number;
};

const valueOf = (value: NumericValue, fallback = 0): number => {
	const unwrapped = typeof value === 'object' && value !== null ? value.value : value;
	return typeof unwrapped === 'number' && Number.isFinite(unwrapped) ? unwrapped : fallback;
};

const createEditorState = (): CharacterEditorUiState => ({
	draft: null,
	mode: 'create',
	featureNames: faceFeatureNames,
	featureGroups: faceFeatureGroups,
	featureLabels: Object.fromEntries(faceFeatureNames.map(([name, label]) => [name, label])),
	activeGroup: 'shape',
	activeSection: 'genetics',
	sections: [
		{ id: 'genetics', label: 'Генетика', icon: 'solar:dna-bold-duotone' },
		{ id: 'face', label: 'Риси обличчя', icon: 'solar:user-scan-bold-duotone', disabled: true },
		{ id: 'hair', label: 'Волосся', icon: 'solar:scissors-square-bold-duotone', disabled: true },
		{ id: 'clothes', label: 'Одяг', icon: 'solar:t-shirt-bold-duotone', disabled: true },
	],
	heritageMothers,
	heritageFathers,
	heritageSlots: [
		{ id: 'shapeMother', label: 'Форма голови 1', key: 'shapeFirst' },
		{ id: 'shapeFather', label: 'Форма голови 2', key: 'shapeSecond' },
		{ id: 'shapeThird', label: 'Форма голови 3', key: 'shapeThird', optional: true },
		{ id: 'skinMother', label: 'Шкіра 1', key: 'skinFirst' },
		{ id: 'skinFather', label: 'Шкіра 2', key: 'skinSecond' },
		{ id: 'skinThird', label: 'Шкіра 3', key: 'skinThird', optional: true },
	],
	heritageSelections: {
		shapeMother: 'mother:21',
		shapeFather: 'father:0',
		shapeThird: 'mother:21',
		skinMother: 'mother:21',
		skinFather: 'father:0',
		skinThird: 'mother:21',
	},
	useThirdHeritage: false,
	heritagePickerOpen: false,
	cancelConfirmOpen: false,
	activeHeritageSlot: 'shapeMother',
	activeHeritageGender: 'female',
	step: 'face',
	firstName: '',
	currentSurname: '',
	headBlend: {
		shapeFirst: 21,
		shapeSecond: 0,
		shapeThird: 21,
		shapeMix: 0.5,
		skinFirst: 21,
		skinSecond: 0,
		skinThird: 21,
		skinMix: 0.5,
		thirdMix: 0,
	},
	features: Object.fromEntries(faceFeatureNames.map(([name]) => [name, 0])),
	eyeColor: 0,
	loading: true,
	error: false,
	messages: 'Готуємо редактор персонажа…',
	pendingFinalize: false,
	pendingNaming: false,
	editRevision: 0,
	inFlightRevision: null,
	saving: false,
	saveAgain: false,
	dirty: false,
	syncing: false,
	autosaveTimer: null,
	previewTimer: null,
	cameraDragging: false,
	cameraLastX: 0,
	cameraLastY: 0,
});

const applySelection = (state: CharacterEditorUiState, payload?: SelectionPayload, preserveLocalData = false): void => {
	if (payload?.status !== 'draft' || !payload.draft) return;
	const data = payload.draft.data as CharacterDraftSummary['data'] & {
		appearance?: { face?: { headBlend?: Record<string, NumericValue>; features?: Record<string, NumericValue>; eyeColor?: NumericValue } };
	};
	const face = data.appearance?.face;
	state.syncing = true;
	state.draft = payload.draft;
	const nextMode: EditorMode = payload.draft.characterId == null ? 'create' : 'edit';
	if (state.mode !== nextMode) state.step = 'face';
	state.mode = nextMode;
	if (!preserveLocalData) {
		state.firstName = data.name?.firstName ?? '';
		state.currentSurname = data.name?.currentSurname ?? '';
		for (const key of Object.keys(state.headBlend)) state.headBlend[key] = valueOf(face?.headBlend?.[key], state.headBlend[key]);
		state.useThirdHeritage = state.headBlend.thirdMix > 0;
		for (const slot of state.heritageSlots) {
			const currentSelection = state.heritageSelections[slot.id];
			const currentOption = allHeritageOptions.find((option) => option.key === currentSelection);
			const value = state.headBlend[slot.key];
			if (!currentOption || currentOption.id !== value) {
				const expectedType: HeritageType | undefined = slot.id.includes('Father') ? 'father' : slot.id.includes('Mother') ? 'mother' : undefined;
				const option = allHeritageOptions.find((item) => item.id === value && (!expectedType || item.type === expectedType));
				state.heritageSelections[slot.id] = option?.key ?? (expectedType === 'father' ? 'father:0' : 'mother:21');
			}
		}
		for (const [name] of faceFeatureNames) state.features[name] = valueOf(face?.features?.[name]);
		state.eyeColor = valueOf(face?.eyeColor);
	}
	state.loading = false;
	state.error = false;
	state.messages = state.mode === 'create' ? 'Налаштуйте зовнішність персонажа' : 'Змініть зовнішність персонажа';
	setTimeout(() => {
		state.syncing = false;
	}, 0);
};

const applyMessage = (state: CharacterEditorUiState, message: CharacterMessage): void => {
	if (message.action === 'characterSelectionChanged') {
		applySelection(state, message.data, state.dirty);
		return;
	}
	if (message.action !== 'requestResult' || !message.result?.action?.startsWith('character.')) return;
	if (message.result.success === true) {
		const isDraftSave = message.result.action === 'character.updateDraft';
		const isEditorResult = message.result.action === 'character.startDraft' || message.result.action === 'character.updateDraft';
		const savedWithoutNewEdits = !isDraftSave || state.inFlightRevision === state.editRevision;
		const localThirdHeritage = state.useThirdHeritage;
		// Не дозволяємо запізнілому character.getSelection перезаписати
		// редактор старим драфтом після натискання «Створити нового».
		if (message.result.data && isEditorResult) {
			applySelection(state, message.result.data, isDraftSave && !savedWithoutNewEdits);
			if (isDraftSave && state.dirty) state.useThirdHeritage = localThirdHeritage;
		}
		if (isDraftSave) {
			state.saving = false;
			state.inFlightRevision = null;
			state.dirty = !savedWithoutNewEdits;
		}
		state.loading = false;
		state.error = false;
		if (state.pendingFinalize && isDraftSave && savedWithoutNewEdits && state.draft) {
			state.pendingFinalize = false;
			void sendServerRequest('character.finalizeDraft', { draftId: state.draft.id });
		}
		if (state.pendingNaming && isDraftSave && savedWithoutNewEdits) {
			state.pendingNaming = false;
			state.step = 'name';
			void sendServerRequest('character.beginNaming');
		}
		if (isDraftSave && !savedWithoutNewEdits) scheduleDraftSave(state);
		return;
	}
	if (message.result.action === 'character.updateDraft') {
		state.saving = false;
		state.inFlightRevision = null;
		state.pendingFinalize = false;
		state.pendingNaming = false;
	}
	state.loading = false;
	state.error = true;
	state.messages = message.result.message || 'Не вдалося зберегти персонажа';
};

function scheduleDraftSave(state: CharacterEditorUiState): void {
	if (!state.draft || state.syncing) return;
	if (state.autosaveTimer !== null) clearTimeout(state.autosaveTimer);
	state.autosaveTimer = setTimeout(() => {
		state.autosaveTimer = null;
		void saveDraft(state);
	}, 250);
}

function markEdited(state: CharacterEditorUiState): void {
	if (state.syncing || !state.draft) return;
	state.editRevision += 1;
	state.dirty = true;
	schedulePreview(state);
	scheduleDraftSave(state);
}

function schedulePreview(state: CharacterEditorUiState): void {
	if (state.previewTimer !== null) clearTimeout(state.previewTimer);
	state.previewTimer = setTimeout(() => {
		state.previewTimer = null;
		const data = createData(state);
		if (data) void sendClientCharacterPreview(data).catch(() => undefined);
	}, 0);
}

const createData = (state: CharacterEditorUiState) => {
	if (!state.draft) return null;
	const existing = state.draft.data as CharacterDraftSummary['data'] & { appearance?: { face?: Record<string, unknown> } };
	const face = existing.appearance?.face ?? {};
	return {
		...existing,
		name: { ...existing.name, firstName: state.firstName, currentSurname: state.currentSurname },
		appearance: {
			...existing.appearance,
			face: {
				...face,
				// StrongIdentifierJsonConverterFactory у Service передає ці типи
				// як примітиви. Не відправляємо `{ value: ... }`: такий payload
				// не може бути десеріалізований у FaceMix/FaceMorph/FaceBlendIndex.
				headBlend: Object.fromEntries(
					Object.entries(state.headBlend).map(([key, value]) => [key, headBlendIndexNames.has(key) ? Math.round(value) : value]),
				),
				features: Object.fromEntries(Object.entries(state.features).map(([key, value]) => [key, Math.max(-1, Math.min(1, value))])),
				eyeColor: Math.round(state.eyeColor),
			},
		},
	};
};

const saveDraft = async (state: CharacterEditorUiState): Promise<void> => {
	if (!state.draft) return;
	const data = createData(state);
	if (!data) return;
	if (state.saving) {
		state.saveAgain = true;
		return;
	}
	state.saveAgain = false;
	state.saving = true;
	state.inFlightRevision = state.editRevision;
	// Збереження відбувається у фоні: локальний preview і взаємодія з редактором
	// не повинні чекати відповіді Service.
	state.loading = false;
	state.error = false;
	await sendServerRequest('character.updateDraft', { draftId: state.draft.id, version: state.draft.version, data });
};

const finalizeDraft = async (state: CharacterEditorUiState): Promise<void> => {
	if (!state.draft) return;
	state.pendingFinalize = true;
	await saveDraft(state);
};

const heritageSpriteStyle = (selectionKey: string): Record<string, string> => {
	const option = allHeritageOptions.find((item) => item.key === selectionKey) ?? allHeritageOptions[0];
	const imageUrl = option ? heritageSpriteUrls[option.type] : '';
	const [centerX, centerY] = option?.spriteCenter ?? [960, 540];
	const positionX = ((centerX / heritageSpriteCropSize - 0.5) / (1920 / heritageSpriteCropSize - 1)) * 100;
	const positionY = ((centerY / heritageSpriteCropSize - 0.5) / (1080 / heritageSpriteCropSize - 1)) * 100;
	return {
		backgroundImage: imageUrl ? `url(${imageUrl})` : 'none',
		backgroundPosition: `${positionX}% ${positionY}%`,
		backgroundColor: '#0f172a',
		backgroundRepeat: 'no-repeat',
		backgroundSize: `${heritageSpriteScaleX}% ${heritageSpriteScaleY}%`,
		aspectRatio: '1 / 1',
	};
};

export const registerCharacterEditorFeature = (): void => {
	Alpine.data('characterEditorFeature', () => ({
		editor: createEditorState(),
		init() {
			window.addEventListener('message', (event: MessageEvent<CharacterMessage>) => applyMessage(this.editor, event.data));
			// Зміна повзунка спочатку потрапляє в draft через єдиний серверний
			// обробник. Lua отримує вже підтверджений стан від сервера.
			this.$watch('editor.features', () => markEdited(this.editor));
			this.$watch('editor.headBlend', () => markEdited(this.editor));
			this.$watch('editor.eyeColor', () => markEdited(this.editor));
			this.$watch('editor.firstName', () => markEdited(this.editor));
			this.$watch('editor.currentSurname', () => markEdited(this.editor));
		},
		selectSection(sectionId: string) {
			const section = this.editor.sections.find((item) => item.id === sectionId);
			if (section && this.isSectionAvailable(section)) this.editor.activeSection = sectionId;
		},
		isSectionAvailable(section: { disabled?: boolean; availableModes?: readonly EditorMode[] }) {
			return section.disabled !== true && (section.availableModes === undefined || section.availableModes.includes(this.editor.mode));
		},
		heritageSpriteStyle(selectionKey: string) {
			return heritageSpriteStyle(selectionKey);
		},
		heritageSelected(slot: HeritageSlot) {
			return this.editor.heritageSelections[slot] ?? 'mother:21';
		},
		heritageName(selectionKey: string) {
			return allHeritageOptions.find((option) => option.key === selectionKey)?.name ?? '';
		},
		toggleThirdHeritage() {
			this.editor.useThirdHeritage = !this.editor.useThirdHeritage;
			if (!this.editor.useThirdHeritage) {
				this.editor.headBlend.shapeThird = 0;
				this.editor.headBlend.skinThird = 0;
				this.editor.headBlend.thirdMix = 0;
				this.editor.heritageSelections.shapeThird = 'mother:21';
				this.editor.heritageSelections.skinThird = 'mother:21';
			}
			markEdited(this.editor);
		},
		baseHeritageSlots() {
			return this.editor.heritageSlots.filter((slot) => !slot.optional);
		},
		shapeHeritageSlots() {
			return this.editor.heritageSlots.filter((slot) => slot.id === 'shapeMother' || slot.id === 'shapeFather');
		},
		skinHeritageSlots() {
			return this.editor.heritageSlots.filter((slot) => slot.id === 'skinMother' || slot.id === 'skinFather');
		},
		thirdHeritageSlots() {
			return this.editor.heritageSlots.filter((slot) => slot.optional);
		},
		activeHeritageLabel() {
			return this.editor.heritageSlots.find((slot) => slot.id === this.editor.activeHeritageSlot)?.label ?? '';
		},
		openHeritagePicker(slot: HeritageSlot) {
			this.editor.activeHeritageSlot = slot;
			this.editor.heritagePickerOpen = true;
		},
		closeHeritagePicker() {
			this.editor.heritagePickerOpen = false;
		},
		requestCancel() {
			this.editor.cancelConfirmOpen = true;
		},
		closeCancelConfirmation() {
			this.editor.cancelConfirmOpen = false;
		},
		async confirmCancel() {
			this.editor.cancelConfirmOpen = false;
			await this.backToGender();
		},
		selectHeritageGender(gender: 'female' | 'male') {
			this.editor.activeHeritageGender = gender;
		},
		selectHeritage(slot: HeritageSlot, value: string) {
			const heritageSlot = this.editor.heritageSlots.find((item) => item.id === slot);
			const option = allHeritageOptions.find((item) => item.key === value);
			if (!heritageSlot || !option) return;
			this.editor.heritageSelections[slot] = option.key;
			this.editor.headBlend[heritageSlot.key] = option.id;
			this.editor.heritagePickerOpen = false;
			markEdited(this.editor);
		},
		startCameraDrag(event: PointerEvent) {
			if (event.button !== 0) return;
			const target = event.currentTarget as HTMLElement | null;
			target?.setPointerCapture?.(event.pointerId);
			this.editor.cameraDragging = true;
			this.editor.cameraLastX = event.clientX;
			this.editor.cameraLastY = event.clientY;
		},
		moveCameraDrag(event: PointerEvent) {
			if (!this.editor.cameraDragging) return;
			const deltaX = event.clientX - this.editor.cameraLastX;
			const deltaY = event.clientY - this.editor.cameraLastY;
			if (Math.abs(deltaX) < 2 && Math.abs(deltaY) < 2) return;
			this.editor.cameraLastX = event.clientX;
			this.editor.cameraLastY = event.clientY;
			// Горизонталь обертає навколо голови, вертикаль змінює кут огляду.
			void sendClientCamera(deltaX * 0.35, 0, -deltaY * 0.25);
		},
		zoomCamera(event: WheelEvent) {
			const direction = event.deltaY > 0 ? 0.18 : -0.18;
			void sendClientCamera(0, direction);
		},
		stopCameraDrag() {
			this.editor.cameraDragging = false;
		},
		async saveDraft() {
			await saveDraft(this.editor);
		},
		scheduleDraftSave() {
			scheduleDraftSave(this.editor);
		},
		async backToGender() {
			if (this.editor.draft?.characterId != null) {
				await sendServerRequest('character.leaveEditor');
				return;
			}
			this.editor.loading = true;
			this.editor.error = false;
			await sendServerRequest('character.restartDraft');
		},
		async continueToName() {
			if (this.editor.mode === 'edit') {
				await finalizeDraft(this.editor);
				return;
			}
			if (this.editor.autosaveTimer !== null) clearTimeout(this.editor.autosaveTimer);
			this.editor.autosaveTimer = null;
			this.editor.pendingNaming = true;
			await saveDraft(this.editor);
		},
		backToFace() {
			this.editor.pendingNaming = false;
			this.editor.step = 'face';
			void sendServerRequest('character.resumeEditing');
		},
		async finalizeDraft() {
			await finalizeDraft(this.editor);
		},
	}));
};
