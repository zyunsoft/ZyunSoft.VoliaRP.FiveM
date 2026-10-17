export interface HeritageBlend {
	id: 'shape' | 'skin';
	label: string;
	firstField: string;
	secondField: string;
	thirdField: string;
	mixField: string;
}

export const heritageBlends: HeritageBlend[] = [
	{
		id: 'shape',
		label: 'Форма обличчя',
		firstField: 'appearanceHeadShapeFirstId',
		secondField: 'appearanceHeadShapeSecondId',
		thirdField: 'appearanceHeadShapeThirdId',
		mixField: 'appearanceHeadShapeMix',
	},
	{
		id: 'skin',
		label: 'Тон шкіри',
		firstField: 'appearanceHeadSkinFirstId',
		secondField: 'appearanceHeadSkinSecondId',
		thirdField: 'appearanceHeadSkinThirdId',
		mixField: 'appearanceHeadSkinMix',
	},
];

export const linkedHeritageFields: Record<string, string> = {
	appearanceHeadShapeFirstId: 'appearanceHeadSkinFirstId',
	appearanceHeadShapeSecondId: 'appearanceHeadSkinSecondId',
	appearanceHeadShapeThirdId: 'appearanceHeadSkinThirdId',
	appearanceHeadShapeMix: 'appearanceHeadSkinMix',
};
