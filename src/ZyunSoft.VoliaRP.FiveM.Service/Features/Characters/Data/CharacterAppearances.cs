using System.Collections.ObjectModel;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Явні числові параметри зовнішності персонажа для моделі freemode.
/// </summary>
public sealed record CharacterAppearances
{
	private static readonly IReadOnlyList<CatalogCode> emptyTattoos =
		Array.AsReadOnly(Array.Empty<CatalogCode>());

	/// <summary>
	/// Створює повний набір зовнішності з явних значень та інстансів вибраних варіантів.
	/// </summary>
	public static CharacterAppearances Create(
		CharacterAppearanceHeritage headShapeFirstId,
		CharacterAppearanceHeritage headShapeSecondId,
		CharacterAppearanceHeritage headShapeThirdId,
		CharacterAppearanceHeritage headSkinFirstId,
		CharacterAppearanceHeritage headSkinSecondId,
		CharacterAppearanceHeritage headSkinThirdId,
		CharacterAppearanceMix headShapeMix,
		CharacterAppearanceMix headSkinMix,
		CharacterAppearanceMix headThirdMix,
		CharacterAppearanceFaceFeatureValue noseWidth,
		CharacterAppearanceFaceFeatureValue nosePeakHeight,
		CharacterAppearanceFaceFeatureValue nosePeakLength,
		CharacterAppearanceFaceFeatureValue noseBoneHeight,
		CharacterAppearanceFaceFeatureValue nosePeakLowering,
		CharacterAppearanceFaceFeatureValue noseBoneTwist,
		CharacterAppearanceFaceFeatureValue eyebrowHeight,
		CharacterAppearanceFaceFeatureValue eyebrowDepth,
		CharacterAppearanceFaceFeatureValue cheekboneHeight,
		CharacterAppearanceFaceFeatureValue cheekboneWidth,
		CharacterAppearanceFaceFeatureValue cheeksWidth,
		CharacterAppearanceFaceFeatureValue eyes,
		CharacterAppearanceFaceFeatureValue lips,
		CharacterAppearanceFaceFeatureValue jawWidth,
		CharacterAppearanceFaceFeatureValue jawHeight,
		CharacterAppearanceFaceFeatureValue chinLength,
		CharacterAppearanceFaceFeatureValue chinPosition,
		CharacterAppearanceFaceFeatureValue chinWidth,
		CharacterAppearanceFaceFeatureValue chinShape,
		CharacterAppearanceFaceFeatureValue neckThickness,
		EyeColorCode eyeColor,
		CharacterAppearanceHair hair,
		CharacterAppearanceLayer? beard,
		CharacterAppearanceLayer? eyebrows,
		CharacterAppearanceLayer? makeup,
		CharacterAppearanceLayer? blush,
		CharacterAppearanceLayer? lipstick,
		CharacterAppearanceSkinLayer? skinAgeing,
		CharacterAppearanceSkinLayer? skinBlemish,
		CharacterAppearanceSkinLayer? skinBodyBlemish,
		CharacterAppearanceSkinLayer? skinComplexion,
		CharacterAppearanceSkinLayer? skinSunDamage,
		CharacterAppearanceSkinLayer? skinMole,
		CharacterAppearanceLayer? chestHair,
		IReadOnlyList<CatalogCode> tattoos,
		CharacterAppearanceSkinLayer? skinAddBodyBlemishes = null)
	{
		ArgumentNullException.ThrowIfNull(hair);
		ArgumentNullException.ThrowIfNull(tattoos);
		HashSet<CatalogCode> uniqueTattoos = [];
		foreach (CatalogCode tattooCode in tattoos)
		{
			if (tattooCode is null)
			{
				throw new CharacterAppearanceInvalidException();
			}

			if (!uniqueTattoos.Add(tattooCode))
			{
				throw new CharacterAppearanceTattooAlreadyAddedException();
			}
		}

		return new CharacterAppearances(
			headShapeFirstId,
			headShapeSecondId,
			headShapeThirdId,
			headSkinFirstId,
			headSkinSecondId,
			headSkinThirdId,
			headShapeMix,
			headSkinMix,
			headThirdMix,
			noseWidth,
			nosePeakHeight,
			nosePeakLength,
			noseBoneHeight,
			nosePeakLowering,
			noseBoneTwist,
			eyebrowHeight,
			eyebrowDepth,
			cheekboneHeight,
			cheekboneWidth,
			cheeksWidth,
			eyes,
			lips,
			jawWidth,
			jawHeight,
			chinLength,
			chinPosition,
			chinWidth,
			chinShape,
			neckThickness)
		{
			EyeColor = eyeColor,
			Hair = hair,
			Beard = beard,
			Eyebrows = eyebrows,
			Makeup = makeup,
			Blush = blush,
			Lipstick = lipstick,
			SkinAgeing = skinAgeing,
			SkinBlemish = skinBlemish,
			SkinBodyBlemish = skinBodyBlemish,
			SkinComplexion = skinComplexion,
			SkinSunDamage = skinSunDamage,
			SkinMole = skinMole,
			ChestHair = chestHair,
			SkinAddBodyBlemishes = skinAddBodyBlemishes,
			Tattoos = new ReadOnlyCollection<CatalogCode>([.. tattoos])
		};
	}

