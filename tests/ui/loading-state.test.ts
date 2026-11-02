import test from 'node:test';
import assert from 'node:assert/strict';
import { UiLoadingState, UiLoadingOverlayController } from '../../src/UI/core/ui-loading-state';

test('mounted loaders compose visibility and release it on hide, repeated effects and teardown', () => {
	const state = new UiLoadingState();
	const first = new UiLoadingOverlayController(state);
	const second = new UiLoadingOverlayController(state);
	first.setVisible(true);
	first.setVisible(true);
	second.setVisible(true);
	first.setVisible(false);
	assert.equal(state.active, true);
	second.destroy();
	assert.equal(state.active, false);
	second.destroy();
	first.setVisible(true);
	first.destroy();
	assert.equal(state.active, false);
});
