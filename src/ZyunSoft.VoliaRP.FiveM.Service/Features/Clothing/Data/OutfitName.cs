using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;

/// <summary>Назва комплекту одягу.</summary>
public sealed record OutfitName
{
	/// <summary>Стандартна назва нового аутфіта.</summary>
	public static OutfitName Default => new("Основний");

	/// <summary>Створює назву аутфіта.</summary>
	/// <param name="value">Текст назви.</param>
	/// <exception cref="OutfitNameInvalidException">Назва порожня або задовга.</exception>
	public OutfitName(string value)
	{
		ArgumentNullException.ThrowIfNull(value);
		if (string.IsNullOrWhiteSpace(value) || value.Trim().Length > 64)
		{
			throw new OutfitNameInvalidException();
		}

		Value = value.Trim();
	}

	/// <summary>Текст назви.</summary>
	public string Value { get; }
}
