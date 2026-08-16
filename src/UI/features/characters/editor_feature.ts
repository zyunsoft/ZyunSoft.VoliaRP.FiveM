import Alpine from 'alpinejs';

import { sendClientCamera, sendClientCharacterPreview, sendServerRequest } from '../../shared/transport/request_client';
import { subscribeNuiMessages } from '../../shared/transport/nui_messages';
import type { CharacterDraftSummary, CharacterMessage, CharacterSelectionPayload, NumericCharacterValue } from './contracts';

import {
	allHeritageOptions,
	beardStyleOptions,
	eyeColorOptions,
	eyebrowStyleOptionsByGender,
	faceFeatureGroups,
	faceFeatureNames,
	hairColorHex,
	hairColorOptions,
	hairStyleOptionsByGender,
	heritageFathers,
	heritageMothers,
	type AppearanceStyleOption,
	type HeritageOption,
	type HeritageType,
} from './editor_catalog';

const heritageSpriteUrls: Record<HeritageType, string> = {
	mother: new URL('../../images/heritages-mothers.webp', import.meta.url).href,
	father: new URL('../../images/heritages-fathers.webp', import.meta.url).href,
};
const eyeColorSpriteUrl = new URL('../../images/mp_eye_colour.webp', import.meta.url).href;
const eyeColorSpriteColumns = 8;
const eyeColorSpriteRows = 4;
const heritageSpriteCropSize = 240;
const heritageSpriteScaleX = (1920 / heritageSpriteCropSize) * 100;
const heritageSpriteScaleY = (1080 / heritageSpriteCropSize) * 100;

const headBlendIndexNames = new Set(['shapeFirst', 'shapeSecond', 'shapeThird', 'skinFirst', 'skinSecond', 'skinThird']);
const previewDebounceMilliseconds = 40;
const autosaveDebounceMilliseconds = 600;

type EditorStep = 'face' | 'name';
type EditorMode = 'create' | 'edit';
type AppearanceStyleTarget = 'style' | 'eyebrowStyle' | 'beardStyle';
type HeritageSlot = 'shapeMother' | 'shapeFather' | 'shapeThird' | 'skinMother' | 'skinFather' | 'skinThird';
type HeritageSlotDefinition = { id: HeritageSlot; label: string; key: string; optional?: boolean };

const inheritedSkinSlots: ReadonlyArray<{ shape: HeritageSlot; skin: HeritageSlot }> = [
	{ shape: 'shapeMother', skin: 'skinMother' },
	{ shape: 'shapeFather', skin: 'skinFather' },
	{ shape: 'shapeThird', skin: 'skinThird' },
];

export type CharacterEditorUiState = {
	draft: CharacterDraftSummary | null;
	mode: EditorMode;
	featureNames: readonly (readonly [string, string])[];
	featureGroups: typeof faceFeatureGroups;
	featureLabels: Record<string, string>;
	eyeColorOptions: typeof eyeColorOptions;
	eyeColorPickerOpen: boolean;
	activeGroup: string;
	activeSection: string;
	sections: readonly { id: string; label: string; icon: string; disabled?: boolean; availableModes?: readonly EditorMode[] }[];
	hair: {
		style: number;
		color: number;
		highlight: number;
		eyebrowStyle: number;
		eyebrowColor: number;
		beardStyle: number;
		beardColor: number;
		beardOpacity: number;
	};
	hairColorOptions: readonly { value: number; label: string }[];
	hairColorPickerOpen: boolean;
	activeHairColorTarget: 'color' | 'highlight' | 'eyebrowColor' | 'beardColor';
	stylePickerOpen: boolean;
	activeStyleTarget: AppearanceStyleTarget;
	heritageMothers: readonly HeritageOption[];
	heritageFathers: readonly HeritageOption[];
	heritageSelections: Record<HeritageSlot, string>;
	heritageSlots: readonly HeritageSlotDefinition[];
	useThirdHeritage: boolean;
	skinHeritageOverridden: boolean;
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
	previewStatus: 'loading' | 'ready' | 'error';
	previewMessage: string;
	editRevision: number;
	inFlightRevision: number | null;
	saving: boolean;
	dirty: boolean;
	syncing: boolean;
	syncTimer: ReturnType<typeof setTimeout> | null;
	autosaveTimer: ReturnType<typeof setTimeout> | null;
	previewTimer: ReturnType<typeof setTimeout> | null;
	cameraDragging: boolean;
	cameraLastX: number;
	cameraLastY: number;
};

