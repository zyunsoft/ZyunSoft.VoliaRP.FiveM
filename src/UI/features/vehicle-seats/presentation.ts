/** Names come from the shared vehicle seat context for entry and transfers. */
export function seatLabel(seats: unknown, seat: number): string {
	const item = Array.isArray(seats)
		? seats.find((candidate) => candidate !== null && typeof candidate === 'object' && candidate.seat === seat)
		: undefined;
	return typeof item?.label === 'string' && item.label.trim()
		? item.label
		: seat === -1 ? 'Водійське місце' : `Пасажирське місце ${seat + 1}`;
}
