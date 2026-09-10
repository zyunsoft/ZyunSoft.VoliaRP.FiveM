using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Style;

/// <summary>
/// Валідований стиль пошкодження шкіри сонцем персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSkinSunDamageStyle
{
	public CharacterAppearanceSkinSunDamageStyle(int value)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSkinSunDamageStyleCode), value))
		{
			throw new CharacterAppearanceSkinSunDamageStyleInvalidException(
				nameof(CharacterAppearanceSkinSunDamageStyle));
		}

		Value = (CharacterAppearanceSkinSunDamageStyleCode)value;
	}

	public CharacterAppearanceSkinSunDamageStyle(CharacterAppearanceSkinSunDamageStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSkinSunDamageStyle Default =>
		new(CharacterAppearanceSkinSunDamageStyleCode.None);

	public CharacterAppearanceSkinSunDamageStyleCode Value { get; }
}
