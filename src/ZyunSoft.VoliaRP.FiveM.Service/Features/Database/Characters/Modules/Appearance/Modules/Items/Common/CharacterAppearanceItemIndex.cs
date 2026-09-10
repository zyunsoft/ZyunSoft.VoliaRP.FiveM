using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Невід’ємний числовий індекс appearance-предмета.
/// </summary>
public readonly record struct CharacterAppearanceItemIndex
{
	public CharacterAppearanceItemIndex(int value)
	{
		if (value < 0)
		{
			throw new CharacterAppearanceItemValueInvalidException(
				nameof(CharacterAppearanceItemIndex));
		}

		Value = value;
	}

	public int Value { get; }
}