	/// <summary>
	/// Створює набір параметрів зовнішності та перевіряє їхні допустимі межі.
	/// </summary>
	/// <param name="headShapeFirstId">Індекс першого джерела форми обличчя, від 0 до 45.</param>
	/// <param name="headShapeSecondId">Індекс другого джерела форми обличчя, від 0 до 45.</param>
	/// <param name="headShapeThirdId">Індекс третього джерела форми обличчя, від 0 до 45.</param>
	/// <param name="headSkinFirstId">Індекс першого джерела тону шкіри, від 0 до 45.</param>
	/// <param name="headSkinSecondId">Індекс другого джерела тону шкіри, від 0 до 45.</param>
	/// <param name="headSkinThirdId">Індекс третього джерела тону шкіри, від 0 до 45.</param>
	/// <param name="headShapeMix">Вплив першого та другого джерел на форму обличчя, від 0 до 1.</param>
	/// <param name="headSkinMix">Вплив першого та другого джерел на тон шкіри, від 0 до 1.</param>
	/// <param name="headThirdMix">Вплив третього джерела, від 0 до 1.</param>
	/// <param name="noseWidth">Ширина носа, від -1 до 1.</param>
	/// <param name="nosePeakHeight">Висота кінчика носа, від -1 до 1.</param>
	/// <param name="nosePeakLength">Довжина носа, від -1 до 1.</param>
	/// <param name="noseBoneHeight">Висота перенісся, від -1 до 1.</param>
	/// <param name="nosePeakLowering">Опускання кінчика носа, від -1 до 1.</param>
	/// <param name="noseBoneTwist">Поворот перенісся, від -1 до 1.</param>
	/// <param name="eyebrowHeight">Висота брів, від -1 до 1.</param>
	/// <param name="eyebrowDepth">Глибина брів, від -1 до 1.</param>
	/// <param name="cheekboneHeight">Висота вилиць, від -1 до 1.</param>
	/// <param name="cheekboneWidth">Ширина вилиць, від -1 до 1.</param>
	/// <param name="cheeksWidth">Ширина щік, від -1 до 1.</param>
	/// <param name="eyes">Відкритість очей, від -1 до 1.</param>
	/// <param name="lips">Повнота губ, від -1 до 1.</param>
	/// <param name="jawWidth">Ширина щелепи, від -1 до 1.</param>
	/// <param name="jawHeight">Висота щелепи, від -1 до 1.</param>
	/// <param name="chinLength">Довжина підборіддя, від -1 до 1.</param>
	/// <param name="chinPosition">Положення підборіддя, від -1 до 1.</param>
	/// <param name="chinWidth">Ширина підборіддя, від -1 до 1.</param>
	/// <param name="chinShape">Форма підборіддя, від -1 до 1.</param>
	/// <param name="neckThickness">Товщина шиї, від -1 до 1.</param>
	/// <exception cref="CharacterAppearanceInvalidException">Один із параметрів виходить за допустимі межі.</exception>
	public CharacterAppearances(
		CharacterAppearanceHeritage headShapeFirstId,
		CharacterAppearanceHeritage headShapeSecondId,
		CharacterAppearanceHeritage headShapeThirdId,
		CharacterAppearanceHeritage headSkinFirstId,
		CharacterAppearanceHeritage headSkinSecondId,
		CharacterAppearanceHeritage headSkinThirdId,
		CharacterAppearanceMix headShapeMix,
		CharacterAppearanceMix headSkinMix,
		CharacterAppearanceMix headThirdMix,
		CharacterAppearanceFaceFeatureValue noseWidth,
		CharacterAppearanceFaceFeatureValue nosePeakHeight,
		CharacterAppearanceFaceFeatureValue nosePeakLength,
		CharacterAppearanceFaceFeatureValue noseBoneHeight,
		CharacterAppearanceFaceFeatureValue nosePeakLowering,
		CharacterAppearanceFaceFeatureValue noseBoneTwist,
		CharacterAppearanceFaceFeatureValue eyebrowHeight,
		CharacterAppearanceFaceFeatureValue eyebrowDepth,
		CharacterAppearanceFaceFeatureValue cheekboneHeight,
		CharacterAppearanceFaceFeatureValue cheekboneWidth,
		CharacterAppearanceFaceFeatureValue cheeksWidth,
		CharacterAppearanceFaceFeatureValue eyes,
		CharacterAppearanceFaceFeatureValue lips,
		CharacterAppearanceFaceFeatureValue jawWidth,
		CharacterAppearanceFaceFeatureValue jawHeight,
		CharacterAppearanceFaceFeatureValue chinLength,
		CharacterAppearanceFaceFeatureValue chinPosition,
		CharacterAppearanceFaceFeatureValue chinWidth,
		CharacterAppearanceFaceFeatureValue chinShape,
		CharacterAppearanceFaceFeatureValue neckThickness)
	{
		HeadShapeFirstId = headShapeFirstId;
		HeadShapeSecondId = headShapeSecondId;
		HeadShapeThirdId = headShapeThirdId;
		HeadSkinFirstId = headSkinFirstId;
		HeadSkinSecondId = headSkinSecondId;
		HeadSkinThirdId = headSkinThirdId;
		HeadShapeMix = headShapeMix;
		HeadSkinMix = headSkinMix;
		HeadThirdMix = headThirdMix;
		NoseWidth = noseWidth;
		NosePeakHeight = nosePeakHeight;
		NosePeakLength = nosePeakLength;
		NoseBoneHeight = noseBoneHeight;
		NosePeakLowering = nosePeakLowering;
		NoseBoneTwist = noseBoneTwist;
		EyebrowHeight = eyebrowHeight;
		EyebrowDepth = eyebrowDepth;
		CheekboneHeight = cheekboneHeight;
		CheekboneWidth = cheekboneWidth;
		CheeksWidth = cheeksWidth;
		Eyes = eyes;
		Lips = lips;
		JawWidth = jawWidth;
		JawHeight = jawHeight;
		ChinLength = chinLength;
		ChinPosition = chinPosition;
		ChinWidth = chinWidth;
		ChinShape = chinShape;
		NeckThickness = neckThickness;
	}

