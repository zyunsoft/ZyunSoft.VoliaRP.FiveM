import Alpine from 'alpinejs';
import starterOutfitCatalog from '../../../../txData/server/resources/volia/shared/player/starter-outfits.json';

import template from './character-creation.njk?template';
import eyeColorSprite from '../../images/mp_eye_colour.webp';
import { getAppearancePreview, type AppearancePreviewFrame } from './appearance-previews';
import { heritageGroups, heritageOptions, type HeritageOption } from './heritage-catalog';
import { heritageBlends, linkedHeritageFields, type HeritageBlend } from './heritage-blend';
import type { UiModule, UiModuleContext } from '../../core/ui-module';

interface CharacterCreationPayload {
	character?: Record<string, unknown>;
	characterId?: string;
	mode?: 'create' | 'edit';
}

interface AppearanceCatalogOption {
	value: string;
	label: string;
	collection?: string;
	legacyValue?: string;
	aliases?: string[];
	isDefault?: boolean;
}

type AppearanceColorPalette = 'hair' | 'makeup' | 'eyes';

interface AppearanceColorOption {
	value: number;
	red: number;
	green: number;
	blue: number;
}

interface AppearanceEyeColorOption {
	value: number;
	spriteIndex: number;
}

type AppearanceColorSample = AppearanceColorOption | AppearanceEyeColorOption;

const eyeColors: AppearanceEyeColorOption[] = Array.from({ length: 32 }, (_, value) => ({ value, spriteIndex: value }));
const defaultCharacterNames: Record<number, { firstName: string; lastName: string }> = {
	1: { firstName: 'Тарас', lastName: 'Шевченко' },
	2: { firstName: 'Леся', lastName: 'Українка' },
};

interface AppearanceColorPicker {
	field: string;
	label: string;
	palette: AppearanceColorPalette;
}

interface AppearanceControl {
	field: string;
	label: string;
	shortLabel?: string;
	min: number;
	max: number;
	step: number;
	catalog?: string;
	colorPalette?: AppearanceColorPalette;
	colorField?: string;
	heritage?: boolean;
	section?: string;
	maleOnly?: boolean;
	defaultValue?: number;
	opacityField?: string;
}

interface AppearanceStyleGroup {
	variant: AppearanceControl;
	colors: AppearanceControl[];
	intensity?: AppearanceControl;
}

interface AppearanceSection {
	id: string;
	label: string;
	controls: AppearanceControl[];
	styleGroup?: AppearanceStyleGroup;
}

interface AppearanceCategory {
	id: string;
	layout?: 'styles';
	cameraFocus: 'face' | 'torso';
	label: string;
	icon: string;
	controls: AppearanceControl[];
}

const catalogControl = (field: string, label: string, catalog: string): AppearanceControl => ({
	field,
	label,
	min: 0,
	max: 0,
	step: 1,
	catalog,
});

const colorLayerControls = (
	prefix: string,
	label: string,
	catalog: string,
	section = label,
	maleOnly = false,
	colorPalette: AppearanceColorPalette = 'hair',
): AppearanceControl[] => [
	{ ...catalogControl(`${prefix}Code`, 'Форма', catalog), section, maleOnly, opacityField: `${prefix}Opacity` },
	{
		field: `${prefix}ColorCode`,
		label: 'Колір',
		min: 0,
		max: 63,
		step: 1,
		colorPalette,
		section,
		maleOnly,
	},
	{ field: `${prefix}Opacity`, label: 'Насиченість', min: 0, max: 1, step: 0.01, maleOnly, section, defaultValue: 1 },
];

const faceFeatureControls: AppearanceControl[] = [
	{ field: 'appearanceEyebrowHeight', label: 'Висота надбрів’я', min: -1, max: 1, step: 0.01, section: 'Надбрів’я' },
	{ field: 'appearanceEyebrowDepth', label: 'Глибина надбрів’я', min: -1, max: 1, step: 0.01, section: 'Надбрів’я' },
	{ field: 'appearanceEyes', label: 'Форма очей', min: -1, max: 1, step: 0.01, section: 'Очі', colorField: 'appearanceEyeColorCode' },
	{ field: 'appearanceEyeColorCode', label: 'Колір очей', min: 0, max: 31, step: 1, colorPalette: 'eyes', section: 'Очі' },
	{ field: 'appearanceNoseWidth', label: 'Ширина носа', min: -1, max: 1, step: 0.01, section: 'Ніс' },
	{ field: 'appearanceNosePeakHeight', label: 'Висота кінчика носа', min: -1, max: 1, step: 0.01, section: 'Ніс' },
	{ field: 'appearanceNosePeakLength', label: 'Довжина носа', min: -1, max: 1, step: 0.01, section: 'Ніс' },
	{ field: 'appearanceNoseBoneHeight', label: 'Висота перенісся', min: -1, max: 1, step: 0.01, section: 'Ніс' },
	{ field: 'appearanceNosePeakLowering', label: 'Опущення кінчика носа', min: -1, max: 1, step: 0.01, section: 'Ніс' },
	{ field: 'appearanceNoseBoneTwist', label: 'Поворот перенісся', min: -1, max: 1, step: 0.01, section: 'Ніс' },
	{ field: 'appearanceCheekboneHeight', label: 'Висота вилиць', min: -1, max: 1, step: 0.01, section: 'Щоки та вилиці' },
	{ field: 'appearanceCheekboneWidth', label: 'Ширина вилиць', min: -1, max: 1, step: 0.01, section: 'Щоки та вилиці' },
	{ field: 'appearanceCheeksWidth', label: 'Ширина щік', min: -1, max: 1, step: 0.01, section: 'Щоки та вилиці' },
	{ field: 'appearanceLips', label: 'Форма губ', min: -1, max: 1, step: 0.01, section: 'Губи' },
	{ field: 'appearanceJawWidth', label: 'Ширина щелепи', min: -1, max: 1, step: 0.01, section: 'Щелепа' },
	{ field: 'appearanceJawHeight', label: 'Висота щелепи', min: -1, max: 1, step: 0.01, section: 'Щелепа' },
	{ field: 'appearanceChinLength', label: 'Довжина підборіддя', min: -1, max: 1, step: 0.01, section: 'Підборіддя' },
	{ field: 'appearanceChinPosition', label: 'Положення підборіддя', min: -1, max: 1, step: 0.01, section: 'Підборіддя' },
	{ field: 'appearanceChinWidth', label: 'Ширина підборіддя', min: -1, max: 1, step: 0.01, section: 'Підборіддя' },
	{ field: 'appearanceChinShape', label: 'Форма підборіддя', min: -1, max: 1, step: 0.01, section: 'Підборіддя' },
	{ field: 'appearanceNeckThickness', label: 'Товщина шиї', min: -1, max: 1, step: 0.01, section: 'Шия' },
];

