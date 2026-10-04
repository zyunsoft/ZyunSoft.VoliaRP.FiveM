using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Skin.Ageing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Skin.Blemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Skin.Complexion;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Skin.SunDamage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Skin;

/// <summary>
/// Налаштування шкіри персонажа, включно з родимками та веснянками.
/// </summary>
public sealed record CharacterAppearanceSettingSkin
{
	private const int BodyBlemishStyleMinValue = 0;
	private const int BodyBlemishStyleMaxValue = 11;
	private const int MoleStyleMinValue = 0;
	private const int MoleStyleMaxValue = 17;
	private const int NoneStyleValue = 255;

	/// <summary>
	/// Створює налаштування шкіри персонажа.
	/// </summary>
	[JsonConstructor]
	public CharacterAppearanceSettingSkin(
		CharacterAppearanceSettingSkinAgeingStyleCode ageingStyle,
		CharacterAppearanceFactor ageingOpacity,
		CharacterAppearanceSettingSkinBlemishStyleCode blemishStyle,
		CharacterAppearanceFactor blemishOpacity,
		int bodyBlemishStyle,
		CharacterAppearanceFactor bodyBlemishOpacity,
		CharacterAppearanceSettingSkinComplexionStyleCode complexionStyle,
		CharacterAppearanceFactor complexionOpacity,
		CharacterAppearanceSettingSkinSunDamageStyleCode sunDamageStyle,
		CharacterAppearanceFactor sunDamageOpacity,
		int moleStyle,
		CharacterAppearanceFactor moleOpacity)
	{
		if (!Enum.IsDefined(ageingStyle))
		{
			throw new CharacterAppearanceSettingSkinAgeingStyleInvalidException(nameof(AgeingStyle));
		}

		if (!Enum.IsDefined(blemishStyle))
		{
			throw new CharacterAppearanceSettingSkinBlemishStyleInvalidException(nameof(BlemishStyle));
		}

		if (bodyBlemishStyle is (< BodyBlemishStyleMinValue or > BodyBlemishStyleMaxValue) and not NoneStyleValue)
		{
			throw new CharacterAppearanceSettingSkinBodyBlemishStyleInvalidException(nameof(BodyBlemishStyle));
		}

		if (!Enum.IsDefined(complexionStyle))
		{
			throw new CharacterAppearanceSettingSkinComplexionStyleInvalidException(nameof(ComplexionStyle));
		}

		if (!Enum.IsDefined(sunDamageStyle))
		{
			throw new CharacterAppearanceSettingSkinSunDamageStyleInvalidException(nameof(SunDamageStyle));
		}

		if (moleStyle is (< MoleStyleMinValue or > MoleStyleMaxValue) and not NoneStyleValue)
		{
			throw new CharacterAppearanceSettingSkinMoleStyleInvalidException(nameof(MoleStyle));
		}

		AgeingStyle = ageingStyle;
		AgeingOpacity = ageingOpacity;
		BlemishStyle = blemishStyle;
		BlemishOpacity = blemishOpacity;
		BodyBlemishStyle = bodyBlemishStyle;
		BodyBlemishOpacity = bodyBlemishOpacity;
		ComplexionStyle = complexionStyle;
		ComplexionOpacity = complexionOpacity;
		SunDamageStyle = sunDamageStyle;
		SunDamageOpacity = sunDamageOpacity;
		MoleStyle = moleStyle;
		MoleOpacity = moleOpacity;
	}

	/// <summary>Стиль старіння шкіри.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceSettingSkinAgeingStyleCode AgeingStyle { get; private init; }

	/// <summary>Інтенсивність старіння шкіри.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceFactor AgeingOpacity { get; private init; }

	/// <summary>Стиль шкірних дефектів.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceSettingSkinBlemishStyleCode BlemishStyle { get; private init; }

	/// <summary>Інтенсивність шкірних дефектів.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceFactor BlemishOpacity { get; private init; }

	/// <summary>Стиль дефектів шкіри тіла.</summary>
	[JsonInclude]
	[JsonRequired]
	public int BodyBlemishStyle { get; private init; }

	/// <summary>Інтенсивність дефектів шкіри тіла.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceFactor BodyBlemishOpacity { get; private init; }

	/// <summary>Стиль текстури шкіри.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceSettingSkinComplexionStyleCode ComplexionStyle { get; private init; }

	/// <summary>Інтенсивність текстури шкіри.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceFactor ComplexionOpacity { get; private init; }

	/// <summary>Стиль пошкодження шкіри сонцем.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceSettingSkinSunDamageStyleCode SunDamageStyle { get; private init; }

	/// <summary>Інтенсивність пошкодження шкіри сонцем.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceFactor SunDamageOpacity { get; private init; }

	/// <summary>Стиль родимок і веснянок.</summary>
	[JsonInclude]
	[JsonRequired]
	public int MoleStyle { get; private init; }

	/// <summary>Інтенсивність родимок і веснянок.</summary>
	[JsonInclude]
	[JsonRequired]
	public CharacterAppearanceFactor MoleOpacity { get; private init; }

	/// <summary>Початкові налаштування шкіри без видимих деталей.</summary>
	public static CharacterAppearanceSettingSkin Default { get; } = new(
		CharacterAppearanceSettingSkinAgeingStyleCode.None,
		CharacterAppearanceFactor.Zero,
		CharacterAppearanceSettingSkinBlemishStyleCode.None,
		CharacterAppearanceFactor.Zero,
		NoneStyleValue,
		CharacterAppearanceFactor.Zero,
		CharacterAppearanceSettingSkinComplexionStyleCode.None,
		CharacterAppearanceFactor.Zero,
		CharacterAppearanceSettingSkinSunDamageStyleCode.None,
		CharacterAppearanceFactor.Zero,
		NoneStyleValue,
		CharacterAppearanceFactor.Zero);
}
