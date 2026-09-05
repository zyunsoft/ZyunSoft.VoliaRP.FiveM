namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;

/// <summary>
/// Визначає країну за IP-адресою.
/// </summary>
public abstract class CountryResolver
{
	/// <summary>
	/// Повертає ISO-код країни або <see langword="null"/>, якщо країну не визначено.
	/// </summary>
	public abstract Task<string?> ResolveAsync(
		string? ipAddress,
		CancellationToken cancellationToken = default);
}

internal static class CountryCode
{
	internal static string? Normalize(string? value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			return null;
		}

		var normalized = value.Trim().ToUpperInvariant();
		return normalized.Length == 2 ? normalized : null;
	}
}
