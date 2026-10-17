import mothersSprite from '../../images/heritages-mothers.webp';
import fathersSprite from '../../images/heritages-fathers.webp';

export interface HeritageOption {
	value: number;
	label: string;
	sprite: string;
	frameStyle: string;
	imageStyle: string;
}

// Portrait bounds in the original 1920 × 1080 atlases, excluding padding and credits.
// Each crop fits proportionally inside a centered square without exposing adjacent portraits.
type HeritagePortrait = readonly [id: number, label: string, x: number, y: number, width: number, height: number];

const mothers: HeritagePortrait[] = [
	[21, 'Ганна', 10, 2, 245, 254],
	[22, 'Одрі', 298, 12, 214, 244],
	[23, 'Жасмін', 553, 15, 186, 241],
	[24, 'Жизель', 771, 14, 252, 242],
	[25, 'Амелія', 1066, 6, 214, 250],
	[26, 'Ізабелла', 1323, 8, 212, 248],
	[27, 'Зої', 1571, 14, 211, 242],
	[28, 'Ава', 40, 264, 216, 248],
	[29, 'Камілла', 273, 264, 220, 248],
	[30, 'Вайолет', 539, 267, 228, 245],
	[31, 'Софія', 806, 271, 217, 241],
	[32, 'Евелін', 1048, 272, 231, 240],
	[33, 'Ніколь', 1317, 267, 210, 245],
	[34, 'Ешлі', 1564, 268, 225, 244],
	[35, 'Грейс', 31, 525, 221, 243],
	[36, 'Бріанна', 305, 527, 205, 241],
	[37, 'Наталі', 526, 525, 239, 243],
	[38, 'Олівія', 807, 528, 216, 240],
	[39, 'Елізабет', 1044, 521, 209, 247],
	[40, 'Шарлотта', 1340, 531, 188, 237],
	[41, 'Емма', 1570, 524, 212, 244],
	[45, 'Місті', 33, 788, 223, 236],
];

const fathers: HeritagePortrait[] = [
	[0, 'Бенджамін', 10, 11, 249, 245],
	[1, 'Деніел', 274, 5, 245, 251],
	[2, 'Джошуа', 529, 6, 245, 250],
	[3, 'Ноа', 785, 14, 252, 242],
	[4, 'Ендрю', 1042, 9, 244, 247],
	[5, 'Хуан', 1304, 8, 254, 248],
	[6, 'Алекс', 1567, 7, 241, 249],
	[7, 'Айзек', 33, 266, 229, 246],
	[8, 'Еван', 273, 259, 249, 253],
	[9, 'Ітан', 535, 261, 243, 251],
	[10, 'Вінсент', 796, 264, 243, 248],
	[11, 'Енджел', 1053, 269, 246, 243],
	[12, 'Дієго', 1321, 273, 214, 239],
	[13, 'Адріан', 1558, 261, 248, 251],
	[14, 'Габріель', 50, 516, 205, 252],
	[15, 'Майкл', 276, 517, 247, 251],
	[16, 'Сантьяго', 547, 524, 222, 245],
	[17, 'Кевін', 801, 523, 225, 245],
	[18, 'Луї', 1037, 528, 245, 240],
	[19, 'Семюел', 1303, 529, 255, 240],
	[20, 'Ентоні', 1575, 520, 239, 249],
	[42, 'Клод', 12, 776, 251, 249],
	[43, 'Ніко', 295, 783, 244, 242],
	[44, 'Джон', 566, 776, 223, 249],
];

const createOptions = (portraits: HeritagePortrait[], sprite: string): HeritageOption[] =>
	portraits.map(([value, label, x, y, width, height]) => ({
		value,
		label,
		sprite,
		frameStyle: `width: ${Math.min(1, width / height) * 100}%; aspect-ratio: ${width} / ${height};`,
		imageStyle: `width: ${(1920 / width) * 100}%; left: ${(-x / width) * 100}%; top: ${(-y / height) * 100}%;`,
	}));

export const heritageGroups = [
	{ id: 'mothers', label: 'Матері', options: createOptions(mothers, mothersSprite) },
	{ id: 'fathers', label: 'Батьки', options: createOptions(fathers, fathersSprite) },
];

export const heritageOptions = heritageGroups.flatMap((group) => group.options);