const valueOf = (value: NumericCharacterValue, fallback = 0): number => {
	const unwrapped = typeof value === 'object' && value !== null ? value.value : value;
	return typeof unwrapped === 'number' && Number.isFinite(unwrapped) ? unwrapped : fallback;
};

const createEditorState = (): CharacterEditorUiState => ({
	draft: null,
	mode: 'create',
	featureNames: faceFeatureNames,
	featureGroups: faceFeatureGroups,
	featureLabels: Object.fromEntries(faceFeatureNames.map(([name, label]) => [name, label])),
	eyeColorOptions,
	activeGroup: 'shape',
	activeSection: 'genetics',
	sections: [
		{ id: 'genetics', label: 'Генетика', icon: 'solar:dna-bold-duotone' },
		{ id: 'face', label: 'Риси обличчя', icon: 'solar:face-scan-circle-bold-duotone' },
		{ id: 'hair', label: 'Волосся', icon: 'solar:scissors-square-bold-duotone' },
		{ id: 'clothes', label: 'Одяг', icon: 'solar:t-shirt-bold-duotone', disabled: true },
	],
	heritageMothers,
	heritageFathers,
	heritageSlots: [
		{ id: 'shapeMother', label: 'Предок 1', key: 'shapeFirst' },
		{ id: 'shapeFather', label: 'Предок 2', key: 'shapeSecond' },
		{ id: 'shapeThird', label: 'Додатковий предок', key: 'shapeThird', optional: true },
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
	skinHeritageOverridden: false,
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
	eyeColorPickerOpen: false,
	hair: { style: 0, color: 0, highlight: 0, eyebrowStyle: 0, eyebrowColor: 0, beardStyle: -1, beardColor: 0, beardOpacity: 1 },
	hairColorOptions,
	hairColorPickerOpen: false,
	activeHairColorTarget: 'color',
	stylePickerOpen: false,
	activeStyleTarget: 'style',
	loading: true,
	error: false,
	messages: 'Готуємо редактор персонажа…',
	pendingFinalize: false,
	pendingNaming: false,
	previewStatus: 'loading',
	previewMessage: 'Готуємо модель персонажа та камеру…',
	editRevision: 0,
	inFlightRevision: null,
	saving: false,
	dirty: false,
	syncing: false,
	syncTimer: null,
	autosaveTimer: null,
	previewTimer: null,
	cameraDragging: false,
	cameraLastX: 0,
	cameraLastY: 0,
});

const applySelection = (state: CharacterEditorUiState, payload?: CharacterSelectionPayload, preserveLocalData = false): void => {
	if (payload?.status !== 'draft' || !payload.draft) return;
	const data = payload.draft.data as CharacterDraftSummary['data'] & {
		appearance?: {
			face?: {
				headBlend?: Record<string, NumericCharacterValue>;
				features?: Record<string, NumericCharacterValue>;
				eyeColor?: NumericCharacterValue;
			};
			hair?: Partial<CharacterEditorUiState['hair']>;
		};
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
				const expectedType: HeritageType | undefined = slot.id.includes('Father')
					? 'father'
					: slot.id.includes('Mother')
						? 'mother'
						: undefined;
				const option = allHeritageOptions.find((item) => item.id === value && (!expectedType || item.type === expectedType));
				state.heritageSelections[slot.id] = option?.key ?? (expectedType === 'father' ? 'father:0' : 'mother:21');
			}
		}
		state.skinHeritageOverridden = inheritedSkinSlots.some(({ shape, skin }) => {
			if (shape === 'shapeThird' && !state.useThirdHeritage) return false;
			const shapeSlot = state.heritageSlots.find((slot) => slot.id === shape);
			const skinSlot = state.heritageSlots.find((slot) => slot.id === skin);
			return shapeSlot !== undefined && skinSlot !== undefined && state.headBlend[shapeSlot.key] !== state.headBlend[skinSlot.key];
		});
		for (const [name] of faceFeatureNames) state.features[name] = valueOf(face?.features?.[name]);
		state.eyeColor = valueOf(face?.eyeColor);
		state.hair.style = valueOf(data.appearance?.hair?.style, state.hair.style);
		state.hair.color = valueOf(data.appearance?.hair?.color, state.hair.color);
		state.hair.highlight = valueOf(data.appearance?.hair?.highlight, state.hair.highlight);
		state.hair.eyebrowStyle = valueOf(data.appearance?.hair?.eyebrowStyle, state.hair.eyebrowStyle);
		state.hair.eyebrowColor = valueOf(data.appearance?.hair?.eyebrowColor, state.hair.eyebrowColor);
		state.hair.beardStyle = valueOf(data.appearance?.hair?.beardStyle, state.hair.beardStyle);
		state.hair.beardColor = valueOf(data.appearance?.hair?.beardColor, state.hair.beardColor);
		state.hair.beardOpacity = valueOf(data.appearance?.hair?.beardOpacity, state.hair.beardOpacity);
	}
	state.loading = false;
	state.error = false;
	state.messages = state.mode === 'create' ? 'Налаштуйте зовнішність персонажа' : 'Змініть зовнішність персонажа';
	if (state.syncTimer !== null) clearTimeout(state.syncTimer);
	state.syncTimer = setTimeout(() => {
		state.syncTimer = null;
		state.syncing = false;
		// Зміна під час синхронізації має запустити наступне autosave.
		if (state.dirty) scheduleDraftSave(state);
	}, 0);
};