	/// <summary>Індекс першого джерела форми обличчя.</summary>
	public CharacterAppearanceHeritage HeadShapeFirstId { get; }

	/// <summary>Індекс другого джерела форми обличчя.</summary>
	public CharacterAppearanceHeritage HeadShapeSecondId { get; }

	/// <summary>Індекс третього джерела форми обличчя.</summary>
	public CharacterAppearanceHeritage HeadShapeThirdId { get; }

	/// <summary>Індекс першого джерела тону шкіри.</summary>
	public CharacterAppearanceHeritage HeadSkinFirstId { get; }

	/// <summary>Індекс другого джерела тону шкіри.</summary>
	public CharacterAppearanceHeritage HeadSkinSecondId { get; }

	/// <summary>Індекс третього джерела тону шкіри.</summary>
	public CharacterAppearanceHeritage HeadSkinThirdId { get; }

	/// <summary>Вплив першого та другого джерел на форму обличчя, від 0 до 1.</summary>
	public CharacterAppearanceMix HeadShapeMix { get; }

	/// <summary>Вплив першого та другого джерел на тон шкіри, від 0 до 1.</summary>
	public CharacterAppearanceMix HeadSkinMix { get; }

	/// <summary>Вплив третього джерела, від 0 до 1.</summary>
	public CharacterAppearanceMix HeadThirdMix { get; }

	/// <summary>Ширина носа.</summary>
	public CharacterAppearanceFaceFeatureValue NoseWidth { get; }

	/// <summary>Висота кінчика носа, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue NosePeakHeight { get; }

	/// <summary>Довжина носа, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue NosePeakLength { get; }

	/// <summary>Висота перенісся, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue NoseBoneHeight { get; }

	/// <summary>Опускання кінчика носа, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue NosePeakLowering { get; }

	/// <summary>Поворот перенісся, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue NoseBoneTwist { get; }

	/// <summary>Висота брів, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue EyebrowHeight { get; }

	/// <summary>Глибина брів, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue EyebrowDepth { get; }

	/// <summary>Висота вилиць, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue CheekboneHeight { get; }

	/// <summary>Ширина вилиць, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue CheekboneWidth { get; }

	/// <summary>Ширина щік, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue CheeksWidth { get; }

	/// <summary>Відкритість очей, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue Eyes { get; }

	/// <summary>Повнота губ, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue Lips { get; }

	/// <summary>Ширина щелепи, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue JawWidth { get; }

	/// <summary>Висота щелепи, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue JawHeight { get; }

	/// <summary>Довжина підборіддя, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue ChinLength { get; }

	/// <summary>Положення підборіддя, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue ChinPosition { get; }

