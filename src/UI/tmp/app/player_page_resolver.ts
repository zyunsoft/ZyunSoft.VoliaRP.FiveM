import type { PlayerState } from '../shared/state/player_state';

export type { PlayerState } from '../shared/state/player_state';

export type PlayerPage = 'authorization' | 'characterSelection' | 'characterEditor' | 'characterNaming' | 'gameplay';

export const resolvePlayerPage = (playerState: PlayerState | null): PlayerPage => {
	if (playerState?.lifecycle === 'authorized' && playerState.authorization === 'authorized') {
		if (playerState.character?.status === 'naming') return 'characterNaming';
		if (playerState.character?.status === 'editing') return 'characterEditor';
		if (playerState.character?.status === 'selected') return 'gameplay';
		return 'characterSelection';
	}

	return 'authorization';
};
