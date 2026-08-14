namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Assets;

/// <summary>Стабільний ідентифікатор елемента зовнішності, незалежний від FiveM runtime-індексу.</summary>
public readonly record struct CharacterAppearanceAssetId
{
	public CharacterAppearanceAssetId(string value)
	{
		var normalized = value?.Trim() ?? string.Empty;
		if (normalized.Length is < 1 or > 256)
		{
			throw new CharacterAppearanceAssetIdInvalidException();
		}

		Value = normalized;
	}

	public string Value { get; }
}