	/// <summary>Ширина підборіддя, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue ChinWidth { get; }

	/// <summary>Форма підборіддя, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue ChinShape { get; }

	/// <summary>Товщина шиї, від -1 до 1.</summary>
	public CharacterAppearanceFaceFeatureValue NeckThickness { get; }

	/// <summary>Колір очей персонажа.</summary>
	public EyeColorCode EyeColor { get; private init; }

	/// <summary>Інстанс зачіски та її кольорів.</summary>
	public CharacterAppearanceHair Hair { get; private init; } = CharacterAppearanceHair.Default;

	/// <summary>Інстанс бороди або null, якщо її не встановлено.</summary>
	public CharacterAppearanceLayer? Beard { get; private init; }

	/// <summary>Інстанс брів або null, якщо їх не встановлено.</summary>
	public CharacterAppearanceLayer? Eyebrows { get; private init; }

	/// <summary>Інстанс макіяжу або null, якщо його не встановлено.</summary>
	public CharacterAppearanceLayer? Makeup { get; private init; }

	/// <summary>Інстанс рум’ян або null, якщо їх не встановлено.</summary>
	public CharacterAppearanceLayer? Blush { get; private init; }

	/// <summary>Інстанс помади або null, якщо її не встановлено.</summary>
	public CharacterAppearanceLayer? Lipstick { get; private init; }

	/// <summary>Інстанс старіння шкіри або null, якщо його не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinAgeing { get; private init; }

	/// <summary>Інстанс дефектів шкіри обличчя або null, якщо їх не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinBlemish { get; private init; }

	/// <summary>Інстанс дефектів шкіри тіла або null, якщо їх не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinBodyBlemish { get; private init; }

	/// <summary>Додатковий шар дефектів шкіри тіла або null, якщо його не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinAddBodyBlemishes { get; private init; }

	/// <summary>Інстанс текстури шкіри або null, якщо її не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinComplexion { get; private init; }

	/// <summary>Інстанс пошкодження шкіри сонцем або null, якщо його не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinSunDamage { get; private init; }

	/// <summary>Інстанс родимок і веснянок або null, якщо їх не встановлено.</summary>
	public CharacterAppearanceSkinLayer? SkinMole { get; private init; }

	/// <summary>Інстанс волосся на грудях або null, якщо його не встановлено.</summary>
	public CharacterAppearanceLayer? ChestHair { get; private init; }

	/// <summary>Встановлені татуювання персонажа.</summary>
	public IReadOnlyList<CatalogCode> Tattoos { get; private init; } = emptyTattoos;

	/// <summary>
	/// Повертає початкову зовнішність чоловічої або жіночої freemode-моделі.
	/// </summary>
	public static CharacterAppearances DefaultFor(CharacterGender gender)
	{
		CharacterAppearanceHeritage defaultHeritage = gender switch
		{
			CharacterGender.Male => new(0),
			CharacterGender.Female => new(21),
			_ => throw new CharacterGenderInvalidException()
		};
		CharacterAppearanceMix headShapeMix = gender switch
		{
			CharacterGender.Male => CharacterAppearanceMix.Default,
			CharacterGender.Female => new(0.5),
			_ => throw new CharacterGenderInvalidException()
		};

		return new CharacterAppearances(
			defaultHeritage,
			defaultHeritage,
			defaultHeritage,
			defaultHeritage,
			defaultHeritage,
			defaultHeritage,
			headShapeMix,
			CharacterAppearanceMix.Default,
			CharacterAppearanceMix.Default,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral,
			CharacterAppearanceFaceFeatureValue.Neutral
		);
	}

	/// <summary>
	/// Додає код татуювання до зовнішності персонажа.
	/// </summary>
	/// <exception cref="CharacterAppearanceTattooAlreadyAddedException">Такий код уже встановлено.</exception>
	public CharacterAppearances AddTattoo(CatalogCode tattooCode)
	{
		ArgumentNullException.ThrowIfNull(tattooCode);
		if (Tattoos.Contains(tattooCode))
		{
			throw new CharacterAppearanceTattooAlreadyAddedException();
		}

		return this with { Tattoos = new ReadOnlyCollection<CatalogCode>([.. Tattoos, tattooCode]) };
	}

	/// <summary>
	/// Видаляє код татуювання, якщо він встановлений.
	/// </summary>
	public CharacterAppearances RemoveTattoo(CatalogCode tattooCode)
	{
		ArgumentNullException.ThrowIfNull(tattooCode);
		return Tattoos.Contains(tattooCode)
			? this with { Tattoos = new ReadOnlyCollection<CatalogCode>([.. Tattoos.Where(item => item != tattooCode)]) }
			: this;
	}
}
