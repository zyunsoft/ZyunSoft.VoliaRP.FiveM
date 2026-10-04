using System.Collections.ObjectModel;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.ChestHair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Eye;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.FaceFeatures;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend.Heritage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Skin;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Повний збережуваний стан зовнішності персонажа.
/// </summary>
public sealed record CharacterAppearance
{
	/// <summary>
	/// Створює повний стан зовнішності.
	/// </summary>
	[JsonConstructor]
	public CharacterAppearance(
		CharacterAppearanceSettingEyeColor eyeColor,
		CharacterAppearanceHeadBlend headBlend,
		CharacterAppearanceFaceFeatures faceFeatures,
		CharacterAppearanceSettingSkin skin,
		CharacterAppearanceSettingChestHair chestHair,
		CharacterAppearanceHair hair,
		CharacterAppearanceLayer beard,
		CharacterAppearanceLayer eyebrow,
		CharacterAppearanceLayer makeup,
		CharacterAppearanceLayer blush,
		CharacterAppearanceLayer lipstick,
		IReadOnlyList<CharacterAppearanceTattoo> tattoos)
	{
		ArgumentNullException.ThrowIfNull(headBlend);
		ArgumentNullException.ThrowIfNull(faceFeatures);
		ArgumentNullException.ThrowIfNull(skin);
		ArgumentNullException.ThrowIfNull(chestHair);
		ArgumentNullException.ThrowIfNull(hair);
		ArgumentNullException.ThrowIfNull(beard);
		ArgumentNullException.ThrowIfNull(eyebrow);
		ArgumentNullException.ThrowIfNull(makeup);
		ArgumentNullException.ThrowIfNull(blush);
		ArgumentNullException.ThrowIfNull(lipstick);
		ArgumentNullException.ThrowIfNull(tattoos);
		if (tattoos.Distinct().Count() != tattoos.Count)
		{
			throw new CharacterAppearanceTattooAlreadyAddedException();
		}

		EyeColor = eyeColor;
		HeadBlend = headBlend;
		FaceFeatures = faceFeatures;
		Skin = skin;
		ChestHair = chestHair;
		Hair = hair;
		Beard = beard;
		Eyebrow = eyebrow;
		Makeup = makeup;
		Blush = blush;
		Lipstick = lipstick;
		Tattoos = new ReadOnlyCollection<CharacterAppearanceTattoo>([.. tattoos]);
	}

	/// <summary>
	/// Колір очей.
	/// </summary>
	public CharacterAppearanceSettingEyeColor EyeColor { get; private init; }

	/// <summary>
	/// Походження та пропорції змішування обличчя.
	/// </summary>
	public CharacterAppearanceHeadBlend HeadBlend { get; private init; }

	/// <summary>
	/// Значення рис обличчя.
	/// </summary>
	public CharacterAppearanceFaceFeatures FaceFeatures { get; private init; }

	/// <summary>
	/// Налаштування шкіри.
	/// </summary>
	public CharacterAppearanceSettingSkin Skin { get; private init; }

	/// <summary>
	/// Налаштування волосся на грудях.
	/// </summary>
	public CharacterAppearanceSettingChestHair ChestHair { get; private init; }

	/// <summary>
	/// Вибрана зачіска та її кольори.
	/// </summary>
	public CharacterAppearanceHair Hair { get; private init; }

	/// <summary>
	/// Параметри бороди.
	/// </summary>
	public CharacterAppearanceLayer Beard { get; private init; }

	/// <summary>
	/// Параметри брів.
	/// </summary>
	public CharacterAppearanceLayer Eyebrow { get; private init; }

	/// <summary>
	/// Параметри макіяжу.
	/// </summary>
	public CharacterAppearanceLayer Makeup { get; private init; }

	/// <summary>
	/// Параметри рум’ян.
	/// </summary>
	public CharacterAppearanceLayer Blush { get; private init; }

	/// <summary>
	/// Параметри помади.
	/// </summary>
	public CharacterAppearanceLayer Lipstick { get; private init; }

	/// <summary>
	/// Усі встановлені татуювання.
	/// </summary>
	public IReadOnlyList<CharacterAppearanceTattoo> Tattoos { get; private init; }

