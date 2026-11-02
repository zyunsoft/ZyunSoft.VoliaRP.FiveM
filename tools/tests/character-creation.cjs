const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { stripTypeScriptTypes } = require('node:module');
const directory = path.resolve(__dirname, '../../src/UI/screens/character-creation');
const coreDirectory = path.resolve(__dirname, '../../src/UI/core');
const source = (name) =>
	fs
		.readFileSync(path.join(directory, name), 'utf8')
		.replace(/^import .*;\n/gm, '')
		.replace(/^export /gm, '');
const compile = (code) => stripTypeScriptTypes(code, { mode: 'transform' });
for (const file of ['components/style-picker.njk', 'components/heritage-picker.njk']) {
	const template = fs.readFileSync(path.join(directory, file), 'utf8');
	for (const card of template.matchAll(/<button\b[\s\S]*?<\/button>/g)) {
		if (card[0].includes('aria-pressed:border-volia')) {
			assert(card[0].includes('x-on:pointerenter='), `${file} option hover must be tracked explicitly`);
			assert(card[0].includes('x-on:pointerleave='), `${file} option hover must clear on pointer leave`);
		}
	}
}
const pickerStyles = fs.readFileSync(path.join(directory, 'character-creation.css'), 'utf8');
assert.match(
	pickerStyles,
	/\.ui-appearance-picker-option\[aria-pressed='true'\][\s\S]*?border: 2px solid var\(--color-volia\)/,
	'Selected picker options must have a visible accent border',
);
const stylePicker = fs.readFileSync(path.join(directory, 'components/style-picker.njk'), 'utf8');
assert.match(stylePicker, /x-for='option in stylePageOptions\(group\.control\)'/, 'Only the current style-picker page should render cards');
const blend = new Function(compile(source('heritage-blend.ts')) + ';return {heritageBlends, linkedHeritageFields};')();
const cameraControls = new Function(
	compile(fs.readFileSync(path.join(coreDirectory, 'camera-controls.ts'), 'utf8').replace(/^export /gm, '')) + ';return CameraControls;',
)();
const sent = [];
let cancelled = false;
global.nui = { isGame: false };
global.requestAnimationFrame = () => 123;
global.cancelAnimationFrame = (id) => {
	assert.equal(id, 123);
	cancelled = true;
};
const createController = () =>
	new Function(
		'heritageGroups',
		'heritageOptions',
		'heritageBlends',
		'linkedHeritageFields',
		'postNui',
		'starterOutfitCatalog',
		'CameraControls',
		compile(source('character-creation.ts').split('export const characterCreationModule')[0]) +
			';return new CharacterCreationController({notifications: {warning() {}}, confirmations: {confirm: async () => true}, nui: {isGame:false,post:postNui}});',
	)(
		[{ id: 'mothers', options: [] }],
		[],
		blend.heritageBlends,
		blend.linkedHeritageFields,
		(...args) => {
			sent.push(args.slice(0, 2));
			return Promise.resolve({ ok: true });
		},
		JSON.parse(fs.readFileSync('txData/server/resources/volia/shared/player/starter-outfits.json', 'utf8')),
		cameraControls,
	);
