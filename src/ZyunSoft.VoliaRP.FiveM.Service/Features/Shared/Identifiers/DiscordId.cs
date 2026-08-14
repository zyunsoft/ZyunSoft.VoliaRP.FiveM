namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Ідентифікатор облікового запису Discord.</summary>
public readonly record struct DiscordId
{
	/// <summary>Створює нормалізований ідентифікатор.</summary>
	public DiscordId(string value)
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