const categories: AppearanceCategory[] = [
	{
		id: 'heritage',
		cameraFocus: 'face',
		label: 'Спадковість',
		icon: 'lucide:users-round',
		controls: [
			{ field: 'appearanceHeadShapeFirstId', label: 'Перший предок', min: 0, max: 45, step: 1, section: 'Форма обличчя', heritage: true },
			{ field: 'appearanceHeadShapeSecondId', label: 'Другий предок', min: 0, max: 45, step: 1, heritage: true, section: 'Форма обличчя' },
			{ field: 'appearanceHeadShapeThirdId', label: 'Третій предок', min: 0, max: 45, step: 1, heritage: true, section: 'Форма обличчя' },
			{ field: 'appearanceHeadShapeMix', label: 'Баланс рис', min: 0, max: 1, step: 0.01, defaultValue: 0.5, section: 'Форма обличчя' },
			{ field: 'appearanceHeadSkinFirstId', label: 'Перший предок', min: 0, max: 45, step: 1, section: 'Тон шкіри', heritage: true },
			{ field: 'appearanceHeadSkinSecondId', label: 'Другий предок', min: 0, max: 45, step: 1, heritage: true, section: 'Тон шкіри' },
			{ field: 'appearanceHeadSkinThirdId', label: 'Третій предок', min: 0, max: 45, step: 1, heritage: true, section: 'Тон шкіри' },
			{ field: 'appearanceHeadSkinMix', label: 'Баланс тону', min: 0, max: 1, step: 0.01, defaultValue: 0.5, section: 'Тон шкіри' },
			{ field: 'appearanceHeadThirdMix', label: 'Вплив третього предка', min: 0, max: 1, step: 0.01, section: 'Вплив третього предка' },
		],
	},
	{
		id: 'face',
		layout: 'styles',
		cameraFocus: 'face',
		label: 'Риси обличчя',
		icon: 'lucide:scan-face',
		controls: [
			{
				...catalogControl('appearanceSkinAgeingCode', 'Вікові лінії', 'skinAgeing'),
				section: 'Вікові зміни',
				opacityField: 'appearanceSkinAgeingOpacity',
			},
			{ field: 'appearanceSkinAgeingOpacity', label: 'Виразність', min: 0, max: 1, step: 0.01, section: 'Вікові зміни', defaultValue: 1 },
			...faceFeatureControls,
		],
	},
	{
		id: 'grooming',
		layout: 'styles',
		cameraFocus: 'face',
		label: 'Рослинність',
		icon: 'lucide:scissors',
		controls: [
			{ ...catalogControl('appearanceHairCode', 'Зачіска', 'hair'), section: 'Зачіска' },
			{
				field: 'appearanceHairPrimaryColorCode',
				section: 'Зачіска',
				label: 'Основний колір',
				shortLabel: 'Основний',
				min: 0,
				max: 63,
				step: 1,
				colorPalette: 'hair',
			},
			{
				field: 'appearanceHairHighlightColorCode',
				section: 'Зачіска',
				label: 'Колір відблиску',
				shortLabel: 'Відблиск',
				min: 0,
				max: 63,
				step: 1,
				colorPalette: 'hair',
			},
			...colorLayerControls('appearanceEyebrows', 'Брови', 'eyebrows', 'Брови'),
			...colorLayerControls('appearanceBeard', 'Борода', 'beard', 'Борода', true),
			...colorLayerControls('appearanceChestHair', 'Волосся на грудях', 'chestHair', 'Волосся на грудях', true),
		],
	},
	{
		id: 'outfits',
		cameraFocus: 'torso',
		label: 'Стартовий одяг',
		icon: 'lucide:shirt',
		controls: [],
	},
	{
		id: 'identity',
		cameraFocus: 'torso',
		label: 'Особисті дані',
		icon: 'lucide:id-card',
		controls: [],
	},
];

const controlsByField = new Map(categories.flatMap((category) => category.controls).map((control) => [control.field, control]));

interface CameraDragState {
	pointerId: number;
	clientX: number;
	clientY: number;
}

class CharacterCreationController {
	get categories(): AppearanceCategory[] {
		return categories.filter((category) => category.id !== 'outfits' || this.mode === 'create');
	}
	selectedOutfitCode = '';
	get starterOutfits() {
		return starterOutfitCatalog.outfits.filter((outfit) => outfit.gender === this.gender);
	}
	get selectedOutfit() {
		return this.starterOutfits.find((outfit) => outfit.code === this.selectedOutfitCode) ?? this.starterOutfits[0]!;
	}
	selectOutfit(code: string): void {
		if (this.finishing || !this.starterOutfits.some((outfit) => outfit.code === code)) return;
		this.selectedOutfitCode = code;
		this.previewOutfit();
	}
	previewOutfit(frame = false): void {
		if (frame && this.activeCategoryId === 'outfits') this.activeCameraFocus = 'torso';
		void postNui('character-creation-outfit-preview', {
			visible: this.activeCategoryId === 'outfits' || this.activeCategoryId === 'identity',
			code: this.selectedOutfit.code,
			useEquipped: this.mode === 'edit',
			frame: frame && this.activeCategoryId === 'outfits',
		});
	}
	onCategoryChanged(): void {
		if (this.activeCategoryId === 'outfits') {
			this.previewOutfit(true);
			return;
		}
		this.focusCamera(this.activeCategory.cameraFocus);
		this.previewOutfit();
	}
	activeCategoryId = categories[0]!.id;
	collapsedSections: Record<string, boolean> = {};
	activeCameraFocus: 'face' | 'torso' = 'face';
	focusedSliderField: string | null = null;
	finishing = false;
	identitySubmitted = false;
	identitySaveError = '';
	hoveredPickerOption: string | null = null;
	gender = 1;
	firstName = '';
	lastName = '';
	dateOfBirth = '';
	dateOfBirthInput = '';
	firstNameTouched = false;
	lastNameTouched = false;
	dateOfBirthTouched = false;
	mode: 'create' | 'edit' = 'create';
	appearance: Record<string, number | string> = {};
	catalogs: Record<string, AppearanceCatalogOption[]> = {};
	colorPalettes: Record<AppearanceColorPalette, AppearanceColorSample[]> = { hair: [], makeup: [], eyes: eyeColors };
	stylePickerControl: AppearanceControl | null = null;
	private colorPickerPalette: AppearanceColorPalette = 'eyes';
	private pickerOpener: HTMLElement | null = null;
	private picker: { kind: 'color'; color: AppearanceColorPicker } | { kind: 'style' | 'heritage'; control: AppearanceControl } | null =
		null;

