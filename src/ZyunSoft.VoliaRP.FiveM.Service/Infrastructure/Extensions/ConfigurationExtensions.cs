namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

/// <summary>
/// Надає типобезпечне читання обов'язкових значень конфігурації.
/// </summary>
internal static class ConfigurationExtensions
{
	/// <summary>
	/// Повертає обов'язкове рядкове значення конфігурації.
	/// </summary>
	internal static string GetRequiredString(this IConfiguration configuration, string key)
	{
		ArgumentNullException.ThrowIfNull(configuration);
		ArgumentException.ThrowIfNullOrWhiteSpace(key);

		return configuration[key] is { } value && !string.IsNullOrWhiteSpace(value)
			? value.Trim()
			: throw new InvalidOperationException($"Налаштування '{key}' не знайдено.");
	}

	/// <summary>
	/// Повертає обов'язкове GUID-значення конфігурації.
	/// </summary>
	internal static Guid GetRequiredGuid(this IConfiguration configuration, string key)
	{
		ArgumentNullException.ThrowIfNull(configuration);

		return Guid.TryParse(configuration.GetRequiredString(key), out Guid value)
			? value
			: throw new InvalidOperationException($"Значення налаштування '{key}' не є GUID.");
	}

	/// <summary>
	/// Повертає обов'язкове абсолютне URI-значення конфігурації.
	/// </summary>
	internal static Uri GetRequiredUri(this IConfiguration configuration, string key)
	{
		ArgumentNullException.ThrowIfNull(configuration);

		return Uri.TryCreate(configuration.GetRequiredString(key), UriKind.Absolute, out Uri? value)
			? value
			: throw new InvalidOperationException($"Значення налаштування '{key}' не є абсолютним URI.");
	}

	/// <summary>
	/// Повертає обов'язкове значення конфігурації типу <see cref="TimeSpan"/>.
	/// </summary>
	internal static TimeSpan GetRequiredTimeSpan(this IConfiguration configuration, string key)
	{
		ArgumentNullException.ThrowIfNull(configuration);

		return TimeSpan.TryParse(configuration.GetRequiredString(key), out TimeSpan value)
			? value
			: throw new InvalidOperationException($"Значення налаштування '{key}' не є TimeSpan.");
	}
}
