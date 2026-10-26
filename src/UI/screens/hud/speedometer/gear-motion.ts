export interface GearMotionState {
	position: number;
	velocity: number;
}

// Analytical critically damped spring: retargeting keeps both position and velocity.
export function advanceGearMotion(state: GearMotionState, target: number, seconds: number): GearMotionState {
	if (seconds <= 0) return { ...state };
	const frequency = 14;
	const offset = state.position - target;
	const coefficient = state.velocity + frequency * offset;
	const decay = Math.exp(-frequency * seconds);
	return {
		position: target + (offset + coefficient * seconds) * decay,
		velocity: (state.velocity - frequency * coefficient * seconds) * decay,
	};
}

export function createGearMotion(render: (position: number, moving: boolean) => void) {
	let state: GearMotionState = { position: 0, velocity: 0 };
	let target = 0;
	let frame: number | undefined;
	let lastTime = 0;
	const tick = (now: number) => {
		state = advanceGearMotion(state, target, Math.max(0, now - lastTime) / 1000);
		lastTime = now;
		const moving = Math.abs(state.position - target) > 0.001 || Math.abs(state.velocity) > 0.01;
		if (!moving) state = { position: target, velocity: 0 };
		render(state.position, moving);
		frame = moving ? requestAnimationFrame(tick) : undefined;
	};
	return {
		reset(position: number) {
			if (frame !== undefined) cancelAnimationFrame(frame);
			frame = undefined;
			target = position;
			state = { position, velocity: 0 };
			render(position, false);
		},
		moveTo(position: number) {
			const now = performance.now();
			if (frame !== undefined) state = advanceGearMotion(state, target, Math.max(0, now - lastTime) / 1000);
			target = position;
			lastTime = now;
			if (frame === undefined) frame = requestAnimationFrame(tick);
		},
		refresh() {
			render(state.position, frame !== undefined);
		},
		destroy() {
			if (frame !== undefined) cancelAnimationFrame(frame);
			frame = undefined;
		},
	};
}
