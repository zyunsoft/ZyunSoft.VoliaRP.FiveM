import { uiContracts } from '../../../core/ui-contracts';
export interface VehicleHudState {
	visible: boolean;
	engineKey: string;
	speed: number;
	speedDebuff: { percent: number; limitKmh: number } | null;
	gear: string;
	previousGear: string | null;
	nextGear: string | null;
	fuel: { current: number; capacity: number } | null;
	status: Record<'engine' | 'seatbelt' | 'seatbeltSupported' | 'locks' | 'fuel' | 'turnLeft' | 'turnRight', boolean>;
}
export type GearShiftDirection = 'up' | 'down' | 'none';

function gearPosition(gear: string): number | null {
	if (gear === 'R') return -1;
	if (gear === 'N') return 0;
	if (/^(?:[1-9]|1[0-9]|20)$/.test(gear)) return Number(gear);
	return null;
}

export function getGearShiftDirection(previousGear: string, nextGear: string): GearShiftDirection {
	const previousPosition = gearPosition(previousGear);
	const nextPosition = gearPosition(nextGear);
	if (previousPosition === null || nextPosition === null || previousPosition === nextPosition) return 'none';
	return nextPosition > previousPosition ? 'up' : 'down';
}

export const emptyVehicleHud = (): VehicleHudState => ({
	visible: false,
	engineKey: uiContracts.hud.vehicle.keyHints.engine,
	speed: 0,
	speedDebuff: null,
	gear: 'N',
	previousGear: null,
	nextGear: null,
	fuel: null,
	status: { engine: false, seatbelt: false, seatbeltSupported: true, locks: false, fuel: false, turnLeft: false, turnRight: false },
});

/** Wire-модель уже містить км/год та централізовано визначену передачу. */
export function vehicleHudState(value: unknown): VehicleHudState {
	if (!value || typeof value !== 'object') return emptyVehicleHud();
	const candidate = value as Partial<VehicleHudState>;
	if (candidate.visible !== true || typeof candidate.speed !== 'number' || !Number.isFinite(candidate.speed)) return emptyVehicleHud();
	const fuel = candidate.fuel;
	const debuff = candidate.speedDebuff;
	const validDebuff =
		debuff &&
		typeof debuff.percent === 'number' &&
		Number.isFinite(debuff.percent) &&
		debuff.percent > 0 &&
		debuff.percent <= 100 &&
		typeof debuff.limitKmh === 'number' &&
		Number.isFinite(debuff.limitKmh) &&
		debuff.limitKmh > 0;
	const validFuel =
		fuel &&
		typeof fuel.current === 'number' &&
		Number.isFinite(fuel.current) &&
		typeof fuel.capacity === 'number' &&
		Number.isFinite(fuel.capacity) &&
		fuel.capacity > 0;
	const adjacent = (value: unknown): string | null => (typeof value === 'string' && /^(?:N|R|[1-9]|1[0-9]|20)$/.test(value) ? value : null);
	return {
		visible: true,
		speedDebuff: validDebuff ? { percent: Math.round(debuff.percent), limitKmh: Math.round(debuff.limitKmh) } : null,
		engineKey:
			typeof candidate.engineKey === 'string' && candidate.engineKey.length > 0 && candidate.engineKey.length <= 32
				? candidate.engineKey
				: candidate.status?.engine === true
					? uiContracts.hud.vehicle.keyHints.engineStop
					: uiContracts.hud.vehicle.keyHints.engine,
		previousGear: adjacent(candidate.previousGear),
		nextGear: adjacent(candidate.nextGear),
		fuel: validFuel ? { current: Math.max(0, Math.min(fuel.current, fuel.capacity)), capacity: fuel.capacity } : null,
		speed: Math.max(0, Math.round(candidate.speed)),
		gear: typeof candidate.gear === 'string' && /^(?:N|R|—|[1-9]|1[0-9]|20)$/.test(candidate.gear) ? candidate.gear : '—',
		status: {
			engine: candidate.status?.engine === true,
			seatbelt: candidate.status?.seatbelt === true,
			seatbeltSupported: candidate.status?.seatbeltSupported !== false,
			locks: candidate.status?.locks === true,
			fuel: candidate.status?.fuel === true,
			turnLeft: candidate.status?.turnLeft === true,
			turnRight: candidate.status?.turnRight === true,
		},
	};
}
