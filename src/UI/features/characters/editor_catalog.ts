import { appearanceStyleCollections, type AppearanceStyleGender } from './appearance_collections';

export type HeritageType = 'mother' | 'father';
export type HeritageOption = {
	id: number;
	name: string;
	row: number;
	column: number;
	type: HeritageType;
	key: string;
	spriteCenter: readonly [number, number];
};

const motherSpriteCenters: readonly (readonly [number, number])[] = [
	[132, 128],
	[405, 133],
	[645, 135],
	[897, 134],
	[1173, 130],
	[1429, 131],
	[1676, 134],
	[148, 387],
	[383, 387],
	[653, 389],
	[915, 391],
	[1163, 391],
	[1422, 389],
	[1676, 389],
	[141, 646],
	[407, 647],
	[645, 646],
	[914, 647],
	[1149, 644],
	[1434, 648],
	[1675, 645],
	[144, 905],
];

const fatherSpriteCenters: readonly (readonly [number, number])[] = [
	[134, 130],
	[398, 130],
	[656, 130],
	[910, 130],
	[1164, 130],
	[1430, 130],
	[1688, 130],
	[147, 390],
	[399, 390],
	[656, 390],
	[918, 390],
	[1176, 390],
	[1420, 390],
	[1682, 390],
	[136, 645],
	[399, 645],
	[656, 645],
	[918, 645],
	[1175, 645],
	[1430, 645],
	[1688, 645],
	[138, 900],
	[405, 900],
	[660, 900],
];

const createHeritageOptions = (
	rows: readonly (readonly string[])[],
	ids: readonly number[],
	type: HeritageType,
	spriteCenters: readonly (readonly [number, number])[],
): readonly HeritageOption[] =>
	rows.flatMap((row, rowIndex) =>
		row.map((name, column) => {
			const spriteIndex = rowIndex * 7 + column;
			return {
				id: ids[spriteIndex],
				name,
				row: rowIndex,
				column,
				type,
				key: `${type}:${ids[spriteIndex]}`,
				spriteCenter: spriteCenters[spriteIndex],
			};
		}),
	);

export const heritageMothers = createHeritageOptions(
	[
		['Ганна', 'Одрі', 'Джасмін', 'Жизель', 'Амелія', 'Ізабелла', 'Зої'],
		['Ава', 'Каміла', 'Вайолет', 'Софія', 'Евелін', 'Ніколь', 'Ешлі'],
		['Грейс', 'Бріанна', 'Наталі', 'Олівія', 'Елізабет', 'Шарлотта', 'Емма'],
		['Місті'],
	],
	[21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 45],
	'mother',
	motherSpriteCenters,
);

export const heritageFathers = createHeritageOptions(
	[
		['Бенджамін', 'Деніел', 'Джошуа', 'Ной', 'Ендрю', 'Хуан', 'Алекс'],
		['Айзек', 'Еван', 'Ітан', 'Вінсент', 'Енджел', 'Дієго', 'Едріан'],
		['Габріель', 'Майкл', 'Сантьяго', 'Кевін', 'Луїс', 'Семюел', 'Ентоні'],
		['Клод', 'Ніко', 'Джон'],
	],
	[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 44, 43, 42],
	'father',
	fatherSpriteCenters,
);

export const allHeritageOptions: readonly HeritageOption[] = [...heritageMothers, ...heritageFathers];

export const hairColorHex = [
	'#1c1f21',
	'#272a2c',
	'#312e2c',
	'#35261c',
	'#4b321f',
	'#5c3b24',
	'#6d4c35',
	'#6b503b',
	'#765c45',
	'#7f684e',
	'#99815d',
	'#a79369',
	'#af9c70',
	'#bba063',
	'#d6b97b',
	'#dac38e',
	'#9f7f59',
	'#845039',
	'#682b1f',
	'#61120c',
	'#640f0a',
	'#7c140f',
	'#a02e19',
	'#b64b28',
	'#a2502f',
	'#aa4e2b',
	'#626262',
	'#808080',
	'#aaaaaa',
	'#c5c5c5',
	'#463955',
	'#5a3f6b',
	'#763c76',
	'#ed74e3',
	'#eb4b93',
	'#f299bc',
	'#04959e',
	'#025f86',
	'#023974',
	'#3fa16a',
	'#217c61',
	'#185c55',
	'#b6c034',
	'#70a90b',
	'#439d13',
	'#dcb857',
	'#e5b103',
	'#e69102',
	'#f28831',
	'#fb8057',
	'#e28b58',
	'#d1593c',
	'#ce3120',
	'#ad0903',
	'#880302',
	'#1f1814',
	'#291f19',
	'#2e221b',
	'#37291e',
	'#2e2218',
	'#231b15',
	'#020202',
	'#706c66',
	'#9d7a50',
] as const;

