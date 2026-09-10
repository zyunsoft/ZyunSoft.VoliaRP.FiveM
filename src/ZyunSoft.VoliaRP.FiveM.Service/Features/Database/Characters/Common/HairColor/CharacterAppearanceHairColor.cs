using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;

/// <summary>
/// Валідований колір волосся з палітри GTA.
/// </summary>
public readonly record struct CharacterAppearanceHairColor
{
	public CharacterAppearanceHairColor(short value)
	{
		if (!Enum.IsDefined((CharacterAppearanceHairColorCode)value))
		{
			throw new CharacterAppearanceHairColorValueInvalidException(
				nameof(CharacterAppearanceHairColor));
		}

		Value = (CharacterAppearanceHairColorCode)value;
	}

	public CharacterAppearanceHairColorCode Value { get; }

	public short Index => (short)Value;
}
