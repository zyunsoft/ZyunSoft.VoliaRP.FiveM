using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Style;

/// <summary>
/// Валідований стиль пошкодження шкіри сонцем персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSettingSkinSunDamageStyle
{
	public CharacterAppearanceSettingSkinSunDamageStyle(int value)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSettingSkinSunDamageStyleCode), value))
		{
			throw new CharacterAppearanceSettingSkinSunDamageStyleInvalidException(
				nameof(CharacterAppearanceSettingSkinSunDamageStyle));
		}

		Value = (CharacterAppearanceSettingSkinSunDamageStyleCode)value;
	}

	public CharacterAppearanceSettingSkinSunDamageStyle(CharacterAppearanceSettingSkinSunDamageStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSettingSkinSunDamageStyle Default =>
		new(CharacterAppearanceSettingSkinSunDamageStyleCode.None);

	public CharacterAppearanceSettingSkinSunDamageStyleCode Value { get; }
}