	/// <summary>
	/// Створює повний дефолтний стан зовнішності для статі персонажа.
	/// </summary>
	public static CharacterAppearance CreateDefault(CharacterGender gender)
	{
		CharacterAppearanceHeritageCode heritageCode = gender switch
		{
			CharacterGender.Male => CharacterAppearanceHeritageCode.Benjamin,
			CharacterGender.Female => CharacterAppearanceHeritageCode.Hannah,
			_ => throw new CharacterGenderInvalidException()
		};
		CharacterAppearanceHeritage heritage = new(heritageCode);
		CharacterAppearanceCollectionCode collection = CharacterAppearanceCollectionCode.BaseGame;
		CharacterAppearanceIndex zeroIndex = new(0);
		CharacterAppearanceColor zeroColor = new(0);
		CharacterAppearanceColor defaultHairColor = new(CharacterAppearanceColor.MinValue);
		CharacterAppearanceFactor zeroFactor = CharacterAppearanceFactor.Zero;
		CharacterAppearanceLayer emptyLayer = new(collection, zeroIndex, zeroColor, zeroFactor);

		return new CharacterAppearance(
			new CharacterAppearanceSettingEyeColor((short)0),
			new CharacterAppearanceHeadBlend(
				heritage, heritage, heritage, heritage, heritage, heritage,
				zeroFactor, zeroFactor, zeroFactor),
			CharacterAppearanceFaceFeatures.Default,
			CharacterAppearanceSettingSkin.Default,
			new CharacterAppearanceSettingChestHair(
				CharacterAppearanceSettingChestHairStyle.Default,
				defaultHairColor,
				zeroFactor),
			new CharacterAppearanceHair(collection, zeroIndex, zeroIndex, defaultHairColor, defaultHairColor),
			emptyLayer,
			emptyLayer,
			emptyLayer,
			emptyLayer,
			emptyLayer,
			[]);
	}

	/// <summary>
	/// Повертає зовнішність із новим кольором очей.
	/// </summary>
	public CharacterAppearance WithEyeColor(CharacterAppearanceSettingEyeColor value)
	{
		return this with { EyeColor = value };
	}

	/// <summary>
	/// Повертає зовнішність із новим походженням і пропорціями обличчя.
	/// </summary>
	public CharacterAppearance WithHeadBlend(CharacterAppearanceHeadBlend value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { HeadBlend = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими рисами обличчя.
	/// </summary>
	public CharacterAppearance WithFaceFeatures(CharacterAppearanceFaceFeatures value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { FaceFeatures = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими налаштуваннями шкіри.
	/// </summary>
	public CharacterAppearance WithSkin(CharacterAppearanceSettingSkin value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Skin = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими налаштуваннями волосся на грудях.
	/// </summary>
	public CharacterAppearance WithChestHair(CharacterAppearanceSettingChestHair value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { ChestHair = value };
	}

	/// <summary>
	/// Повертає зовнішність із новою зачіскою.
	/// </summary>
	public CharacterAppearance WithHair(CharacterAppearanceHair value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Hair = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими параметрами бороди.
	/// </summary>
	public CharacterAppearance WithBeard(CharacterAppearanceLayer value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Beard = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими параметрами брів.
	/// </summary>
	public CharacterAppearance WithEyebrow(CharacterAppearanceLayer value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Eyebrow = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими параметрами макіяжу.
	/// </summary>
	public CharacterAppearance WithMakeup(CharacterAppearanceLayer value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Makeup = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими параметрами рум’ян.
	/// </summary>
	public CharacterAppearance WithBlush(CharacterAppearanceLayer value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Blush = value };
	}

	/// <summary>
	/// Повертає зовнішність із новими параметрами помади.
	/// </summary>
	public CharacterAppearance WithLipstick(CharacterAppearanceLayer value)
	{
		ArgumentNullException.ThrowIfNull(value);
		return this with { Lipstick = value };
	}

	/// <summary>
	/// Додає татуювання.
	/// </summary>
	/// <exception cref="CharacterAppearanceTattooAlreadyAddedException">Таке татуювання вже встановлене.</exception>
	public CharacterAppearance AddTattoo(CharacterAppearanceTattoo tattoo)
	{
		ArgumentNullException.ThrowIfNull(tattoo);
		if (Tattoos.Contains(tattoo))
		{
			throw new CharacterAppearanceTattooAlreadyAddedException();
		}

		return this with { Tattoos = new ReadOnlyCollection<CharacterAppearanceTattoo>([.. Tattoos, tattoo]) };
	}

	/// <summary>
	/// Видаляє татуювання, якщо воно встановлене.
	/// </summary>
	public CharacterAppearance RemoveTattoo(CharacterAppearanceTattoo tattoo)
	{
		ArgumentNullException.ThrowIfNull(tattoo);
		return Tattoos.Contains(tattoo)
			? this with { Tattoos = new ReadOnlyCollection<CharacterAppearanceTattoo>([.. Tattoos.Where(item => item != tattoo)]) }
			: this;
	}
}