	get activeColorPicker(): AppearanceColorPicker | null {
		return this.picker?.kind === 'color' ? this.picker.color : null;
	}
	get activeStylePicker(): AppearanceControl | null {
		return this.picker?.kind === 'style' ? this.picker.control : null;
	}
	get activeHeritagePicker(): AppearanceControl | null {
		return this.picker?.kind === 'heritage' ? this.picker.control : null;
	}
	readonly heritageGroups = heritageGroups;
	activeHeritageGroupId = heritageGroups[0]!.id;
	readonly heritageBlends = heritageBlends;
	activeHeritageBlendId: HeritageBlend['id'] = 'shape';
	skinHeritageOverride = false;
	thirdAncestorEnabled = false;
	private catalogRequestId = 0;
	private cameraDrag: CameraDragState | null = null;
	private pendingOrbitDelta = 0;
	private pendingOrbitVerticalDelta = 0;
	private orbitFrame: number | null = null;
	private readonly pendingAppearanceValues = new Map<string, number | string>();
	private appearanceFlushTimer: ReturnType<typeof setTimeout> | null = null;

	constructor(private readonly context: UiModuleContext) {}

	get activeCategory(): AppearanceCategory {
		return this.categories.find((category) => category.id === this.activeCategoryId) ?? this.categories[0]!;
	}

	get defaultFirstName(): string {
		return defaultCharacterNames[this.gender]!.firstName;
	}

	get defaultLastName(): string {
		return defaultCharacterNames[this.gender]!.lastName;
	}

	get maximumDateOfBirth(): string {
		return new Date().toISOString().slice(0, 10);
	}

	private dateYearsAgo(years: number): string {
		const [year, month, day] = this.maximumDateOfBirth.split('-').map(Number);
		const targetYear = year! - years;
		const targetDay = Math.min(day!, new Date(Date.UTC(targetYear, month!, 0)).getUTCDate());
		return new Date(Date.UTC(targetYear, month! - 1, targetDay)).toISOString().slice(0, 10);
	}

	get minimumDateOfBirth(): string {
		return this.dateYearsAgo(100);
	}

	private get defaultDateOfBirth(): string {
		return this.dateYearsAgo(25);
	}

	private setDateOfBirth(value: string): void {
		const [year, month, day] = value.split('-').map(Number);
		this.dateOfBirth = value;
		this.dateOfBirthInput = `${String(day!).padStart(2, '0')}.${String(month!).padStart(2, '0')}.${String(year!).padStart(4, '0')}`;
	}

	onDateOfBirthInput(value: string): void {
		this.dateOfBirthInput = value;
		const match = /^(\d{2})\.(\d{2})\.(\d{4})$/u.exec(value);
		this.dateOfBirth = match === null ? '' : `${match[3]}-${match[2]}-${match[1]}`;
		this.dateOfBirthTouched = true;
		this.identitySaveError = '';
	}

	positionCategoryTooltip(event: PointerEvent): void {
		const trigger = event.currentTarget;
		if (!(trigger instanceof HTMLElement)) return;
		const tooltip = trigger.querySelector<HTMLElement>('[data-category-tooltip]');
		if (tooltip === null) return;
		const bounds = trigger.getBoundingClientRect();
		const isCompact = window.matchMedia('(max-width: 600px)').matches;
		tooltip.style.left = `${isCompact ? bounds.left + bounds.width / 2 : bounds.right + 12}px`;
		tooltip.style.top = `${isCompact ? bounds.bottom + 8 : bounds.top + bounds.height / 2}px`;
	}

	get activeSections(): AppearanceSection[] {
		return this.sectionsFor(this.activeCategory);
	}

	sectionsFor(category: AppearanceCategory): AppearanceSection[] {
		const sections: AppearanceSection[] = [];
		for (const control of category.controls) {
			if (!control.section || (control.maleOnly && this.gender !== 1)) continue;
			let section = sections.find((item) => item.label === control.section);
			if (section === undefined) {
				section = { id: control.field, label: control.section, controls: [] };
				sections.push(section);
			}
			section.controls.push(control);
		}
		for (const item of sections) {
			const pairedFields = new Set(item.controls.map((control) => control.colorField).filter(Boolean));
			item.controls = item.controls.filter((control) => !pairedFields.has(control.field));
		}
		if (category.layout === 'styles') {
			for (const item of sections) {
				const variant = item.controls.find((control) => control.catalog !== undefined);
				if (variant !== undefined) {
					item.styleGroup = {
						variant,
						colors: item.controls.filter((control) => control.colorPalette !== undefined),
						intensity: item.controls.find((control) => control.field === variant.opacityField),
					};
				}
			}
		}
		return sections.filter((item) => item.controls.length > 0);
	}

	toggleSection(id: string): void {
		this.collapsedSections[id] = !this.collapsedSections[id];
	}

