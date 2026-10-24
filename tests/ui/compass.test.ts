import assert from 'node:assert/strict';
import { test } from 'node:test';
import { compassTicks, directionLabel, headingDelta, normalizeHeading } from '../../src/UI/screens/hud/compass/compass-math';

test('компас: сторони світу, нормалізація та найкоротший перехід через північ', () => {
	for (const [heading, direction] of [
		[0, 'Пн'],
		[45, 'ПнСх'],
		[90, 'Сх'],
		[135, 'ПдСх'],
		[180, 'Пд'],
		[225, 'ПдЗх'],
		[270, 'Зх'],
		[315, 'ПнЗх'],
	] as const) {
		assert.equal(directionLabel(heading), direction);
		assert.equal(directionLabel(heading + 720), direction);
	}
	assert.equal(normalizeHeading(-1), 359);
	assert.equal(normalizeHeading(360), 0);
	assert.equal(headingDelta(359, 0), 1);
	assert.equal(headingDelta(0, 359), -1);
	assert.equal(headingDelta(350, 10), 20);
	assert.equal(headingDelta(10, 350), -20);
	assert.equal(headingDelta(90, 270), -180);
});

test('компас: нерухома стрічка містить рівномірні поділки й однакові копії циклу', () => {
	assert.equal(compassTicks.length, 217);
	for (let i = 1; i < compassTicks.length; i++) assert.equal(compassTicks[i]!.degrees - compassTicks[i - 1]!.degrees, 5);
	for (let i = 0; i < 72; i++) {
		assert.equal(compassTicks[i]!.heading, compassTicks[i + 72]!.heading);
		assert.equal(compassTicks[i]!.label, compassTicks[i + 72]!.label);
	}
});
