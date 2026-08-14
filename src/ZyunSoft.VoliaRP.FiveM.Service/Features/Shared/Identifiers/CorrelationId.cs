namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Ідентифікатор, що пов'язує одну runtime-операцію між Service і FiveM.</summary>
public readonly record struct CorrelationId
{
	/// <summary>Створює нормалізований ідентифікатор.</summary>
	public CorrelationId(string value)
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
