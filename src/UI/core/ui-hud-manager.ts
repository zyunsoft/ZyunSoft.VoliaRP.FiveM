export interface HudWeatherState {
	label: string;
	icon: string;
	temperature: string | null;
}

export interface HudAirAlertState {
	status: 'RED' | 'YELLOW' | 'NONE';
	title: string;
	subtitle: string;
	icon: string;
}

export interface HudRadarLayout {
	left: number;
	top: number;
	right: number;
	bottom: number;
	width: number;
	height: number;
	mode: 'normal' | 'expanded' | 'full';
}

export interface HudState {
	visible: boolean;
	date: string | null;
	time: string;
	playerId: number | null;
	onlineCount: number | null;
	weather: HudWeatherState | null;
	airAlert: HudAirAlertState | null;
	radarLayout: HudRadarLayout | null;
	voiceActive: boolean;
}

const initialState: HudState = {
	visible: false,
	date: null,
	time: '--:--',
	playerId: null,
	onlineCount: null,
	weather: null,
	airAlert: null,
	radarLayout: null,
	voiceActive: false,
};

function normalizeRadarLayout(value: unknown): HudRadarLayout | null {
	if (typeof value !== 'object' || value === null) return null;
	const candidate = value as Partial<HudRadarLayout>;
	const values = [candidate.left, candidate.top, candidate.right, candidate.bottom, candidate.width, candidate.height];
	if (
		values.some((entry) => typeof entry !== 'number' || !Number.isFinite(entry)) ||
		(candidate.mode !== 'normal' && candidate.mode !== 'expanded' && candidate.mode !== 'full')
	)
		return null;
	if (
		candidate.left! < 0 ||
		candidate.top! < 0 ||
		candidate.right! > 1 ||
		candidate.bottom! > 1 ||
		candidate.right! <= candidate.left! ||
		candidate.bottom! <= candidate.top! ||
		candidate.width! <= 0 ||
		candidate.height! <= 0
	)
		return null;

	return {
		left: candidate.left!,
		top: candidate.top!,
		right: candidate.right!,
		bottom: candidate.bottom!,
		width: candidate.width!,
		height: candidate.height!,
		mode: candidate.mode,
	};
}

export class UiHudManager {
	private currentState: HudState = initialState;

	private readonly listeners = new Set<(state: HudState) => void>();

	update(value: unknown): void {
		if (typeof value !== 'object' || value === null) {
			this.setState(initialState);
			return;
		}

		const candidate = value as Partial<HudState>;
		const weather =
			typeof candidate.weather === 'object' && candidate.weather !== null && typeof candidate.weather.label === 'string'
				? {
						label: candidate.weather.label,
						icon: typeof candidate.weather.icon === 'string' ? candidate.weather.icon : 'lucide:cloud-sun',
						temperature: typeof candidate.weather.temperature === 'string' ? candidate.weather.temperature : null,
					}
				: null;
		const airAlert =
			typeof candidate.airAlert === 'object' &&
			candidate.airAlert !== null &&
			(candidate.airAlert.status === 'RED' || candidate.airAlert.status === 'YELLOW' || candidate.airAlert.status === 'NONE') &&
			typeof candidate.airAlert.title === 'string' &&
			typeof candidate.airAlert.subtitle === 'string'
				? {
						status: candidate.airAlert.status,
						title: candidate.airAlert.title,
						subtitle: candidate.airAlert.subtitle,
						icon: typeof candidate.airAlert.icon === 'string' ? candidate.airAlert.icon : 'lucide:triangle-alert',
					}
				: null;
		const radarLayout = normalizeRadarLayout(candidate.radarLayout);
		this.setState({
			visible: candidate.visible === true,
			date: typeof candidate.date === 'string' ? candidate.date : null,
			time: typeof candidate.time === 'string' ? candidate.time : '--:--',
			playerId: Number.isInteger(candidate.playerId) && candidate.playerId! >= 0 ? candidate.playerId! : null,
			onlineCount: Number.isInteger(candidate.onlineCount) && candidate.onlineCount! >= 0 ? candidate.onlineCount! : null,
			weather,
			airAlert,
			radarLayout,
			voiceActive: candidate.voiceActive === true,
		});
	}

	snapshot(): HudState {
		return this.currentState;
	}

	subscribe(listener: (state: HudState) => void): () => void {
		this.listeners.add(listener);
		listener(this.currentState);
		return () => this.listeners.delete(listener);
	}

	private setState(state: HudState): void {
		this.currentState = state;
		for (const listener of this.listeners) {
			listener(state);
		}
	}
}
