using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Style;

/// <summary>
/// Валідований стиль шкірних blemish персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSkinBlemishStyle
{
	public CharacterAppearanceSkinBlemishStyle(int value)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSkinBlemishStyleCode), value))
		{
			throw new CharacterAppearanceSkinBlemishStyleInvalidException(
				nameof(CharacterAppearanceSkinBlemishStyle));
		}

		Value = (CharacterAppearanceSkinBlemishStyleCode)value;
	}

	public CharacterAppearanceSkinBlemishStyle(CharacterAppearanceSkinBlemishStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSkinBlemishStyle Default =>
		new(CharacterAppearanceSkinBlemishStyleCode.None);

	public CharacterAppearanceSkinBlemishStyleCode Value { get; }
}
