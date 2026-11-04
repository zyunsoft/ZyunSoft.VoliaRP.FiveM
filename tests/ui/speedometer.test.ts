import assert from 'node:assert/strict';
import { test } from 'node:test';
import { emptyVehicleHud, getGearShiftDirection, vehicleHudState } from '../../src/UI/screens/hud/speedometer/speedometer-model';

test('спідометр: видимість, нормалізація швидкості, передач і незалежних станів', () => {
	for (const value of [null, false, {}, { visible: false }, { visible: true, speed: NaN }, { visible: true, speed: Infinity }])
		assert.deepEqual(vehicleHudState(value), emptyVehicleHud());
	for (const gear of ['N', 'R', '—', '1', '6', '20']) {
		const state = vehicleHudState({ visible: true, speed: 123.6, gear, status: { engine: true, fuel: true } });
		assert.equal(state.speed, 124);
		assert.equal(state.gear, gear);
		assert.equal(state.previousGear, null);
		assert.equal(state.nextGear, null);
		assert.deepEqual(state.status, {
			engine: true,
			seatbelt: false,
			seatbeltSupported: true,
			locks: false,
			fuel: true,
			turnLeft: false,
			turnRight: false,
		});
	}
	assert.equal(vehicleHudState({ visible: true, speed: -1, gear: 'unexpected' }).speed, 0);
	assert.equal(vehicleHudState({ visible: true, speed: 5, gear: '21' }).gear, '—');
	const adjacent = vehicleHudState({ visible: true, speed: 5, gear: '3', previousGear: '2', nextGear: '4' });
	assert.equal(adjacent.previousGear, '2');
	assert.equal(adjacent.nextGear, '4');
	assert.equal(vehicleHudState({ visible: true, speed: 5, gear: '3', nextGear: '99' }).nextGear, null);
	const indicators = vehicleHudState({ visible: true, speed: 5, gear: '3', status: { turnLeft: true, turnRight: true } });
	assert.equal(indicators.status.turnLeft, true);
	assert.equal(indicators.status.turnRight, true);
	assert.equal(vehicleHudState({ visible: true, speed: 5, status: { seatbeltSupported: false } }).status.seatbeltSupported, false);
});

test('спідометр: визначає напрямок анімації перемикання передач', () => {
	assert.equal(getGearShiftDirection('2', '3'), 'up');
	assert.equal(getGearShiftDirection('3', '2'), 'down');
	assert.equal(getGearShiftDirection('N', '1'), 'up');
	assert.equal(getGearShiftDirection('1', 'N'), 'down');
	assert.equal(getGearShiftDirection('N', 'N'), 'none');
	assert.equal(getGearShiftDirection('—', '2'), 'none');
});

test('спідометр: об’єм пального нормалізується відносно місткості бака', () => {
	const sample = { visible: true, speed: 0, gear: 'N' };
	assert.deepEqual(vehicleHudState({ ...sample, fuel: { current: 48, capacity: 65 } }).fuel, { current: 48, capacity: 65 });
	assert.deepEqual(vehicleHudState({ ...sample, fuel: { current: 90, capacity: 65 } }).fuel, { current: 65, capacity: 65 });
	assert.deepEqual(vehicleHudState({ ...sample, fuel: { current: -10, capacity: 65 } }).fuel, { current: 0, capacity: 65 });
	for (const fuel of [null, {}, { current: NaN, capacity: 65 }, { current: 48, capacity: 0 }, { current: 48, capacity: Infinity }])
		assert.equal(vehicleHudState({ ...sample, fuel }).fuel, null);
});

test('gear motion preserves velocity on skips and reversal and settles at the exact target', async () => {
	const { advanceGearMotion } = await import('../../src/UI/screens/hud/speedometer/gear-motion');
	let state = { position: 2, velocity: 0 };
	for (let i = 0; i < 8; i++) state = advanceGearMotion(state, 3, 1 / 60);
	const before = state;
	const afterSkip = advanceGearMotion(state, 6, 0);
	assert.deepEqual(afterSkip, before);
	state = advanceGearMotion(afterSkip, 6, 1 / 60);
	assert(state.position > before.position && state.position < 6);
	const reversed = advanceGearMotion(state, 1, 0);
	assert.deepEqual(reversed, state);
	for (let i = 0; i < 120; i++) state = advanceGearMotion(state, 1, 1 / 60);
	assert(Math.abs(state.position - 1) < 0.00001);
	assert(Math.abs(state.velocity) < 0.0001);
	const whole = advanceGearMotion({ position: 2, velocity: 3 }, 6, 0.1);
	const half = advanceGearMotion(advanceGearMotion({ position: 2, velocity: 3 }, 6, 0.05), 6, 0.05);
	assert(Math.abs(whole.position - half.position) < 1e-10);
	assert(Math.abs(whole.velocity - half.velocity) < 1e-10);
});

test('speed debuff is optional, bounded and cleared by the next unrestricted sample', () => {
	const sample = { visible: true, speed: 120 };
	assert.deepEqual(vehicleHudState({ ...sample, speedDebuff: { percent: 25, limitKmh: 150 } }).speedDebuff, { percent: 25, limitKmh: 150 });
	for (const speedDebuff of [
		null,
		{},
		{ percent: 0, limitKmh: 150 },
		{ percent: 101, limitKmh: 150 },
		{ percent: 25, limitKmh: NaN },
		{ percent: NaN, limitKmh: 150 },
	])
		assert.equal(vehicleHudState({ ...sample, speedDebuff }).speedDebuff, null);
	assert.equal(vehicleHudState(sample).speedDebuff, null);
});
