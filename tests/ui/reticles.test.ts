import { test } from 'node:test';
import assert from 'node:assert/strict';
import { ReticleState } from '../../src/UI/screens/hud/reticles/reticle-state';

test('target received before HUD activates becomes visible with the HUD', () => {
	const state = new ReticleState();
	state.receive({ visible: true, id: 'interaction', label: 'Транспорт' });
	assert.equal(state.visible, false);
	state.setActive(true);
	assert.equal(state.visible, true);
	assert.equal(state.label, 'Транспорт');
});

test('pause does not permanently discard selected reticle', () => {
	const state = new ReticleState();
	state.setActive(true);
	state.receive({ visible: true, id: 'interaction', label: 'Гравець' });
	state.paused = true;
	assert.equal(state.visible, false);
	state.paused = false;
	assert.equal(state.visible, true);
	state.receive({ visible: false });
	assert.equal(state.visible, false);
});

test('invalid or unsupported reticles cannot show interaction marker', () => {
	const state = new ReticleState();
	state.setActive(true);
	state.receive({ visible: true, id: 'future-reticle' });
	assert.equal(state.visible, false);
	state.receive(null);
	assert.equal(state.id, null);
});

test('aiming dot uses the live range result and hides during pause', () => {
 const state = new ReticleState(); state.setActive(true);
 state.receive({visible:true,id:'aiming',danger:true});
 assert.equal(state.visible,true); assert.equal(state.danger,true);
 state.receive({visible:true,id:'aiming',danger:false}); assert.equal(state.danger,false);
 state.paused=true; assert.equal(state.visible,false);
});
