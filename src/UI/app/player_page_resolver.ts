export type PlayerState = {
	lifecycle?: string;
	authorization?: string;
	character?: {
		status?: string;
	};
};

export type PlayerPage = 'authorization' | 'characterSelection' | 'characterEditor' | 'characterNaming';

export const resolvePlayerPage = (playerState: PlayerState | null): PlayerPage => {
	if (playerState?.lifecycle === 'authorized' && playerState.authorization === 'authorized') {
		if (playerState.character?.status === 'naming') return 'characterNaming';
		if (playerState.character?.status === 'editing') return 'characterEditor';
		return 'characterSelection';
	}

	return 'authorization';
};
