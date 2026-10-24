import assert from 'node:assert/strict';
import { test } from 'node:test';
import { emptyVehicleHud, vehicleHudState } from '../../src/UI/screens/hud/speedometer/speedometer-model';

test('спідометр: видимість, нормалізація швидкості, передач і незалежних станів', () => {
	for (const value of [null, false, {}, { visible: false }, { visible: true, speed: NaN }, { visible: true, speed: Infinity }])
		assert.deepEqual(vehicleHudState(value), emptyVehicleHud());
	for (const gear of ['N', 'R', '—', '1', '6', '20']) {
		const state = vehicleHudState({ visible: true, speed: 123.6, gear, status: { engine: true, fuel: true } });
		assert.equal(state.speed, 124);
		assert.equal(state.gear, gear);
		assert.equal(state.previousGear, null);
		assert.equal(state.nextGear, null);
		assert.deepEqual(state.status, { engine: true, seatbelt: false, locks: false, fuel: true });
	}
	assert.equal(vehicleHudState({ visible: true, speed: -1, gear: 'unexpected' }).speed, 0);
	assert.equal(vehicleHudState({ visible: true, speed: 5, gear: '21' }).gear, '—');
	const adjacent = vehicleHudState({ visible: true, speed: 5, gear: '3', previousGear: '2', nextGear: '4' });
	assert.equal(adjacent.previousGear, '2');
	assert.equal(adjacent.nextGear, '4');
	assert.equal(vehicleHudState({ visible: true, speed: 5, gear: '3', nextGear: '99' }).nextGear, null);
});

test('спідометр: об’єм пального нормалізується відносно місткості бака', () => {
	const sample = { visible: true, speed: 0, gear: 'N' };
	assert.deepEqual(vehicleHudState({ ...sample, fuel: { current: 48, capacity: 65 } }).fuel, { current: 48, capacity: 65 });
	assert.deepEqual(vehicleHudState({ ...sample, fuel: { current: 90, capacity: 65 } }).fuel, { current: 65, capacity: 65 });
	assert.deepEqual(vehicleHudState({ ...sample, fuel: { current: -10, capacity: 65 } }).fuel, { current: 0, capacity: 65 });
	for (const fuel of [null, {}, { current: NaN, capacity: 65 }, { current: 48, capacity: 0 }, { current: 48, capacity: Infinity }])
		assert.equal(vehicleHudState({ ...sample, fuel }).fuel, null);
});
