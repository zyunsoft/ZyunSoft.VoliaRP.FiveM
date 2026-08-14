export type PlayerState = {
	lifecycle?: string;
	authorization?: string;
};

export type PlayerPage = 'authorization' | 'characterSelection';

export const resolvePlayerPage = (playerState: PlayerState | null): PlayerPage => {
	if (playerState?.lifecycle === 'authorized' && playerState.authorization === 'authorized') {
		return 'characterSelection';
	}

	return 'authorization';
};