	resetSlider(field: string): void {
		const control = this.findControl(field);
		if (control === undefined || control.catalog !== undefined) return;
		const defaultValue = control.defaultValue ?? 0;
		this.setValue(field, String(defaultValue));
	}

	stepSlider(field: string, direction: -1 | 1): void {
		const control = this.findControl(field);
		if (control === undefined || control.catalog !== undefined) return;
		const value = Number(this.appearance[field] ?? control.defaultValue ?? 0);
		this.setValue(field, String(value + direction * control.step));
	}

	focusSlider(field: string): void {
		this.focusedSliderField = field;
	}

	blurSlider(field: string): void {
		if (this.focusedSliderField === field) this.focusedSliderField = null;
	}

	get activeColorOptions(): AppearanceColorSample[] {
		return this.colorPalettes[this.colorPickerPalette];
	}

	applyState(payload: CharacterCreationPayload): void {
		this.closePicker(false);
		this.clearPendingChanges();
		const previousCategoryId = this.activeCategoryId;
		const character = payload.character ?? {};
		this.mode = payload.mode === 'edit' ? 'edit' : 'create';
		const gender = character.gender === 2 ? 2 : 1;
		if (gender !== this.gender) this.selectedOutfitCode = '';
		if (this.mode === 'create' && gender !== this.gender) {
			this.identitySubmitted = false;
			this.identitySaveError = '';
			this.firstNameTouched = false;
			this.lastNameTouched = false;
		}
		const hasDefaultName =
			this.mode === 'create' &&
			character.firstName === defaultCharacterNames[gender]!.firstName &&
			character.lastName === defaultCharacterNames[gender]!.lastName;
		if (!this.firstNameTouched) {
			this.firstName = hasDefaultName ? '' : typeof character.firstName === 'string' ? character.firstName : '';
		}
		if (!this.lastNameTouched) {
			this.lastName = hasDefaultName ? '' : typeof character.lastName === 'string' ? character.lastName : '';
		}
		if (!this.dateOfBirthTouched) {
			this.setDateOfBirth(typeof character.dateOfBirth === 'string' ? character.dateOfBirth : this.defaultDateOfBirth);
		}
		if (gender !== this.gender) this.catalogs = {};
		this.gender = gender;
		const values: Record<string, number | string> = {};
		for (const category of this.categories) {
			for (const control of category.controls) {
				const value = character[control.field];
				if (control.catalog !== undefined) {
					values[control.field] = typeof value === 'string' ? value : control.catalog === 'hair' ? 'base' : 'native:255';
				} else {
					values[control.field] = typeof value === 'number' && Number.isFinite(value) ? value : (control.defaultValue ?? 0);
				}
			}
		}
		for (const [shape, skin] of Object.entries(linkedHeritageFields)) {
			if (character[skin] === undefined || character[skin] === null) values[skin] = values[shape] ?? 0;
		}
		this.appearance = values;
		this.skinHeritageOverride = Object.entries(linkedHeritageFields).some(([shape, skin]) => values[shape] !== values[skin]);
		this.thirdAncestorEnabled = Number(values.appearanceHeadThirdMix ?? 0) > 0;
		this.loadCatalogs();
		this.activeCategoryId = this.categories.some((category) => category.id === previousCategoryId)
			? previousCategoryId
			: this.categories[0]!.id;
	}

	catalogOptions(control: AppearanceControl): AppearanceCatalogOption[] {
		if (control.catalog === undefined) return [];
		return this.catalogs[control.catalog] ?? [];
	}

	get activeStyleOptions(): AppearanceCatalogOption[] {
		return this.stylePickerControl === null ? [] : this.catalogOptions(this.stylePickerControl);
	}

	catalogLabel(control: AppearanceControl): string {
		return this.catalogOptions(control).find((option) => option.value === this.catalogValue(control.field))?.label ?? 'Обрати варіант';
	}

	styleNumber(control: AppearanceControl, value: string): number | string {
		const index = this.catalogOptions(control).findIndex((option) => option.value === value);
		return index < 0 ? '—' : index + 1;
	}

	stepStyle(control: AppearanceControl, direction: -1 | 1): void {
		if (control.catalog === undefined) return;
		const options = this.catalogOptions(control);
		if (options.length < 2) return;

		const currentIndex = options.findIndex((option) => option.value === this.catalogValue(control.field));
		const nextIndex =
			currentIndex < 0 ? (direction === 1 ? 0 : options.length - 1) : (currentIndex + direction + options.length) % options.length;
		this.setCatalogValue(control.field, options[nextIndex]!.value);
	}

	styleIcon(control: AppearanceControl): string {
		const icons: Record<string, string> = {
			hair: 'lucide:scissors',
			eyebrows: 'lucide:eye',
			beard: 'lucide:user-round',
			chestHair: 'lucide:shirt',
			skinAgeing: 'lucide:clock',
		};
		return icons[control.catalog ?? ''] ?? 'lucide:user-round';
	}

	stylePreview(control: AppearanceControl, value: string): AppearancePreviewFrame | null {
		return control.catalog === undefined ? null : getAppearancePreview(this.gender === 2 ? 2 : 1, control.catalog, value);
	}

	openStylePicker(control: AppearanceControl): void {
		if (control.catalog === undefined || this.catalogOptions(control).length === 0) return;
		this.beginPicker();
		this.stylePickerControl = control;
		this.picker = { kind: 'style', control };
		this.focusPickerSelection('style');
	}

	selectStyle(value: string): void {
		if (this.activeStylePicker === null || !this.activeStyleOptions.some((option) => option.value === value)) return;
		this.setCatalogValue(this.activeStylePicker.field, value);
		this.closePicker();
	}

	selectedStyle(value: string): boolean {
		return this.activeStylePicker !== null && this.catalogValue(this.activeStylePicker.field) === value;
	}

	setPickerHover(key: string): void {
		this.hoveredPickerOption = key;
	}

	clearPickerHover(key: string): void {
		if (this.hoveredPickerOption === key) this.hoveredPickerOption = null;
	}

	catalogValue(field: string): string {
		const value = this.appearance[field];
		return typeof value === 'string' ? value : 'native:255';
	}