const applyMessage = (state: CharacterEditorUiState, message: CharacterMessage): void => {
	if (message.action === 'characterPreviewLoading') {
		state.previewStatus = 'loading';
		state.previewMessage = message.data?.message || 'Готуємо модель персонажа та камеру…';
		return;
	}
	if (message.action === 'characterPreviewReady') {
		state.previewStatus = 'ready';
		state.previewMessage = '';
		return;
	}
	if (message.action === 'characterPreviewFailed') {
		state.previewStatus = 'error';
		state.previewMessage = message.data?.message || 'Не вдалося підготувати модель персонажа';
		return;
	}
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
	if (message.result.action === 'character.getSelection' && state.previewStatus === 'loading') {
		state.previewStatus = 'error';
		state.previewMessage = message.result.message || 'Не вдалося повторно підготувати модель персонажа';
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
	}, autosaveDebounceMilliseconds);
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
		if (data) void sendClientCharacterPreview(data, state.editRevision).catch(() => undefined);
	}, previewDebounceMilliseconds);
}

const createData = (state: CharacterEditorUiState) => {
	if (!state.draft) return null;
	const existing = state.draft.data as CharacterDraftSummary['data'] & { appearance?: { face?: Record<string, unknown> } };
	const face = existing.appearance?.face ?? {};
	return {
		...existing,
		name: {
			...existing.name,
			firstName: state.firstName,
			currentSurname: state.currentSurname,
			...(state.mode === 'create' ? { birthSurname: state.currentSurname, surnameOrigin: 1 } : {}),
		},
		appearance: {
			...existing.appearance,
			face: {
				...face,
				// Strong identifiers серіалізуються як примітиви.
				headBlend: Object.fromEntries(
					Object.entries(state.headBlend).map(([key, value]) => [key, headBlendIndexNames.has(key) ? Math.round(value) : value]),
				),
				features: Object.fromEntries(Object.entries(state.features).map(([key, value]) => [key, Math.max(-1, Math.min(1, value))])),
				eyeColor: Math.round(state.eyeColor),
			},
			hair: {
				style: Math.round(state.hair.style),
				color: Math.round(state.hair.color),
				highlight: Math.round(state.hair.highlight),
				eyebrowStyle: Math.round(state.hair.eyebrowStyle),
				eyebrowColor: Math.round(state.hair.eyebrowColor),
				beardStyle: Math.round(state.hair.beardStyle),
				beardColor: Math.round(state.hair.beardColor),
				beardOpacity: Math.max(0, Math.min(1, state.hair.beardOpacity)),
			},
		},
	};
};

