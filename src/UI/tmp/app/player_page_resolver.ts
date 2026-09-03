import type { PlayerState } from '../shared/state/player_state';

export type { PlayerState } from '../shared/state/player_state';

export type PlayerPage = 'gameplay';

export const resolvePlayerPage = (_playerState: PlayerState | null): PlayerPage => 'gameplay';
