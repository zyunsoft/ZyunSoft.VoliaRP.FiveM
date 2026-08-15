namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;

public sealed record CharacterName
{
	public CharacterName(
		CharacterFirstName firstName,
		CharacterSurname birthSurname,
		CharacterSurname currentSurname,
		CharacterSurnameOrigin surnameOrigin)
	{
		if (!Enum.IsDefined(surnameOrigin))
		{
			throw new CharacterSurnameOriginInvalidException();
		}

		FirstName = firstName;
		BirthSurname = birthSurname;
		CurrentSurname = currentSurname;
		SurnameOrigin = surnameOrigin;
	}

	public CharacterFirstName FirstName { get; }
	public CharacterSurname BirthSurname { get; }
	public CharacterSurname CurrentSurname { get; }
	public CharacterSurnameOrigin SurnameOrigin { get; }

	public string FullName => $"{FirstName.Value} {CurrentSurname.Value}";

	public static CharacterName Create(
		CharacterFirstName firstName,
		CharacterSurname surname)
	{
		return new CharacterName(
			firstName,
			surname,
			surname,
			CharacterSurnameOrigin.Birth);
	}
}

public readonly record struct CharacterFirstName
{
	public CharacterFirstName(string value)
	{
		var normalized = value?.Trim() ?? string.Empty;
		if (normalized.Length is < 1 or > 64)
		{
			throw new CharacterFirstNameInvalidException();
		}

		Value = normalized;
	}

	public string Value { get; }
}

public readonly record struct CharacterSurname
{
	public CharacterSurname(string value)
	{
		var normalized = value?.Trim() ?? string.Empty;
		if (normalized.Length is < 1 or > 64)
		{
			throw new CharacterSurnameInvalidException();
		}

		Value = normalized;
	}

	public string Value { get; }
}

public enum CharacterSurnameOrigin
{
	Birth = 1
}
