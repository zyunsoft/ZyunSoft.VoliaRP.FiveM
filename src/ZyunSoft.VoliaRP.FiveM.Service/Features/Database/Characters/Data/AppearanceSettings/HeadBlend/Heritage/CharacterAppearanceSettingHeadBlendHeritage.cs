using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Heritage;

/// <summary>
/// Вибране походження head blend персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSettingHeadBlendHeritage
{
	public CharacterAppearanceSettingHeadBlendHeritage(short index)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSettingHeadBlendHeritageCode), index))
		{
			throw new CharacterAppearanceSettingHeadBlendHeritageInvalidException(
				nameof(CharacterAppearanceSettingHeadBlendHeritage));
		}

		Value = (CharacterAppearanceSettingHeadBlendHeritageCode)index;
	}

	public CharacterAppearanceSettingHeadBlendHeritage(CharacterAppearanceSettingHeadBlendHeritageCode value)
		: this((short)value)
	{
	}

	public CharacterAppearanceSettingHeadBlendHeritageCode Value { get; }

	public short Index => (short)Value;
}