	colorSwatchStyle(field: string): string {
		const control = this.findControl(field);
		if (control?.colorPalette === undefined) return '';
		const value = Number(this.appearance[field] ?? 0);
		const color = this.colorPalettes[control.colorPalette].find((option) => option.value === value);
		return color === undefined ? '' : this.colorStyle(color);
	}

	stepColor(field: string, direction: -1 | 1): void {
		const control = this.findControl(field);
		if (control?.colorPalette === undefined) return;
		const colors = this.colorPalettes[control.colorPalette];
		if (colors.length < 2) return;

		const currentIndex = colors.findIndex((color) => color.value === Number(this.appearance[field] ?? 0));
		const nextIndex =
			currentIndex < 0 ? (direction === 1 ? 0 : colors.length - 1) : (currentIndex + direction + colors.length) % colors.length;
		this.setValue(field, String(colors[nextIndex]!.value));
	}

	colorNumber(field: string): number {
		const value = Number(this.appearance[field] ?? 0);
		return Number.isInteger(value) ? value + 1 : 1;
	}

	setSkinHeritageOverride(enabled: boolean): void {
		this.skinHeritageOverride = enabled;
		if (!enabled) {
			for (const [shape, skin] of Object.entries(linkedHeritageFields)) {
				this.queueAppearanceValues({ [skin]: this.appearance[shape] ?? 0 });
			}
		}
	}

	get canEditThirdInfluence(): boolean {
		return this.activeHeritageBlendId === 'shape';
	}

	setThirdAncestorEnabled(enabled: boolean): void {
		if (!this.canEditThirdInfluence) return;
		this.thirdAncestorEnabled = enabled;
		this.setValue('appearanceHeadThirdMix', enabled ? '0.2' : '0');
	}

	heritageShare(blend: HeritageBlend, ancestor: 'first' | 'second' | 'third'): number {
		const third = Math.round(Number(this.appearance.appearanceHeadThirdMix ?? 0) * 100);
		const mix = Number(this.appearance[blend.mixField] ?? 0);
		const first = Math.round((100 - third) * (1 - mix));
		return ancestor === 'first' ? first : ancestor === 'second' ? 100 - third - first : third;
	}

	openHeritageFieldPicker(field: string): void {
		const control = this.findControl(field);
		if (control !== undefined) {
			const blend = this.heritageBlends.find((item) => [item.firstField, item.secondField, item.thirdField].includes(field));
			this.openHeritagePicker({ ...control, label: blend ? `${control.label} · ${blend.label.toLocaleLowerCase('uk')}` : control.label });
		}
	}

	heritageOption(field: string): HeritageOption {
		const value = Number(this.appearance[field] ?? 0);
		return heritageOptions.find((option) => option.value === value) ?? heritageOptions[0]!;
	}

	openHeritagePicker(control: AppearanceControl): void {
		if (!control.heritage) return;
		this.beginPicker();
		const selected = this.heritageOption(control.field);
		this.activeHeritageGroupId = this.heritageGroups.find((group) => group.options.some((option) => option.value === selected.value))!.id;
		this.picker = { kind: 'heritage', control };
		this.focusPickerSelection('heritage');
	}

	selectHeritage(value: number): void {
		if (this.activeHeritagePicker === null || !heritageOptions.some((option) => option.value === value)) return;
		this.setValue(this.activeHeritagePicker.field, String(value));
		this.closePicker();
	}

	selectedHeritage(value: number): boolean {
		return this.activeHeritagePicker !== null && Number(this.appearance[this.activeHeritagePicker.field] ?? 0) === value;
	}

	closePicker(restoreFocus = true): void {
		const opener = this.pickerOpener;
		this.pickerOpener = null;
		this.hoveredPickerOption = null;
		if (typeof document !== 'undefined') {
			const focused = document.activeElement;
			if (focused instanceof HTMLElement && focused.closest('[role="dialog"]')) focused.blur();
		}
		this.picker = null;
		if (restoreFocus && opener?.isConnected) {
			void Alpine.nextTick(() => {
				if (this.picker === null && opener.isConnected) opener.focus({ preventScroll: true });
			});
		}
	}

	openFieldColorPicker(field: string): void {
		const control = this.findControl(field);
		if (control !== undefined) this.openColorPicker(control);
	}

	openColorPicker(control: AppearanceControl): void {
		if (control.colorPalette === undefined || this.colorPalettes[control.colorPalette].length === 0) return;
		this.beginPicker();
		this.colorPickerPalette = control.colorPalette;
		this.picker = {
			kind: 'color',
			color: {
				field: control.field,
				label: control.label,
				palette: control.colorPalette,
			},
		};
		this.focusPickerSelection('color');
	}

	closePickerFromBackdrop(event: MouseEvent): void {
		if (event.target === event.currentTarget) this.closePicker();
	}

	selectColor(value: number): void {
		const picker = this.activeColorPicker;
		if (picker === null || !this.colorPalettes[picker.palette].some((option) => option.value === value)) return;
		this.setValue(picker.field, String(value));
		this.closePicker();
	}

	selectedColor(value: number): boolean {
		return this.activeColorPicker !== null && Number(this.appearance[this.activeColorPicker.field] ?? 0) === value;
	}

	colorStyle(color: AppearanceColorSample): string {
		if ('spriteIndex' in color) {
			const column = color.spriteIndex % 8;
			const row = Math.floor(color.spriteIndex / 8);
			return `background-image: url("${eyeColorSprite}"); background-size: 800% 400%; background-position: ${(column / 7) * 100}% ${(row / 3) * 100}%; background-repeat: no-repeat;`;
		}
		return `background-color: ${this.rgbColor(color)};`;
	}

	setCatalogValue(field: string, rawValue: string): void {
		const control = this.findControl(field);
		if (
			control === undefined ||
			(control.maleOnly && this.gender !== 1) ||
			!this.catalogOptions(control).some((option) => option.value === rawValue)
		)
			return;
		const values: Record<string, number | string> = { [field]: rawValue };
		if (rawValue !== 'native:255' && control.opacityField && !this.appearance[control.opacityField]) values[control.opacityField] = 1;
		this.queueAppearanceValues(values);
	}

