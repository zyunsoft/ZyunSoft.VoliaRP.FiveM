namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;

/// <summary>
/// Налаштування кешу Service.
/// </summary>
public sealed class CacheOptions
{
	private const string DefaultKeyPrefix = "voliarp";
	private static readonly TimeSpan DefaultTimeToLive = TimeSpan.FromHours(1);

	/// <summary>
	/// Ім'я секції конфігурації.
	/// </summary>
	public const string SectionName = "Cache";

	/// <summary>
	/// Базовий префікс усіх ключів кешу.
	/// </summary>
	public string KeyPrefix { get; init; } = DefaultKeyPrefix;

	/// <summary>
	/// Час життя кешованих значень.
	/// </summary>
	public TimeSpan TimeToLive { get; init; } = DefaultTimeToLive;

	/// <summary>
	/// Формує повний ключ кешу з базовим префіксом.
	/// </summary>
	public string ComposeKey(string key)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(key);

		return string.IsNullOrWhiteSpace(KeyPrefix)
			? key
			: $"{KeyPrefix.Trim()}:{key.Trim()}";
	}
}
