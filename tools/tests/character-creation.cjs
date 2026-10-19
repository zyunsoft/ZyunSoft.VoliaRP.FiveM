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
const colorPicker = fs.readFileSync(path.join(directory, 'character-creation.njk'), 'utf8');
assert.match(
	colorPicker,
	/:class='selectedColor\(color\.value\) \? "border-volia ring-2 ring-volia/,
	'Selected color options must have a visible accent border as well as a ring',
);
const blend = new Function(compile(source('heritage-blend.ts')) + ';return {heritageBlends, linkedHeritageFields};')();
const cameraControls = new Function(
	compile(fs.readFileSync(path.join(coreDirectory, 'camera-controls.ts'), 'utf8').replace(/^export /gm, '')) + ';return CameraControls;',
)();
const sent = [];
let cancelled = false;
global.requestAnimationFrame = () => 123;
global.cancelAnimationFrame = (id) => {
	assert.equal(id, 123);
	cancelled = true;
};
const controller = new Function(
	'heritageGroups',
	'heritageOptions',
	'heritageBlends',
	'linkedHeritageFields',
	'postNui',
	'starterOutfitCatalog',
	'CameraControls',
	compile(source('character-creation.ts').split('const postNui =')[0]) +
		';return new CharacterCreationController({notifications: {warning() {}}});',
)(
	[{ id: 'mothers', options: [] }],
	[],
	blend.heritageBlends,
	blend.linkedHeritageFields,
	(...args) => {
		sent.push(args);
		return Promise.resolve({ ok: true });
	},
	JSON.parse(fs.readFileSync('txData/server/resources/volia/shared/player/starter-outfits.json', 'utf8')),
	cameraControls,
);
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
	controller.openFieldColorPicker('appearanceEyeColorCode');
	assert(controller.activeColorPicker);
	controller.setPickerHover('color:eyes:3');
	controller.closePicker();
	assert.equal(controller.hoveredPickerOption, null, 'Closing any modal must clear stale hover state');
	controller.openStylePicker(controller.categories.find((c) => c.id === 'grooming').controls.find((c) => c.catalog === 'eyebrows'));
	assert(controller.activeStylePicker);
	assert.equal(controller.activeColorPicker, null);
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
	console.log('PASS: modal exclusivity, linked inheritance, numeric validation, explicit opacity, stale snapshot and screen cleanup');
})().catch((error) => {
	controller.destroy();
	console.error(error);
	process.exitCode = 1;
});