	setValue(field: string, rawValue: string): void {
		if (field === 'appearanceHeadThirdMix' && !this.canEditThirdInfluence) return;
		if (!this.skinHeritageOverride && Object.values(linkedHeritageFields).includes(field)) return;
		const control = this.findControl(field);
		const value = Number(rawValue);
		if (control === undefined || control.catalog || (control.maleOnly && this.gender !== 1) || !Number.isFinite(value)) return;
		const clamped = Math.max(control.min, Math.min(control.max, value));
		const normalizedValue = Number((control.min + Math.round((clamped - control.min) / control.step) * control.step).toFixed(6));
		const values: Record<string, number | string> = { [field]: normalizedValue };
		const linkedSkinField = linkedHeritageFields[field];
		if (!this.skinHeritageOverride && linkedSkinField !== undefined) values[linkedSkinField] = normalizedValue;
		this.queueAppearanceValues(values);
	}

	private queueAppearanceValues(values: Record<string, number | string>): void {
		for (const [field, value] of Object.entries(values)) {
			this.appearance[field] = value;
			this.pendingAppearanceValues.set(field, value);
		}
		this.scheduleAppearanceFlush();
	}

	private clearPendingChanges(): void {
		if (this.appearanceFlushTimer !== null) clearTimeout(this.appearanceFlushTimer);
		this.appearanceFlushTimer = null;
		this.pendingAppearanceValues.clear();
		if (this.orbitFrame !== null) cancelAnimationFrame(this.orbitFrame);
		this.orbitFrame = null;
		this.pendingOrbitDelta = 0;
		this.pendingOrbitVerticalDelta = 0;
		this.cameraDrag = null;
	}

	private scheduleAppearanceFlush(): void {
		if (this.appearanceFlushTimer !== null) return;
		this.appearanceFlushTimer = setTimeout(() => {
			void this.flushAppearanceChanges();
		}, 50);
	}

	private async flushAppearanceChanges(): Promise<void> {
		if (this.appearanceFlushTimer !== null) clearTimeout(this.appearanceFlushTimer);
		this.appearanceFlushTimer = null;
		if (this.pendingAppearanceValues.size === 0) return;
		const values = Object.fromEntries(this.pendingAppearanceValues);
		this.pendingAppearanceValues.clear();
		await postNui('character-creation-appearance-preview', { values });
	}

