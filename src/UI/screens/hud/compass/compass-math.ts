export const normalizeHeading = (heading: number): number => ((heading % 360) + 360) % 360;
export const headingDelta = (from: number, to: number): number => normalizeHeading(to - from + 180) - 180;
export const compassDirections = ['Пн', 'ПнСх', 'Сх', 'ПдСх', 'Пд', 'ПдЗх', 'Зх', 'ПнЗх'] as const;
export const directionLabel = (heading: number): string => compassDirections[Math.round(normalizeHeading(heading) / 45) % 8]!;
export const compassTicks = Array.from({ length: 217 }, (_, index) => {
	const degrees = index * 5 - 360;
	const heading = normalizeHeading(degrees);
	return {
		degrees,
		heading,
		major: heading % 45 === 0,
		label: heading % 45 === 0 ? directionLabel(heading) : heading % 15 === 0 ? String(heading) : '',
	};
});