let controller = createController();
const delay = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
(async () => {
	global.Alpine = { nextTick() {} };
	global.HTMLElement = class {
		constructor(kind) {
			this.kind = kind;
		}
		closest(selector) {
			if (this.kind === 'slider' && selector.includes('[data-slider-action]')) return this;
			if (
				selector
					.split(',')
					.map((item) => item.trim())
					.includes(this.kind === 'slider' ? 'button' : 'input')
			)
				return this;
			return null;
		}
	};
	global.HTMLInputElement = class extends global.HTMLElement {};
	const sliderActionEvent = { target: new global.HTMLElement('slider') };
	controller.activeCategoryId = controller.categories[0].id;
	assert.equal(controller.navigateStepsWithKey(sliderActionEvent, 'next'), true, 'Slider buttons must allow X navigation');
	assert.equal(controller.navigateStepsWithKey(sliderActionEvent, 'previous'), true, 'Slider buttons must allow Z navigation');
	assert.equal(controller.navigateCameraWithKey(sliderActionEvent, 'toggle-focus'), true, 'Slider buttons must allow camera keys');
	assert.equal(controller.navigateCameraWithKey(sliderActionEvent, 'toggle-focus'), true);
	const textInputEvent = { target: new global.HTMLInputElement('input') };
	assert.equal(controller.navigateStepsWithKey(textInputEvent, 'next'), false, 'Text inputs must retain typed Z/X');
	assert.equal(controller.navigateCameraWithKey(textInputEvent, 'toggle-focus'), false, 'Text inputs must retain typed camera keys');
	sent.length = 0;
	controller.applyState({ character: { gender: 1, firstName: 'Тарас', lastName: 'Шевченко' } });
	assert.equal(controller.firstName, '', 'Default first name should be a placeholder, not an input value');
	assert.equal(controller.lastName, '', 'Default last name should be a placeholder, not an input value');
	assert.equal(controller.appearance.appearanceHeadShapeMix, 0.5, 'New male traits must default to 50/50');
	assert.equal(controller.skinHeritageOverride, false, 'Skin defaults must match the face shape');
	assert.equal(controller.defaultFirstName, 'Тарас');
	assert.equal(controller.defaultLastName, 'Шевченко');
	controller.applyState({ character: { gender: 2, firstName: 'Леся', lastName: 'Українка' } });
	assert.equal(controller.firstName, '', 'Default female first name should be a placeholder');
	assert.equal(controller.lastName, '', 'Default female last name should be a placeholder');
	assert.equal(controller.defaultFirstName, 'Леся');
	assert.equal(controller.defaultLastName, 'Українка');
	controller.firstNameTouched = false;
	controller.firstName = 'Іван';
	controller.firstNameTouched = true;
	controller.applyState({ character: { gender: 2, firstName: 'Леся', lastName: 'Українка' } });
	assert.equal(controller.firstName, 'Іван', 'A manually entered name must survive appearance state updates');
	assert.equal(controller.lastName, '', 'Untouched default surname should remain an empty field');
	controller.lastName = 'Коваленко';
	controller.lastNameTouched = true;
	controller.applyState({ character: { gender: 1, firstName: 'Тарас', lastName: 'Шевченко' } });
	assert.equal(controller.firstName, '', 'Changing gender must clear the manually typed first name');
	assert.equal(controller.lastName, '', 'Changing gender must clear the manually typed surname');
	assert.equal(controller.firstNameTouched, false);
	assert.equal(controller.lastNameTouched, false);
	assert.equal(controller.defaultFirstName, 'Тарас');
	controller.firstNameTouched = false;
	for (const heritage of blend.heritageBlends) {
		for (const [mix, expected] of [
			[0, [100, 0]],
			[0.32, [68, 32]],
			[1, [0, 100]],
		]) {
			controller.appearance[heritage.mixField] = mix;
			assert.deepEqual(
				['first', 'second'].map((parent) => controller.heritageShare(heritage, parent)),
				expected,
			);
		}
		controller.appearance[heritage.mixField] = 0.5;
		controller.appearance.appearanceHeadThirdMix = 0.2;
		assert.deepEqual(
			['first', 'second', 'third'].map((parent) => controller.heritageShare(heritage, parent)),
			[40, 40, 20],
		);
		controller.appearance.appearanceHeadThirdMix = 0;
	}
	controller.activeHeritageBlendId = 'shape';
	controller.setThirdAncestorEnabled(true);
	assert.equal(controller.appearance.appearanceHeadThirdMix, 0.2);
	controller.setSkinHeritageOverride(true);
	controller.activeHeritageBlendId = 'skin';
	assert.equal(controller.canEditThirdInfluence, false);
	controller.setValue('appearanceHeadThirdMix', '0.8');
	assert.equal(controller.appearance.appearanceHeadThirdMix, 0.2, 'Shared influence is editable only in the shape tab');
	controller.setValue('appearanceHeadSkinThirdId', '24');
	assert.equal(controller.appearance.appearanceHeadSkinThirdId, 24);
	assert.equal(controller.appearance.appearanceHeadShapeThirdId, 0, 'Skin third ancestor must remain independent');
	controller.setThirdAncestorEnabled(false);
	assert.equal(controller.thirdAncestorEnabled, true, 'Skin tab cannot disable the shared third ancestor');
	controller.activeHeritageBlendId = 'shape';
	controller.setThirdAncestorEnabled(false);
	controller.setSkinHeritageOverride(false);
	controller.setValue('appearanceNoseWidth', '0.1234');
	assert.equal(controller.appearance.appearanceNoseWidth, 0.12);
	controller.setValue('appearanceHeadSkinFirstId', '15');
	assert.equal(controller.appearance.appearanceHeadSkinFirstId, 0);
	controller.setValue('appearanceHeadShapeFirstId', '15');
	assert.equal(controller.appearance.appearanceHeadSkinFirstId, 15);
	controller.setSkinHeritageOverride(true);
	controller.setValue('appearanceHeadSkinFirstId', '22');
	assert.equal(controller.appearance.appearanceHeadShapeFirstId, 15);
	controller.setSkinHeritageOverride(false);
	assert.equal(controller.appearance.appearanceHeadSkinFirstId, 15);
	controller.catalogs.eyebrows = [{ value: 'native:0', label: '1' }];
	controller.appearance.appearanceEyebrowsOpacity = 0;
	controller.setCatalogValue('appearanceEyebrowsCode', 'native:0');
	assert.equal(controller.appearance.appearanceEyebrowsOpacity, 1);
	controller.setValue('appearanceEyebrowsCode', '0');
	assert.equal(controller.appearance.appearanceEyebrowsCode, 'native:0');
	controller.appearance.appearanceEyeColorCode = 27;
	controller.openFieldColorPicker('appearanceEyeColorCode');
	assert(controller.activeColorPicker);
	assert.equal(controller.eyeColorPageCount(), 3);
	assert.equal(controller.eyeColorPickerPage, 2, 'Opening eye colors must show the page containing the selected color');
	assert.equal(controller.activeColorOptions.length, 8, 'Only the current eye-color page should render options');
	assert.equal(controller.activeColorOptions[0].value, 24);
	controller.changeEyeColorPage(-1);
	assert.equal(controller.eyeColorPickerPage, 1);
	assert.equal(controller.activeColorOptions.length, 12);
	controller.openFieldColorPicker('appearanceEyeColorCode');
	assert.equal(controller.eyeColorPickerPage, 2, 'Reopening eye colors must return to the selected color page');
	controller.setPickerHover('color:eyes:3');
	controller.closePicker();
	assert.equal(controller.hoveredPickerOption, null, 'Closing any modal must clear stale hover state');
	controller.openStylePicker(controller.categories.find((c) => c.id === 'grooming').controls.find((c) => c.catalog === 'eyebrows'));
	assert(controller.activeStylePicker);
	assert.equal(controller.activeColorPicker, null);
	const hairControl = controller.categories
		.find((category) => category.id === 'grooming')
		.controls.find((control) => control.catalog === 'hair');
	controller.catalogs.hair = Array.from({ length: 47 }, (_, index) => ({ value: `hair:${index}`, label: `Зачіска ${index + 1}` }));
	controller.appearance.appearanceHairCode = 'hair:41';
	controller.openStylePicker(hairControl);
	assert.equal(controller.stylePage(hairControl), 2, 'Opening a style picker must jump to the selected option page');
	assert.equal(controller.stylePageCount(hairControl), 3);
	assert.equal(controller.stylePageOptions(hairControl).length, 7, 'The last page should render only its remaining options');
	assert.equal(controller.stylePageOptions(hairControl)[0].value, 'hair:40');
	assert.equal(controller.styleNumber(hairControl, 'hair:46'), 47, 'Card numbering must remain global across pages');
	controller.changeStylePage(hairControl, -1);
	assert.equal(controller.stylePage(hairControl), 1);
	assert.equal(controller.stylePageOptions(hairControl).length, 20);
	controller.openStylePicker(hairControl);
	assert.equal(controller.stylePage(hairControl), 2, 'Reopening must return to the page containing the selected option');
	controller.startCameraDrag({ button: 0, pointerId: 1, clientX: 0, clientY: 0, currentTarget: { setPointerCapture() {} } });
	controller.moveCamera({ pointerId: 1, clientX: 10, clientY: 10 });
	controller.applyState({ character: { gender: 2, appearanceNoseWidth: -0.5 } });
	assert(cancelled);
	await delay(100);
	assert.equal(sent.length, 0, 'Old character edits must not survive a new snapshot');
	assert.equal(controller.appearance.appearanceNoseWidth, -0.5);
	controller.setValue('appearanceBeardOpacity', '0.5');
	assert.equal(controller.appearance.appearanceBeardOpacity, 1);
	controller.setValue('appearanceNoseWidth', '0.25');
	await delay(75);
	assert.deepEqual(sent, [['character-creation-appearance-preview', { values: { appearanceNoseWidth: 0.25 } }]]);
	controller.setValue('appearanceNoseWidth', '0.75');
	controller.destroy();
	await delay(75);
	assert.equal(sent.length, 1, 'Closing the screen must discard pending edits');
	controller = createController();
	controller.applyState({ character: { gender: 1 } });
	assert.equal(controller.starterOutfits.length, 3);
	controller.activeCategoryId = 'outfits';
	controller.selectOutfit('male.2');
	assert.equal(sent.at(-1)[1].visible, true);
	assert.equal(sent.at(-1)[1].code, 'male.2');
	controller.activeCategoryId = 'face';
	controller.previewOutfit();
	assert.equal(sent.at(-1)[1].visible, false, 'Face tabs must hide clothing');
	controller.activeCategoryId = 'identity';
	controller.previewOutfit();
	assert.equal(sent.at(-1)[1].visible, true, 'Identity must display the selected outfit');
	sent.length = 0;
	controller.firstName = 'Ivan';
	controller.lastName = 'Коваленко';
	await controller.finish();
	assert.equal(sent.length, 0, 'Non-Ukrainian names must be rejected before submitting');
	assert(controller.firstNameError, 'Invalid first name must have an inline error');
	assert.equal(controller.lastNameError, '', 'Valid surname must not be marked invalid');
	controller.firstName = 'Іван';
	controller.lastName = 'Коваленко';
	assert.equal(controller.firstNameError, '', 'Correcting the name must clear its inline error');
	sent.length = 0;
	controller.setValue('appearanceNoseWidth', '0.4');
	await controller.finish();
	assert.deepEqual(
		sent.map(([endpoint]) => endpoint),
		['character-creation-appearance-preview', 'character-creation-complete'],
		'Completion must flush the final slider change before submitting personal data',
	);
	assert.equal(sent[1][1].starterOutfitCode, 'male.2', 'Completion must submit the selected outfit code');
	assert.equal(sent[1][1].firstName, 'Іван');
	assert.equal(sent[1][1].lastName, 'Коваленко');
	assert.equal(sent[1][1].values.appearanceNoseWidth, 0.4, 'Completion must contain the complete latest appearance');
	assert.equal(controller.finishing, false);
	controller.destroy();
	controller = createController();
	controller.applyState({
		mode: 'create',
		character: { gender: 1, appearanceHairCode: 'volia:hair:existing', appearanceEyebrowsCode: 'volia:eyebrows:existing' },
	});
	controller.context.nui.isGame = true;
	const catalogPreviewWrites = [];
	controller.context.nui.post = async (endpoint) => {
		if (endpoint === 'character-creation-catalogs')
			return {
				hair: [
					{ value: 'gta:base:0', label: 'Стандартна', kind: 'standard', isDefault: true },
					{ value: 'volia:hair:custom-1', label: 'Кастомна', kind: 'custom' },
					{ value: 'unclassified:hair:1', label: 'Без типу' },
				],
				eyebrows: [
					{ value: 'native:0', label: 'Стандартні', kind: 'standard' },
					{ value: 'volia:eyebrows:custom-1', label: 'Кастомні', kind: 'custom' },
				],
			};
		catalogPreviewWrites.push(endpoint);
		return { ok: true };
	};
	controller.loadCatalogs();
	await delay(0);
	assert.deepEqual(
		controller.catalogs.hair.map(({ value }) => value),
		['gta:base:0'],
		'Character creation must only retain explicitly standard catalog options',
	);
	assert.deepEqual(
		controller.catalogs.eyebrows.map(({ value }) => value),
		['native:0'],
	);
	assert.equal(controller.appearance.appearanceHairCode, 'gta:base:0', 'Custom saved hair must fall back to standard during creation');
	assert.equal(
		controller.appearance.appearanceEyebrowsCode,
		'native:0',
		'Custom saved overlays must fall back to standard during creation',
	);
	await controller.flushAppearanceChanges();
	assert.deepEqual(catalogPreviewWrites, ['character-creation-appearance-preview']);
	controller.destroy();
	controller = createController();
	controller.applyState({
		mode: 'create',
		character: { gender: 1, appearanceHairCode: 'volia:hair:unavailable', appearanceEyebrowsCode: 'volia:eyebrows:unavailable' },
	});
	controller.context.nui.isGame = true;
	controller.context.nui.post = async () => ({});
	controller.loadCatalogs();
	await delay(0);
	assert.equal(
		controller.appearance.appearanceHairCode,
		'base',
		'Creation must use the built-in hair fallback if catalogs are unavailable',
	);
	assert.equal(controller.appearance.appearanceEyebrowsCode, 'native:255');
	controller.destroy();
	const clothed = createController();
	clothed.applyState({ mode: 'create', hasClothing: true, character: { gender: 1 } });
	assert.equal(clothed.canChooseOutfit, false);
	assert(!clothed.categories.some((category) => category.id === 'outfits'), 'A clothed character has no starter-outfit tab');
	clothed.activeCategoryId = 'identity';
	clothed.previewOutfit();
	assert.equal(sent.at(-1)[1].useEquipped, true, 'The existing outfit remains visible');
	clothed.selectOutfit(clothed.starterOutfits[1].code);
	assert.equal(clothed.selectedOutfitCode, '', 'Hidden outfit selection cannot change the preset');
	clothed.destroy();
	console.log('PASS: modal exclusivity, linked inheritance, numeric validation, explicit opacity, stale snapshot and screen cleanup');
})().catch((error) => {
	controller.destroy();
	console.error(error);
	process.exitCode = 1;
});
