const assert = require('node:assert/strict');
const fs = require('node:fs');
const { stripTypeScriptTypes } = require('node:module');
const source = fs
	.readFileSync('src/UI/screens/character-selection/character-selection.ts', 'utf8')
	.replace(/^import .*;\n/gm, '')
	.split('export const characterSelectionModule')[0]
	.replace(/^export /gm, '');
const Controller = new Function(stripTypeScriptTypes(source, { mode: 'transform' }) + ';return CharacterSelectionControllerImpl;')();
const requests = [],
	errors = [],
	pending = [];
const context = {
	screens: {
		actionPending: false,
		current: { id: 'character-selection' },
		beginAction() {
			this.actionPending = true;
			return () => {
				this.actionPending = false;
			};
		},
	},
	nui: {
		isGame: true,
		post(name, data) {
			requests.push({ name, data });
			return new Promise((resolve, reject) => pending.push({ resolve, reject }));
		},
	},
};
const controller = new Controller(context, (...error) => errors.push(error));
const characters = [
	{ itemInstanceId: 'a', firstName: 'Ігор', lastName: 'Буревій', status: 3 },
	{ itemInstanceId: 'b', status: 3, inUse: true },
	{ itemInstanceId: 'c', status: 1 },
];
controller.applyState({ characters, selectedCharacterId: 'a' });
controller.stepCharacter(1);
assert.equal(controller.selectedCharacterId, 'b', 'Occupied characters remain browsable');
assert.equal(requests[0].name, 'character-selection-preview');
controller.stepCharacter(-1);
assert.equal(requests.length, 1, 'Pending previews block repeated navigation');
controller.applyState({ characters, selectedCharacterId: 'c', previewRequestId: 1 });
controller.create();
controller.confirmCreationGender(2);
assert.deepEqual(
	requests[1],
	{ name: 'character-selection-create', data: { characterId: 'c', gender: 2 } },
	'Creation targets the selected character',
);
context.screens.actionPending = false;
controller.stepCharacter(1);
assert.equal(controller.selectedCharacterId, 'a', 'Navigation wraps around the list');
pending[0].reject(new Error('late failure'));
setImmediate(() => {
	assert.equal(controller.pendingCharacterId, 'a', 'An old preview rejection cannot clear the new request');
	controller.applyState({ characters, selectedCharacterId: 'a', previewRequestId: 2 });
	controller.selectSlot(characters[1]);
	assert.equal(errors.length, 0);
	assert.equal(requests.length, 4, 'Occupied characters can be previewed, but not played');
	assert.equal(controller.canPlay(characters[1]), false);
	controller.applyState({ characters, selectedCharacterId: 'b', previewRequestId: 3 });
	controller.applyState({ characters: [characters[0]], selectedCharacterId: 'a' });
	controller.stepCharacter(1);
	assert.equal(controller.navigationDisabled, true);
	assert.equal(requests.length, 4, 'One character has no navigation');
	controller.destroy();
	console.log('PASS: character carousel, occupied slots, wraparound, pending previews, explicit creation target and stale failures');
});