const saveDraft = async (state: CharacterEditorUiState): Promise<void> => {
	if (!state.draft) return;
	const data = createData(state);
	if (!data) return;
	if (state.saving) {
		return;
	}
	state.saving = true;
	state.inFlightRevision = state.editRevision;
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

const hairColorStyle = (value: number): Record<string, string> => {
	return { backgroundColor: hairColorHex[Math.max(0, Math.min(hairColorHex.length - 1, Math.round(value)))] };
};

const eyeColorSpriteStyle = (value: number): Record<string, string> => {
	const index = Math.max(0, Math.min(31, Math.round(value)));
	const column = index % eyeColorSpriteColumns;
	const row = Math.floor(index / eyeColorSpriteColumns);
	return {
		backgroundImage: `url(${eyeColorSpriteUrl})`,
		backgroundPosition: `${(column / (eyeColorSpriteColumns - 1)) * 100}% ${(row / (eyeColorSpriteRows - 1)) * 100}%`,
		backgroundRepeat: 'no-repeat',
		backgroundSize: `${eyeColorSpriteColumns * 100}% ${eyeColorSpriteRows * 100}%`,
	};
};

const syncInheritedSkinHeritage = (state: CharacterEditorUiState, shapeSlotId?: HeritageSlot): void => {
	for (const pair of inheritedSkinSlots) {
		if (shapeSlotId !== undefined && pair.shape !== shapeSlotId) continue;
		const shapeSlot = state.heritageSlots.find((slot) => slot.id === pair.shape);
		const skinSlot = state.heritageSlots.find((slot) => slot.id === pair.skin);
		if (!shapeSlot || !skinSlot) continue;
		state.heritageSelections[pair.skin] = state.heritageSelections[pair.shape];
		state.headBlend[skinSlot.key] = state.headBlend[shapeSlot.key];
	}
};

const isSkinHeritageSlot = (slot: HeritageSlot): boolean => inheritedSkinSlots.some((pair) => pair.skin === slot);

export const registerCharacterEditorFeature = (): void => {
	Alpine.data('characterEditorFeature', () => ({
		editor: createEditorState(),
		unsubscribeNuiMessages: null as (() => void) | null,
		escapeKeyListener: null as ((event: KeyboardEvent) => void) | null,
		init() {
			this.unsubscribeNuiMessages?.();
			this.unsubscribeNuiMessages = subscribeNuiMessages<CharacterMessage>((message) => applyMessage(this.editor, message));
			this.escapeKeyListener = (event: KeyboardEvent) => {
				if (event.key === 'Escape') this.closeActiveDialog();
			};
			window.addEventListener('keydown', this.escapeKeyListener);
			this.$watch('editor.features', () => markEdited(this.editor));
			this.$watch('editor.headBlend', () => markEdited(this.editor));
			this.$watch('editor.eyeColor', () => markEdited(this.editor));
			this.$watch('editor.hair', () => markEdited(this.editor));
			this.$watch('editor.firstName', () => markEdited(this.editor));
			this.$watch('editor.currentSurname', () => markEdited(this.editor));
		},
		destroy() {
			if (this.editor.autosaveTimer !== null) clearTimeout(this.editor.autosaveTimer);
			if (this.editor.previewTimer !== null) clearTimeout(this.editor.previewTimer);
			if (this.editor.syncTimer !== null) clearTimeout(this.editor.syncTimer);
			this.editor.autosaveTimer = null;
			this.editor.previewTimer = null;
			this.editor.syncTimer = null;
			this.unsubscribeNuiMessages?.();
			this.unsubscribeNuiMessages = null;
			if (this.escapeKeyListener) window.removeEventListener('keydown', this.escapeKeyListener);
			this.escapeKeyListener = null;
		},
		closeActiveDialog() {
			if (this.editor.eyeColorPickerOpen) return this.closeEyeColorPicker();
			if (this.editor.stylePickerOpen) return this.closeStylePicker();
			if (this.editor.hairColorPickerOpen) return this.closeHairColorPicker();
			if (this.editor.heritagePickerOpen) return this.closeHeritagePicker();
			if (this.editor.cancelConfirmOpen) this.closeCancelConfirmation();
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
		hairColorStyle(value: number) {
			return hairColorStyle(value);
		},
		eyeColorSpriteStyle(value: number) {
			return eyeColorSpriteStyle(value);
		},
		openEyeColorPicker() {
			this.editor.eyeColorPickerOpen = true;
		},
		closeEyeColorPicker() {
			this.editor.eyeColorPickerOpen = false;
		},
		selectEyeColor(value: number) {
			this.editor.eyeColor = value;
			this.editor.eyeColorPickerOpen = false;
		},
		openHairColorPicker(target: 'color' | 'highlight' | 'eyebrowColor' | 'beardColor') {
			this.editor.activeHairColorTarget = target;
			this.editor.hairColorPickerOpen = true;
		},
		closeHairColorPicker() {
			this.editor.hairColorPickerOpen = false;
		},
		activeHairColor() {
			return this.editor.hair[this.editor.activeHairColorTarget];
		},
		selectHairColor(value: number) {
			this.editor.hair[this.editor.activeHairColorTarget] = value;
			this.editor.hairColorPickerOpen = false;
		},
		openStylePicker(target: AppearanceStyleTarget) {
			if (target === 'beardStyle' && this.editor.draft?.data?.model?.gender !== 1) return;
			this.editor.activeStyleTarget = target;
			this.editor.stylePickerOpen = true;
		},
		closeStylePicker() {
			this.editor.stylePickerOpen = false;
		},
		stylePickerOptions(): readonly AppearanceStyleOption[] {
			return this.styleOptions(this.editor.activeStyleTarget);
		},
		styleOptions(target: AppearanceStyleTarget): readonly AppearanceStyleOption[] {
			if (target === 'beardStyle') return beardStyleOptions;
			const gender = this.editor.draft?.data?.model?.gender === 1 ? 'male' : 'female';
			return target === 'eyebrowStyle' ? eyebrowStyleOptionsByGender[gender] : hairStyleOptionsByGender[gender];
		},
		stylePickerTitle() {
			if (this.editor.activeStyleTarget === 'eyebrowStyle') return 'Форма брів';
			if (this.editor.activeStyleTarget === 'beardStyle') return 'Стиль бороди';
			return 'Зачіска';
		},
		stylePickerIcon() {
			return this.editor.activeStyleTarget === 'style' ? 'solar:scissors-square-bold-duotone' : 'solar:face-scan-circle-linear';
		},
		activeStyleValue() {
			return this.editor.hair[this.editor.activeStyleTarget];
		},
		stylePreviewUrl(target: AppearanceStyleTarget) {
			const options = this.styleOptions(target);
			return options.find((option) => option.value === this.editor.hair[target])?.previewUrl ?? '';
		},
		selectStyle(value: number) {
			this.editor.hair[this.editor.activeStyleTarget] = value;
			this.editor.stylePickerOpen = false;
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
				this.editor.headBlend.thirdMix = 0;
			} else if (!this.editor.skinHeritageOverridden) {
				syncInheritedSkinHeritage(this.editor, 'shapeThird');
			}
		},
		toggleSkinHeritageOverride() {
			this.editor.skinHeritageOverridden = !this.editor.skinHeritageOverridden;
			if (!this.editor.skinHeritageOverridden) syncInheritedSkinHeritage(this.editor);
		},
		isHeritageSlotEditable(slot: HeritageSlot) {
			return !isSkinHeritageSlot(slot) || this.editor.skinHeritageOverridden;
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
			return this.editor.heritageSlots.filter(
				(slot) => slot.optional && (this.editor.skinHeritageOverridden || !isSkinHeritageSlot(slot.id)),
			);
		},
		activeHeritageLabel() {
			return this.editor.heritageSlots.find((slot) => slot.id === this.editor.activeHeritageSlot)?.label ?? '';
		},
		openHeritagePicker(slot: HeritageSlot) {
			if (isSkinHeritageSlot(slot) && !this.editor.skinHeritageOverridden) return;
			const selectedOption = allHeritageOptions.find((option) => option.key === this.editor.heritageSelections[slot]);
			if (selectedOption) this.editor.activeHeritageGender = selectedOption.type === 'mother' ? 'female' : 'male';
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
			if (isSkinHeritageSlot(slot) && !this.editor.skinHeritageOverridden) return;
			const heritageSlot = this.editor.heritageSlots.find((item) => item.id === slot);
			const option = allHeritageOptions.find((item) => item.key === value);
			if (!heritageSlot || !option) return;
			this.editor.heritageSelections[slot] = option.key;
			this.editor.headBlend[heritageSlot.key] = option.id;
			if (!this.editor.skinHeritageOverridden) syncInheritedSkinHeritage(this.editor, slot);
			this.editor.heritagePickerOpen = false;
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
			void sendClientCamera(deltaX * 0.35, 0, -deltaY * 0.25).catch(() => undefined);
		},
		zoomCamera(event: WheelEvent) {
			const direction = event.deltaY > 0 ? 0.18 : -0.18;
			void sendClientCamera(0, direction).catch(() => undefined);
		},
		stopCameraDrag() {
			this.editor.cameraDragging = false;
		},
		async saveDraft() {
			await saveDraft(this.editor);
		},
		async retryPreview() {
			this.editor.previewStatus = 'loading';
			this.editor.previewMessage = 'Повторно готуємо модель персонажа та камеру…';
			await sendServerRequest('character.getSelection');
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