	private loadCatalogs(): void {
		if (typeof GetParentResourceName !== 'function') return;
		const requestId = ++this.catalogRequestId;
		void fetch(`https://${GetParentResourceName()}/character-creation-catalogs`, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify({ gender: this.gender }),
		})
			.then((response) => {
				if (!response.ok) throw new Error('Catalog request failed');
				return response.json() as Promise<Record<string, unknown>>;
			})
			.then((response) => {
				if (requestId !== this.catalogRequestId) return;
				const colorPalettes = response.colorPalettes;
				if (typeof colorPalettes === 'object' && colorPalettes !== null) {
					const palettes = colorPalettes as Record<string, unknown>;
					this.colorPalettes = {
						hair: this.parseColorOptions(palettes.hair),
						makeup: this.parseColorOptions(palettes.makeup),
						eyes: eyeColors,
					};
				}
				const catalogs: Record<string, AppearanceCatalogOption[]> = {};
				for (const [key, entries] of Object.entries(response)) {
					if (key === 'colorPalettes') continue;
					if (!Array.isArray(entries) || entries.length > 4096) continue;
					catalogs[key] = entries.filter((entry: unknown): entry is AppearanceCatalogOption => {
						if (typeof entry !== 'object' || entry === null) return false;
						const option = entry as Partial<AppearanceCatalogOption>;
						return (
							typeof option.value === 'string' &&
							typeof option.label === 'string' &&
							(option.aliases === undefined ||
								(Array.isArray(option.aliases) && option.aliases.every((alias) => typeof alias === 'string')))
						);
					});
				}
				this.catalogs = catalogs;
				for (const category of this.categories) {
					for (const control of category.controls) {
						if (control.catalog === undefined) continue;
						const current = this.appearance[control.field];
						const entry = catalogs[control.catalog]?.find(
							(option) =>
								option.legacyValue === current ||
								(typeof current === 'string' && option.aliases?.includes(current)) ||
								(control.catalog === 'hair' && current === 'base' && option.isDefault === true),
						);
						if (entry !== undefined) this.appearance[control.field] = entry.value;
					}
				}
			})
			.catch((error: unknown) => console.error('Не вдалося завантажити каталоги зовнішності.', error));
	}

	private parseColorOptions(value: unknown): AppearanceColorOption[] {
		if (!Array.isArray(value) || value.length > 64) return [];
		return value.filter((entry: unknown): entry is AppearanceColorOption => {
			if (typeof entry !== 'object' || entry === null) return false;
			const color = entry as Partial<AppearanceColorOption>;
			return (
				Number.isInteger(color.value) &&
				(color.value as number) >= 0 &&
				(color.value as number) < 64 &&
				Number.isInteger(color.red) &&
				(color.red as number) >= 0 &&
				(color.red as number) <= 255 &&
				Number.isInteger(color.green) &&
				(color.green as number) >= 0 &&
				(color.green as number) <= 255 &&
				Number.isInteger(color.blue) &&
				(color.blue as number) >= 0 &&
				(color.blue as number) <= 255
			);
		});
	}

	private rgbColor(color: AppearanceColorOption): string {
		return `rgb(${color.red} ${color.green} ${color.blue})`;
	}

	private findControl(field: string): AppearanceControl | undefined {
		return controlsByField.get(field);
	}

	destroy(): void {
		++this.catalogRequestId;
		this.closePicker(false);
		this.clearPendingChanges();
	}

	private beginPicker(): void {
		const focused = typeof document === 'undefined' ? null : document.activeElement;
		const opener = focused instanceof HTMLElement && focused.closest('[role="dialog"]') === null ? focused : this.pickerOpener;
		this.closePicker(false);
		this.pickerOpener = opener;
	}

	private focusPickerSelection(kind: 'color' | 'heritage' | 'style'): void {
		void Alpine.nextTick(() => {
			if (this.picker?.kind !== kind) return;
			const dialog = document.querySelector<HTMLElement>(`[data-appearance-picker="${kind}"]`);
			const target =
				dialog?.querySelector<HTMLButtonElement>('[data-picker-option][aria-pressed="true"]:not(:disabled)') ??
				dialog?.querySelector<HTMLButtonElement>('[data-picker-option]:not(:disabled)');
			if (target === null || target === undefined) return;
			target.focus({ preventScroll: true });
			target.scrollIntoView({ block: 'nearest' });
		});
	}

	trapPickerFocus(event: KeyboardEvent): void {
		if (event.key !== 'Tab' || this.picker === null) return;

		const dialog = document.querySelector<HTMLElement>(`[data-appearance-picker="${this.picker.kind}"]`);
		if (dialog === null) return;

		const focusableElements = Array.from(
			dialog.querySelectorAll<HTMLElement>(
				'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]',
			),
		).filter(
			(element) =>
				element.tabIndex >= 0 && element.getClientRects().length > 0 && element.closest('[hidden], [inert], [aria-hidden="true"]') === null,
		);

		if (focusableElements.length === 0) {
			event.preventDefault();
			dialog.tabIndex = -1;
			dialog.focus({ preventScroll: true });
			return;
		}

		const first = focusableElements[0]!;
		const last = focusableElements[focusableElements.length - 1]!;
		const active = document.activeElement;
		if (event.shiftKey && (active === first || !dialog.contains(active))) {
			event.preventDefault();
			last.focus({ preventScroll: true });
		} else if (!event.shiftKey && (active === last || !dialog.contains(active))) {
			event.preventDefault();
			first.focus({ preventScroll: true });
		}
	}

	focusCamera(focus: 'face' | 'torso'): void {
		this.activeCameraFocus = focus;
		postNui('character-creation-camera-focus', { focus });
	}

	navigateCameraWithKey(
		event: KeyboardEvent,
		action: 'left' | 'right' | 'up' | 'down' | 'zoom-in' | 'zoom-out' | 'toggle-focus' | 'reset',
	): boolean {
		const target = event.target;
		if (
			this.picker !== null ||
			(target instanceof HTMLElement &&
				target.closest('[data-camera-control], [data-slider-action]') === null &&
				target.closest('button, input, textarea, select, a, [contenteditable="true"]') !== null)
		) {
			return false;
		}

		if (action === 'toggle-focus') {
			this.focusCamera(this.activeCameraFocus === 'face' ? 'torso' : 'face');
			return true;
		}
		if (action === 'reset') {
			this.activeCameraFocus = 'face';
			postNui('character-creation-camera-reset');
			return true;
		}
		if (action === 'zoom-in' || action === 'zoom-out') {
			postNui('character-creation-camera-zoom', { delta: action === 'zoom-out' ? 1 : -1 });
			return true;
		}

		const movement = {
			left: { deltaX: -20, deltaY: 0 },
			right: { deltaX: 20, deltaY: 0 },
			up: { deltaX: 0, deltaY: -20 },
			down: { deltaX: 0, deltaY: 20 },
		}[action];
		postNui('character-creation-camera-orbit', movement);
		return true;
	}

	startCameraDrag(event: PointerEvent): void {
		if (event.button !== 0) return;
		this.cameraDrag = { pointerId: event.pointerId, clientX: event.clientX, clientY: event.clientY };
		(event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
	}

	moveCamera(event: PointerEvent): void {
		if (this.cameraDrag?.pointerId !== event.pointerId) return;
		const deltaX = event.clientX - this.cameraDrag.clientX;
		const deltaY = event.clientY - this.cameraDrag.clientY;
		this.cameraDrag.clientX = event.clientX;
		this.cameraDrag.clientY = event.clientY;
		if (deltaX === 0 && deltaY === 0) return;
		this.pendingOrbitDelta += deltaX;
		this.pendingOrbitVerticalDelta += deltaY;
		if (this.orbitFrame !== null) return;
		this.orbitFrame = requestAnimationFrame(() => {
			this.orbitFrame = null;
			const pendingDelta = this.pendingOrbitDelta;
			const pendingVerticalDelta = this.pendingOrbitVerticalDelta;
			this.pendingOrbitDelta = 0;
			this.pendingOrbitVerticalDelta = 0;
			if (pendingDelta !== 0 || pendingVerticalDelta !== 0) {
				postNui('character-creation-camera-orbit', { deltaX: pendingDelta, deltaY: pendingVerticalDelta });
			}
		});
	}

	endCameraDrag(event: PointerEvent): void {
		if (this.cameraDrag?.pointerId === event.pointerId) this.cameraDrag = null;
	}

	zoomCamera(event: WheelEvent): void {
		event.preventDefault();
		postNui('character-creation-camera-zoom', { delta: Math.max(-1, Math.min(1, event.deltaY / 100)) });
	}

	async back(): Promise<void> {
		if (this.finishing) return;
		await this.flushAppearanceChanges();
		await postNui('character-creation-back');
	}

	previousStep(): void {
		const index = this.categories.findIndex((category) => category.id === this.activeCategoryId);
		if (index > 0) this.activeCategoryId = this.categories[index - 1]!.id;
	}

	nextStep(): void {
		const index = this.categories.findIndex((category) => category.id === this.activeCategoryId);
		if (index >= 0 && index < this.categories.length - 1) this.activeCategoryId = this.categories[index + 1]!.id;
	}

	navigateStepsWithKey(event: KeyboardEvent, direction: 'previous' | 'next'): boolean {
		const target = event.target;
		if (target instanceof HTMLElement) {
			const focusedCategory =
				target instanceof HTMLInputElement && target.type === 'radio' && target.name === 'character-appearance-category';
			const focusedStepButton = target.closest('[data-step-navigation], [data-slider-action]') !== null;
			if (
				!focusedCategory &&
				!focusedStepButton &&
				target.closest('button, input, textarea, select, a, [contenteditable="true"]') !== null
			) {
				return false;
			}
		}

		const currentIndex = this.categories.findIndex((category) => category.id === this.activeCategoryId);
		const nextIndex = currentIndex + (direction === 'next' ? 1 : -1);
		if (currentIndex < 0 || nextIndex < 0 || nextIndex >= this.categories.length) return false;
		this.activeCategoryId = this.categories[nextIndex]!.id;
		return true;
	}

	get isFinalStep(): boolean {
		return this.activeCategoryId === 'identity';
	}

	private nameError(value: string): string {
		if (!this.identitySubmitted) return '';
		const name = value.trim();
		if (!name) return 'Заповніть це поле.';
		if (name.length > 64) return 'Не більше 64 символів.';
		const ukrainianNamePattern = /^[А-ЩЬЮЯЄІЇҐа-щьюяєіїґ]+(?:['’ʼ-][А-ЩЬЮЯЄІЇҐа-щьюяєіїґ]+)*$/u;
		return ukrainianNamePattern.test(name) ? '' : 'Тільки українські літери. Усередині дозволені апостроф і дефіс.';
	}

	get firstNameError(): string {
		return this.nameError(this.firstName);
	}
	get lastNameError(): string {
		return this.nameError(this.lastName);
	}

	get dateOfBirthError(): string {
		if (!this.identitySubmitted) return '';
		if (!/^\d{4}-\d{2}-\d{2}$/u.test(this.dateOfBirth)) return 'Вкажіть дату народження.';
		const parsedDate = new Date(`${this.dateOfBirth}T00:00:00.000Z`);
		if (Number.isNaN(parsedDate.valueOf()) || parsedDate.toISOString().slice(0, 10) !== this.dateOfBirth) {
			return 'Вкажіть коректну дату народження.';
		}
		if (this.dateOfBirth > this.maximumDateOfBirth) return 'Дата народження не може бути в майбутньому.';
		return this.dateOfBirth < this.minimumDateOfBirth ? 'Вік персонажа не може перевищувати 100 років.' : '';
	}

	async finish(): Promise<void> {
		if (this.finishing) return;
		this.identitySubmitted = true;
		this.identitySaveError = '';
		if (this.firstNameError || this.lastNameError || this.dateOfBirthError) return;
		this.finishing = true;
		try {
			await this.flushAppearanceChanges();
			const response = await postNui('character-creation-complete', {
				firstName: this.firstName.trim(),
				lastName: this.lastName.trim(),
				dateOfBirth: this.dateOfBirth,
				starterOutfitCode: this.mode === 'create' ? this.selectedOutfit.code : undefined,
				values: Object.fromEntries(
					this.categories
						.flatMap((category) => category.controls)
						.filter((control) => !control.maleOnly || this.gender === 1)
						.map((control) => [control.field, this.appearance[control.field]]),
				),
			});
			if (response?.ok !== true) {
				this.identitySaveError = response?.error ?? 'Не вдалося зберегти персонажа. Спробуйте ще раз.';
			}
		} catch {
			this.identitySaveError = 'Не вдалося зберегти персонажа. Спробуйте ще раз.';
		} finally {
			this.finishing = false;
		}
	}
}

const postNui = async (endpoint: string, payload: unknown = {}): Promise<{ ok?: boolean; error?: string } | undefined> => {
	if (typeof GetParentResourceName !== 'function') return;
	return fetch(`https://${GetParentResourceName()}/${endpoint}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(payload),
	})
		.then((response) => response.json() as Promise<{ ok?: boolean; error?: string }>)
		.catch((error: unknown) => {
			console.error(`Не вдалося надіслати NUI-запит ${endpoint}.`, error);
			return { ok: false, error: 'Не вдалося зв’язатися з грою. Спробуйте ще раз.' };
		});
};

export const characterCreationModule: UiModule = {
	id: 'character-creation',
	register(context): void {
		let controller: CharacterCreationController | null = null;
		const createController = (): CharacterCreationController => {
			const instance = Alpine.reactive(new CharacterCreationController(context));
			controller = instance;
			const state = context.screens.current?.data;
			if (state !== undefined) instance.applyState(state as CharacterCreationPayload);
			return instance;
		};
		context.keyboard.subscribe(
			'Escape',
			() => {
				void controller?.back();
			},
			{
				allowInteractiveElement: true,
				when: () => context.screens.current?.id === 'character-creation',
			},
		);
		context.keyboard.subscribe('z', (event) => controller?.navigateStepsWithKey(event, 'previous') ?? false, {
			allowInteractiveElement: true,
			when: () => context.screens.current?.id === 'character-creation',
		});
		context.keyboard.subscribe('x', (event) => controller?.navigateStepsWithKey(event, 'next') ?? false, {
			allowInteractiveElement: true,
			when: () => context.screens.current?.id === 'character-creation',
		});
		for (const [key, action] of [
			['a', 'right'],
			['d', 'left'],
			['w', 'up'],
			['s', 'down'],
			['q', 'zoom-out'],
			['e', 'zoom-in'],
			['r', 'toggle-focus'],
			['t', 'reset'],
		] as const) {
			context.keyboard.subscribe(key, (event) => controller?.navigateCameraWithKey(event, action) ?? false, {
				allowInteractiveElement: true,
				when: () => context.screens.current?.id === 'character-creation',
			});
		}
		context.keyboard.subscribe(
			'Escape',
			() => {
				if (
					controller == null ||
					(controller.activeColorPicker === null && controller.activeHeritagePicker === null && controller.activeStylePicker === null)
				)
					return false;
				controller.closePicker();
			},
			{
				priority: 10,
				allowInteractiveElement: true,
				when: () => context.screens.current?.id === 'character-creation',
			},
		);

		context.screens.register({
			id: 'character-creation',
			template,
			onState: (state) => controller?.applyState(state as CharacterCreationPayload),
			onClose: () => {
				controller?.destroy();
				controller = null;
			},
		});
		Alpine.data('characterCreation', createController);
	},
};

declare function GetParentResourceName(): string;
