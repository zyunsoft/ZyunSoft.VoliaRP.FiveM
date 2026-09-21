using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;

/// <summary>
/// Типізований дволітерний ISO-код країни.
/// </summary>
public readonly record struct CountryCode
{
	public CountryCode(string? value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new CountryCodeInvalidException();
		}

		var normalized = value.Trim().ToUpperInvariant();
		if (normalized.Length != 2
			|| normalized[0] is < 'A' or > 'Z'
			|| normalized[1] is < 'A' or > 'Z')
		{
			throw new CountryCodeInvalidException();
		}

		Value = normalized;
	}

	/// <summary>
	/// Нормалізоване дволітерне значення ISO-коду.
	/// </summary>
	public string Value { get; }

	public override string ToString()
	{
		return Value;
	}
}
