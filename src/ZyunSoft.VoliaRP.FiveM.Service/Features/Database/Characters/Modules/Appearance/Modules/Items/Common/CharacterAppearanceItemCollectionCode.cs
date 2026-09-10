using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Код колекції appearance-предмета.
/// </summary>
public readonly record struct CharacterAppearanceItemCollectionCode
{
	public CharacterAppearanceItemCollectionCode(string value)
	{
		if (string.IsNullOrWhiteSpace(value) || value.Length > 100)
		{
			throw new CharacterAppearanceItemValueInvalidException(
				nameof(CharacterAppearanceItemCollectionCode));
		}

		Value = value;
	}

	public string Value { get; }
}
