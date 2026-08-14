namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Ідентифікатор облікового запису Rockstar Social Club.</summary>
public readonly record struct SocialClubId
{
	/// <summary>Створює нормалізований ідентифікатор.</summary>
	public SocialClubId(string value)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(value);
		Value = value.Trim();
	}

	/// <summary>Нормалізоване значення.</summary>
	public string Value { get; }

	/// <inheritdoc />
	public override string ToString()
	{
		return Value;
	}
}
