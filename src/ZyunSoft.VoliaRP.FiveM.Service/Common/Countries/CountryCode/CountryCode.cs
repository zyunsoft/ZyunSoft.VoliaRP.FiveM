using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode;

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
