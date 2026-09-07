using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;

/// <summary>
/// Єдина політика нормалізації зовнішніх ідентифікаторів користувача.
/// </summary>
internal static class UserIdentifierNormalizer
{
	private const int MaxLength = 256;

	internal static string NormalizeRequired(string value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new UserIdentifierRequiredException();
		}

		var normalized = value.Trim();
		if (normalized.Length > MaxLength)
		{
			throw new UserIdentifierTooLongException();
		}

		return normalized;
	}

	internal static string? NormalizeOptional(string? value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			return null;
		}

		var normalized = value.Trim();
		if (normalized.Length > MaxLength)
		{
			throw new UserIdentifierTooLongException();
		}

		return normalized;
	}
}