export const faceFeatureNames = [
	['noseWidth', 'Ширина носа'],
	['nosePeakHeight', 'Висота кінчика носа'],
	['nosePeakLength', 'Довжина кінчика'],
	['noseBoneHeight', 'Висота перенісся'],
	['nosePeakLowering', 'Опущення кінчика'],
	['noseBoneTwist', 'Викривлення носа'],
	['eyebrowHeight', 'Висота брів'],
	['eyebrowDepth', 'Глибина брів'],
	['cheekboneHeight', 'Висота вилиць'],
	['cheekboneWidth', 'Ширина вилиць'],
	['cheekWidth', 'Ширина щік'],
	['eyesSize', 'Розмір очей'],
	['lipsThickness', 'Товщина губ'],
	['jawBoneWidth', 'Ширина щелепи'],
	['jawBoneBackLength', 'Довжина щелепи'],
	['chinBoneLowering', 'Висота підборіддя'],
	['chinBoneLength', 'Довжина підборіддя'],
	['chinBoneWidth', 'Ширина підборіддя'],
	['chinDimple', 'Ямка на підборідді'],
	['neckThickness', 'Товщина шиї'],
] as const;

export const faceFeatureGroups = [
	{
		id: 'nose',
		label: 'Ніс',
		fields: ['noseWidth', 'nosePeakHeight', 'nosePeakLength', 'noseBoneHeight', 'nosePeakLowering', 'noseBoneTwist'],
	},
	{ id: 'eyes', label: 'Очі та брови', fields: ['eyebrowHeight', 'eyebrowDepth', 'eyesSize'] },
	{ id: 'cheeks', label: 'Щоки та вилиці', fields: ['cheekboneHeight', 'cheekboneWidth', 'cheekWidth'] },
	{ id: 'lips', label: 'Губи', fields: ['lipsThickness'] },
	{ id: 'jaw', label: 'Щелепа', fields: ['jawBoneWidth', 'jawBoneBackLength'] },
	{ id: 'chin', label: 'Підборіддя', fields: ['chinBoneLowering', 'chinBoneLength', 'chinBoneWidth', 'chinDimple'] },
	{ id: 'neck', label: 'Шия', fields: ['neckThickness'] },
] as const;

export const eyeColorOptions = Array.from({ length: 32 }, (_, value) => ({ value, label: `ID ${value}` }));

export const hairColorOptions = Array.from({ length: 64 }, (_, value) => ({ value, label: `Колір ${value}` }));

export type AppearanceStyleOption = {
	value: number;
	previewUrl?: string;
};

const characterPreviewAssets = import.meta.glob('../../images/characters/**/*.webp', {
	eager: true,
	import: 'default',
	query: '?url',
}) as Record<string, string>;

const characterPreviewUrl = (path: string): string | undefined => characterPreviewAssets[`../../images/characters/${path}.webp`];

const createStyleOptions = (values: readonly number[], previewPath: string): readonly AppearanceStyleOption[] =>
	values.map((value) => ({
		value,
		previewUrl: characterPreviewUrl(`${previewPath}/${value === -1 ? -1 : value + 1}`),
	}));

export const hairStyleOptionsByGender: Record<AppearanceStyleGender, readonly AppearanceStyleOption[]> = {
	male: createStyleOptions(appearanceStyleCollections.hair.male, 'hair/male'),
	female: createStyleOptions(appearanceStyleCollections.hair.female, 'hair/female'),
};

export const eyebrowStyleOptionsByGender: Record<AppearanceStyleGender, readonly AppearanceStyleOption[]> = {
	male: createStyleOptions(appearanceStyleCollections.eyebrows.male, 'eyebrows/male'),
	female: createStyleOptions(appearanceStyleCollections.eyebrows.female, 'eyebrows/female'),
};

export const beardStyleOptions: readonly AppearanceStyleOption[] = [
	...createStyleOptions(appearanceStyleCollections.beard, 'beards/male'),
];
