using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend.Heritage;

/// <summary>
/// Вибране походження head blend персонажа.
/// </summary>
public readonly record struct CharacterAppearanceHeritage
{
	public CharacterAppearanceHeritage(short index)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceHeritageCode), index))
		{
			throw new CharacterAppearanceHeritageInvalidException(
				nameof(CharacterAppearanceHeritage));
		}

		Value = (CharacterAppearanceHeritageCode)index;
	}

	[JsonConstructor]
	public CharacterAppearanceHeritage(CharacterAppearanceHeritageCode value)
		: this((short)value)
	{
	}

	public CharacterAppearanceHeritageCode Value { get; }

	public short Index => (short)Value;
}
