export interface VoiceRouteState {
	id: string;
	kind: string;
	label: string;
	connected: boolean;
	canTransmit: boolean;
	canReceive: boolean;
	muted: boolean;
	deaf: boolean;
	transmitting: boolean;
	reasons: string[];
}

export interface VoiceState {
	enabled: boolean;
	connected: boolean;
	talking: boolean;
	transmitting: boolean;
	canTransmit: boolean;
	canReceive: boolean;
	muted: boolean;
	deaf: boolean;
	routes: VoiceRouteState[];
}

export function normalizeVoiceState(value: unknown, legacyActive?: unknown): VoiceState {
	const data = typeof value === 'object' && value !== null && !Array.isArray(value) ? (value as Record<string, unknown>) : null;
	if (!data) {
		const legacy = typeof legacyActive === 'boolean';
		return {
			enabled: legacy,
			connected: legacy,
			talking: legacyActive === true,
			transmitting: legacyActive === true,
			canTransmit: legacy,
			canReceive: legacy,
			muted: false,
			deaf: false,
			routes: [],
		};
	}
	const routes: VoiceRouteState[] = [];
	if (Array.isArray(data.routes)) {
		for (const value of data.routes) {
			if (!value || typeof value !== 'object' || Array.isArray(value)) continue;
			const route = value as Record<string, unknown>;
			if (typeof route.id !== 'string' || typeof route.kind !== 'string' || typeof route.label !== 'string') continue;
			const connected = data.enabled === true && route.connected === true;
			const canTransmit = connected && route.canTransmit === true && route.muted !== true && data.muted !== true;
			routes.push({
				id: route.id,
				kind: route.kind,
				label: route.label,
				connected,
				canTransmit,
				canReceive: connected && route.canReceive === true && route.deaf !== true && data.deaf !== true,
				muted: route.muted === true || data.muted === true,
				deaf: route.deaf === true || data.deaf === true,
				transmitting: canTransmit && data.talking === true,
				reasons: Array.isArray(route.reasons) ? route.reasons.filter((reason): reason is string => typeof reason === 'string') : [],
			});
		}
	}
	const connected = data.enabled === true && data.connected === true;
	const canTransmit = connected && data.canTransmit === true && data.muted !== true;
	return {
		enabled: data.enabled === true,
		connected,
		talking: data.talking === true,
		transmitting: canTransmit && data.talking === true,
		canTransmit,
		canReceive: connected && data.canReceive === true && data.deaf !== true,
		muted: data.muted === true,
		deaf: data.deaf === true,
		routes,
	};
}
