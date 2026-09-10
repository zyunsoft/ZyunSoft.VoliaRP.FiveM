using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Heritage;

/// <summary>
/// Вибране походження head blend персонажа.
/// </summary>
public readonly record struct CharacterAppearanceHeadBlendHeritage
{
	public CharacterAppearanceHeadBlendHeritage(short index)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceHeadBlendHeritageCode), index))
		{
			throw new CharacterAppearanceHeadBlendHeritageInvalidException(
				nameof(CharacterAppearanceHeadBlendHeritage));
		}

		Value = (CharacterAppearanceHeadBlendHeritageCode)index;
	}

	public CharacterAppearanceHeadBlendHeritage(CharacterAppearanceHeadBlendHeritageCode value)
		: this((short)value)
	{
	}

	public CharacterAppearanceHeadBlendHeritageCode Value { get; }

	public short Index => (short)Value;
}
