import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalizeVoiceState } from '../../src/UI/core/ui-voice-state';

const snapshot = () => ({
	enabled: true,
	connected: true,
	talking: true,
	canTransmit: true,
	canReceive: true,
	muted: false,
	deaf: false,
	routes: [
		{
			id: 'proximity',
			kind: 'proximity',
			label: 'Голос поруч',
			connected: true,
			canTransmit: true,
			canReceive: true,
			muted: false,
			deaf: false,
			reasons: [],
		},
		{
			id: 'test.radio',
			kind: 'radio',
			label: 'Тестовий маршрут',
			connected: true,
			canTransmit: false,
			canReceive: true,
			muted: true,
			deaf: false,
			reasons: [],
		},
	],
});

test('голос розрізняє активний мікрофон і дозволене передавання за маршрутом', () => {
	const state = normalizeVoiceState(snapshot());
	assert.equal(state.transmitting, true);
	assert.equal(state.routes[0]?.transmitting, true);
	assert.equal(state.routes[1]?.transmitting, false);
	assert.equal(state.routes[1]?.canReceive, true);
});

test('серверне обмеження переважає застарілий індикатор активності', () => {
	const state = normalizeVoiceState({ ...snapshot(), muted: true, deaf: true }, true);
	assert.equal(state.talking, true);
	assert.equal(state.transmitting, false);
	assert.equal(state.canReceive, false);
	assert(state.routes.every((route) => !route.transmitting && !route.canReceive));
});

test('вимкнена сесія не показує передавання через залишкові прапорці каналів', () => {
	const state = normalizeVoiceState({ ...snapshot(), enabled: false });
	assert.equal(state.connected, false);
	assert.equal(state.transmitting, false);
	assert(state.routes.every((route) => !route.connected && !route.transmitting));
});

test('некоректні маршрути не потрапляють у стан HUD', () => {
	const state = normalizeVoiceState({ ...snapshot(), routes: [null, { id: 123 }, ...snapshot().routes] });
	assert.equal(state.routes.length, 2);
	assert.equal(normalizeVoiceState(null).connected, false);
	assert.equal(normalizeVoiceState(undefined, true).transmitting, true);
});
