using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;

/// <summary>
/// Стабільний код варіанта в каталозі.
/// </summary>
public sealed record CatalogCode
{
	/// <summary>Найбільша допустима довжина коду каталогу.</summary>
	public const int MaximumLength = 128;

	/// <summary>
	/// Створює код каталогу та прибирає пробіли на його краях.
	/// </summary>
	/// <exception cref="CatalogCodeInvalidException">Код порожній або довший за допустимий.</exception>
	public CatalogCode(string value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new CatalogCodeInvalidException();
		}

		var normalized = value.Trim();
		if (normalized.Length > MaximumLength)
		{
			throw new CatalogCodeInvalidException();
		}

		Value = normalized;
	}

	/// <summary>Нормалізоване текстове значення коду.</summary>
	public string Value { get; }

	/// <inheritdoc />
	public override string ToString()
	{
		return Value;
	}
}
