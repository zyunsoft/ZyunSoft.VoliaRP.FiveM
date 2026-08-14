namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;

public sealed record CharacterModel(
	CharacterModelId Id,
	CharacterModelGender Gender)
{
	public static CharacterModel Create(CharacterModelId id, CharacterModelGender gender)
	{
		if (!Enum.IsDefined(gender))
		{
			throw new CharacterModelGenderInvalidException();
		}

		return new CharacterModel(id, gender);
	}
}

public readonly record struct CharacterModelId
{
	public CharacterModelId(string value)
	{
		var normalized = value?.Trim() ?? string.Empty;
		if (normalized.Length is < 1 or > 128)
		{
			throw new CharacterModelIdInvalidException();
		}

		Value = normalized;
	}

	public string Value { get; }
}

public enum CharacterModelGender
{
	Male = 1,
	Female = 2
}
